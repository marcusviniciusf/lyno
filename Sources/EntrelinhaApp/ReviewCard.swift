import AppKit
import EntrelinhaCore

// Visual tokens from docs/design/handoff/ENGINEERING-SPEC.md ("Quiet assistance").
enum ReviewStyle {
    static func dynamic(_ light: UInt32, _ dark: UInt32) -> NSColor {
        NSColor(name: nil) { appearance in
            let hex = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
            return NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
        }
    }
    static let panel = dynamic(0xFCFCFD, 0x2B2C31)
    static let edge = dynamic(0xD9D9DF, 0x474950)
    static let correction = dynamic(0xAB263B, 0xFF8292)
    static let improvement = dynamic(0x955000, 0xFFC078)
    static let clarity = dynamic(0x2F6FBF, 0x7FB2FF)
    static let success = dynamic(0x207446, 0x82D6A6)
    static let neutralFill = dynamic(0xFFFFFF, 0x45474E)
    static let successFill = dynamic(0xE3F2E9, 0x2E4A3A)
    static let correctionHover = dynamic(0xFCE6EA, 0x45323A)

    // Wave for corrections: the category reads by shape, not color alone.
    static func drawMark(x: CGFloat, width: CGFloat, y: CGFloat, color: NSColor = ReviewStyle.correction) {
        let path = NSBezierPath()
        path.lineWidth = 1.8; path.lineCapStyle = .round; path.lineJoinStyle = .round
        let half: CGFloat = 3, amplitude: CGFloat = 2.2
        path.move(to: NSPoint(x: x, y: y))
        var cursor = x, up = true
        while cursor < x + width {
            let step = min(half, x + width - cursor)
            let peak = y + (up ? amplitude : -amplitude)
            path.curve(to: NSPoint(x: cursor + step, y: y), controlPoint1: NSPoint(x: cursor + step * 0.25, y: peak),
                       controlPoint2: NSPoint(x: cursor + step * 0.75, y: peak))
            cursor += step; up.toggle()
        }
        color.setStroke()
        path.stroke()
    }
    static func symbol(_ name: String, size: CGFloat = 13, weight: NSFont.Weight = .regular, color: NSColor? = nil) -> NSImageView {
        let config = NSImage.SymbolConfiguration(pointSize: size, weight: weight)
        let image = NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(config) ?? NSImage()
        let view = NSImageView(image: image)
        if let color { view.contentTintColor = color }
        view.setContentHuggingPriority(.required, for: .horizontal)
        return view
    }
}

// Where text goes for AI-derived content; shown so remote engines are never implicit.
struct ReviewDestination: Equatable {
    let onDevice: Bool
    let engine: String?
    static let thisMac = ReviewDestination(onDevice: true, engine: nil)
    static func engine(model: String) -> ReviewDestination {
        let provider = model.split(separator: "/").first.map(String.init) ?? model
        let local = ["ollama", "lmstudio", "llama.cpp"].contains(provider.lowercased())
        return ReviewDestination(onDevice: local, engine: "\(provider) via OpenCode")
    }
    // Short line next to AI content: "On this Mac" or "Sent to fireworks-ai via OpenCode".
    var line: String {
        guard let engine else { return L.t("Neste Mac", "On this Mac") }
        return onDevice ? L.t("Neste Mac · \(engine)", "On this Mac · \(engine)") : L.t("Enviado para \(engine)", "Sent to \(engine)")
    }
    var using: String {
        guard let engine else { return L.t("Neste Mac.", "On this Mac.") }
        return onDevice ? L.t("Usando \(engine) neste Mac.", "Using \(engine) on this Mac.") : L.t("Usando \(engine). O texto sai deste Mac.", "Using \(engine). Text leaves this Mac.")
    }
}

struct ReviewCardModel {
    enum Body {
        case issue(ReviewIssue, index: Int, total: Int, spelling: Bool, destination: ReviewDestination)
        case checking
        case reviewFailed
        case empty
        case rewritesLoading(ReviewDestination)
        case rewritesReady([RewriteOption], ReviewDestination)
        case rewritesFailed
        case rewritesUnavailable
        case accepted(undo: Bool)
        case selectionFix(original: String, fixed: String, count: Int, checking: Bool)
    }
    var tab: String
    var corrections: Int
    var improvements: Int = 0
    var showsClarity: Bool = false
    var body: Body
}

struct ReviewCardActions {
    var selectTab: (String) -> Void = { _ in }
    var accept: () -> Void = {}
    var ignore: () -> Void = {}
    var addToDictionary: () -> Void = {}
    var previous: () -> Void = {}
    var next: () -> Void = {}
    var useRewrite: (RewriteOption) -> Void = { _ in }
    var retryRewrites: () -> Void = {}
    var retryReview: () -> Void = {}
    var undo: () -> Void = {}
    var applyAll: () -> Void = {}
    var fixAll: () -> Void = {}
    var openSettings: () -> Void = {}
}

final class ReviewCardView: NSView {
    static let width: CGFloat = 420
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 16, yRadius: 16)
        ReviewStyle.panel.setFill(); path.fill()
        ReviewStyle.edge.setStroke(); path.lineWidth = 1; path.stroke()
    }
}

private class CardButton: NSButton {
    var execute: (() -> Void)?
    @objc func invoke() { execute?() }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
private final class AccentButton: CardButton {
    var accent = true
    override init(frame: NSRect) { super.init(frame: frame); setup() }
    required init?(coder: NSCoder) { nil }
    private func setup() { isBordered = false; wantsLayer = true; font = .systemFont(ofSize: 13, weight: .semibold) }
    override var wantsUpdateLayer: Bool { true }
    override var intrinsicContentSize: NSSize {
        let size = attributedTitle.size()
        return NSSize(width: ceil(size.width) + 32, height: 28)
    }
    override func updateLayer() {
        layer?.cornerRadius = 7
        var fill = accent ? NSColor.controlAccentColor : ReviewStyle.neutralFill
        if isHighlighted { fill = fill.shadow(withLevel: 0.15) ?? fill }
        effectiveAppearance.performAsCurrentDrawingAppearance {
            layer?.backgroundColor = (isEnabled ? fill : fill.withAlphaComponent(0.4)).cgColor
            layer?.borderWidth = accent ? 0 : 1
            layer?.borderColor = ReviewStyle.edge.cgColor
        }
        let paragraph = NSMutableParagraphStyle(); paragraph.alignment = .center
        let label = NSAttributedString(string: title, attributes: [.font: font ?? .systemFont(ofSize: 13, weight: .semibold),
                                                                  .foregroundColor: accent ? NSColor.white : NSColor.labelColor, .paragraphStyle: paragraph])
        if attributedTitle != label { attributedTitle = label }
    }
}
private final class CardSegments: NSSegmentedControl {
    var execute: ((Int) -> Void)?
    @objc func invoke() { execute?(selectedSegment) }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
private final class FlippedDocument: NSView { override var isFlipped: Bool { true } }

enum ReviewCard {
    static let inset: CGFloat = 24
    static var inner: CGFloat { ReviewCardView.width - inset * 2 }

    static func make(_ model: ReviewCardModel, actions: ReviewCardActions) -> (NSView, CGFloat) {
        let width = ReviewCardView.width
        let card = ReviewCardView(frame: NSRect(x: 0, y: 0, width: width, height: 200))
        let root = NSStackView()
        root.orientation = .vertical; root.alignment = .leading; root.spacing = 16
        root.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(root)
        NSLayoutConstraint.activate([
            root.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            root.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            root.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            root.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -20),
            card.widthAnchor.constraint(equalToConstant: width)
        ])
        let segments = segmentedControl(model, actions: actions)
        root.addArrangedSubview(segments)
        segments.widthAnchor.constraint(equalToConstant: width - 32).isActive = true

        let content = body(model, actions: actions)
        let holder = NSView(); holder.translatesAutoresizingMaskIntoConstraints = false
        holder.addSubview(content)
        content.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            content.leadingAnchor.constraint(equalTo: holder.leadingAnchor, constant: inset - 16),
            content.topAnchor.constraint(equalTo: holder.topAnchor),
            content.bottomAnchor.constraint(equalTo: holder.bottomAnchor),
            content.widthAnchor.constraint(equalToConstant: inner),
            holder.widthAnchor.constraint(equalToConstant: width - 32)
        ])
        // Long rewrites scroll instead of growing past the screen.
        let contentHeight = content.fittingSize.height
        if contentHeight > 420 {
            let document = FlippedDocument(frame: NSRect(x: 0, y: 0, width: width - 32, height: contentHeight))
            holder.translatesAutoresizingMaskIntoConstraints = true
            holder.frame = document.bounds
            document.addSubview(holder)
            let scroll = NSScrollView()
            scroll.drawsBackground = false; scroll.borderType = .noBorder; scroll.hasVerticalScroller = true
            scroll.documentView = document
            scroll.translatesAutoresizingMaskIntoConstraints = false
            root.addArrangedSubview(scroll)
            NSLayoutConstraint.activate([
                scroll.widthAnchor.constraint(equalToConstant: width - 32),
                scroll.heightAnchor.constraint(equalToConstant: 420)
            ])
        } else {
            root.addArrangedSubview(holder)
        }
        card.layoutSubtreeIfNeeded()
        return (card, card.fittingSize.height)
    }

    private static func segmentedControl(_ model: ReviewCardModel, actions: ReviewCardActions) -> NSView {
        var keys = ["correction"]
        var labels = ["\(L.t("Corrigir", "Correct"))  \(model.corrections)"]
        if model.showsClarity {
            keys.append("improvement")
            labels.append("\(L.t("Clareza", "Clarity"))  \(model.improvements)")
        }
        keys.append("rewrite")
        labels.append(L.t("Reescrever", "Rewrite"))
        let control = CardSegments(labels: labels, trackingMode: .selectOne, target: nil, action: nil)
        control.target = control; control.action = #selector(CardSegments.invoke)
        control.segmentDistribution = .fillEqually
        control.controlSize = .large
        control.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        control.selectedSegment = keys.firstIndex(of: model.tab) ?? 0
        control.setAccessibilityLabel(L.t("Tipo de sugestão", "Suggestion type"))
        control.setToolTip(L.t("\(model.corrections) correções", "\(model.corrections) corrections"), forSegment: 0)
        if model.showsClarity {
            control.setToolTip(L.t("\(model.improvements) sugestões de clareza", "\(model.improvements) clarity suggestions"), forSegment: 1)
        }
        control.execute = { index in actions.selectTab(keys[index]) }
        return control
    }

    private static func body(_ model: ReviewCardModel, actions: ReviewCardActions) -> NSView {
        let stack = NSStackView()
        stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = 8
        func add(_ view: NSView, after spacing: CGFloat? = nil) {
            stack.addArrangedSubview(view)
            if let spacing, let previous = stack.arrangedSubviews.dropLast().last { stack.setCustomSpacing(spacing, after: previous) }
        }
        switch model.body {
        case let .issue(issue, index, total, spelling, destination):
            let improvement = issue.category == .improvement
            let tint = improvement ? ReviewStyle.clarity : ReviewStyle.correction
            let header = row([
                ReviewStyle.symbol(improvement ? "sparkles" : "exclamationmark.circle", size: 12, weight: .medium, color: tint),
                label(improvement ? L.t("Clareza", "Clarity") : L.t("Correção", "Correction"), size: 12, weight: .semibold, color: tint)
            ], spacing: 6)
            if spelling {
                header.addArrangedSubview(spacer())
                header.addArrangedSubview(label(L.t("Ortografia", "Spelling"), size: 11, color: .secondaryLabelColor))
            }
            add(fill(header))
            add(pair(issue), after: 10)
            add(label(issue.explanation, size: 13, color: .secondaryLabelColor, wraps: true))
            let accept = primary(L.t("Aceitar", "Accept"), actions.accept)
            let ignore = secondary(L.t("Ignorar", "Ignore"), actions.ignore)
            let actionRow = row([accept, ignore], spacing: 8)
            if total >= 2 { actionRow.addArrangedSubview(secondary(L.t("Corrigir tudo (\(total))", "Fix all (\(total))"), actions.fixAll)) }
            add(actionRow, after: 16)
            var footer: [NSView] = []
            if spelling { footer.append(link(L.t("Adicionar ao dicionário", "Add to dictionary"), actions.addToDictionary)) }
            else if !destination.onDevice || improvement { footer.append(destinationLine(destination)) }
            footer.append(spacer())
            if total > 0 { footer.append(contentsOf: pager(index: index, total: total, actions: actions)) }
            let separator = NSBox(); separator.boxType = .separator
            add(fill(separator), after: 16)
            add(fill(row(footer, spacing: 8)), after: 10)
        case let .selectionFix(original, fixed, count, checking):
            let tint = ReviewStyle.correction
            let heading = count == 1 ? L.t("1 correção na seleção", "1 fix in selection")
                                     : L.t("\(count) correções na seleção", "\(count) fixes in selection")
            let header = row([
                ReviewStyle.symbol("text.badge.checkmark", size: 12, weight: .medium, color: tint),
                label(heading, size: 12, weight: .semibold, color: tint)
            ], spacing: 6)
            add(fill(header))
            add(selectionPair(original, fixed), after: 10)
            // The Rewrite tab above already offers rewriting this selection.
            var buttons: [NSView] = [primary(count == 1 ? L.t("Aplicar", "Apply") : L.t("Aplicar tudo", "Apply all"), actions.applyAll)]
            if checking { buttons += [spinner(), label(L.t("Confirmando com IA…", "Checking with AI…"), size: 12, color: .secondaryLabelColor)] }
            add(row(buttons, spacing: 8), after: 16)
        case .checking:
            add(centered([spinner(), title(L.t("Revisando…", "Checking…")),
                          caption(L.t("As sugestões aparecem aqui assim que estiverem prontas.", "Suggestions show up here as soon as they're ready."))]))
        case .reviewFailed:
            add(centered([ReviewStyle.symbol("exclamationmark.circle", size: 20, color: ReviewStyle.improvement),
                          title(L.t("Não foi possível revisar", "Couldn't check this text")),
                          caption(L.t("Verifique o modelo e a conexão nas configurações.", "Check the model and connection in Settings.")),
                          primary(L.t("Tentar novamente", "Try again"), actions.retryReview)]))
        case .empty:
            add(centered([successMark(), title(L.t("Nenhum problema", "No issues")),
                          caption(L.t("Seu texto está bom.", "Your text looks good."))]))
        case .rewritesLoading(let destination):
            add(centered([spinner(), title(L.t("Escrevendo alternativas…", "Writing alternatives…")),
                          caption(destination.using)]))
        case .rewritesFailed:
            add(centered([ReviewStyle.symbol("exclamationmark.circle", size: 20, color: ReviewStyle.improvement),
                          title(L.t("Não foi possível escrever alternativas", "Couldn't write alternatives")),
                          caption(L.t("O mecanismo não respondeu. Seu texto não foi alterado.", "The engine did not respond. Your text is unchanged.")),
                          primary(L.t("Tentar novamente", "Try again"), actions.retryRewrites)]))
        case .rewritesUnavailable:
            add(centered([ReviewStyle.symbol("cpu", size: 20, color: .secondaryLabelColor),
                          title(L.t("Nenhum motor de IA", "No AI engine")),
                          caption(L.t("Configure um motor de IA em Ajustes para reescrever.", "Set up an AI engine in Settings to rewrite.")),
                          primary(L.t("Abrir Ajustes", "Open Settings"), actions.openSettings)]))
        case let .rewritesReady(options, destination):
            if options.isEmpty {
                add(centered([title(L.t("Nenhuma alternativa", "No alternatives")),
                              caption(L.t("O modelo não sugeriu outra versão.", "The model didn't suggest another version.")),
                              secondary(L.t("Tentar novamente", "Try again"), actions.retryRewrites)]))
                break
            }
            let count = L.t("\(options.count) alternativas", "\(options.count) alternatives")
            add(destinationLine(destination, suffix: " · " + count))
            for (offset, option) in options.enumerated() {
                if offset > 0 {
                    let separator = NSBox(); separator.boxType = .separator
                    add(fill(separator), after: 12)
                }
                let text = NSStackView(); text.orientation = .vertical; text.alignment = .leading; text.spacing = 4
                text.addArrangedSubview(label(option.tone, size: 11, weight: .semibold, color: .secondaryLabelColor))
                let sentence = label(option.text, size: 13, wraps: true, width: inner - 72)
                text.addArrangedSubview(sentence)
                let use = secondary(L.t("Usar", "Use")) { actions.useRewrite(option) }
                use.setAccessibilityLabel(L.t("Usar versão \(option.tone)", "Use \(option.tone) version"))
                let line = NSStackView(views: [text, spacer(), use])
                line.orientation = .horizontal; line.alignment = .top; line.spacing = 12
                add(fill(line), after: 12)
            }
        case .accepted(let undo):
            var views: [NSView] = [successMark(), title(L.t("Sugestão aceita", "Suggestion accepted")),
                                   caption(L.t("Texto atualizado no app original.", "Text updated in the original app."))]
            if undo { views.append(secondary(L.t("Desfazer", "Undo"), actions.undo)) }
            add(centered(views))
        }
        return stack
    }

    // Whole selection before and after; long text truncates at four lines instead of growing the card.
    private static func selectionPair(_ original: String, _ fixed: String) -> NSView {
        let before = NSTextField(wrappingLabelWithString: original)
        before.attributedStringValue = NSAttributedString(string: original, attributes: [
            .font: NSFont.systemFont(ofSize: 16, weight: .medium), .foregroundColor: NSColor.secondaryLabelColor,
            .strikethroughStyle: NSUnderlineStyle.single.rawValue, .strikethroughColor: NSColor.secondaryLabelColor
        ])
        before.maximumNumberOfLines = 4
        before.lineBreakMode = .byTruncatingTail
        before.preferredMaxLayoutWidth = inner
        before.widthAnchor.constraint(lessThanOrEqualToConstant: inner).isActive = true
        let after = label(fixed, size: 18, weight: .semibold, wraps: true)
        after.maximumNumberOfLines = 4
        after.lineBreakMode = .byTruncatingTail
        let stack = NSStackView(views: [before, after])
        stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = 6
        return stack
    }

    // Inline when it fits, stacked otherwise; never truncate the proposed change.
    private static func pair(_ issue: ReviewIssue) -> NSView {
        let original = NSTextField(labelWithAttributedString: NSAttributedString(string: issue.original, attributes: [
            .font: NSFont.systemFont(ofSize: 17, weight: .medium), .foregroundColor: NSColor.secondaryLabelColor,
            .strikethroughStyle: NSUnderlineStyle.single.rawValue, .strikethroughColor: NSColor.secondaryLabelColor
        ]))
        let replacement = label(issue.replacement, size: 20, weight: .semibold)
        let arrow = ReviewStyle.symbol("arrow.right", size: 13, weight: .medium, color: .tertiaryLabelColor)
        original.setAccessibilityLabel(L.t("Original: \(issue.original)", "Original: \(issue.original)"))
        replacement.setAccessibilityLabel(L.t("Sugestão: \(issue.replacement)", "Suggestion: \(issue.replacement)"))
        let fits = original.fittingSize.width + replacement.fittingSize.width + 13 + 20 <= inner
        if fits { return row([original, arrow, replacement], spacing: 10) }
        for field in [original, replacement] {
            field.cell?.wraps = true; field.cell?.isScrollable = false; field.lineBreakMode = .byWordWrapping
            field.preferredMaxLayoutWidth = inner
            field.widthAnchor.constraint(lessThanOrEqualToConstant: inner).isActive = true
        }
        let stack = NSStackView(views: [original, replacement])
        stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = 4
        return stack
    }

    private static func pager(index: Int, total: Int, actions: ReviewCardActions) -> [NSView] {
        let previous = symbolButton("chevron.left", L.t("Sugestão anterior", "Previous suggestion"), actions.previous)
        let next = symbolButton("chevron.right", L.t("Próxima sugestão", "Next suggestion"), actions.next)
        previous.isEnabled = index > 0
        next.isEnabled = index < total - 1
        let count = NSTextField(labelWithString: "\(index + 1) / \(total)")
        count.font = .monospacedDigitSystemFont(ofSize: 12, weight: .regular); count.textColor = .secondaryLabelColor
        count.setAccessibilityLabel(L.t("Sugestão \(index + 1) de \(total)", "Suggestion \(index + 1) of \(total)"))
        return [previous, count, next]
    }

    private static func destinationLine(_ destination: ReviewDestination, suffix: String = "") -> NSView {
        row([ReviewStyle.symbol(destination.onDevice ? "lock" : "globe", size: 10, color: .secondaryLabelColor),
             label(destination.line + suffix, size: 11, color: .secondaryLabelColor)], spacing: 5)
    }

    private static func centered(_ views: [NSView]) -> NSView {
        let stack = NSStackView(views: views)
        stack.orientation = .vertical; stack.alignment = .centerX; stack.spacing = 6
        if views.count > 1 { stack.setCustomSpacing(10, after: views[0]) }
        if let last = views.last, last is NSButton, views.count > 1 { stack.setCustomSpacing(14, after: views[views.count - 2]) }
        let holder = NSStackView(views: [stack]); holder.orientation = .vertical; holder.alignment = .centerX
        holder.edgeInsets = NSEdgeInsets(top: 12, left: 0, bottom: 12, right: 0)
        return fill(holder)
    }
    private static func title(_ value: String) -> NSTextField { label(value, size: 15, weight: .semibold, alignment: .center) }
    private static func caption(_ value: String) -> NSTextField { label(value, size: 12, color: .secondaryLabelColor, wraps: true, alignment: .center) }
    private static func spinner() -> NSView {
        let indicator = NSProgressIndicator()
        indicator.style = .spinning; indicator.controlSize = .small; indicator.isIndeterminate = true
        indicator.startAnimation(nil)
        return indicator
    }
    private static func successMark() -> NSView { SuccessCircle() }

    private static func label(_ value: String, size: CGFloat, weight: NSFont.Weight = .regular, color: NSColor = .labelColor,
                              wraps: Bool = false, width: CGFloat? = nil, alignment: NSTextAlignment = .natural) -> NSTextField {
        let field = wraps ? NSTextField(wrappingLabelWithString: value) : NSTextField(labelWithString: value)
        field.font = .systemFont(ofSize: size, weight: weight); field.textColor = color; field.alignment = alignment
        if wraps {
            field.preferredMaxLayoutWidth = width ?? inner
            field.widthAnchor.constraint(lessThanOrEqualToConstant: width ?? inner).isActive = true
        }
        return field
    }
    private static func row(_ views: [NSView], spacing: CGFloat) -> NSStackView {
        let stack = NSStackView(views: views)
        stack.orientation = .horizontal; stack.alignment = .centerY; stack.spacing = spacing
        return stack
    }
    private static func spacer() -> NSView {
        let view = NSView()
        view.setContentHuggingPriority(.init(1), for: .horizontal)
        return view
    }
    private static func fill(_ view: NSView) -> NSView {
        view.translatesAutoresizingMaskIntoConstraints = false
        view.widthAnchor.constraint(equalToConstant: inner).isActive = true
        return view
    }
    private static func button(_ title: String, _ execute: @escaping () -> Void) -> CardButton {
        let b = CardButton(title: title, target: nil, action: nil)
        b.target = b; b.action = #selector(CardButton.invoke); b.execute = execute
        b.bezelStyle = .push; b.controlSize = .regular
        b.font = .systemFont(ofSize: 13, weight: .medium)
        return b
    }
    // Drawn accent fill: the panel is never key, so a native default button would render gray.
    private static func primary(_ title: String, _ execute: @escaping () -> Void) -> NSButton {
        let b = AccentButton(title: title, target: nil, action: nil)
        b.target = b; b.action = #selector(CardButton.invoke); b.execute = execute
        b.widthAnchor.constraint(greaterThanOrEqualToConstant: 88).isActive = true
        return b
    }
    private static func secondary(_ title: String, _ execute: @escaping () -> Void) -> NSButton {
        let b = AccentButton(title: title, target: nil, action: nil)
        b.target = b; b.action = #selector(CardButton.invoke); b.execute = execute
        b.accent = false; b.font = .systemFont(ofSize: 13, weight: .medium)
        b.widthAnchor.constraint(greaterThanOrEqualToConstant: 72).isActive = true
        return b
    }
    private static func link(_ title: String, _ execute: @escaping () -> Void) -> NSButton {
        let b = button(title, execute)
        b.isBordered = false
        b.attributedTitle = NSAttributedString(string: title, attributes: [
            .font: NSFont.systemFont(ofSize: 12, weight: .medium), .foregroundColor: NSColor.linkColor
        ])
        return b
    }
    private static func symbolButton(_ symbol: String, _ description: String, _ execute: @escaping () -> Void) -> NSButton {
        let b = button("", execute)
        b.isBordered = false; b.bezelStyle = .accessoryBarAction
        b.image = NSImage(systemSymbolName: symbol, accessibilityDescription: description)?
            .withSymbolConfiguration(.init(pointSize: 12, weight: .semibold))
        b.imagePosition = .imageOnly; b.contentTintColor = .secondaryLabelColor
        b.setAccessibilityLabel(description)
        b.widthAnchor.constraint(equalToConstant: 24).isActive = true
        b.heightAnchor.constraint(equalToConstant: 24).isActive = true
        return b
    }
}

private final class SuccessCircle: NSView {
    init() {
        super.init(frame: NSRect(x: 0, y: 0, width: 24, height: 24))
        translatesAutoresizingMaskIntoConstraints = false
        let tick = ReviewStyle.symbol("checkmark", size: 11, weight: .bold, color: ReviewStyle.success)
        tick.translatesAutoresizingMaskIntoConstraints = false
        addSubview(tick)
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: 24), heightAnchor.constraint(equalToConstant: 24),
            tick.centerXAnchor.constraint(equalTo: centerXAnchor), tick.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }
    required init?(coder: NSCoder) { nil }
    override func draw(_ dirtyRect: NSRect) {
        ReviewStyle.successFill.setFill()
        NSBezierPath(ovalIn: bounds).fill()
    }
}

// Compact confirmation shown next to the edited word after Accept, instead of the full card.
final class ToastView: NSView {
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 12, yRadius: 12)
        ReviewStyle.panel.setFill(); path.fill()
        ReviewStyle.edge.setStroke(); path.lineWidth = 1; path.stroke()
    }
}
extension ReviewCard {
    static func acceptedToast(undo: (() -> Void)?) -> (NSView, NSSize) {
        let label = NSTextField(labelWithString: L.t("Corrigido", "Fixed"))
        label.font = .systemFont(ofSize: 13, weight: .semibold)
        var views: [NSView] = [SuccessCircle(), label]
        if let undo { views.append(secondary(L.t("Desfazer", "Undo"), undo)) }
        let row = NSStackView(views: views)
        row.orientation = .horizontal; row.spacing = 10; row.alignment = .centerY
        row.edgeInsets = NSEdgeInsets(top: 8, left: 10, bottom: 8, right: 8)
        row.translatesAutoresizingMaskIntoConstraints = false
        let view = ToastView()
        view.addSubview(row)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: view.leadingAnchor), row.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            row.topAnchor.constraint(equalTo: view.topAnchor), row.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        view.setAccessibilityElement(true); view.setAccessibilityRole(.group); view.setAccessibilityLabel(L.t("Sugestão aceita", "Suggestion accepted"))
        return (view, row.fittingSize)
    }
}
