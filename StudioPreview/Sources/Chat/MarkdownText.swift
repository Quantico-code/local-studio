import SwiftUI

/// Block-level Markdown used by assistant replies. Parsing is separate from
/// presentation so the block rules can be tested without a window.
enum MarkdownBlock: Equatable {
    case paragraph(String)
    case heading(String)
    case bullet(String)
    case ordered(marker: String, text: String)
    case code(String)
    case table(header: [String], rows: [[String]])
}

enum MarkdownParser {
    static func blocks(from markdown: String) -> [MarkdownBlock] {
        let lines = markdown.components(separatedBy: .newlines)
        var result: [MarkdownBlock] = []
        var paragraph: [String] = []
        var index = 0

        func flushParagraph() {
            guard !paragraph.isEmpty else { return }
            result.append(.paragraph(paragraph.joined(separator: " ")))
            paragraph.removeAll()
        }

        while index < lines.count {
            let line = lines[index].trimmingCharacters(in: .whitespaces)

            if line.isEmpty {
                flushParagraph()
                index += 1
                continue
            }

            if line.hasPrefix("```") {
                flushParagraph()
                var code: [String] = []
                index += 1
                while index < lines.count,
                      !lines[index].trimmingCharacters(in: .whitespaces).hasPrefix("```") {
                    code.append(lines[index])
                    index += 1
                }
                if index < lines.count { index += 1 }
                result.append(.code(code.joined(separator: "\n")))
                continue
            }

            if line.hasPrefix("|") {
                flushParagraph()
                var tableLines: [String] = []
                while index < lines.count {
                    let candidate = lines[index].trimmingCharacters(in: .whitespaces)
                    guard candidate.hasPrefix("|") else { break }
                    tableLines.append(candidate)
                    index += 1
                }
                if let table = parseTable(tableLines) {
                    result.append(table)
                }
                continue
            }

            if let item = orderedItem(line) {
                flushParagraph()
                result.append(.ordered(marker: item.marker, text: item.text))
                index += 1
                continue
            }

            if line.hasPrefix("- ") || line.hasPrefix("* ") {
                flushParagraph()
                result.append(.bullet(String(line.dropFirst(2))))
                index += 1
                continue
            }

            if line.hasPrefix("#") {
                flushParagraph()
                let text = line.trimmingCharacters(in: CharacterSet(charactersIn: "# "))
                result.append(.heading(text))
                index += 1
                continue
            }

            paragraph.append(line)
            index += 1
        }

        flushParagraph()
        return result
    }

    private static func orderedItem(_ line: String) -> (marker: String, text: String)? {
        let digits = line.prefix { $0.isNumber }
        guard !digits.isEmpty else { return nil }
        let rest = line.dropFirst(digits.count)
        guard rest.hasPrefix(". ") else { return nil }
        return ("\(digits).", String(rest.dropFirst(2)))
    }

    private static func parseTable(_ lines: [String]) -> MarkdownBlock? {
        guard let first = lines.first else { return nil }
        let header = cells(in: first)
        guard !header.isEmpty else { return nil }

        var rows: [[String]] = []
        for line in lines.dropFirst() {
            let row = cells(in: line)
            guard !row.isEmpty else { continue }
            if row.allSatisfy({ cell in
                let trimmed = cell.trimmingCharacters(in: CharacterSet(charactersIn: ":- "))
                return trimmed.isEmpty
            }) {
                continue
            }
            rows.append(row)
        }
        return .table(header: header, rows: rows)
    }

    private static func cells(in line: String) -> [String] {
        var parts = line.split(separator: "|", omittingEmptySubsequences: false).map {
            $0.trimmingCharacters(in: .whitespaces)
        }
        if parts.first?.isEmpty == true { parts.removeFirst() }
        if parts.last?.isEmpty == true { parts.removeLast() }
        return parts
    }
}

struct MarkdownText: View {
    @Environment(\.studioTheme) private var theme
    let markdown: String

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            ForEach(Array(MarkdownParser.blocks(from: markdown).enumerated()), id: \.offset) { _, block in
                switch block {
                case .paragraph(let text):
                    inline(text)
                case .heading(let text):
                    inline(text)
                        .font(theme.fonts.bodyMedium)
                case .bullet(let text):
                    listRow(marker: "•", text: text)
                case .ordered(let marker, let text):
                    listRow(marker: marker, text: text)
                case .code(let code):
                    Text(code)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(theme.textSecondary)
                        .textSelection(.enabled)
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            theme.fieldBackground,
                            in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                        )
                case .table(let header, let rows):
                    table(header: header, rows: rows)
                }
            }
        }
    }

    private func listRow(marker: String, text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(marker)
                .font(theme.fonts.body)
                .monospacedDigit()
                .foregroundColor(theme.textTertiary)
            inline(text)
        }
    }

    private func table(header: [String], rows: [[String]]) -> some View {
        VStack(spacing: 0) {
            tableRow(header, isHeader: true)
            Divider().overlay(theme.hairline)
            ForEach(rows.indices, id: \.self) { rowIndex in
                tableRow(rows[rowIndex], isHeader: false)
                if rowIndex < rows.count - 1 {
                    Divider().overlay(theme.hairline.opacity(0.6))
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(
            theme.fieldBackground,
            in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                .strokeBorder(theme.hairline, lineWidth: 1)
        )
    }

    private func tableRow(_ cells: [String], isHeader: Bool) -> some View {
        HStack(alignment: .top, spacing: 10) {
            ForEach(cells.indices, id: \.self) { cellIndex in
                inline(cells[cellIndex])
                    .font(isHeader ? theme.fonts.captionMedium : theme.fonts.caption)
                    .foregroundColor(isHeader ? theme.textSecondary : theme.textTertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 4)
    }

    /// Inline Markdown, with backtick spans in a monospaced face. AttributedString
    /// drops the code intent when SwiftUI applies the surrounding body font, so
    /// the spans are split out before the attributed runs are concatenated.
    private func inline(_ source: String) -> Text {
        var result = Text("")
        var cursor = source.startIndex

        while let open = source[cursor...].firstIndex(of: "`"),
              let close = source[source.index(after: open)...].firstIndex(of: "`") {
            result = result + marked(String(source[cursor..<open]))
            let code = String(source[source.index(after: open)..<close])
            result = result + Text(code)
                .font(.system(size: 12, design: .monospaced))
                .foregroundColor(theme.textSecondary)
            cursor = source.index(after: close)
        }

        return result + marked(String(source[cursor...]))
    }

    private func marked(_ source: String) -> Text {
        let options = AttributedString.MarkdownParsingOptions(
            interpretedSyntax: .inlineOnlyPreservingWhitespace
        )
        if let attributed = try? AttributedString(markdown: source, options: options) {
            return Text(attributed)
                .font(theme.fonts.body)
                .foregroundColor(theme.textPrimary)
        }
        return Text(source)
            .font(theme.fonts.body)
            .foregroundColor(theme.textPrimary)
    }
}
