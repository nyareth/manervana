import Foundation

enum HighlightExport {
    static func markdown(title: String, author: String, highlights: [Highlight], date: Date = Date()) -> String {
        var lines: [String] = ["# \(title)"]
        if !author.isEmpty { lines.append("*\(author)*") }
        lines.append("")
        lines.append("## Highlights and notes")
        lines.append("")
        if highlights.isEmpty {
            lines.append("_No highlights yet._")
        }
        for highlight in highlights {
            let quote = highlight.text
                .replacingOccurrences(of: "\n", with: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            lines.append("> \(quote)")
            lines.append("")
            lines.append("_\(highlight.style.name), \(highlight.color.name)_")
            if let note = highlight.note, !note.isEmpty {
                lines.append("")
                lines.append("**Note:** \(note)")
            }
            lines.append("")
        }
        lines.append("---")
        lines.append("Exported from Manervana on \(date.formatted(date: .abbreviated, time: .omitted)).")
        return lines.joined(separator: "\n")
    }
}
