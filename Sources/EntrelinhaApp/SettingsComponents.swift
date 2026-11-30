import AppKit

enum Brand {
    static let indigo = NSColor(srgbRed: 0.369, green: 0.361, blue: 0.902, alpha: 1)
    static let purple = NSColor(srgbRed: 0.749, green: 0.353, blue: 0.949, alpha: 1)
    static let blue = NSColor(srgbRed: 0.039, green: 0.518, blue: 1, alpha: 1)
    static let sky = NSColor(srgbRed: 0.392, green: 0.824, blue: 1, alpha: 1)
    static let pink = NSColor(srgbRed: 1, green: 0.176, blue: 0.333, alpha: 1)
    static let green = NSColor(srgbRed: 0.188, green: 0.82, blue: 0.345, alpha: 1)
    static let orange = NSColor(srgbRed: 1, green: 0.584, blue: 0.039, alpha: 1)
    static let red = NSColor(srgbRed: 1, green: 0.231, blue: 0.188, alpha: 1)
}

final class Flipped: NSView { override var isFlipped: Bool { true } }

final class Background: NSView {
    override func draw(_ dirtyRect: NSRect) {
        NSColor.windowBackgroundColor.setFill()
        dirtyRect.fill()
    }
}

final class FlippedBackground: NSView {
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        NSColor.windowBackgroundColor.setFill()
        dirtyRect.fill()
    }
}

final class Card: NSView {
    var radius: CGFloat = 14
    var fill: NSColor = .textBackgroundColor { didSet { needsDisplay = true } }
    var ring: NSColor? = NSColor.separatorColor { didSet { needsDisplay = true } }

    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: radius, yRadius: radius)
        fill.setFill(); path.fill()
        if let ring { ring.setStroke(); path.lineWidth = 1; path.stroke() }
    }
}

final class IconTile: NSView {
    let icon: Icon
    var colors: [NSColor]
    var selected = false { didSet { needsDisplay = true } }
    var selectedColor: NSColor = Brand.indigo

    init(_ icon: Icon, colors: [NSColor]) {
        self.icon = icon
        self.colors = colors
        super.init(frame: .zero)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds, xRadius: 15, yRadius: 15)
        NSGradient(colors: colors)?.draw(in: path, angle: -45)
        let side = min(bounds.width, bounds.height) * 0.48
        let imageSize = NSSize(width: side, height: side)
        icon.image(size: side, color: .white).draw(in: NSRect(
            x: (bounds.width - imageSize.width) / 2,
            y: (bounds.height - imageSize.height) / 2,
            width: imageSize.width, height: imageSize.height))
        if selected {
            selectedColor.setStroke()
            let ring = NSBezierPath(roundedRect: bounds.insetBy(dx: -3, dy: -3), xRadius: 18, yRadius: 18)
            ring.lineWidth = 2
            ring.stroke()
        }
    }
}

final class LogoView: NSView {
    var size: CGFloat = 22
    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds, xRadius: size * 0.3, yRadius: size * 0.3)
        NSGradient(colors: [Brand.indigo, Brand.purple])?.draw(in: path, angle: -45)
        let text = NSAttributedString(string: "e", attributes: [
            .font: NSFont.systemFont(ofSize: size * 0.58, weight: .bold),
            .foregroundColor: NSColor.white
        ])
        let bounds = text.boundingRect(with: NSSize(width: size, height: size), options: [.usesLineFragmentOrigin])
        text.draw(at: NSPoint(x: (self.bounds.width - bounds.width) / 2, y: (self.bounds.height - bounds.height) / 2))
    }
}

final class Avatar: NSView {
    let initial: String
    let color: NSColor
    init(_ initial: String, _ color: NSColor) {
        self.initial = initial; self.color = color
        super.init(frame: .zero)
    }
    required init?(coder: NSCoder) { fatalError() }
    override func draw(_ dirtyRect: NSRect) {
        color.setFill()
        NSBezierPath(roundedRect: bounds, xRadius: 7, yRadius: 7).fill()
        let text = NSAttributedString(string: initial, attributes: [
            .font: NSFont.systemFont(ofSize: 12, weight: .semibold),
            .foregroundColor: NSColor.white
        ])
        let size = text.size()
        text.draw(at: NSPoint(x: (bounds.width - size.width) / 2, y: (bounds.height - size.height) / 2))
    }
}

final class Toggle: NSView {
    private(set) var isOn: Bool
    var onToggle: ((Bool) -> Void)?

    init(on: Bool) {
        isOn = on
        super.init(frame: NSRect(x: 0, y: 0, width: 32, height: 19))
        setAccessibilityRole(.checkBox)
        setAccessibilityValue(on ? 1 : 0)
    }
    required init?(coder: NSCoder) { fatalError() }
    override var intrinsicContentSize: NSSize { NSSize(width: 32, height: 19) }

    func setOn(_ value: Bool, notify: Bool = true) {
        guard value != isOn else { return }
        isOn = value
        setAccessibilityValue(value ? 1 : 0)
        needsDisplay = true
        if notify { onToggle?(value) }
    }

    override func draw(_ dirtyRect: NSRect) {
        let track = NSBezierPath(roundedRect: bounds, xRadius: bounds.height / 2, yRadius: bounds.height / 2)
        (isOn ? Brand.green : NSColor.labelColor.withAlphaComponent(0.2)).setFill()
        track.fill()
        let knobSize = bounds.height - 4
        let knobRect = NSRect(x: isOn ? bounds.width - knobSize - 2 : 2, y: 2, width: knobSize, height: knobSize)
        NSColor.white.setFill()
        NSBezierPath(ovalIn: knobRect).fill()
    }

    override func mouseDown(with event: NSEvent) {
        setOn(!isOn)
    }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }
}

final class Segments: NSView {
    private let titles: [String]
    private(set) var selected: Int
    var onChange: ((Int) -> Void)?
    private var widths: [CGFloat] = []

    init(titles: [String], selected: Int) {
        self.titles = titles
        self.selected = selected
        super.init(frame: .zero)
        let font = NSFont.systemFont(ofSize: 11.5, weight: .medium)
        widths = titles.map { ceil(($0 as NSString).size(withAttributes: [.font: font]).width) + 22 }
        setAccessibilityRole(.radioGroup)
    }
    required init?(coder: NSCoder) { fatalError() }
    override var intrinsicContentSize: NSSize { NSSize(width: widths.reduce(0, +) + 4, height: 24) }

    override func draw(_ dirtyRect: NSRect) {
        let background = NSBezierPath(roundedRect: bounds, xRadius: 7, yRadius: 7)
        NSColor.labelColor.withAlphaComponent(0.07).setFill()
        background.fill()
        var x: CGFloat = 2
        for (index, title) in titles.enumerated() {
            let width = widths[index]
            let rect = NSRect(x: x, y: 2, width: width, height: bounds.height - 4)
            if index == selected {
                NSColor.textBackgroundColor.setFill()
                NSBezierPath(roundedRect: rect, xRadius: 5, yRadius: 5).fill()
            }
            let font = NSFont.systemFont(ofSize: 11.5, weight: index == selected ? .semibold : .regular)
            let text = NSAttributedString(string: title, attributes: [
                .font: font,
                .foregroundColor: index == selected ? NSColor.labelColor : NSColor.secondaryLabelColor
            ])
            let size = text.size()
            text.draw(at: NSPoint(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2))
            x += width
        }
    }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        var x: CGFloat = 4
        for (index, width) in widths.enumerated() {
            if point.x <= x + width {
                guard index != selected else { return }
                selected = index
                needsDisplay = true
                onChange?(index)
                return
            }
            x += width
        }
    }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }
}

final class Radio: NSView {
    var on = false { didSet { needsDisplay = true } }
    override func draw(_ dirtyRect: NSRect) {
        if on {
            Brand.indigo.setFill()
            NSBezierPath(ovalIn: bounds.insetBy(dx: 3, dy: 3)).fill()
            Brand.indigo.setStroke()
            NSBezierPath(ovalIn: bounds.insetBy(dx: 0.75, dy: 0.75)).stroke()
        } else {
            NSColor.tertiaryLabelColor.setStroke()
            let ring = NSBezierPath(ovalIn: bounds.insetBy(dx: 0.75, dy: 0.75))
            ring.lineWidth = 1.5
            ring.stroke()
        }
    }
}

final class NodeButton: NSView {
    let page: String
    let em: NSTextField
    let title: NSTextField
    let detail: NSTextField
    let tile: IconTile
    var onClick: (() -> Void)?
    var selected = false {
        didSet {
            tile.selected = selected
            title.font = .systemFont(ofSize: 12.5, weight: selected ? .semibold : .medium)
        }
    }

    init(page: String, em text: String, title name: String, detail value: String, icon: Icon, colors: [NSColor]) {
        self.page = page
        em = NSTextField(labelWithString: text.uppercased())
        title = NSTextField(labelWithString: name)
        detail = NSTextField(labelWithString: value)
        tile = IconTile(icon, colors: colors)
        super.init(frame: .zero)
        em.font = .systemFont(ofSize: 9.5, weight: .semibold)
        em.textColor = .tertiaryLabelColor
        em.alignment = .center
        title.font = .systemFont(ofSize: 12.5, weight: .medium)
        title.alignment = .center
        detail.font = .systemFont(ofSize: 11)
        detail.textColor = .secondaryLabelColor
        detail.alignment = .center
        detail.lineBreakMode = .byTruncatingTail
        for view in [em, tile, title, detail] as [NSView] {
            view.translatesAutoresizingMaskIntoConstraints = false
            addSubview(view)
        }
        NSLayoutConstraint.activate([
            em.topAnchor.constraint(equalTo: topAnchor),
            em.leadingAnchor.constraint(equalTo: leadingAnchor),
            em.trailingAnchor.constraint(equalTo: trailingAnchor),
            tile.topAnchor.constraint(equalTo: em.bottomAnchor, constant: 5),
            tile.centerXAnchor.constraint(equalTo: centerXAnchor),
            tile.widthAnchor.constraint(equalToConstant: 46),
            tile.heightAnchor.constraint(equalToConstant: 46),
            title.topAnchor.constraint(equalTo: tile.bottomAnchor, constant: 6),
            title.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 2),
            title.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -2),
            detail.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 1),
            detail.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 2),
            detail.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -2)
        ])
    }
    required init?(coder: NSCoder) { fatalError() }
    override func mouseDown(with event: NSEvent) { onClick?() }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }
}

final class Pipeline: NSView {
    let nodes: [NodeButton]
    private let stack = NSStackView()
    private let dot = CALayer()

    init(nodes: [NodeButton]) {
        self.nodes = nodes
        super.init(frame: .zero)
        wantsLayer = true
        stack.orientation = .horizontal
        stack.distribution = .fillEqually
        stack.alignment = .top
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
        for node in nodes { stack.addArrangedSubview(node) }
        dot.frame = NSRect(x: 0, y: 0, width: 7, height: 7)
        dot.cornerRadius = 3.5
        dot.backgroundColor = NSColor.labelColor.cgColor
        dot.shadowColor = NSColor.labelColor.cgColor
        dot.shadowRadius = 5
        dot.shadowOpacity = 0.6
        layer?.addSublayer(dot)
    }
    required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    private var lineY: CGFloat { 12 + 5 + 23 }

    override func layout() {
        super.layout()
        let start = bounds.width * 0.1, end = bounds.width * 0.9
        dot.position = CGPoint(x: start, y: lineY)
        guard dot.animation(forKey: "travel") == nil else { return }
        let travel = CAKeyframeAnimation(keyPath: "position.x")
        travel.values = [start, end]
        travel.duration = 3.2
        travel.repeatCount = .infinity
        travel.timingFunction = CAMediaTimingFunction(controlPoints: 0.6, 0, 0.4, 1)
        travel.isRemovedOnCompletion = false
        dot.add(travel, forKey: "travel")
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 1, 1, 0]
        fade.duration = 3.2
        fade.repeatCount = .infinity
        fade.isRemovedOnCompletion = false
        dot.add(fade, forKey: "fade")
    }

    override func draw(_ dirtyRect: NSRect) {
        let start = bounds.width * 0.1, end = bounds.width * 0.9
        let line = NSRect(x: start, y: lineY - 1, width: end - start, height: 2)
        NSGradient(colors: [Brand.blue, Brand.red, Brand.orange, Brand.indigo, Brand.pink])?.draw(in: line, angle: 0)
    }
}
