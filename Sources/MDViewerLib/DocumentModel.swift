import Foundation
import Combine
import SwiftSoup

public class DocumentModel: ObservableObject {
    @Published public var content: String = "# Welcome to md.Viewer\n\nA clean, native macOS Markdown viewer with support for themes, custom fonts, and Hugo-style frontmatter.\n\nDrag and drop a file or use the Open button to view markdown."
    @Published public var title: String?
    @Published public var fileURL: URL?
    @Published public var isLoading: Bool = false
    @Published public var errorMessage: String?
    @Published public var tocItems: [TOCItem] = []
    @Published public var htmlTables: [String: String] = [:]
    
    public init() {}

    public func load(from url: URL) {
        self.isLoading = true
        self.errorMessage = nil
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let accessing = url.startAccessingSecurityScopedResource()
            defer {
                if accessing {
                    url.stopAccessingSecurityScopedResource()
                }
            }
            
            do {
                let text = try String(contentsOf: url, encoding: .utf8)
                
                // 1. Extract title and strip Hugo/YAML frontmatter
                let (extractedTitle, withoutFrontmatter) = self.processFrontmatter(text)
                
                // 2. Strip CSS style blocks <style>...</style>
                let withoutCSS = self.stripStyleBlocks(withoutFrontmatter)
                
                // 3. Process Hugo shortcodes (admonitions)
                let processedShortcodes = self.processShortcodes(withoutCSS)
                
                // 3.5. Process standard markdown-style callouts
                let processedMarkdownCallouts = self.processMarkdownCallouts(processedShortcodes)
                
                // 4. Strip [!type] callout markers
                let strippedCallouts = self.stripCalloutMarkers(processedMarkdownCallouts)
                
                // 5. Strip markdown comments <!-- ... -->
                let strippedText = self.stripComments(strippedCallouts)
                
                // 6. Process HTML Tables and inline tags
                let finalContent = self.processHTML(strippedText)
                
                // 7. Extract TOC
                let extractedTOC = extractTOC(from: finalContent)
                
                DispatchQueue.main.async {
                    self.title = extractedTitle
                    self.content = finalContent
                    self.tocItems = extractedTOC
                    self.fileURL = url
                    self.isLoading = false
                    self.htmlTables = self.htmlTables
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "Failed to load file: \(error.localizedDescription)"
                    self.isLoading = false
                }
            }
        }
    }
    
    private func processFrontmatter(_ text: String) -> (String?, String) {
        let pattern = "^---[\\s\\S]*?---[\\s]*"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.anchorsMatchLines]) else {
            return (nil, text)
        }
        
        let range = NSRange(text.startIndex..., in: text)
        if let firstMatch = regex.firstMatch(in: text, options: [], range: range),
           firstMatch.range.location == 0 {
            
            let frontmatterRange = firstMatch.range
            if let swiftRange = Range(frontmatterRange, in: text) {
                let frontmatter = String(text[swiftRange])
                
                let titlePattern = "title:\\s*[\"']?(.*?)[\"']?\\s*$"
                if let titleRegex = try? NSRegularExpression(pattern: titlePattern, options: [.anchorsMatchLines]),
                   let titleMatch = titleRegex.firstMatch(in: frontmatter, options: [], range: NSRange(frontmatter.startIndex..., in: frontmatter)) {
                    
                    if let titleRange = Range(titleMatch.range(at: 1), in: frontmatter) {
                        let extractedTitle = String(frontmatter[titleRange])
                        let remainingContent = regex.stringByReplacingMatches(in: text, options: [], range: range, withTemplate: "")
                        return (extractedTitle, remainingContent)
                    }
                }
            }
            
            let remainingContent = regex.stringByReplacingMatches(in: text, options: [], range: range, withTemplate: "")
            return (nil, remainingContent)
        }
        
        return (nil, text)
    }
    
    private func stripStyleBlocks(_ text: String) -> String {
        let pattern = "<style[\\s\\S]*?<\\/style>"
        if let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) {
            let range = NSRange(text.startIndex..., in: text)
            return regex.stringByReplacingMatches(in: text, options: [], range: range, withTemplate: "")
        }
        return text
    }
    
    private func processShortcodes(_ text: String) -> String {
        var result = text
        
        let admonitions: [String: String] = [
            "note": "📌",
            "warning": "⚠️",
            "info": "ℹ️", 
            "tip": "💡",
            "important": "‼️",
            "caution": "🚫",
            "disclaimer": "⚠️",
            "details": "📌",
            "history": "🕐"
        ]
        
        for (type, emoji) in admonitions {
            let pattern = "\\{\\{[%<]\\s*\(type)\\s*[%>]\\}\\}([\\s\\S]*?)\\{\\{[%<]\\s*/\(type)\\s*[%>]\\}\\}"
            if let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) {
                let range = NSRange(result.startIndex..., in: result)
                let matches = regex.matches(in: result, options: [], range: range)
                
                for match in matches.reversed() {
                    if let fullRange = Range(match.range(at: 0), in: result),
                       let contentRange = Range(match.range(at: 1), in: result) {
                        let content = result[contentRange].trimmingCharacters(in: .whitespacesAndNewlines)
                        
                        let title = "> \(emoji) **\(type.capitalized)**\n"
                        let replacement = "\n" + title + "> " + content.replacingOccurrences(of: "\n", with: "\n> ") + "\n"
                        
                        result.replaceSubrange(fullRange, with: replacement)
                    }
                }
            }
        }
        
        return result
    }
    
    private func processMarkdownCallouts(_ text: String) -> String {
        var result = text
        
        // Standard markdown callout patterns
        let callouts: [String: String] = [
            "note": "📌",
            "tip": "💡", 
            "important": "‼️",
            "warning": "⚠️",
            "caution": "🚫",
            "info": "ℹ️"
        ]
        
        for (type, emoji) in callouts {
            // Pattern 1: **Note:** This is a note
            let pattern1 = "\\*\\*\(type.capitalized):\\*\\*([\\s\\S]*?)(?=\\n\\n|\\n\\*\\*|$)"
            if let regex = try? NSRegularExpression(pattern: pattern1, options: [.caseInsensitive]) {
                let range = NSRange(result.startIndex..., in: result)
                let matches = regex.matches(in: result, options: [], range: range)
                
                for match in matches.reversed() {
                    if let fullRange = Range(match.range(at: 0), in: result),
                       let contentRange = Range(match.range(at: 1), in: result) {
                        let content = result[contentRange].trimmingCharacters(in: .whitespacesAndNewlines)
                        let title = "> \(emoji) **\(type.capitalized)**\n"
                        let replacement = "\n" + title + "> " + content.replacingOccurrences(of: "\n", with: "\n> ") + "\n"
                        result.replaceSubrange(fullRange, with: replacement)
                    }
                }
            }
            
            // Pattern 2: > **Note:** This is a note (already in blockquote)
            let pattern2 = "^>\\s*\\*\\*\(type.capitalized):\\*\\*([\\s\\S]*?)(?=\\n[^>]|\\n\\n|$)"
            if let regex = try? NSRegularExpression(pattern: pattern2, options: [.caseInsensitive, .anchorsMatchLines]) {
                let range = NSRange(result.startIndex..., in: result)
                let matches = regex.matches(in: result, options: [], range: range)
                
                for match in matches.reversed() {
                    if let fullRange = Range(match.range(at: 0), in: result),
                       let contentRange = Range(match.range(at: 1), in: result) {
                        let content = result[contentRange].trimmingCharacters(in: .whitespacesAndNewlines)
                        let replacement = "> \(emoji) **\(type.capitalized)**\n> " + content.replacingOccurrences(of: "\n", with: "\n> ")
                        result.replaceSubrange(fullRange, with: replacement)
                    }
                }
            }
            
            // Pattern 3: > Note: This is a note (without bold)
            let pattern3 = "^>\\s*\(type.capitalized):([\\s\\S]*?)(?=\\n[^>]|\\n\\n|$)"
            if let regex = try? NSRegularExpression(pattern: pattern3, options: [.caseInsensitive, .anchorsMatchLines]) {
                let range = NSRange(result.startIndex..., in: result)
                let matches = regex.matches(in: result, options: [], range: range)
                
                for match in matches.reversed() {
                    if let fullRange = Range(match.range(at: 0), in: result),
                       let contentRange = Range(match.range(at: 1), in: result) {
                        let content = result[contentRange].trimmingCharacters(in: .whitespacesAndNewlines)
                        let replacement = "> \(emoji) **\(type.capitalized)**\n> " + content.replacingOccurrences(of: "\n", with: "\n> ")
                        result.replaceSubrange(fullRange, with: replacement)
                    }
                }
            }
        }
        
        return result
    }
    
    private func stripCalloutMarkers(_ text: String) -> String {
        var result = text
        
        let callouts: [String: String] = [
            "NOTE": "📌",
            "TIP": "💡",
            "IMPORTANT": "‼️",
            "WARNING": "⚠️",
            "CAUTION": "🚫",
            "INFO": "ℹ️"
        ]
        
        for (type, emoji) in callouts {
            let pattern = "^[ \\t]*>[ \\t]*\\[!\(type)\\][ \\t]*\\n?"
            if let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .anchorsMatchLines]) {
                let range = NSRange(result.startIndex..., in: result)
                result = regex.stringByReplacingMatches(in: result, options: [], range: range, withTemplate: "> \(emoji) **\(type.capitalized)**\n")
            }
        }
        
        return result
    }
    
    private func stripComments(_ text: String) -> String {
        let pattern = "<!--[\\s\\S]*?-->"
        if let regex = try? NSRegularExpression(pattern: pattern, options: []) {
            let range = NSRange(text.startIndex..., in: text)
            return regex.stringByReplacingMatches(in: text, options: [], range: range, withTemplate: "")
        }
        return text
    }
    
    private func processHTML(_ text: String) -> String {
        var content = text
        
        let pattern = "<table[\\s\\S]*?<\\/table>"
        if let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) {
            let range = NSRange(content.startIndex..., in: content)
            let matches = regex.matches(in: content, options: [], range: range)
            var tableIndex = 0
            
            for match in matches.reversed() {
                if let matchRange = Range(match.range, in: content) {
                    let tableHtml = String(content[matchRange])
                    let placeholder = "<!--HTML_TABLE_\(tableIndex)-->"
                    content.replaceSubrange(matchRange, with: placeholder)
                    htmlTables[placeholder] = tableHtml
                    tableIndex += 1
                }
            }
        }
        
        content = content.replacingOccurrences(of: "<br>", with: "\n", options: .caseInsensitive)
        content = content.replacingOccurrences(of: "<br/>", with: "\n", options: .caseInsensitive)
        content = content.replacingOccurrences(of: "<b>", with: "**", options: .caseInsensitive)
        content = content.replacingOccurrences(of: "</b>", with: "**", options: .caseInsensitive)
        content = content.replacingOccurrences(of: "<strong>", with: "**", options: .caseInsensitive)
        content = content.replacingOccurrences(of: "</strong>", with: "**", options: .caseInsensitive)
        // Strip <i class="...">...</i> tags (with any attributes) and their content entirely
        if let iClassRegex = try? NSRegularExpression(pattern: "<i\\s+[^>]*>[\\s\\S]*?</i>", options: [.caseInsensitive]) {
            let iRange = NSRange(content.startIndex..., in: content)
            content = iClassRegex.stringByReplacingMatches(in: content, options: [], range: iRange, withTemplate: "")
        }
        // Convert plain <i>...</i> (no attributes) to markdown italics
        content = content.replacingOccurrences(of: "<i>", with: "*", options: .caseInsensitive)
        content = content.replacingOccurrences(of: "</i>", with: "*", options: .caseInsensitive)
        content = content.replacingOccurrences(of: "<em>", with: "*", options: .caseInsensitive)
        content = content.replacingOccurrences(of: "</em>", with: "*", options: .caseInsensitive)
        content = content.replacingOccurrences(of: "<u>", with: "", options: .caseInsensitive)
        content = content.replacingOccurrences(of: "</u>", with: "", options: .caseInsensitive)
        
        // Handle superscript tags - convert to bold+italic markdown
        content = content.replacingOccurrences(of: "<sup>", with: "***", options: .caseInsensitive)
        content = content.replacingOccurrences(of: "</sup>", with: "***", options: .caseInsensitive)
        
        return content
    }
    
    private func convertTableToMarkdown(_ table: Element) throws -> String {
        var markdown = ""
        let rows = try table.select("tr")
        var maxCols = 0
        
        for (i, row) in rows.enumerated() {
            let cells = try row.select("th, td")
            maxCols = max(maxCols, cells.size())
            
            var rowContent = "| "
            for cell in cells {
                var cellHtml = try cell.html()
                cellHtml = cellHtml.replacingOccurrences(of: "<sup>", with: "***")
                cellHtml = cellHtml.replacingOccurrences(of: "</sup>", with: "***")
                cellHtml = cellHtml.replacingOccurrences(of: "<sub>", with: "***")
                cellHtml = cellHtml.replacingOccurrences(of: "</sub>", with: "***")
                cellHtml = cellHtml.replacingOccurrences(of: "|", with: "\\|")
                cellHtml = cellHtml.replacingOccurrences(of: "<br>", with: "\n")
                cellHtml = cellHtml.replacingOccurrences(of: "<br/>", with: "\n")
                cellHtml = cellHtml.replacingOccurrences(of: "<b>", with: "**")
                cellHtml = cellHtml.replacingOccurrences(of: "</b>", with: "**")
                cellHtml = cellHtml.replacingOccurrences(of: "<strong>", with: "**")
                cellHtml = cellHtml.replacingOccurrences(of: "</strong>", with: "**")
                cellHtml = cellHtml.replacingOccurrences(of: "<i>", with: "*")
                cellHtml = cellHtml.replacingOccurrences(of: "</i>", with: "*")
                cellHtml = cellHtml.replacingOccurrences(of: "<em>", with: "*")
                cellHtml = cellHtml.replacingOccurrences(of: "</em>", with: "*")
                cellHtml = cellHtml.replacingOccurrences(of: "<code>", with: "`")
                cellHtml = cellHtml.replacingOccurrences(of: "</code>", with: "`")
                rowContent += cellHtml + " | "
            }
            markdown += rowContent + "\n"
            
            if i == 0 {
                var separator = "| "
                for _ in 0..<maxCols {
                    separator += "--- | "
                }
                markdown += separator + "\n"
            }
        }
        return markdown
    }
}
