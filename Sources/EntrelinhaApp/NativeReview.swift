import AppKit
import ApplicationServices
import EntrelinhaCore

private func attribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
    return value
}
private func rangeValue(_ range: NSRange) -> AXValue? {
    var cf = CFRange(location: range.location, length: range.length)
    return AXValueCreate(.cfRange, &cf)
}
private func cocoaRect(_ rect: CGRect) -> CGRect {
    let primary = NSScreen.screens.first(where: { $0.frame.origin == .zero }) ?? NSScreen.screens.first
    return CGRect(x: rect.minX, y: (primary?.frame.maxY ?? 0) - rect.maxY, width: rect.width, height: rect.height)
}
private final class PassivePanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}
private final class UnderlineButton: NSButton {
    var tint: NSColor = .systemRed
    var issue: ReviewIssue?
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        tint.setFill()
        NSBezierPath(roundedRect: NSRect(x: 0, y: 1, width: bounds.width, height: 3), xRadius: 1.5, yRadius: 1.5).fill()
    }
}
private final class ActionButton: NSButton {
    var execute: (() -> Void)?
    @objc func invoke() { execute?() }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
private final class FlippedView: NSView { override var isFlipped: Bool { true } }
// Contextual popover: nonactivating so clicks do not pull focus out of the target editor.
private final class PopoverPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}
private final class PopoverCard: NSView {
    static let accent = NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? NSColor(srgbRed: 0.56, green: 0.85, blue: 0.70, alpha: 1)
            : NSColor(srgbRed: 0.125, green: 0.396, blue: 0.278, alpha: 1)
    }
    static let correction = NSColor.systemRed
    static let improvement = NSColor.systemOrange
    // Primary action keeps a dark green fill so white text stays legible in both appearances.
    static let accentFill = NSColor(srgbRed: 0.086, green: 0.294, blue: 0.204, alpha: 1)
    static let onAccent = NSColor.white
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 8, yRadius: 8)
        NSColor.windowBackgroundColor.setFill(); path.fill()
        NSColor.separatorColor.setStroke(); path.lineWidth = 1; path.stroke()
    }
}

final class NativeReview: NSObject {
    static let shared = NativeReview()
    static let allowlist = ["at.studio.AsideBrowser", "net.whatsapp.WhatsApp", "me.paolino.fastsapp"]
    private var allowlist: [String] { Self.allowlist }
    private var disabledApps: Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: "review.disabledApps") ?? [])
    }
    private var enabled = false
    private var timer: Timer?
    private var field: AXUIElement?
    private var pid: pid_t = 0
    private var text = ""
    private var stableSince = Date()
    private var attempted = ""
    private var revision = UUID()
    private var client: OpenCodeReview?
    private var response: ReviewResponse?
    private var resolved: [ResolvedSuggestion] = []
    private var ignoreList = IgnoreList(keys: UserDefaults.standard.stringArray(forKey: "review.ignoredKeys") ?? [])
    private var underlineWindows: [NSPanel] = []
    private var badge: PassivePanel?
    private var badgeButton: NSButton?
    private var suggestions: NSPanel?
    private(set) var state = "paused"
    private var undoEntry: (AXUIElement, pid_t, String, String, NSRange, String)?
    private var currentIssue: ReviewIssue?
    private var popoverTab = "correction"

    func start() {
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in self?.poll() }
    }
    func setEnabled(_ value: Bool) {
        enabled = value
        invalidate(); field = nil; text = ""; attempted = ""
        setState(value ? "waiting" : "paused")
    }
    func isAppEnabled(_ bundle: String) -> Bool { !disabledApps.contains(bundle) }
    func setAppEnabled(_ bundle: String, _ enabled: Bool) {
        var next = disabledApps
        if enabled { next.remove(bundle) } else { next.insert(bundle) }
        UserDefaults.standard.set(Array(next).sorted(), forKey: "review.disabledApps")
        if !enabled, NSWorkspace.shared.frontmostApplication?.bundleIdentifier == bundle {
            invalidate(); field = nil; text = ""; attempted = ""; setState("waiting")
        }
        NotificationCenter.default.post(name: .reviewStateChanged, object: nil)
    }
    var isEnabled: Bool { enabled }
    var diagnostics: [String: Any] { ["issues": response?.issues.count ?? 0, "rewrites": response?.rewrites.count ?? 0, "underlineCount": underlineWindows.count] }
    private func setState(_ value: String) {
        if state != value { state = value; NotificationCenter.default.post(name: .reviewStateChanged, object: nil) }
    }
    private func invalidate() {
        revision = UUID(); client?.cancel(); client = nil; response = nil; resolved = []
        currentIssue = nil
        underlineWindows.forEach { $0.orderOut(nil) }; underlineWindows.removeAll()
        badge?.orderOut(nil); suggestions?.orderOut(nil)
    }
    private func focused(in pid: pid_t) -> AXUIElement? {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.2)
        guard let ref = attribute(app, kAXFocusedUIElementAttribute), CFGetTypeID(ref) == AXUIElementGetTypeID() else { return nil }
        return unsafeBitCast(ref, to: AXUIElement.self)
    }
    private func poll() {
        guard enabled else { return }
        guard PermissionMonitor.shared.trusted else { invalidate(); setState("permission"); return }
        guard let front = NSWorkspace.shared.frontmostApplication,
              let bundle = front.bundleIdentifier, allowlist.contains(bundle),
              isAppEnabled(bundle) else {
            // Do not read another app's tree or retain its text after leaving supported apps.
            if field != nil { invalidate(); field = nil; text = ""; attempted = "" }
            setState("waiting"); return
        }
        guard let current = focused(in: front.processIdentifier),
              let role = attribute(current, kAXRoleAttribute) as? String,
              [kAXTextFieldRole, kAXTextAreaRole, kAXComboBoxRole].contains(role),
              (attribute(current, kAXSubroleAttribute) as? String) != kAXSecureTextFieldSubrole,
              (attribute(current, "AXProtectedContent") as? Bool) != true,
              let currentText = attribute(current, kAXValueAttribute) as? String else {
            invalidate(); field = nil; text = ""; attempted = ""; setState("unsupported"); return
        }
        // Never send unbounded editors or composition-in-progress.
        if let marked = attribute(current, "AXMarkedTextRange"), CFGetTypeID(marked) == AXValueGetTypeID() {
            var range = CFRange(); AXValueGetValue(unsafeBitCast(marked, to: AXValue.self), .cfRange, &range)
            if range.length > 0 { invalidate(); stableSince = Date(); return }
        }
        guard currentText.utf16.count <= 4000 else { invalidate(); setState("long"); return }
        let changedField = field.map { !CFEqual($0, current) } ?? true
        if changedField || currentText != text {
            invalidate(); field = current; pid = front.processIdentifier; text = currentText
            stableSince = Date(); attempted = ""; setState("waiting")
        }
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        if response != nil { renderUnderlines(); return }
        if client != nil { showBadge(title: "…"); return }
        if attempted == text { showBadge(title: state == "error" ? "!" : "e"); return }
        guard Date().timeIntervalSince(stableSince) > 1.2 else { return }
        analyze()
    }
    private func analyze() {
        let original = text, version = revision
        attempted = original
        let executable = UserDefaults.standard.string(forKey: "opencode.executable") ?? NSHomeDirectory() + "/.opencode/bin/opencode"
        let model = UserDefaults.standard.string(forKey: "opencode.model") ?? "opencode-go/glm-5.3-flash"
        let request = OpenCodeReview(executable: executable, model: model)
        client = request; setState("reviewing"); showBadge(title: "…")
        let language = L.language
        DispatchQueue.global(qos: .userInitiated).async {
            let result = Result { try request.review(original, language: language) }
            DispatchQueue.main.async {
                guard self.enabled, self.revision == version, self.text == original else { return }
                self.client = nil
                switch result {
                case .success(let response):
                    self.response = response
                    self.resolved = response.resolve(in: original)
                    self.setState("ready")
                    self.renderUnderlines()
                case .failure: self.setState("error"); self.showBadge(title: "!")
                }
            }
        }
    }
    private func fieldRect() -> CGRect? {
        guard let field, let p = attribute(field, kAXPositionAttribute), let s = attribute(field, kAXSizeAttribute),
              CFGetTypeID(p) == AXValueGetTypeID(), CFGetTypeID(s) == AXValueGetTypeID() else { return nil }
        var point = CGPoint.zero, size = CGSize.zero
        guard AXValueGetValue(unsafeBitCast(p, to: AXValue.self), .cgPoint, &point), AXValueGetValue(unsafeBitCast(s, to: AXValue.self), .cgSize, &size) else { return nil }
        return cocoaRect(CGRect(origin: point, size: size))
    }
    private func bounds(_ range: NSRange) -> CGRect? {
        guard let field, let parameter = rangeValue(range) else { return nil }
        var ref: CFTypeRef?
        guard AXUIElementCopyParameterizedAttributeValue(field, kAXBoundsForRangeParameterizedAttribute as CFString, parameter, &ref) == .success,
              let ref, CFGetTypeID(ref) == AXValueGetTypeID() else { return nil }
        var rect = CGRect.zero
        guard AXValueGetValue(unsafeBitCast(ref, to: AXValue.self), .cgRect, &rect), rect.width > 0, rect.height > 0 else { return nil }
        return cocoaRect(rect)
    }
    private func showBadge(title: String) {
        guard let rect = fieldRect() else { return }
        if badge == nil {
            let panel = PassivePanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            panel.level = .floating; panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = false
            panel.hidesOnDeactivate = false
            let button = NSButton(title: "e", target: self, action: #selector(showSuggestions))
            button.bezelStyle = .rounded; button.font = .systemFont(ofSize: 12, weight: .semibold)
            panel.contentView = button; badge = panel; badgeButton = button
        }
        badgeButton?.title = title
        badgeButton?.setAccessibilityLabel(L.t("Sugestões do Entrelinha", "Entrelinha suggestions"))
        badge?.setFrame(NSRect(x: rect.maxX - 34, y: rect.minY - 26, width: 34, height: 24), display: true)
        badge?.orderFrontRegardless()
    }
    private func visibleSuggestions() -> [ResolvedSuggestion] {
        resolved.filter { !ignoreList.contains($0, in: text) }
    }
    private func visibleResponse() -> ReviewResponse? {
        guard let response else { return nil }
        return ReviewResponse(issues: visibleSuggestions().map(\.issue), rewrites: response.rewrites)
    }
    private func range(for issue: ReviewIssue) -> NSRange? {
        if let hit = resolved.first(where: { $0.issue == issue }) { return hit.range }
        let fallback = (text as NSString).range(of: issue.original)
        return fallback.location == NSNotFound ? nil : fallback
    }
    private func renderUnderlines() {
        underlineWindows.forEach { $0.orderOut(nil) }; underlineWindows.removeAll()
        let suggestions = visibleSuggestions()
        showBadge(title: suggestions.isEmpty ? "e" : "\(suggestions.count)")
        guard let clipping = fieldRect() else { return }
        for suggestion in suggestions {
            let issue = suggestion.issue
            let range = suggestion.range
            // Map composed characters independently to avoid drawing across line wraps.
            var cursor = range.location, lines: [CGRect] = []
            while cursor < NSMaxRange(range), cursor - range.location < 160 {
                let composed = (text as NSString).rangeOfComposedCharacterSequence(at: cursor)
                if let rect = bounds(composed), rect.intersects(clipping) {
                    if let index = lines.firstIndex(where: { abs($0.minY - rect.minY) < 3 }) { lines[index] = lines[index].union(rect) }
                    else { lines.append(rect) }
                }
                cursor = NSMaxRange(composed)
            }
            for line in lines {
                let clipped = line.intersection(clipping)
                guard !clipped.isEmpty else { continue }
                let panel = PassivePanel(contentRect: NSRect(x: clipped.minX, y: clipped.minY - 3, width: max(6, clipped.width), height: 7), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
                panel.level = .floating; panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = false; panel.hidesOnDeactivate = false
                let button = UnderlineButton(title: "", target: self, action: #selector(selectUnderline(_:)))
                button.isBordered = false; button.tint = issue.category == .improvement ? .systemOrange : .systemRed
                button.issue = issue
                button.setAccessibilityLabel(issue.original + ": " + issue.explanation)
                panel.contentView = button; panel.orderFrontRegardless(); underlineWindows.append(panel)
            }
        }
        NotificationCenter.default.post(name: .reviewStateChanged, object: nil)
    }
    @objc func showSuggestions() { showPopover(issue: nil) }

    @objc private func selectUnderline(_ sender: UnderlineButton) {
        guard let issue = sender.issue else { return }
        currentIssue = issue; popoverTab = issue.category.rawValue
        showPopover(issue: issue)
    }

    // Contextual popover anchored to the highlighted range, per the approved preview direction.
    private func showPopover(issue: ReviewIssue?) {
        guard field != nil else { return }
        if let issue { currentIssue = issue; popoverTab = issue.category.rawValue }
        if let old = suggestions { old.orderOut(nil) }
        let width: CGFloat = 420
        let (card, measured, selected) = makeCard(result: visibleResponse(), tab: popoverTab, current: currentIssue, undoAvailable: undoEntry != nil)
        currentIssue = selected

        let panel = PopoverPanel(contentRect: NSRect(x: 0, y: 0, width: width, height: 140), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .floating; panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = true
        panel.hidesOnDeactivate = false; panel.isMovableByWindowBackground = false
        panel.contentView = card
        card.layoutSubtreeIfNeeded()
        let height = max(measured, card.fittingSize.height)
        panel.setContentSize(NSSize(width: width, height: min(520, max(96, height))))
        let anchor = currentIssue.flatMap { anchorRect(for: $0) } ?? fieldRect()
        if let anchor { place(panel, above: anchor) } else { panel.center() }
        suggestions = panel
        panel.orderFrontRegardless()
    }
    // Builds the contextual card from a review result so it can also be rendered for visual evidence.
    private func makeCard(result: ReviewResponse?, tab kind: String, current: ReviewIssue?, undoAvailable: Bool) -> (NSView, CGFloat, ReviewIssue?) {
        let width: CGFloat = 420, inner = width - 36
        let card = PopoverCard(frame: NSRect(x: 0, y: 0, width: width, height: 120))
        let root = NSStackView()
        root.orientation = .vertical; root.alignment = .leading; root.spacing = 8
        root.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(root)
        NSLayoutConstraint.activate([
            root.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 18),
            root.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -18),
            root.topAnchor.constraint(equalTo: card.topAnchor, constant: 14),
            root.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -14),
            card.widthAnchor.constraint(equalToConstant: width)
        ])
        let body = NSStackView()
        body.orientation = .vertical; body.alignment = .leading; body.spacing = 8
        body.translatesAutoresizingMaskIntoConstraints = false
        func add(_ view: NSView) {
            body.addArrangedSubview(view)
            view.widthAnchor.constraint(equalToConstant: inner).isActive = true
        }
        func label(_ value: String, size: CGFloat = 12, weight: NSFont.Weight = .regular, color: NSColor = .labelColor) -> NSTextField {
            let l = NSTextField(wrappingLabelWithString: value)
            l.font = .systemFont(ofSize: size, weight: weight); l.textColor = color
            l.preferredMaxLayoutWidth = inner
            return l
        }
        func button(_ title: String, _ execute: @escaping () -> Void) -> ActionButton {
            let b = ActionButton(title: title, target: nil, action: nil)
            b.target = b; b.action = #selector(ActionButton.invoke); b.execute = execute
            b.bezelStyle = .rounded; b.controlSize = .small
            return b
        }
        let issues = result?.issues ?? []
        let corrections = issues.filter { $0.category == .correction }
        let improvements = issues.filter { $0.category == .improvement }
        let rewrites = result?.rewrites ?? []
        var chosen = current

        let tabRow = NSStackView(); tabRow.orientation = .horizontal; tabRow.spacing = 16; tabRow.alignment = .centerY
        func tab(_ key: String, _ title: String, _ count: Int) {
            let b = ActionButton(title: count > 0 ? "\(title) \(count)" : title, target: nil, action: nil)
            b.isBordered = false; b.bezelStyle = .inline
            b.font = .systemFont(ofSize: 12, weight: kind == key ? .semibold : .regular)
            b.contentTintColor = kind == key ? PopoverCard.accent : .secondaryLabelColor
            b.execute = { [weak self] in guard let self else { return }; self.popoverTab = key; self.currentIssue = nil; self.showPopover(issue: nil) }
            tabRow.addArrangedSubview(b)
        }
        tab("correction", L.t("Corrigir", "Correct"), corrections.count)
        tab("improvement", L.t("Melhorar", "Improve"), improvements.count)
        tab("rewrite", L.t("Reescrever", "Rewrite"), rewrites.count)

        if result == nil {
            add(label(state == "error" ? L.t("Não foi possível revisar. Verifique modelo e conexão nas configurações.", "Review failed. Check the model and connection in Settings.") : L.t("Analisando o campo…", "Reviewing the field…")))
            if state == "error" {
                add(button(L.t("Tentar novamente", "Try again")) { [weak self] in guard let self else { return }; self.attempted = ""; self.suggestions?.orderOut(nil) })
            }
        } else if kind == "rewrite" {
            add(label(L.t("Outras formas de dizer", "Other ways to say it"), size: 13, weight: .semibold))
            if rewrites.isEmpty { add(label(L.t("Nenhuma alternativa retornada pelo modelo.", "No alternatives returned by the model."), color: .secondaryLabelColor)) }
            for rewrite in rewrites {
                add(label(rewrite.tone.uppercased(), size: 10, weight: .semibold, color: .secondaryLabelColor))
                add(label(rewrite.text, size: 13))
                add(button(L.t("Usar esta versão", "Use this version")) { [weak self] in self?.applyRewrite(rewrite) })
            }
        } else {
            let pool = kind == "improvement" ? improvements : corrections
            let selected = current.flatMap { item in pool.first(where: { $0.original == item.original && $0.replacement == item.replacement }) } ?? pool.first
            chosen = selected
            if let issue = selected {
                let tint = issue.category == .improvement ? PopoverCard.improvement : PopoverCard.correction
                add(label(issue.category == .improvement ? L.t("MELHORIA", "IMPROVEMENT") : L.t("CORREÇÃO", "CORRECTION"), size: 10, weight: .semibold, color: tint))
                let pair = NSMutableAttributedString()
                pair.append(NSAttributedString(string: issue.original, attributes: [
                    .font: NSFont.systemFont(ofSize: 15),
                    .foregroundColor: NSColor.secondaryLabelColor,
                    .strikethroughStyle: NSUnderlineStyle.single.rawValue,
                    .strikethroughColor: NSColor.secondaryLabelColor
                ]))
                pair.append(NSAttributedString(string: "   ", attributes: [.font: NSFont.systemFont(ofSize: 15)]))
                pair.append(NSAttributedString(string: issue.replacement, attributes: [
                    .font: NSFont.systemFont(ofSize: 15, weight: .semibold),
                    .foregroundColor: PopoverCard.accent
                ]))
                let pairLabel = NSTextField(wrappingLabelWithString: "")
                pairLabel.attributedStringValue = pair
                pairLabel.preferredMaxLayoutWidth = inner
                add(pairLabel)
                add(label(issue.explanation, size: 12, color: .secondaryLabelColor))
                let actions = NSStackView(); actions.orientation = .horizontal; actions.spacing = 8
                let accept = button(L.t("Aceitar", "Accept")) { [weak self] in guard let self, let target = self.currentIssue ?? selected else { return }; self.applyIssue(target) }
                accept.isBordered = false; accept.wantsLayer = true
                accept.layer?.backgroundColor = PopoverCard.accentFill.cgColor
                accept.layer?.cornerRadius = 6
                accept.attributedTitle = NSAttributedString(string: L.t("Aceitar", "Accept"), attributes: [
                    .font: NSFont.systemFont(ofSize: 11, weight: .semibold), .foregroundColor: PopoverCard.onAccent
                ])
                accept.widthAnchor.constraint(greaterThanOrEqualToConstant: 76).isActive = true
                accept.heightAnchor.constraint(equalToConstant: 22).isActive = true
                let ignore = button(L.t("Ignorar", "Ignore")) { [weak self] in
                    guard let self else { return }
                    if let suggestion = self.resolved.first(where: { $0.issue == issue }) {
                        self.ignoreList.add(suggestion, in: self.text)
                        UserDefaults.standard.set(self.ignoreList.storage, forKey: "review.ignoredKeys")
                    }
                    self.currentIssue = nil
                    self.renderUnderlines()
                    self.showPopover(issue: nil)
                }
                actions.addArrangedSubview(accept); actions.addArrangedSubview(ignore)
                body.addArrangedSubview(actions)
                if pool.count > 1, let index = pool.firstIndex(where: { $0.original == issue.original && $0.replacement == issue.replacement }) {
                    let counter = NSStackView(); counter.orientation = .horizontal; counter.spacing = 6; counter.alignment = .centerY
                    counter.addArrangedSubview(label("\(index + 1)/\(pool.count)", size: 11, color: .secondaryLabelColor))
                    counter.addArrangedSubview(button("‹") { [weak self] in self?.step(pool: pool, delta: -1) })
                    counter.addArrangedSubview(button("›") { [weak self] in self?.step(pool: pool, delta: 1) })
                    body.addArrangedSubview(counter)
                }
            } else {
                add(label(L.t("Nenhuma sugestão restante nesta análise.", "No remaining suggestions in this review."), color: .secondaryLabelColor))
            }
        }
        if undoAvailable {
            let row = NSStackView(); row.orientation = .horizontal; row.spacing = 8
            row.addArrangedSubview(button(L.t("Desfazer última alteração", "Undo last change")) { [weak self] in self?.undo() })
            body.addArrangedSubview(row)
        }

        // Tabs and separator stay fixed; the body scrolls when the model returns long text.
        root.addArrangedSubview(tabRow)
        tabRow.widthAnchor.constraint(equalToConstant: inner).isActive = true
        let separator = NSBox(); separator.boxType = .separator
        root.addArrangedSubview(separator)
        separator.widthAnchor.constraint(equalToConstant: inner).isActive = true
        let doc = FlippedView()
        doc.addSubview(body)
        NSLayoutConstraint.activate([
            body.leadingAnchor.constraint(equalTo: doc.leadingAnchor),
            body.trailingAnchor.constraint(equalTo: doc.trailingAnchor),
            body.topAnchor.constraint(equalTo: doc.topAnchor),
            body.bottomAnchor.constraint(equalTo: doc.bottomAnchor)
        ])
        let scroll = NSScrollView()
        scroll.drawsBackground = false; scroll.borderType = .noBorder; scroll.hasVerticalScroller = false
        scroll.documentView = doc
        scroll.translatesAutoresizingMaskIntoConstraints = false
        root.addArrangedSubview(scroll)
        let scrollHeight = scroll.heightAnchor.constraint(equalToConstant: 120)
        NSLayoutConstraint.activate([
            scroll.widthAnchor.constraint(equalToConstant: inner),
            scrollHeight
        ])
        card.layoutSubtreeIfNeeded()
        let bodyHeight = max(1, body.fittingSize.height)
        doc.frame = NSRect(x: 0, y: 0, width: inner, height: bodyHeight)
        scrollHeight.constant = min(bodyHeight, 320)
        scroll.hasVerticalScroller = bodyHeight > 320
        card.layoutSubtreeIfNeeded()
        return (card, min(520, max(96, card.fittingSize.height)), chosen)
    }
    // Deterministic render used to capture visual evidence without touching a real editor.
    func renderSample(to path: String, tab: String = "correction") {
        let sample = ReviewResponse(issues: [
            ReviewIssue(original: "I has finished", replacement: "I have finished", category: .correction, explanation: L.t("O verbo deve concordar com o sujeito.", "The verb must agree with the subject.")),
            ReviewIssue(original: "discuss about", replacement: "discuss", category: .improvement, explanation: L.t("“Discuss” já inclui a ideia de “about”.", "“Discuss” already includes the idea of “about”.")),
            ReviewIssue(original: "very good", replacement: "effective", category: .improvement, explanation: L.t("Mais direto para o contexto.", "More direct for this context."))
        ], rewrites: [
            RewriteOption(tone: L.t("Clara", "Clear"), text: "I have finished the first version. We can discuss the next steps tomorrow."),
            RewriteOption(tone: L.t("Concisa", "Concise"), text: "First version done; let's discuss next steps tomorrow."),
            RewriteOption(tone: L.t("Profissional", "Professional"), text: "The first version is complete. We can discuss the next steps tomorrow.")
        ])
        let (card, height, _) = makeCard(result: sample, tab: tab, current: nil, undoAvailable: true)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 420, height: height), styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = card
        card.layoutSubtreeIfNeeded()
        guard let rep = card.bitmapImageRepForCachingDisplay(in: card.bounds) else { return }
        card.cacheDisplay(in: card.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
    private func step(pool: [ReviewIssue], delta: Int) {
        guard let current = currentIssue, let index = pool.firstIndex(where: { $0.original == current.original && $0.replacement == current.replacement }) else { return }
        let next = (index + delta + pool.count) % pool.count
        currentIssue = pool[next]
        showPopover(issue: pool[next])
    }
    private func anchorRect(for issue: ReviewIssue) -> CGRect? {
        guard let range = range(for: issue) else { return fieldRect() }
        if let rect = bounds(range) { return rect }
        return bounds(NSRange(location: range.location, length: min(1, range.length))) ?? fieldRect()
    }
    // Keep the card inside the screen and above the underlined text when there is room.
    private func place(_ panel: NSPanel, above anchor: CGRect) {
        guard let screen = NSScreen.screens.first(where: { $0.frame.intersects(anchor) }) ?? NSScreen.main else { panel.center(); return }
        let area = screen.visibleFrame
        let size = panel.frame.size
        var x = min(max(anchor.minX, area.minX + 8), area.maxX - size.width - 8)
        var y = anchor.maxY + 8
        if y + size.height > area.maxY { y = anchor.minY - size.height - 8 }
        x = min(max(x, area.minX + 8), max(area.minX + 8, area.maxX - size.width - 8))
        y = min(max(y, area.minY + 8), max(area.minY + 8, area.maxY - size.height - 8))
        panel.setFrameOrigin(NSPoint(x: x, y: y))
    }
    private func applyIssue(_ issue: ReviewIssue) {
        guard let range = range(for: issue) else { return }
        replace(range, with: issue.replacement)
    }
    private func applyRewrite(_ rewrite: RewriteOption) { replace(NSRange(location: 0, length: (text as NSString).length), with: rewrite.text) }
    private func replace(_ range: NSRange, with replacement: String) {
        guard let field, let actual = attribute(field, kAXValueAttribute) as? String, actual == text,
              let front = NSWorkspace.shared.frontmostApplication,
              front.processIdentifier == pid || front.processIdentifier == ProcessInfo.processInfo.processIdentifier,
              let app = NSRunningApplication(processIdentifier: pid) else { setState("stale"); invalidate(); return }
        app.activate(from: NSRunningApplication.current, options: [])
        _ = AXUIElementSetAttributeValue(field, kAXFocusedAttribute as CFString, kCFBooleanTrue)
        guard let current = focused(in: pid), CFEqual(current, field), let value = rangeValue(range),
              AXUIElementSetAttributeValue(field, kAXSelectedTextRangeAttribute as CFString, value) == .success,
              let selected = attribute(field, kAXSelectedTextAttribute) as? String,
              selected == (actual as NSString).substring(with: range) else { setState("unsupported"); return }
        let after = (actual as NSString).replacingCharacters(in: range, with: replacement)
        let entry = (field, pid, actual, after, NSRange(location: range.location, length: (replacement as NSString).length), (actual as NSString).substring(with: range))
        if AXUIElementSetAttributeValue(field, kAXSelectedTextAttribute as CFString, replacement as CFString) == .success {
            undoEntry = entry; invalidate(); attempted = ""; return
        }
        // Paste through the target editor so its formatting and native undo are retained.
        let pasteboard = NSPasteboard.general
        let saved = (pasteboard.pasteboardItems ?? []).map { item -> [NSPasteboard.PasteboardType: Data] in
            var values: [NSPasteboard.PasteboardType: Data] = [:]; for type in item.types { values[type] = item.data(forType: type) }; return values
        }
        pasteboard.clearContents(); pasteboard.setString(replacement, forType: .string)
        let written = pasteboard.changeCount
        let source = CGEventSource(stateID: .combinedSessionState)
        let down = CGEvent(keyboardEventSource: source, virtualKey: 9, keyDown: true), up = CGEvent(keyboardEventSource: source, virtualKey: 9, keyDown: false)
        down?.flags = .maskCommand; up?.flags = .maskCommand
        down?.post(tap: .cgSessionEventTap); up?.post(tap: .cgSessionEventTap)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            if pasteboard.changeCount == written {
                pasteboard.clearContents()
                let items = saved.map { values -> NSPasteboardItem in let item = NSPasteboardItem(); for (type, data) in values { item.setData(data, forType: type) }; return item }
                if !items.isEmpty { pasteboard.writeObjects(items) }
            }
            if attribute(field, kAXValueAttribute) as? String == after { self.undoEntry = entry }
            else { self.setState("unsupported") }
            self.invalidate(); self.attempted = ""
        }
    }
    private func undo() {
        guard let entry = undoEntry, attribute(entry.0, kAXValueAttribute) as? String == entry.3 else { undoEntry = nil; return }
        field = entry.0; pid = entry.1; text = entry.3
        replace(entry.4, with: entry.5)
        undoEntry = nil
    }
}
extension Notification.Name { static let reviewStateChanged = Notification.Name("Entrelinha.reviewStateChanged") }
