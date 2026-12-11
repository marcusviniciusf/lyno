import Foundation

public enum TextChunker {
    // Splits long text on paragraph, then sentence boundaries, without breaking composed characters.
    public static func chunks(_ text: String, limit: Int) -> [(range: NSRange, text: String)] {
        let ns = text as NSString
        guard limit > 0 else { return [(NSRange(location: 0, length: ns.length), text)] }
        guard ns.length > limit else { return [(NSRange(location: 0, length: ns.length), text)] }
        var result: [(NSRange, String)] = []
        var start = 0
        while start < ns.length {
            var end = min(start + limit, ns.length)
            if end < ns.length {
                let window = NSRange(location: start, length: end - start)
                let paragraph = ns.range(of: "\n\n", options: .backwards, range: window)
                if paragraph.location != NSNotFound, paragraph.location > start {
                    end = paragraph.location + paragraph.length
                } else {
                    let sub = ns.substring(with: window) as NSString
                    let candidates = [". ", "! ", "? "].map { sub.range(of: $0, options: .backwards) }
                        .filter { $0.location != NSNotFound && $0.location > 0 }
                    if let best = candidates.max(by: { $0.location < $1.location }) {
                        end = start + best.location + 1
                    }
                }
            }
            if end < ns.length {
                let composed = ns.rangeOfComposedCharacterSequence(at: end)
                if composed.location < end { end = composed.location }
                if end <= start { end = min(start + limit, ns.length) }
            }
            let range = NSRange(location: start, length: end - start)
            result.append((range, ns.substring(with: range)))
            start = end
        }
        return result
    }
}
