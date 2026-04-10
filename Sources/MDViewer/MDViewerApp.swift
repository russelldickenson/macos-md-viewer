import SwiftUI
import MDViewerLib
import UniformTypeIdentifiers

@main
struct MDViewerApp: App {
    init() {
        FontManager.registerBundledFonts()
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 400, minHeight: 300)
        }
        .commands {
            CommandGroup(replacing: .newItem) {}
        }
    }
    
    static func handleOpen(file: URL) {
        NotificationCenter.default.post(name: .openMarkdownFile, object: file)
    }
}

extension Notification.Name {
    static let openMarkdownFile = Notification.Name("openMarkdownFile")
}