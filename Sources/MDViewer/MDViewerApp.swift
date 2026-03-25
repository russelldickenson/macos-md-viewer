import SwiftUI
import MDViewerLib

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
    }
}
