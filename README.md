# md.Viewer

A simple, native macOS Markdown viewer built with SwiftUI and [MarkdownUI](https://github.com/gonzalezreal/MarkdownUI).

## Features
- **File Loading:** Open files via the toolbar button or by dragging and dropping them onto the window. Performs file reading and parsing asynchronously to keep the UI responsive, with a visual activity indicator.
- **Markdown Rendering:** Uses `MarkdownUI` for rich text rendering, supporting standard syntax like code blocks, headings, lists, and links.
- **Table of Contents:** Automatically extracts headings for a clickable sidebar with smooth scrolling. Features a native macOS resizable split view.
- **Advanced Markdown Support:**
  - **Frontmatter:** Parses and strips YAML and Hugo-style frontmatter.
  - **Callouts:** Distinct dynamic styling for GitHub/Obsidian-style callouts (e.g., `> [!NOTE]`, `> [!WARNING]`).
  - **Hugo Shortcodes:** Converts Hugo-style shortcodes (e.g., `{{% note %}}`) into standard blockquotes.
  - **HTML Table Conversion:** Robust regex-based extraction of `<table>` elements into Markdown tables for compatibility.
- **Customization:**
  - **Themes:** Choose between System, Light, Dark, Solarized Light, and Solarized Dark.
  - **Fonts:** Adjust font size and select between System, Serif, and Monospace font families.
  - **Persistence:** Your theme and font settings are saved automatically.
- **File Association:** md.Viewer registers as the default handler for `.md` (Markdown) files on macOS.

## Requirements
- macOS 13.0 or later
- Xcode 15+ (for building)

## How to Run

1.  **Build and Run from CLI:**
    ```bash
    swift run md.Viewer
    ```

2.  **Open in Xcode:**
    Double-click `Package.swift` or run:
    ```bash
    xed .
    ```
    Then run the `md.Viewer` scheme.

## Usage
- **Open File:** Click the document icon in the toolbar or press `Cmd+O` (if mapped, currently button only).
- **Drag & Drop:** Drag any `.md` or text file onto the application window to load it.
- **Settings:** Use the toolbar menus to change the Theme or Font settings.
