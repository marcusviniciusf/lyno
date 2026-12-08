import AppKit

// Settings tokens from docs/design/handoff/ENGINEERING-SPEC.md.
enum SettingsStyle {
    static let canvas = ReviewStyle.dynamic(0xF6F6F8, 0x242529)
    static let sidebar = ReviewStyle.dynamic(0xEDEDF1, 0x202126)
    static let group = ReviewStyle.dynamic(0xFFFFFF, 0x303137)
    static let edge = ReviewStyle.dynamic(0xD9D9DF, 0x474950)
    static let calloutFill = ReviewStyle.dynamic(0xFFF4E5, 0x3A3128)
    static let calloutEdge = ReviewStyle.dynamic(0xF2C98C, 0x6A5232)
    static let sidebarWidth: CGFloat = 205
    static let margin: CGFloat = 24
}

final class Flipped: NSView { override var isFlipped: Bool { true } }

final class FilledView: NSView {
    var fill: NSColor { didSet { needsDisplay = true } }
    var edge: NSColor? { didSet { needsDisplay = true } }
    var radius: CGFloat
    var edges: NSRectEdge? = nil
    init(fill: NSColor, edge: NSColor? = nil, radius: CGFloat = 0) {
        self.fill = fill; self.edge = edge; self.radius = radius
        super.init(frame: .zero)
    }
    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: radius, yRadius: radius)
        fill.setFill(); path.fill()
        guard let edge else { return }
        edge.setStroke()
        if let edges {
            // Single hairline, e.g. the sidebar's trailing border.
            let line = NSBezierPath()
            let x = edges == .maxX ? bounds.maxX - 0.5 : bounds.minX + 0.5
            line.move(to: NSPoint(x: x, y: 0)); line.line(to: NSPoint(x: x, y: bounds.maxY))
            line.lineWidth = 1; line.stroke()
        } else {
            path.lineWidth = 1; path.stroke()
        }
    }
}

// Source-list row: symbol + title, accent fill when selected.
final class SidebarItem: NSView {
    let key: String
    var onClick: (() -> Void)?
    var selected = false { didSet { refresh() } }
    private let icon = NSImageView()
    private let title = NSTextField(labelWithString: "")
    init(key: String, title value: String, symbol: String) {
        self.key = key
        super.init(frame: .zero)
        wantsLayer = true
        icon.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 14, weight: .regular))
        icon.setContentHuggingPriority(.required, for: .horizontal)
        title.stringValue = value
        title.font = .systemFont(ofSize: 13, weight: .medium)
        let row = NSStackView(views: [icon, title])
        row.orientation = .horizontal; row.spacing = 8; row.alignment = .centerY
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            row.centerYAnchor.constraint(equalTo: centerYAnchor),
            icon.widthAnchor.constraint(equalToConstant: 20),
            heightAnchor.constraint(equalToConstant: 32)
        ])
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
        setAccessibilityLabel(value)
        refresh()
    }
    required init?(coder: NSCoder) { nil }
    override var wantsUpdateLayer: Bool { true }
    override func updateLayer() {
        layer?.cornerRadius = 8
        effectiveAppearance.performAsCurrentDrawingAppearance {
            layer?.backgroundColor = selected ? NSColor.controlAccentColor.cgColor : NSColor.clear.cgColor
        }
    }
    private func refresh() {
        let tint: NSColor = selected ? .white : .labelColor
        title.textColor = tint
        icon.contentTintColor = selected ? .white : .secondaryLabelColor
        setAccessibilitySelected(selected)
        needsDisplay = true
    }
    override func mouseDown(with event: NSEvent) { onClick?() }
    override func accessibilityPerformPress() -> Bool { onClick?(); return true }
}

// Sample sentence drawn with the same marks as the live overlay.
final class PreviewText: NSView {
    private let storage = NSTextStorage()
    private let manager = NSLayoutManager()
    private let container = NSTextContainer()
    private var marks: [NSRange] = []
    init(text: String, marks: [String]) {
        super.init(frame: .zero)
        storage.addLayoutManager(manager); manager.addTextContainer(container)
        container.lineFragmentPadding = 0
        let paragraph = NSMutableParagraphStyle(); paragraph.lineSpacing = 8
        storage.setAttributedString(NSAttributedString(string: text, attributes: [
            .font: NSFont.systemFont(ofSize: 15), .foregroundColor: NSColor.labelColor, .paragraphStyle: paragraph
        ]))
        let ns = text as NSString
        for word in marks {
            let range = ns.range(of: word)
            if range.location != NSNotFound { self.marks.append(range) }
        }
        setAccessibilityElement(true)
        setAccessibilityRole(.staticText)
        setAccessibilityLabel(text)
    }
    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }
    override var intrinsicContentSize: NSSize {
        container.size = NSSize(width: bounds.width > 0 ? bounds.width : 400, height: .greatestFiniteMagnitude)
        manager.ensureLayout(for: container)
        return NSSize(width: NSView.noIntrinsicMetric, height: ceil(manager.usedRect(for: container).height) + 6)
    }
    override func layout() {
        super.layout()
        invalidateIntrinsicContentSize()
    }
    override func draw(_ dirtyRect: NSRect) {
        container.size = NSSize(width: bounds.width, height: .greatestFiniteMagnitude)
        let glyphs = manager.glyphRange(for: container)
        manager.drawGlyphs(forGlyphRange: glyphs, at: .zero)
        for range in marks {
            let glyphRange = manager.glyphRange(forCharacterRange: range, actualCharacterRange: nil)
            manager.enumerateLineFragments(forGlyphRange: glyphRange) { line, _, _, lineGlyphs, _ in
                let part = NSIntersectionRange(lineGlyphs, glyphRange)
                guard part.length > 0 else { return }
                let span = self.manager.boundingRect(forGlyphRange: part, in: self.container)
                let baseline = line.minY + self.manager.location(forGlyphAt: part.location).y
                ReviewStyle.drawMark(x: span.minX, width: span.width, y: baseline + 4)
            }
        }
    }
}

// Legend swatch: a short wave.
final class MarkSwatch: NSView {
    override init(frame: NSRect) {
        super.init(frame: frame)
        translatesAutoresizingMaskIntoConstraints = false
        widthAnchor.constraint(equalToConstant: 24).isActive = true
        heightAnchor.constraint(equalToConstant: 10).isActive = true
    }
    convenience init() { self.init(frame: .zero) }
    required init?(coder: NSCoder) { nil }
    override func draw(_ dirtyRect: NSRect) {
        ReviewStyle.drawMark(x: 1, width: bounds.width - 2, y: bounds.midY)
    }
}

// Numbered step marker for the permission instructions.
final class StepNumber: NSView {
    private let number: Int
    init(_ number: Int) {
        self.number = number
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        widthAnchor.constraint(equalToConstant: 22).isActive = true
        heightAnchor.constraint(equalToConstant: 22).isActive = true
    }
    required init?(coder: NSCoder) { nil }
    override func draw(_ dirtyRect: NSRect) {
        NSColor.controlAccentColor.withAlphaComponent(0.15).setFill()
        NSBezierPath(ovalIn: bounds).fill()
        let text = NSAttributedString(string: "\(number)", attributes: [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .semibold), .foregroundColor: NSColor.controlAccentColor
        ])
        let size = text.size()
        text.draw(at: NSPoint(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2))
    }
}
