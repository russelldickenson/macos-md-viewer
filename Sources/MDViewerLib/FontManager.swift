import Foundation
import AppKit
import CoreText

public class FontManager {
    public static func registerBundledFonts() {
        let bundle = Bundle.main
        let fontNames = ["AtkinsonHyperlegible-Regular", "AtkinsonHyperlegible-Bold",
                         "AtkinsonHyperlegible-Italic", "AtkinsonHyperlegible-BoldItalic"]

        for fontName in fontNames {
            guard let fontURL = bundle.url(forResource: fontName, withExtension: "ttf") else {
                print("FontManager: \(fontName) not found in bundle")
                continue
            }

            var error: Unmanaged<CFError>?
            if !CTFontManagerRegisterFontsForURL(fontURL as CFURL, .process, &error) {
                if let cfError = error?.takeRetainedValue() {
                    print("FontManager: Failed to register \(fontName): \(cfError)")
                }
            } else {
                print("FontManager: Registered \(fontName)")
            }
        }
    }
}
