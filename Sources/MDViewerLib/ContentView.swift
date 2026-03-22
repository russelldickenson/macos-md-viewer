import SwiftUI
import MarkdownUI
import UniformTypeIdentifiers
import SwiftSoup

public struct ContentView: View {
    @StateObject var document = DocumentModel()
    @State private var isImporting = false
    @State private var isFormatPopoverPresented = false
    @State private var isHelpPresented = false
    @State private var showErrorAlert = false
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
                    ProgressView()
                        .scaleEffect(1.5)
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
            HSplitView {
                if isSidebarVisible {
                    sidebarView(proxy: proxy)
                        .frame(minWidth: 150, idealWidth: 250, maxWidth: 400)
                        .layoutPriority(0)
                        .background(Color(NSColor.controlBackgroundColor))
                }
                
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
                        
                        Markdown(document.content)
                            .markdownTheme(currentTheme)
                            .padding()
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .frame(minWidth: 500, minHeight: 400)
    }
    
    func sidebarView(proxy: ScrollViewProxy) -> some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 6) {
                ForEach(document.tocItems) { item in
                    Button(action: {
                        withAnimation {
                            proxy.scrollTo(item.anchor, anchor: .top)
                        }
                    }) {
                        Text(item.title)
                            .lineLimit(1)
                            .padding(.leading, CGFloat((item.level - 1) * 10))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding()
        }
    }
    
    @ViewBuilder
    private var toolbarButtons: some View {
        Button(action: { withAnimation { isSidebarVisible.toggle() } }) {
            Label("Sidebar", systemImage: "sidebar.left")
        }
        .help("Toggle Table of Contents")
        
        Button(action: { isImporting = true }) {
            Label("Open", systemImage: "folder")
        }
        .help("Open Markdown File")
        
        Button(action: { isFormatPopoverPresented.toggle() }) {
            Label("Format", systemImage: "textformat")
        }
        .help("Show Formatting Options")
        .popover(isPresented: $isFormatPopoverPresented, arrowEdge: .bottom) {
            formatPopoverContent
                .padding()
        }
        
        Button(action: { isHelpPresented = true }) {
            Label("Help", systemImage: "info.circle")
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
                    Label("Smaller", systemImage: "textformat.size.smaller")
                }
                .buttonStyle(.plain)
                .help("Decrease Font Size")
                
                Spacer()
                
                Text("\(Int(fontSize)) pt")
                    .font(.body.monospacedDigit())
                    .foregroundColor(.secondary)
                
                Spacer()
                
                Button(action: { if fontSize < 36 { fontSize += 1 } }) {
                    Label("Larger", systemImage: "textformat.size.larger")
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
                    Text("Monospace").tag("Monospace")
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
                case "Monospace":
                    FontFamily(.system(.monospaced))
                case "Serif":
                    FontFamily(.system(.serif))
                default:
                    FontFamily(.system(.default))
                }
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
                let plainText = configuration.content.renderPlainText()
                
                let barColor: Color
                if plainText.hasPrefix("📝 Note") || plainText.hasPrefix("📝 Details") {
                    barColor = .blue
                } else if plainText.hasPrefix("💡 Tip") {
                    barColor = .green
                } else if plainText.hasPrefix("❗️ Important") {
                    barColor = .purple
                } else if plainText.hasPrefix("⚠️ Warning") || plainText.hasPrefix("⚠️ Disclaimer") {
                    barColor = .orange
                } else if plainText.hasPrefix("🛑 Caution") {
                    barColor = .red
                } else if plainText.hasPrefix("ℹ️ Info") {
                    barColor = .cyan
                } else {
                    barColor = blockquoteBarColor
                }

                return configuration.label
                    .padding(.leading, 16)
                    .padding(.vertical, 4)
                    .overlay(
                        Rectangle()
                            .fill(barColor)
                            .frame(width: 4),
                        alignment: .leading
                    )
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom)
            }
    }
    
    private var blockquoteBarColor: Color {
        switch selectedTheme {
        case .solarizedLight: return Solarized.base1
        case .solarizedDark: return Solarized.base01
        default: return .secondary.opacity(0.5)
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
}
