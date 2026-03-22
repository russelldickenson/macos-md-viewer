import Foundation

extension String {
    func slugify() -> String {
        let allowed = CharacterSet.alphanumerics
        return self.lowercased()
            .components(separatedBy: allowed.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: "-")
    }
}
