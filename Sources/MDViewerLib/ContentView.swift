import SwiftUI
import MarkdownUI
import UniformTypeIdentifiers
import SwiftSoup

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
    
    @AppStorage("fontSize") private var fontSize: Double = 14.0
    @AppStorage("fontFamily") private var fontFamily: String = "System"
    @AppStorage("selectedTheme") private var selectedTheme: AppTheme = .system
    
    public init() {}
    
    public var body: some View {
        mainContent
            .background(backgroundColor)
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
            .onDrop(of: [.fileURL], isTargeted: nil, perform: handleDrop)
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
                                        sidebarWidth = targetSidebarWidth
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

                        Markdown(processSuperscripts(document.content))
                            .markdownTheme(currentTheme)
                            .padding()
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: document.fileURL == nil ? .center : .leading)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxWidth: .infinity)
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
            Label("Open", systemImage: "doc.badge.plus")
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
    
    var helpView: some View {
        VStack(spacing: 20) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 64))
                .foregroundColor(.blue)
            
            Text("md.Viewer")
                .font(.largeTitle)
                .bold()
            
            Text("A clean, native macOS Markdown viewer with support for themes, custom fonts, and Hugo-style frontmatter.")
                .multilineTextAlignment(.center)
                .font(.body)
                .foregroundColor(.secondary)
                .padding(.horizontal)
            
            VStack(spacing: 8) {
                Text("Version 1.0.0")
                Text("Created by Russell Dickenson")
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
                    Text("Open Dyslexic").tag("OpenDyslexic")
                    Text("Serif").tag("Serif")
                }
                .pickerStyle(.segmented)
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
                .frame(maxWidth: .infinity)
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
                case "OpenDyslexic":
                    FontFamily(.custom("OpenDyslexic"))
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
            .heading1 { configuration in
                configuration.label
                    .relativeLineSpacing(.em(0.125))
                    .markdownMargin(top: .em(2), bottom: .em(1))
                    .markdownTextStyle {
                        FontWeight(.bold)
                        FontSize(.em(2))
                        switch fontFamily {
                        case "OpenDyslexic":
                            FontFamily(.custom("OpenDyslexic"))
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
                        case "OpenDyslexic":
                            FontFamily(.custom("OpenDyslexic"))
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
                        case "OpenDyslexic":
                            FontFamily(.custom("OpenDyslexic"))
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
                        case "OpenDyslexic":
                            FontFamily(.custom("OpenDyslexic"))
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
                        case "OpenDyslexic":
                            FontFamily(.custom("OpenDyslexic"))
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
                        case "OpenDyslexic":
                            FontFamily(.custom("OpenDyslexic"))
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
    
    var backgroundColor: Color {
        switch selectedTheme {
        case .solarizedLight: return Solarized.base3
        case .solarizedDark: return Solarized.base03
        default: return Color(NSColor.textBackgroundColor)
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
        case "OpenDyslexic":
            return Font.custom("OpenDyslexic", size: size)
        case "Serif":
            return Font.system(size: size, design: .serif)
        default:
            return Font.system(size: size, design: .default)
        }
    }
    
    private func processSuperscripts(_ markdown: String) -> String {
        // Simple direct replacement - this should work if the HTML is preserved
        return markdown
            .replacingOccurrences(of: "<sup>", with: " ***")
            .replacingOccurrences(of: "</sup>", with: "***")
    }
}
