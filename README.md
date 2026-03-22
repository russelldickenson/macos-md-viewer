# md.Viewer

A simple, native macOS Markdown viewer built with SwiftUI and [MarkdownUI](https://github.com/gonzalezreal/MarkdownUI).

## Features
- **File Loading:** Open files via the toolbar button or by dragging and dropping them onto the window.
- **Markdown Rendering:** Supports standard Markdown syntax including code blocks, headings, lists, and links.
- **Customization:**
  - **Themes:** Choose between System, Light, Dark, Solarized Light, and Solarized Dark.
  - **Fonts:** Adjust font size and select between System, Serif, and Monospace font families.
  - **Persistence:** Your theme and font settings are saved automatically.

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
