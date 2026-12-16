import Foundation

enum TitleText {
    /// The title shown for a window: its own title, or the app's name when the window has none.
    static func display(title: String?, appName: String) -> String {
        let trimmed = (title ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? appName : trimmed
    }

    /// Shortens `text` to at most `maxLength` characters by cutting out the middle,
    /// so both the start and the end (often the most telling parts) stay readable.
    /// Works on whole characters, so emoji and accented letters are never split.
    static func middleTruncated(_ text: String, maxLength: Int) -> String {
        guard maxLength > 0 else { return "" }
        guard text.count > maxLength else { return text }
        guard maxLength > 2 else { return "…" }
        let kept = maxLength - 1
        let headCount = (kept + 1) / 2
        let tailCount = kept / 2
        let head = text.prefix(headCount).trimmingCharacters(in: .whitespaces)
        let tail = text.suffix(tailCount).trimmingCharacters(in: .whitespaces)
        return head + "…" + tail
    }

    /// "1 window", "3 windows", "2 windows, 1 minimized".
    static func windowCount(total: Int, minimized: Int) -> String {
        let base = total == 1 ? String(localized: "1 window") : String(localized: "\(total) windows")
        switch minimized {
        case 0: return base
        case 1: return String(localized: "\(base), 1 minimized")
        default: return String(localized: "\(base), \(minimized) minimized")
        }
    }
}
