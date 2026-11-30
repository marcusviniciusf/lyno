import AppKit

// Line icons drawn from the same 24-unit SVG geometry used in preview/modern.html.
// The renderer supports the subset the icon set needs: M/L/H/V/C/S/Q/T/A/Z,
// plus <rect rx> and <circle> shapes, with round caps and joins.
enum Icon: String, CaseIterable {
    case apps, spell, rules, ai, look, sliders, shield, lock, a11y, chip, term, cloud, server, check
}

private struct IconSpec {
    var paths: [String] = []
    var circles: [(CGFloat, CGFloat, CGFloat)] = []
    var rects: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] = []
}

private let specs: [Icon: IconSpec] = [
    .apps: IconSpec(paths: ["M3 9h18", "M6.5 6.5h.01", "M9 6.5h.01", "M8 13h8", "M8 16h5"],
                    rects: [(3, 4, 18, 16, 3)]),
    .spell: IconSpec(paths: ["M3.5 17 7.5 6l4 11", "M5 13h5", "m14 14 2.5 2.5L21 11"]),
    .rules: IconSpec(paths: ["M10 6h10", "M10 12h10", "M10 18h10",
                             "m3.5 6 1.2 1.2L7 5", "M3.5 12l1.2 1.2L7 11", "M3.5 18l1.2 1.2L7 17"]),
    .ai: IconSpec(paths: ["M12 3.5 13.8 9 19 10.8 13.8 12.6 12 18l-1.8-5.4L5 10.8 10.2 9z",
                          "m18.5 15.5.6 1.7 1.7.6-1.7.6-.6 1.7-.6-1.7-1.7-.6 1.7-.6z"]),
    .look: IconSpec(paths: ["M12 3a9 9 0 1 0 0 18c1 0 1.6-.7 1.6-1.6 0-.4-.2-.8-.5-1.1-.3-.4-.5-.8-.5-1.3 0-.9.8-1.7 1.7-1.7H16a5 5 0 0 0 5-5C21 6.3 17 3 12 3z"],
                    circles: [(7.5, 11.5, 1), (10, 7.5, 1), (14.5, 7.5, 1)]),
    .sliders: IconSpec(paths: ["M4 7h9", "M17 7h3", "M4 17h3", "M11 17h9"],
                       circles: [(15, 7, 2), (9, 17, 2)]),
    .shield: IconSpec(paths: ["M12 3 19 6v5c0 4.4-2.9 8.3-7 10-4.1-1.7-7-5.6-7-10V6z", "m9 12 2 2 4-4"]),
    .lock: IconSpec(paths: ["M8 11V8a4 4 0 0 1 8 0v3"], rects: [(5, 11, 14, 9, 2)]),
    .a11y: IconSpec(paths: ["M5 8.5 12 10l7-1.5", "M12 10v4l-3 6", "M12 14l3 6"],
                    circles: [(12, 4.5, 1.6)]),
    .chip: IconSpec(paths: ["M10 10h4v4h-4z", "M9.5 3v3.5", "M14.5 3v3.5", "M9.5 17.5V21", "M14.5 17.5V21",
                            "M3 9.5h3.5", "M3 14.5h3.5", "M17.5 9.5H21", "M17.5 14.5H21"],
                    rects: [(6.5, 6.5, 11, 11, 2)]),
    .term: IconSpec(paths: ["m7.5 9.5 3 2.5-3 2.5", "M13 15h3.5"], rects: [(3, 4, 18, 16, 3)]),
    .cloud: IconSpec(paths: ["M7 18.5a4.5 4.5 0 0 1-.7-8.9A6 6 0 0 1 17.8 11 3.8 3.8 0 0 1 17.5 18.5z"]),
    .server: IconSpec(paths: ["M8 7.5h.01", "M8 16.5h.01", "M12 7.5h4", "M12 16.5h4"],
                      rects: [(4, 4, 16, 7, 2), (4, 13, 16, 7, 2)]),
    .check: IconSpec(paths: ["m5 12.5 4.5 4.5L19 7.5"]),
]

private final class Cache {
    static let shared = Cache()
    private var images: [String: NSImage] = [:]
    private let lock = NSLock()
    func image(_ key: String, _ build: () -> NSImage) -> NSImage {
        lock.lock(); defer { lock.unlock() }
        if let hit = images[key] { return hit }
        let made = build(); images[key] = made; return made
    }
}

private func number(_ token: String) -> CGFloat { CGFloat(Double(token) ?? 0) }

private final class PathParser {
    private let tokens: [String]
    private var index = 0
    private let path = NSBezierPath()
    private var current = CGPoint.zero
    private var start = CGPoint.zero
    private var lastCubic: CGPoint?
    private var lastQuad: CGPoint?

    init(_ d: String) { tokens = PathParser.tokenize(d) }

    static func tokenize(_ d: String) -> [String] {
        var out: [String] = []
        var buffer = ""
        func flush() { if !buffer.isEmpty { out.append(buffer); buffer = "" } }
        for character in d {
            if character.isLetter {
                flush(); out.append(String(character))
            } else if character == "," || character == " " || character == "\n" || character == "\t" {
                flush()
            } else if character == "-" && !buffer.isEmpty {
                flush(); buffer = String(character)
            } else {
                buffer.append(character)
            }
        }
        flush()
        return out
    }

    private func next() -> CGFloat? {
        guard index < tokens.count, tokens[index].count > 1 || tokens[index].first?.isNumber == true || tokens[index].hasPrefix("-") || tokens[index].hasPrefix(".") else { return nil }
        let token = tokens[index]; index += 1; return number(token)
    }

    private func peekCommand() -> Character? {
        guard index < tokens.count, tokens[index].count == 1, let first = tokens[index].first, first.isLetter else { return nil }
        return first
    }

    func parse() -> NSBezierPath {
        var command: Character = "M"
        while index < tokens.count {
            if let nextCommand = peekCommand() {
                command = nextCommand; index += 1
                if command == "Z" || command == "z" {
                    path.close(); current = start; lastCubic = nil; lastQuad = nil; continue
                }
            }
            let relative = command.isLowercase
            switch Character(command.uppercased()) {
            case "M":
                guard let x = next(), let y = next() else { return path }
                let point = relative ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
                path.move(to: point); current = point; start = point
                command = relative ? "l" : "L"
                lastCubic = nil; lastQuad = nil
            case "L":
                guard let x = next(), let y = next() else { return path }
                let point = relative ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
                path.line(to: point); current = point; lastCubic = nil; lastQuad = nil
            case "H":
                guard let x = next() else { return path }
                let point = CGPoint(x: relative ? current.x + x : x, y: current.y)
                path.line(to: point); current = point; lastCubic = nil; lastQuad = nil
            case "V":
                guard let y = next() else { return path }
                let point = CGPoint(x: current.x, y: relative ? current.y + y : y)
                path.line(to: point); current = point; lastCubic = nil; lastQuad = nil
            case "C":
                guard let x1 = next(), let y1 = next(), let x2 = next(), let y2 = next(), let x = next(), let y = next() else { return path }
                let c1 = relative ? CGPoint(x: current.x + x1, y: current.y + y1) : CGPoint(x: x1, y: y1)
                let c2 = relative ? CGPoint(x: current.x + x2, y: current.y + y2) : CGPoint(x: x2, y: y2)
                let end = relative ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
                path.curve(to: end, controlPoint1: c1, controlPoint2: c2)
                lastCubic = c2; lastQuad = nil; current = end
            case "S":
                guard let x2 = next(), let y2 = next(), let x = next(), let y = next() else { return path }
                let c1 = lastCubic.map { CGPoint(x: 2 * current.x - $0.x, y: 2 * current.y - $0.y) } ?? current
                let c2 = relative ? CGPoint(x: current.x + x2, y: current.y + y2) : CGPoint(x: x2, y: y2)
                let end = relative ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
                path.curve(to: end, controlPoint1: c1, controlPoint2: c2)
                lastCubic = c2; lastQuad = nil; current = end
            case "Q":
                guard let x1 = next(), let y1 = next(), let x = next(), let y = next() else { return path }
                let control = relative ? CGPoint(x: current.x + x1, y: current.y + y1) : CGPoint(x: x1, y: y1)
                let end = relative ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
                path.curve(to: end, controlPoint1: control, controlPoint2: control)
                lastQuad = control; lastCubic = nil; current = end
            case "T":
                guard let x = next(), let y = next() else { return path }
                let control = lastQuad.map { CGPoint(x: 2 * current.x - $0.x, y: 2 * current.y - $0.y) } ?? current
                let end = relative ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
                path.curve(to: end, controlPoint1: control, controlPoint2: control)
                lastQuad = control; lastCubic = nil; current = end
            case "A":
                guard let rx = next(), let ry = next(), let rotation = next(), let large = next(), let sweep = next(), let x = next(), let y = next() else { return path }
                let end = relative ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
                appendArc(rx: rx, ry: ry, rotation: rotation, large: large != 0, sweep: sweep != 0, to: end)
                lastCubic = nil; lastQuad = nil
            default:
                return path
            }
        }
        return path
    }

    // SVG 1.1 F.6.5 endpoint to center conversion, drawn as cubic segments of at most 90°.
    private func appendArc(rx inputRX: CGFloat, ry inputRY: CGFloat, rotation: CGFloat, large: Bool, sweep: Bool, to end: CGPoint) {
        var rx = abs(inputRX), ry = abs(inputRY)
        guard rx > 0, ry > 0 else { path.line(to: end); current = end; return }
        let phi = rotation * .pi / 180
        let cosPhi = cos(phi), sinPhi = sin(phi)
        let dx = (current.x - end.x) / 2, dy = (current.y - end.y) / 2
        let x1 = cosPhi * dx + sinPhi * dy
        let y1 = -sinPhi * dx + cosPhi * dy
        let lambda = (x1 * x1) / (rx * rx) + (y1 * y1) / (ry * ry)
        if lambda > 1 { let scale = sqrt(lambda); rx *= scale; ry *= scale }
        let numerator = max(0, rx * rx * ry * ry - rx * rx * y1 * y1 - ry * ry * x1 * x1)
        let denominator = rx * rx * y1 * y1 + ry * ry * x1 * x1
        let coefficient = (large == sweep ? -1 : 1) * sqrt(denominator == 0 ? 0 : numerator / denominator)
        let cx1 = coefficient * rx * y1 / ry
        let cy1 = -coefficient * ry * x1 / rx
        let cx = cosPhi * cx1 - sinPhi * cy1 + (current.x + end.x) / 2
        let cy = sinPhi * cx1 + cosPhi * cy1 + (current.y + end.y) / 2

        func angle(_ ux: CGFloat, _ uy: CGFloat, _ vx: CGFloat, _ vy: CGFloat) -> CGFloat {
            let dot = ux * vx + uy * vy
            let length = sqrt(ux * ux + uy * uy) * sqrt(vx * vx + vy * vy)
            var value = acos(max(-1, min(1, dot / max(length, 0.000001))))
            if ux * vy - uy * vx < 0 { value = -value }
            return value
        }

        let startAngle = angle(1, 0, (x1 - cx1) / rx, (y1 - cy1) / ry)
        var delta = angle((x1 - cx1) / rx, (y1 - cy1) / ry, (-x1 - cx1) / rx, (-y1 - cy1) / ry)
        if !sweep && delta > 0 { delta -= 2 * .pi }
        if sweep && delta < 0 { delta += 2 * .pi }

        let segments = max(1, Int(ceil(abs(delta) / (.pi / 2))))
        let step = delta / CGFloat(segments)
        let handle = 4 / 3 * tan(step / 4)
        var theta = startAngle
        for _ in 0..<segments {
            let nextTheta = theta + step
            func point(_ t: CGFloat) -> CGPoint {
                let x = rx * cos(t), y = ry * sin(t)
                return CGPoint(x: cosPhi * x - sinPhi * y + cx, y: sinPhi * x + cosPhi * y + cy)
            }
            func derivative(_ t: CGFloat) -> CGPoint {
                let x = -rx * sin(t), y = ry * cos(t)
                return CGPoint(x: cosPhi * x - sinPhi * y, y: sinPhi * x + cosPhi * y)
            }
            let p1 = point(theta), p2 = point(nextTheta)
            let d1 = derivative(theta), d2 = derivative(nextTheta)
            path.curve(to: p2,
                       controlPoint1: CGPoint(x: p1.x + handle * d1.x, y: p1.y + handle * d1.y),
                       controlPoint2: CGPoint(x: p2.x - handle * d2.x, y: p2.y - handle * d2.y))
            theta = nextTheta
        }
        current = end
    }
}

extension Icon {
    func image(size: CGFloat, color: NSColor) -> NSImage {
        let key = "\(rawValue)-\(size)-\(color.description)"
        return Cache.shared.image(key) {
            NSImage(size: NSSize(width: size, height: size), flipped: false) { _ in
                guard let spec = specs[self] else { return false }
                let scale = size / 24
                NSGraphicsContext.saveGraphicsState()
                let transform = NSAffineTransform()
                transform.translateX(by: 0, yBy: size)
                transform.scaleX(by: scale, yBy: -scale)
                transform.concat()
                let path = NSBezierPath()
                for d in spec.paths { path.append(PathParser(d).parse()) }
                for (x, y, width, height, radius) in spec.rects {
                    path.append(NSBezierPath(roundedRect: NSRect(x: x, y: y, width: width, height: height), xRadius: radius, yRadius: radius))
                }
                for (x, y, radius) in spec.circles {
                    path.append(NSBezierPath(ovalIn: NSRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)))
                }
                path.lineWidth = 1.7
                path.lineCapStyle = .round
                path.lineJoinStyle = .round
                color.setStroke()
                path.stroke()
                NSGraphicsContext.restoreGraphicsState()
                return true
            }
        }
    }
}
