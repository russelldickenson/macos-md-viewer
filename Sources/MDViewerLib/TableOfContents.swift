import Foundation

public struct TOCItem: Identifiable, Hashable {
    public let id: UUID
    public let anchor: String
    public let title: String
    public let level: Int
    
    public init(id: UUID = UUID(), anchor: String, title: String, level: Int) {
        self.id = id
        self.anchor = anchor
        self.title = title
        self.level = level
    }
}

func extractTOC(from content: String) -> [TOCItem] {
    let pattern = "^(#{1,6})\\s+(.+)$"
    guard let regex = try? NSRegularExpression(pattern: pattern, options: [.anchorsMatchLines]) else {
        return []
    }
    
    let range = NSRange(content.startIndex..., in: content)
    let matches = regex.matches(in: content, options: [], range: range)
    
    let nsString = content as NSString
    
    return matches.compactMap { match -> TOCItem? in
        let levelRange = match.range(at: 1)
        let titleRange = match.range(at: 2)
        
        let level = levelRange.length
        // Strip markdown from title for display (basic stripping)
        let rawTitle = nsString.substring(with: titleRange).trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Simple markdown stripping for cleaner display in sidebar
        let title = rawTitle
            .replacingOccurrences(of: "**", with: "")
            .replacingOccurrences(of: "*", with: "")
            .replacingOccurrences(of: "`", with: "")
            .replacingOccurrences(of: "[", with: "")
            .replacingOccurrences(of: "]", with: "")
            // Removing link URLs (simplistic)
            .replacingOccurrences(of: "\\(.*?\\)", with: "", options: .regularExpression)
            
        let anchor = title.slugify()
        
        return TOCItem(id: UUID(), anchor: anchor, title: title, level: level)
    }
}
