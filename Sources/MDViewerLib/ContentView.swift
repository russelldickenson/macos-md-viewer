import SwiftUI
import MarkdownUI
import UniformTypeIdentifiers
import SwiftSoup
import WebKit
import AppKit

struct HTMLTableView: View {
    let html: String
    let fontSize: CGFloat
    @State private var tableHeight: CGFloat = 100
    
    var body: some View {
        WebView(html: html, fontSize: fontSize, tableHeight: $tableHeight)
            .frame(height: tableHeight)
            .allowsHitTesting(false)
    }
}

struct WebView: NSViewRepresentable {
    let html: String
    let fontSize: CGFloat
    @Binding var tableHeight: CGFloat
    
    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        let userContentController = WKUserContentController()
        userContentController.add(context.coordinator, name: "heightChanged")
        configuration.userContentController = userContentController
        
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.setValue(false, forKey: "drawsBackground")
        
        if let scrollView = webView.enclosingScrollView {
            scrollView.hasVerticalScroller = false
            scrollView.hasHorizontalScroller = false
            scrollView.scrollerStyle = .overlay
        }
        
        for subview in webView.subviews {
            if let scrollView = subview as? NSScrollView {
                scrollView.hasVerticalScroller = false
                scrollView.hasHorizontalScroller = false
            }
        }
        
        context.coordinator.tableHeight = $tableHeight
        
        return webView
    }
    
    func updateNSView(_ webView: WKWebView, context: Context) {
        context.coordinator.tableHeight = $tableHeight
        
        let styledHtml = """
        <!DOCTYPE html>
        <html>
        <head>
            <meta name="viewport" content="width=device-width, initial-scale=1.0">
            <script>
            window.onload = function() {
                setTimeout(function() {
                    var height = document.body.scrollHeight;
                    window.webkit.messageHandlers.heightChanged.postMessage(height);
                }, 50);
            }
            </script>
            <style>
                * {
                    pointer-events: none;
                }
                body {
                    font-size: \(fontSize)px;
                    font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
                    padding: 0;
                    margin: 0;
                }
                html, body {
                    overflow: hidden;
                }
                table {
                    border-collapse: collapse;
                    width: 100%;
                    margin: 10px 0;
                    pointer-events: auto;
                }
                th, td {
                    border: 1px solid #ddd;
                    padding: 8px;
                    text-align: left;
                }
                th {
                    background-color: #f2f2f2;
                }
                tr:nth-child(even) {
                    background-color: #f9f9f9;
                }
                sup {
                    vertical-align: super;
                    font-size: smaller;
                }
                sub {
                    vertical-align: sub;
                    font-size: smaller;
                }
            </style>
        </head>
        <body>
            \(html)
        </body>
        </html>
        """
        webView.loadHTMLString(styledHtml, baseURL: nil)
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(tableHeight: $tableHeight)
    }
    
    class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        var tableHeight: Binding<CGFloat>
        
        init(tableHeight: Binding<CGFloat>) {
            self.tableHeight = tableHeight
        }
        
        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            if message.name == "heightChanged", let height = message.body as? CGFloat {
                DispatchQueue.main.async {
                    self.tableHeight.wrappedValue = height
                }
            }
        }
        
        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if navigationAction.navigationType == .linkActivated {
                if let url = navigationAction.request.url {
                    NSWorkspace.shared.open(url)
                }
                decisionHandler(.cancel)
            } else {
                decisionHandler(.allow)
            }
        }
    }
}

struct SidebarItem: View {
    let title: String
    let level: Int
    let action: () -> Void
    let sidebarTextColor: Color
    let font: Font
    
    @State private var isHovering = false
    
    var body: some View {
        Text(title)
            .lineLimit(1)
            .padding(.leading, CGFloat((level - 1) * 10))
            .foregroundColor(sidebarTextColor)
            .font(font)
            .fontWeight(isHovering ? .bold : .regular)
            .animation(.easeInOut(duration: 0.15), value: isHovering)
        .contentShape(Rectangle())
        .onTapGesture {
            action()
        }
        .onHover { hovering in
            isHovering = hovering
            if hovering {
                NSCursor.pointingHand.push()
            } else {
                NSCursor.pop()
            }
        }
    }
}

struct SidebarButtonStyle: ButtonStyle {
    let sidebarTextColor: Color
    let font: Font
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(sidebarTextColor)
            .font(font)
            .fontWeight(.regular)
            .contentShape(Rectangle())
            .onHover { isHovering in
                if isHovering {
                    NSCursor.pointingHand.push()
                } else {
                    NSCursor.pop()
                }
            }
            .animation(.easeInOut(duration: 0.2), value: configuration.isPressed)
    }
}
    
    public struct ContentView: View {
    @StateObject var document = DocumentModel()
    @State private var isImporting = false
    @State private var isFormatPopoverPresented = false
    @State private var isHelpPresented = false
    @State private var showErrorAlert = false
    @State private var sidebarWidth: CGFloat = 250
    @State private var dragStartWidth: CGFloat? = nil
    @State private var isDividerHovering = false
    @State private var dragDebouncer: Timer?
    @State private var targetSidebarWidth: CGFloat = 250
    @State private var isSidebarVisible = false
    @State private var isDragTargeted = false
    @State private var dragDelayTimer: Timer?
    @State private var showDropZone = false
    
    @AppStorage("fontSize") private var fontSize: Double = 14.0
    @AppStorage("fontFamily") private var fontFamily: String = "System"
    @AppStorage("selectedTheme") private var selectedTheme: AppTheme = .system
    
    @Environment(\.colorScheme) private var systemColorScheme
    
    public init() {}
    
    public var body: some View {
        mainContent
            .background(viewBackgroundColor)
            .id(systemColorScheme)
            .onReceive(NotificationCenter.default.publisher(for: .openMarkdownFile)) { notification in
                if let url = notification.object as? URL {
                    document.load(from: url)
                }
            }
            .overlay {
                if document.isLoading {
                    VStack(spacing: 12) {
                        ProgressView()
                            .scaleEffect(1.5)
                        Text("Loading...")
                            .font(.body)
                            .foregroundColor(.secondary)
                    }
                    .padding(24)
                    .background(.ultraThinMaterial)
                    .cornerRadius(12)
                }
            }
            .navigationTitle(windowTitle)
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    toolbarButtons
                }
            }
            .sheet(isPresented: $isHelpPresented) {
                helpView
            }
            .fileImporter(
                isPresented: $isImporting,
                allowedContentTypes: [.plainText, UTType(filenameExtension: "md") ?? .text, .text],
                allowsMultipleSelection: false,
                onCompletion: handleImport
            )
            .onDrop(of: [.fileURL], isTargeted: $isDragTargeted, perform: handleDrop)
            .onChange(of: isDragTargeted) { isTargeted in
                if isTargeted {
                    // Start delay timer when drag enters
                    dragDelayTimer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { _ in
                        DispatchQueue.main.async {
                            showDropZone = true
                        }
                    }
                } else {
                    // Hide immediately and cancel timer when drag exits
                    showDropZone = false
                    dragDelayTimer?.invalidate()
                    dragDelayTimer = nil
                }
            }
            .alert("Error", isPresented: $showErrorAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(document.errorMessage ?? "An unknown error occurred.")
            }
            .onChange(of: document.errorMessage) { newValue in
                if newValue != nil { showErrorAlert = true }
            }
            .preferredColorScheme(colorScheme)
    }
    
    private var windowTitle: String {
        document.title ?? document.fileURL?.lastPathComponent ?? "md.Viewer"
    }
    
    @ViewBuilder
    private var contentWithTables: some View {
        let content = document.content
        let tables = document.htmlTables
        
        if tables.isEmpty {
            Markdown(content)
                .markdownTheme(currentTheme)
        } else {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(parseContentWithTables(content: content, tables: tables).enumerated()), id: \.offset) { _, item in
                    if item.isTable {
                        HTMLTableView(html: item.content, fontSize: fontSize)
                            .padding(.vertical, 8)
                    } else {
                        Markdown(item.content)
                            .markdownTheme(currentTheme)
                    }
                }
            }
        }
    }
    
    private func parseContentWithTables(content: String, tables: [String: String]) -> [(isTable: Bool, content: String)] {
        var result: [(isTable: Bool, content: String)] = []
        
        let placeholderPattern = "<!--HTML_TABLE_\\d+-->"
        guard let regex = try? NSRegularExpression(pattern: placeholderPattern, options: []) else {
            return [(false, content)]
        }
        
        var lastEnd = content.startIndex
        let nsRange = NSRange(content.startIndex..., in: content)
        
        for match in regex.matches(in: content, options: [], range: nsRange) {
            if let range = Range(match.range, in: content) {
                if lastEnd < range.lowerBound {
                    let textBefore = String(content[lastEnd..<range.lowerBound])
                    if !textBefore.isEmpty {
                        result.append((false, textBefore))
                    }
                }
                
                let placeholder = String(content[range])
                if let tableHtml = tables[placeholder] {
                    result.append((true, tableHtml))
                }
                
                lastEnd = range.upperBound
            }
        }
        
        if lastEnd < content.endIndex {
            let textAfter = String(content[lastEnd...])
            if !textAfter.isEmpty {
                result.append((false, textAfter))
            }
        }
        
        return result
    }
    
    @ViewBuilder
    private var mainContent: some View {
        ScrollViewReader { proxy in
            HStack(spacing: 0) {
                // Sidebar
                if isSidebarVisible {
                    sidebarView(proxy: proxy)
                        .frame(width: sidebarWidth)
                        .background(sidebarBackgroundColor)

                    // Draggable divider
                    ZStack {
                        // Visible 1pt separator line
                        Rectangle()
                            .fill(Color(NSColor.separatorColor))
                            .frame(width: 1)

                        // Wider transparent hit area with grab dots
                        ZStack {
                            Color.clear.frame(width: 8)
                            VStack(spacing: 3) {
                                ForEach(0..<5, id: \.self) { _ in
                                    Circle()
                                        .fill(isDividerHovering ? Color.primary : Color.secondary.opacity(0.5))
                                        .frame(width: 3, height: 3)
                                }
                            }
                        }
                        .frame(width: 8)
                        .contentShape(Rectangle())
                        .background(isDividerHovering ? Color.primary.opacity(0.1) : Color.clear)
                        .gesture(
                            DragGesture(minimumDistance: 1)
                                .onChanged { value in
                                    if dragStartWidth == nil { dragStartWidth = sidebarWidth }
                                    let proposed = (dragStartWidth ?? sidebarWidth) + value.translation.width
                                    targetSidebarWidth = min(max(proposed, 150), 400)
                                    
                                    // Debounce rapid updates to improve performance
                                    dragDebouncer?.invalidate()
                                    dragDebouncer = Timer.scheduledTimer(withTimeInterval: 0.016, repeats: false) { _ in
                                        DispatchQueue.main.async {
                                            sidebarWidth = targetSidebarWidth
                                        }
                                    }
                                }
                                .onEnded { _ in 
                                    dragStartWidth = nil
                                    dragDebouncer?.invalidate()
                                    sidebarWidth = targetSidebarWidth
                                }
                        )
                        .onHover { hovering in
                            isDividerHovering = hovering
                            if hovering { NSCursor.resizeLeftRight.push() }
                            else { NSCursor.pop() }
                        }
                    }
                }

                // Main content
                ZStack {
                    if document.fileURL == nil {
                        // Welcome state - no ScrollView needed for proper centering
                        VStack(spacing: 20) {
                            Image(systemName: "doc.text")
                                .font(.system(size: 80))
                                .foregroundColor(.blue)
                            
                            Text(document.content)
                                .font(.system(size: max(24, fontSize), weight: .medium))
                                .foregroundColor(.primary)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: .infinity)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .padding()
                    } else {
                        // Document content - use ScrollView
                        ScrollView {
                            VStack(alignment: .leading, spacing: 16) {
                                if let title = document.title {
                                    Text(title)
                                        .font(.system(size: fontSize * 2, weight: .bold))
                                        .foregroundColor(titleColor)
                                        .padding(.top, 20)
                                        .padding(.horizontal)

                                    Divider()
                                        .padding(.horizontal)
                                }

                                contentWithTables
                                    .padding()
                                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    
                    // Show drop zone only when no file is loaded and drag is active
                    if showDropZone && document.fileURL == nil {
                        dropZoneOverlay
                    }
                }
            }
        }
        .frame(minWidth: 500, minHeight: 400)
    }
    
    func sidebarView(proxy: ScrollViewProxy) -> some View {
        List(document.tocItems, id: \.id) { item in
            SidebarItem(
                title: item.title,
                level: item.level,
                action: {
                    proxy.scrollTo(item.anchor, anchor: .top)
                },
                sidebarTextColor: sidebarTextColor,
                font: getFont(size: fontSize * 0.9)
            )
        }
        .listStyle(.plain)
    }
    
    @ViewBuilder
    private var toolbarButtons: some View {
        Button(action: { isSidebarVisible.toggle() }) {
            Label(isSidebarVisible ? "Hide Sidebar" : "Show Sidebar", 
                  systemImage: isSidebarVisible ? "sidebar.left" : "sidebar.left")
        }
        .help(isSidebarVisible ? "Hide Table of Contents" : "Show Table of Contents")
        
        Button(action: { isImporting = true }) {
            Label("Open", systemImage: "folder")
        }
        .help("Open Markdown File")
        
        Button(action: { isFormatPopoverPresented.toggle() }) {
            Label("Format", systemImage: "textformat.size")
        }
        .help("Show Formatting Options")
        .popover(isPresented: $isFormatPopoverPresented, arrowEdge: .bottom) {
            formatPopoverContent
                .padding()
        }
        
        Button(action: { isHelpPresented = true }) {
            Label("Help", systemImage: "info.circle.fill")
        }
        .help("About md.Viewer")
    }
    
    private func handleImport(result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            if let url = urls.first {
                document.load(from: url)
            }
        case .failure(let error):
            document.errorMessage = error.localizedDescription
            showErrorAlert = true
        }
    }
    
    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        _ = provider.loadObject(ofClass: URL.self) { url, _ in
            if let url = url {
                DispatchQueue.main.async {
                    document.load(from: url)
                }
            }
        }
        return true
    }
    
    var dropZoneOverlay: some View {
        ZStack {
            // Semi-transparent overlay
            Color.black.opacity(0.1)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            
            // Drop zone content
            VStack(spacing: 16) {
                Image(systemName: "arrow.down.doc")
                    .font(.system(size: 64))
                    .foregroundColor(.primary)
                
                Text("Drop a Markdown file here")
                    .font(.title2)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
            }
            .padding(32)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.white.opacity(0.9))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.primary.opacity(0.3), lineWidth: 2)
                    )
            )
        }
    }
    
    var helpView: some View {
        VStack(spacing: 20) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 64))
                .foregroundColor(.blue)
            
            Text("md.Viewer")
                .font(.largeTitle)
                .bold()
            
            Text("Markdown file viewer with support for:")
                .multilineTextAlignment(.center)
                .font(.body)
                .foregroundColor(.secondary)
                .padding(.horizontal)

            VStack(alignment: .leading, spacing: 4) {
                Text("Themes (System, Light, Dark, Solarized)")
                Text("Custom fonts (System, Hyperlegible, Serif)")
                Text("Adjustable font size")
                Text("Hugo frontmatter & shortcodes")
                Text("GitHub callouts (NOTE, WARNING, etc.)")
                Text("HTML tables")
            }
            .font(.body)
            .foregroundColor(.secondary)
            
            VStack(spacing: 4) {
                Text("Version 1.3.0")
                Text("Created by Russell Dickenson")
                Text("with assistance from AI models")
                    .font(.caption2)
            }
            .font(.caption)
            .foregroundColor(.secondary)
            
            Button("Close") {
                isHelpPresented = false
            }
            .keyboardShortcut(.defaultAction)
            .padding(.top)
        }
        .padding(30)
        .frame(width: 350)
    }
    
    var formatPopoverContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Font Size Controls
            HStack {
                Button(action: { if fontSize > 8 { fontSize -= 1 } }) {
                    Label("Smaller", systemImage: "minus")
                }
                .buttonStyle(.plain)
                .help("Decrease Font Size")
                
                Spacer()
                
                Text("\(Int(fontSize)) pt")
                    .font(.body.monospacedDigit())
                    .foregroundColor(.secondary)
                
                Spacer()
                
                Button(action: { if fontSize < 36 { fontSize += 1 } }) {
                    Label("Larger", systemImage: "plus")
                }
                .buttonStyle(.plain)
                .help("Increase Font Size")
            }
            .padding(.horizontal, 8)
            
            Divider()
            
            // Font Family
            VStack(alignment: .leading, spacing: 8) {
                Text("Font Family")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Picker("Font", selection: $fontFamily) {
                    Text("System").tag("System")
                    Text("Hyperlegible").tag("Hyperlegible")
                    Text("Serif").tag("Serif")
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .help("Choose font family")
            }
            
            Divider()
            
            // Theme Selection
            VStack(alignment: .leading, spacing: 8) {
                Text("Theme")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Picker("Theme", selection: $selectedTheme) {
                    ForEach(AppTheme.allCases) { theme in
                        Text(theme.rawValue).tag(theme)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .help("Choose color theme")
            }
        }
        .frame(width: 200)
    }
    
    var currentTheme: Theme {
        let base: Theme
        switch selectedTheme {
        case .solarizedLight: base = .solarizedLight
        case .solarizedDark: base = .solarizedDark
        default: base = .basic.withHeadingIDs()
        }
        
        return base
            .text {
                FontSize(fontSize)
                switch fontFamily {
                case "Hyperlegible":
            FontFamily(.custom("AtkinsonHyperlegible-Regular"))
        case "Serif":
                    FontFamily(.system(.serif))
                default:
                    FontFamily(.system(.default))
                }
                // Preserve Solarized text colors
                if selectedTheme == .solarizedLight {
                    ForegroundColor(Solarized.base00)
                } else if selectedTheme == .solarizedDark {
                    ForegroundColor(Solarized.base0)
                }
            }
            .code {
                FontSize(fontSize)
                FontFamilyVariant(.monospaced)
            }
            .heading1 { configuration in
                configuration.label
                    .relativeLineSpacing(.em(0.125))
                    .markdownMargin(top: .em(2), bottom: .em(1))
                    .markdownTextStyle {
                        FontWeight(.bold)
                        FontSize(.em(2))
                        switch fontFamily {
                        case "Hyperlegible":
            FontFamily(.custom("AtkinsonHyperlegible-Regular"))
        case "Serif":
                            FontFamily(.system(.serif))
                        default:
                            FontFamily(.system(.default))
                        }
                        if selectedTheme == .solarizedLight {
                            ForegroundColor(Solarized.orange)
                        } else if selectedTheme == .solarizedDark {
                            ForegroundColor(Solarized.orange)
                        }
                    }
                    .id(configuration.content.renderPlainText().slugify())
            }
            .heading2 { configuration in
                configuration.label
                    .relativeLineSpacing(.em(0.125))
                    .markdownMargin(top: .em(2), bottom: .em(1))
                    .markdownTextStyle {
                        FontWeight(.bold)
                        FontSize(.em(1.5))
                        switch fontFamily {
                        case "Hyperlegible":
            FontFamily(.custom("AtkinsonHyperlegible-Regular"))
        case "Serif":
                            FontFamily(.system(.serif))
                        default:
                            FontFamily(.system(.default))
                        }
                        if selectedTheme == .solarizedLight {
                            ForegroundColor(Solarized.orange)
                        } else if selectedTheme == .solarizedDark {
                            ForegroundColor(Solarized.orange)
                        }
                    }
                    .id(configuration.content.renderPlainText().slugify())
            }
            .heading3 { configuration in
                configuration.label
                    .relativeLineSpacing(.em(0.125))
                    .markdownMargin(top: .em(1.5), bottom: .em(1))
                    .markdownTextStyle {
                        FontWeight(.bold)
                        FontSize(.em(1.25))
                        switch fontFamily {
                        case "Hyperlegible":
            FontFamily(.custom("AtkinsonHyperlegible-Regular"))
        case "Serif":
                            FontFamily(.system(.serif))
                        default:
                            FontFamily(.system(.default))
                        }
                        if selectedTheme == .solarizedLight {
                            ForegroundColor(Solarized.orange)
                        } else if selectedTheme == .solarizedDark {
                            ForegroundColor(Solarized.orange)
                        }
                    }
                    .id(configuration.content.renderPlainText().slugify())
            }
            .heading4 { configuration in
                configuration.label
                    .relativeLineSpacing(.em(0.125))
                    .markdownMargin(top: .em(1.5), bottom: .em(1))
                    .markdownTextStyle {
                        FontWeight(.bold)
                        switch fontFamily {
                        case "Hyperlegible":
            FontFamily(.custom("AtkinsonHyperlegible-Regular"))
        case "Serif":
                            FontFamily(.system(.serif))
                        default:
                            FontFamily(.system(.default))
                        }
                    }
                    .id(configuration.content.renderPlainText().slugify())
            }
            .heading5 { configuration in
                configuration.label
                    .relativeLineSpacing(.em(0.125))
                    .markdownMargin(top: .em(1.5), bottom: .em(1))
                    .markdownTextStyle {
                        FontWeight(.bold)
                        FontSize(.em(0.875))
                        switch fontFamily {
                        case "Hyperlegible":
            FontFamily(.custom("AtkinsonHyperlegible-Regular"))
        case "Serif":
                            FontFamily(.system(.serif))
                        default:
                            FontFamily(.system(.default))
                        }
                    }
                    .id(configuration.content.renderPlainText().slugify())
            }
            .heading6 { configuration in
                configuration.label
                    .relativeLineSpacing(.em(0.125))
                    .markdownMargin(top: .em(1.5), bottom: .em(1))
                    .markdownTextStyle {
                        FontWeight(.bold)
                        FontSize(.em(0.85))
                        ForegroundColor(.secondary)
                        switch fontFamily {
                        case "Hyperlegible":
            FontFamily(.custom("AtkinsonHyperlegible-Regular"))
        case "Serif":
                            FontFamily(.system(.serif))
                        default:
                            FontFamily(.system(.default))
                        }
                    }
                    .id(configuration.content.renderPlainText().slugify())
            }
            .codeBlock { configuration in
                ScrollView(.horizontal) {
                    configuration.label
                        .fixedSize(horizontal: false, vertical: true)
                        .relativeLineSpacing(.em(0.25))
                        .markdownTextStyle {
                            FontSize(fontSize)
                            FontFamily(.system(.monospaced))
                        }
                        .padding()
                }
                .background(Color(NSColor.alternatingContentBackgroundColors[1]))
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.primary.opacity(0.1), lineWidth: 1)
                )
                .padding(.bottom)
            }
            .blockquote { configuration in
                configuration.label
                    .padding()
                    .background(Color(NSColor.alternatingContentBackgroundColors[1]))
                    .cornerRadius(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.primary.opacity(0.1), lineWidth: 1)
                    )
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom)
            }
    }
    
    var colorScheme: ColorScheme? {
        switch selectedTheme {
        case .light, .solarizedLight: return .light
        case .dark, .solarizedDark: return .dark
        default: return nil
        }
    }
    
    var viewBackgroundColor: Color {
        let scheme = systemColorScheme
        switch selectedTheme {
        case .solarizedLight: return Solarized.base3
        case .solarizedDark: return Solarized.base03
        case .system: return scheme == .dark ? .black : .white
        case .light: return .white
        case .dark: return .black
        }
    }
    
    var titleColor: Color {
        switch selectedTheme {
        case .solarizedLight: return Solarized.orange
        case .solarizedDark: return Solarized.orange
        default: return .primary
        }
    }
    
    private var sidebarBackgroundColor: Color {
        switch selectedTheme {
        case .solarizedLight: return Solarized.base3
        case .solarizedDark: return Solarized.base03
        case .light: return Color(NSColor.controlBackgroundColor)
        case .dark: return Color(NSColor.controlBackgroundColor)
        default: return Color(NSColor.controlBackgroundColor)
        }
    }
    
    private var sidebarTextColor: Color {
        switch selectedTheme {
        case .solarizedLight: return Solarized.base00
        case .solarizedDark: return Solarized.base0
        case .light: return .primary
        case .dark: return .primary
        default: return .primary
        }
    }
    
    private func getFont(size: CGFloat) -> Font {
        switch fontFamily {
        case "Hyperlegible":
            return Font.custom("AtkinsonHyperlegible-Regular", size: size)
        case "Serif":
            return Font.system(size: size, design: .serif)
        default:
            return Font.system(size: size, design: .default)
        }
    }
    
    private func processSuperscripts(_ markdown: String) -> String {
        print("DEBUG: Original content contains <sup>: \(markdown.contains("<sup>"))")
        print("DEBUG: Sample: \(String(markdown.prefix(200)))")
        
        // Try multiple approaches to catch superscript tags
        var processed = markdown
        
        // Approach 1: Direct string replacement (most reliable)
        processed = processed.replacingOccurrences(of: "<sup>", with: "***")
        processed = processed.replacingOccurrences(of: "</sup>", with: "***")
        
        // Approach 2: Regex backup (if string replacement fails)
        let pattern = #"<sup>(.*?)</sup>"#
        if let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) {
            let range = NSRange(location: 0, length: processed.utf16.count)
            processed = regex.stringByReplacingMatches(
                in: processed, 
                options: [], 
                range: range, 
                withTemplate: "***$1***"
            )
        }
        
        print("DEBUG: Processed content: \(String(processed.prefix(200)))")
        print("DEBUG: Contains ***: \(processed.contains("***"))")
        
        return processed
    }
}
