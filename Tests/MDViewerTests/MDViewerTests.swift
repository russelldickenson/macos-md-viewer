import XCTest
import Combine
@testable import MDViewerLib

final class MDViewerTests: XCTestCase {
    var cancellables = Set<AnyCancellable>()

    func testDocumentModelLoading() throws {
        // Create a temporary file
        let tempDir = FileManager.default.temporaryDirectory
        let fileURL = tempDir.appendingPathComponent("test.md")
        let content = "# Hello World"
        try content.write(to: fileURL, atomically: true, encoding: .utf8)
        
        let document = DocumentModel()
        let expectation = self.expectation(description: "File loaded")
        
        document.$content
            .dropFirst() // Ignore initial content
            .sink { newContent in
                if newContent == content {
                    expectation.fulfill()
                }
            }
            .store(in: &cancellables)
        
        // Load the file
        document.load(from: fileURL)
        
        waitForExpectations(timeout: 2.0, handler: nil)
        
        // Cleanup
        try? FileManager.default.removeItem(at: fileURL)
    }
    
    func testFrontmatterProcessing() throws {
        let content = """
---
title: "My Awesome Title"
date: 2026-03-21
---
# Actual Content
"""
        let tempDir = FileManager.default.temporaryDirectory
        let fileURL = tempDir.appendingPathComponent("frontmatter.md")
        try content.write(to: fileURL, atomically: true, encoding: .utf8)
        
        let document = DocumentModel()
        let expectation = self.expectation(description: "Frontmatter processed")
        
        document.$title
            .dropFirst()
            .sink { title in
                if title == "My Awesome Title" {
                    expectation.fulfill()
                }
            }
            .store(in: &cancellables)
        
        document.load(from: fileURL)
        
        waitForExpectations(timeout: 2.0, handler: nil)
        
        XCTAssertEqual(document.title, "My Awesome Title")
        XCTAssertEqual(document.content.trimmingCharacters(in: .whitespacesAndNewlines), "# Actual Content")
        
        try? FileManager.default.removeItem(at: fileURL)
    }
    
    func testHugoShortcodes() throws {
        let content = """
{{% note %}}
This is a note.
{{% /note %}}
"""
        let tempDir = FileManager.default.temporaryDirectory
        let fileURL = tempDir.appendingPathComponent("shortcodes.md")
        try content.write(to: fileURL, atomically: true, encoding: .utf8)
        
        let document = DocumentModel()
        let expectation = self.expectation(description: "Shortcodes processed")
        
        document.$content
            .dropFirst()
            .sink { processedContent in
                if processedContent.contains("> 📝 **Note**\n> This is a note.") {
                    expectation.fulfill()
                }
            }
            .store(in: &cancellables)
        
        document.load(from: fileURL)
        
        waitForExpectations(timeout: 2.0, handler: nil)
        
        XCTAssertTrue(document.content.contains("> 📝 **Note**\n> This is a note."))
        
        try? FileManager.default.removeItem(at: fileURL)
    }

    func testNewShortcodes() throws {
        let content = """
{{< details >}}
Detailed information.
{{< /details >}}

{{< history >}}
Some historical context.
{{< /history >}}
"""
        let tempDir = FileManager.default.temporaryDirectory
        let fileURL = tempDir.appendingPathComponent("new_shortcodes.md")
        try content.write(to: fileURL, atomically: true, encoding: .utf8)
        
        let document = DocumentModel()
        let expectation = self.expectation(description: "New shortcodes processed")
        
        document.$content
            .dropFirst()
            .sink { processedContent in
                if processedContent.contains("> 📝 **Details**\n> Detailed information.") && 
                   processedContent.contains("> 🕰️ **History**\n> Some historical context.") {
                    expectation.fulfill()
                }
            }
            .store(in: &cancellables)
        
        document.load(from: fileURL)
        
        waitForExpectations(timeout: 2.0, handler: nil)
        
        XCTAssertTrue(document.content.contains("> 📝 **Details**\n> Detailed information."))
        XCTAssertTrue(document.content.contains("> 🕰️ **History**\n> Some historical context."))
        
        try? FileManager.default.removeItem(at: fileURL)
    }
    
    func testCalloutStripping() throws {
        let content = """
> [!INFO]
> This is a callout.
"""
        let tempDir = FileManager.default.temporaryDirectory
        let fileURL = tempDir.appendingPathComponent("callout.md")
        try content.write(to: fileURL, atomically: true, encoding: .utf8)
        
        let document = DocumentModel()
        let expectation = self.expectation(description: "Callout markers stripped")
        
        document.$content
            .dropFirst()
            .sink { processedContent in
                if processedContent.contains("> ℹ️ **Info**\n> This is a callout.") {
                    expectation.fulfill()
                }
            }
            .store(in: &cancellables)
        
        document.load(from: fileURL)
        
        waitForExpectations(timeout: 2.0, handler: nil)
        
        XCTAssertTrue(document.content.contains("> ℹ️ **Info**\n> This is a callout."))
        XCTAssertFalse(document.content.contains("[!INFO]"))
        
        try? FileManager.default.removeItem(at: fileURL)
    }
    
    func testTOCExtraction() {
        let content = """
# Heading 1
Some content.

## Heading 2
More content.

### Heading 3 with **Bold**
Even more content.
"""
        let items = extractTOC(from: content)
        
        XCTAssertEqual(items.count, 3)
        
        XCTAssertEqual(items[0].title, "Heading 1")
        XCTAssertEqual(items[0].level, 1)
        XCTAssertEqual(items[0].anchor, "heading-1")
        
        XCTAssertEqual(items[1].title, "Heading 2")
        XCTAssertEqual(items[1].level, 2)
        XCTAssertEqual(items[1].anchor, "heading-2")
        
        XCTAssertEqual(items[2].title, "Heading 3 with Bold") // Markdown stripped
        XCTAssertEqual(items[2].level, 3)
        XCTAssertEqual(items[2].anchor, "heading-3-with-bold")
    }
}
