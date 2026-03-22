import SwiftUI
import MarkdownUI

public enum AppTheme: String, CaseIterable, Identifiable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"
    case solarizedLight = "Solarized Light"
    case solarizedDark = "Solarized Dark"
    
    public var id: String { self.rawValue }
}

extension Color {
    init(hex: UInt, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xff) / 255,
            green: Double((hex >> 08) & 0xff) / 255,
            blue: Double((hex >> 00) & 0xff) / 255,
            opacity: alpha
        )
    }
}

public struct Solarized {
    public static let base03 = Color(hex: 0x002b36)
    public static let base02 = Color(hex: 0x073642)
    public static let base01 = Color(hex: 0x586e75)
    public static let base00 = Color(hex: 0x657b83)
    public static let base0 = Color(hex: 0x839496)
    public static let base1 = Color(hex: 0x93a1a1)
    public static let base2 = Color(hex: 0xeee8d5)
    public static let base3 = Color(hex: 0xfdf6e3)
    public static let yellow = Color(hex: 0xb58900)
    public static let orange = Color(hex: 0xcb4b16)
    public static let red = Color(hex: 0xdc322f)
    public static let magenta = Color(hex: 0xd33682)
    public static let violet = Color(hex: 0x6c71c4)
    public static let blue = Color(hex: 0x268bd2)
    public static let cyan = Color(hex: 0x2aa198)
    public static let green = Color(hex: 0x859900)
}

extension Theme {
    public func withHeadingIDs() -> Theme {
        self
            .heading1 { configuration in
                configuration.label
                    .relativeLineSpacing(.em(0.125))
                    .markdownMargin(top: .em(2), bottom: .em(1))
                    .markdownTextStyle {
                        FontWeight(.bold)
                        FontSize(.em(2))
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
                    }
                    .id(configuration.content.renderPlainText().slugify())
            }
            .heading4 { configuration in
                configuration.label
                    .relativeLineSpacing(.em(0.125))
                    .markdownMargin(top: .em(1.5), bottom: .em(1))
                    .markdownTextStyle {
                        FontWeight(.bold)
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
                    }
                    .id(configuration.content.renderPlainText().slugify())
            }
    }

    public static let solarizedLight = Theme.basic
        .text {
            ForegroundColor(Solarized.base00)
        }
        .code {
            FontFamily(.system(.monospaced))
            BackgroundColor(Solarized.base2)
        }
        .codeBlock { configuration in
            ScrollView(.horizontal) {
                configuration.label
                    .fixedSize(horizontal: false, vertical: true)
                    .relativeLineSpacing(.em(0.25))
                    .markdownTextStyle {
                        FontFamily(.system(.monospaced))
                    }
                    .padding()
            }
            .background(Solarized.base2.opacity(0.8))
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Solarized.base1.opacity(0.3), lineWidth: 1)
            )
            .padding(.bottom)
        }
        .heading1 { configuration in
            configuration.label
                .foregroundColor(Solarized.orange)
                .padding(.bottom, 8)
                .id(configuration.content.renderPlainText().slugify())
        }
        .heading2 { configuration in
            configuration.label
                .foregroundColor(Solarized.orange)
                .padding(.bottom, 8)
                .id(configuration.content.renderPlainText().slugify())
        }
        .heading3 { configuration in
            configuration.label
                .foregroundColor(Solarized.orange)
                .padding(.bottom, 8)
                .id(configuration.content.renderPlainText().slugify())
        }
        .heading4 { configuration in
            configuration.label
                .id(configuration.content.renderPlainText().slugify())
        }
        .heading5 { configuration in
            configuration.label
                .id(configuration.content.renderPlainText().slugify())
        }
        .heading6 { configuration in
            configuration.label
                .id(configuration.content.renderPlainText().slugify())
        }
    
    public static let solarizedDark = Theme.basic
        .text {
            ForegroundColor(Solarized.base0)
        }
        .code {
            FontFamily(.system(.monospaced))
            BackgroundColor(Solarized.base02)
        }
        .codeBlock { configuration in
            ScrollView(.horizontal) {
                configuration.label
                    .fixedSize(horizontal: false, vertical: true)
                    .relativeLineSpacing(.em(0.25))
                    .markdownTextStyle {
                        FontFamily(.system(.monospaced))
                    }
                    .padding()
            }
            .background(Solarized.base02.opacity(0.8))
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Solarized.base01.opacity(0.5), lineWidth: 1)
            )
            .padding(.bottom)
        }
        .heading1 { configuration in
            configuration.label
                .foregroundColor(Solarized.orange)
                .padding(.bottom, 8)
                .id(configuration.content.renderPlainText().slugify())
        }
        .heading2 { configuration in
            configuration.label
                .foregroundColor(Solarized.orange)
                .padding(.bottom, 8)
                .id(configuration.content.renderPlainText().slugify())
        }
        .heading3 { configuration in
            configuration.label
                .foregroundColor(Solarized.orange)
                .padding(.bottom, 8)
                .id(configuration.content.renderPlainText().slugify())
        }
        .heading4 { configuration in
            configuration.label
                .id(configuration.content.renderPlainText().slugify())
        }
        .heading5 { configuration in
            configuration.label
                .id(configuration.content.renderPlainText().slugify())
        }
        .heading6 { configuration in
            configuration.label
                .id(configuration.content.renderPlainText().slugify())
        }
}
