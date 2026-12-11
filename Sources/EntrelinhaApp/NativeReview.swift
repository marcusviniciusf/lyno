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
// Opt-in structural trace (`--trace <file>`): roles, frames, AX error codes. Never logs text.
enum Trace {
    static let path: String? = {
        #if DEBUG
        return CommandLine.arguments.firstIndex(of: "--trace").flatMap { CommandLine.arguments.count > $0 + 1 ? CommandLine.arguments[$0 + 1] : nil }
        #else
        return nil
        #endif
    }()
    static func log(_ line: @autoclosure () -> String) {
        guard let path else { return }
        let entry = String(format: "%.3f ", Date().timeIntervalSince1970) + line() + "\n"
        if let handle = FileHandle(forWritingAtPath: path) { handle.seekToEndOfFile(); handle.write(Data(entry.utf8)); try? handle.close() }
        else { try? entry.write(toFile: path, atomically: true, encoding: .utf8) }
    }
}
private final class PassivePanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}
private final class UnderlineButton: NSButton {
    var category: ReviewCategory = .correction
    var issue: ReviewIssue?
    var onHover: ((UnderlineButton) -> Void)?
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }
    override func mouseEntered(with event: NSEvent) { onHover?(self) }
    override func draw(_ dirtyRect: NSRect) {
        ReviewStyle.drawMark(x: 1, width: bounds.width - 2, y: bounds.midY,
                             color: category == .improvement ? ReviewStyle.clarity : ReviewStyle.correction)
    }
}
// Floating pill near the field: count, checking, error or no issues.
// Compact status dot next to the text: red count, green check when clean, spinner while checking,
// "!" when the check failed.
private final class BadgeButton: NSButton {
    var status = "e" { didSet { if status != oldValue { refresh() } } }
    private let label = NSTextField(labelWithString: "")
    private let icon = NSImageView()
    private let spinner = NSProgressIndicator()
    override init(frame: NSRect) {
        super.init(frame: frame)
        title = ""; isBordered = false
        spinner.style = .spinning; spinner.controlSize = .mini; spinner.isDisplayedWhenStopped = false
        label.font = .monospacedDigitSystemFont(ofSize: 11, weight: .bold); label.textColor = .white; label.alignment = .center
        for view in [spinner, icon, label] as [NSView] {
            view.translatesAutoresizingMaskIntoConstraints = false; addSubview(view)
            NSLayoutConstraint.activate([view.centerXAnchor.constraint(equalTo: centerXAnchor), view.centerYAnchor.constraint(equalTo: centerYAnchor)])
        }
        refresh()
    }
    required init?(coder: NSCoder) { nil }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    var onDragEnd: ((NSPoint) -> Void)?
    // Click opens the card; dragging past a few points moves the badge instead.
    override func mouseDown(with event: NSEvent) {
        guard let window else { return }
        let start = NSEvent.mouseLocation, origin = window.frame.origin
        var dragged = false
        while let next = window.nextEvent(matching: [.leftMouseDragged, .leftMouseUp]) {
            let now = NSEvent.mouseLocation
            if next.type == .leftMouseUp { break }
            if !dragged, hypot(now.x - start.x, now.y - start.y) < 3 { continue }
            dragged = true
            window.setFrameOrigin(NSPoint(x: origin.x + now.x - start.x, y: origin.y + now.y - start.y))
        }
        if dragged { onDragEnd?(window.frame.origin) } else { sendAction(action, to: target) }
    }
    static let height: CGFloat = 20
    var preferredWidth: CGFloat { isCount ? max(20, ceil(label.attributedStringValue.size().width) + 12) : 20 }
    private var isCount: Bool { !["…", "!", "e", "0"].contains(status) }
    private var fill: NSColor {
        switch status {
        case "…": return ReviewStyle.neutralFill
        case "!": return ReviewStyle.improvement
        case "II": return ReviewStyle.neutralFill
        case "e", "0": return ReviewStyle.success
        default: return ReviewStyle.correction
        }
    }
    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: (bounds.height - 2) / 2, yRadius: (bounds.height - 2) / 2)
        fill.setFill(); path.fill()
        NSColor.white.withAlphaComponent(0.9).setStroke(); path.lineWidth = 1.5; path.stroke()
    }
    private func refresh() {
        let checking = status == "…", clean = status == "e" || status == "0"
        if checking { spinner.startAnimation(nil) } else { spinner.stopAnimation(nil) }
        icon.isHidden = !clean
        icon.image = NSImage(systemSymbolName: "checkmark", accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 10, weight: .bold))
        icon.contentTintColor = .white
        label.isHidden = checking || clean
        label.stringValue = status == "!" ? "!" : status
        label.textColor = status == "II" ? .secondaryLabelColor : .white
        let text: String
        if checking { text = L.t("Entrelinha, revisando", "Entrelinha, checking") }
        else if status == "!" { text = L.t("Entrelinha, erro na revisão. Abrir detalhes", "Entrelinha, check failed. Open details") }
        else if clean { text = L.t("Entrelinha, nenhum problema", "Entrelinha, no issues") }
        else { text = L.t("Entrelinha, \(status) problemas. Abrir sugestões", "Entrelinha, \(status) issues. Open suggestions") }
        setAccessibilityLabel(text)
        needsDisplay = true
    }
}
private final class ActionButton: NSButton {
    var execute: (() -> Void)?
    @objc func invoke() { execute?() }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
// Pill shown next to a selection: fixes the selection when it holds corrections, otherwise rewrites it.
private final class SelectionButton: NSButton {
    var onClick: (() -> Void)?
    private let icon = ReviewStyle.symbol("sparkles", size: 11, color: .controlAccentColor)
    private let label = NSTextField(labelWithString: L.t("Reescrever", "Rewrite"))
    private let row = NSStackView()
    private(set) var preferredSize = NSSize(width: 100, height: 26)
    override init(frame: NSRect) {
        super.init(frame: frame)
        isBordered = false; title = ""
        label.font = .systemFont(ofSize: 12, weight: .semibold)
        row.orientation = .horizontal; row.spacing = 5; row.alignment = .centerY
        row.addArrangedSubview(icon); row.addArrangedSubview(label)
        row.translatesAutoresizingMaskIntoConstraints = false; addSubview(row)
        NSLayoutConstraint.activate([row.centerXAnchor.constraint(equalTo: centerXAnchor), row.centerYAnchor.constraint(equalTo: centerYAnchor)])
        configure(fixCount: 0)
    }
    required init?(coder: NSCoder) { nil }
    func configure(fixCount: Int) {
        let fixing = fixCount > 0
        label.stringValue = fixing ? L.t("Corrigir (\(fixCount))", "Fix (\(fixCount))") : L.t("Reescrever", "Rewrite")
        icon.image = NSImage(systemSymbolName: fixing ? "text.badge.checkmark" : "sparkles", accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 11, weight: .semibold))
        icon.contentTintColor = .controlAccentColor
        setAccessibilityLabel(fixing ? L.t("Corrigir seleção", "Fix selection") : L.t("Reescrever seleção", "Rewrite selection"))
        row.layoutSubtreeIfNeeded()
        preferredSize = NSSize(width: ceil(row.fittingSize.width) + 20, height: 26)
    }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) { onClick?() }
    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: bounds.height / 2, yRadius: bounds.height / 2)
        ReviewStyle.panel.setFill(); path.fill()
        ReviewStyle.edge.setStroke(); path.lineWidth = 1; path.stroke()
    }
}
private struct UnderlineSpot: Equatable {
    let frame: NSRect
    let issue: ReviewIssue
}
private final class FlippedView: NSView { override var isFlipped: Bool { true } }
// Contextual popover: nonactivating so clicks do not pull focus out of the target editor.
private final class PopoverPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}
enum ReviewState: String {
    case paused, waiting, permission, unsupported, long, reviewing, ready, error, stale
}
enum CardTab: String {
    case correction, improvement, rewrite, selection
}
enum RewritesState {
    case idle, loading, ready, failed, unavailable
}

final class NativeReview: NSObject {
    static let shared = NativeReview()
    static let validatedApps = ["com.apple.TextEdit", "com.apple.Notes", "com.tinyspeck.slackmacgap"]
    // Known writing apps; the ones installed show up in Settings, off until the user turns them on.
    static let knownApps = [
        "at.studio.AsideBrowser", "net.whatsapp.WhatsApp", "me.paolino.fastsapp",
        "com.hnc.Discord", "ru.keepcoder.Telegram", "desktop.WhatsApp",
        "com.apple.MobileSMS", "com.apple.mail", "com.apple.Notes", "com.apple.TextEdit", "com.apple.iWork.Pages",
        "com.microsoft.Word", "com.microsoft.Outlook", "com.microsoft.teams2", "com.readdle.smartemail-Mac",
        "com.superhuman.electron", "notion.id", "md.obsidian", "com.linear", "net.shinyfrog.bear",
        "com.agiletortoise.Drafts-OSX", "com.ulyssesapp.mac", "pro.writer.mac", "com.openai.chat",
        "com.anthropic.claudefordesktop", "com.apple.Safari", "com.google.Chrome", "company.thebrowser.Browser"
    ]
    var appList: AppList {
        AppList(validated: Self.validatedApps, detected: Self.knownApps,
                added: UserDefaults.standard.stringArray(forKey: "review.addedApps") ?? [],
                disabled: Set(UserDefaults.standard.stringArray(forKey: "review.disabledApps") ?? []),
                enabled: Set(UserDefaults.standard.stringArray(forKey: "review.enabledApps") ?? []))
    }
    private func store(_ list: AppList) {
        UserDefaults.standard.set(list.added, forKey: "review.addedApps")
        UserDefaults.standard.set(list.disabled.sorted(), forKey: "review.disabledApps")
        UserDefaults.standard.set(list.enabled.sorted(), forKey: "review.enabledApps")
        if let front = NSWorkspace.shared.frontmostApplication?.bundleIdentifier, !list.allows(front), field != nil {
            invalidate(); field = nil; text = ""; attempted = ""; setState(.waiting)
        }
    }
    func addApp(_ bundle: String) { var list = appList; list.add(bundle); store(list) }
    func removeApp(_ bundle: String) { var list = appList; list.remove(bundle); store(list) }
    private var enabled = false
    private var timer: Timer?
    private var field: AXUIElement?
    private var pid: pid_t = 0
    private var fieldBundle: String?
    private var text = ""
    private var stableSince = Date()
    private var attempted = ""
    private var revision = UUID()
    private var client: ReviewEngine?
    private var response: ReviewResponse?
    private var resolved: [ResolvedSuggestion] = []
    // On-device spelling, grammar and rules, shown before the AI answers.
    private var local: [ResolvedSuggestion] = []
    private var ruleSuggestions: [ResolvedSuggestion] = []
    private var spellingSuggestions: [ResolvedSuggestion] = []
    private var languageToolSuggestions: [ResolvedSuggestion] = []
    private var languageToolClient: LanguageToolClient?
    private var languageToolText = ""
    private var localChecked = ""
    private var rewrites: [RewriteOption] = []
    private var rewritesState = RewritesState.idle
    private var rewriteClient: ReviewEngine?
    // Part of the text the Rewrite tab works on; nil means the whole text.
    private var rewriteRange: NSRange?
    private var selection: NSRange?
    private var selectionPanel: NSPanel?
    private let spellTag = NSSpellChecker.uniqueSpellDocumentTag()
    // Seconds from the text settling to local and AI underlines, for diagnostics.
    private var localSeconds: Double?
    private var aiSeconds: Double?
    private var ignoreList = IgnoreList(keys: UserDefaults.standard.stringArray(forKey: "review.ignoredKeys") ?? [])
    var ignoredCount: Int { ignoreList.storage.count }
    func clearIgnored() {
        ignoreList = IgnoreList()
        UserDefaults.standard.removeObject(forKey: "review.ignoredKeys")
        if response != nil { renderUnderlines() }
    }
    private var underlineWindows: [NSPanel] = []
    private var underlineLayout: [UnderlineSpot] = []
    private var popoverSeconds: Double?
    private var spelling: [ReviewIssue] = []
    private var acceptedAt: Date?
    #if DEBUG
    // Test hook: clicks the first underline once it appears, since shells cannot post real clicks.
    var autoAccept = false
    var autoOpenPopover = false
    // Test hook: opens the selection card once the pill shows, then applies it with `autoAccept`.
    var autoSelectionFix = false
    #endif
    private var cardKeyMonitor: Any?
    private var badge: PassivePanel?
    private var badgeButton: BadgeButton?
    private var suggestions: NSPanel?
    private(set) var state = ReviewState.paused
    private var pausedUntil: Date?
    var isPaused: Bool { pausedUntil.map { $0 > Date() } ?? false }
    private var undoEntry: (AXUIElement, pid_t, String, String, NSRange, String)?
    private var currentIssue: ReviewIssue?
    private var popoverTab = CardTab.correction

    func start() {
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in self?.poll() }
        cardKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            return self.handleCardKey(event)
        }
    }
    private func handleCardKey(_ event: NSEvent) -> NSEvent? {
        guard suggestions?.isVisible == true, suggestions?.isKeyWindow == true else { return event }
        let issues = visibleResponse()?.issues ?? []
        let pool = popoverTab == .improvement ? issues.filter { $0.category == .improvement } : issues.filter { $0.category == .correction }
        // A focused button keeps its own Return/Space handling.
        if suggestions?.firstResponder is NSButton, event.keyCode == 36 { return event }
        switch event.keyCode {
        case 36:
            // Return runs the visible primary action only: the selection fix, or the shown issue.
            switch popoverTab {
            case .selection:
                guard let range = rewriteRange, let fix = selectionFix(), fix.range == range else { return event }
                replace(range, with: fix.text)
            case .rewrite:
                return event
            default:
                guard let issue = currentIssue ?? pool.first else { return event }
                applyIssue(issue)
            }
            return nil
        case 53:
            suggestions?.orderOut(nil); hoverOpened = false
            return nil
        case 123:
            step(pool: pool, delta: -1); return nil
        case 124:
            step(pool: pool, delta: 1); return nil
        case 0 where event.modifierFlags.contains(.command) && event.modifierFlags.contains(.shift):
            let corrections = visibleSuggestions().filter { $0.issue.category == .correction }
            let applied = LocalSuggestions.applying(corrections, to: text, within: nil)
            if applied.applied > 0 { replace(NSRange(location: 0, length: (text as NSString).length), with: applied.text) }
            return nil
        default:
            return event
        }
    }
    func setEnabled(_ value: Bool) {
        enabled = value
        pausedUntil = value ? pausedUntil : nil
        UserDefaults.standard.set(value, forKey: "review.enabled")
        invalidate(); field = nil; text = ""; attempted = ""
        setState(value ? .waiting : .paused)
    }
    func pause(for seconds: TimeInterval) {
        pausedUntil = Date().addingTimeInterval(seconds)
        invalidate(); setState(.paused)
        showBadge(title: "II")
    }
    func pauseUntilTomorrow() {
        let tomorrow = Calendar.current.startOfDay(for: Date().addingTimeInterval(86_400))
        pause(for: max(60, tomorrow.timeIntervalSinceNow))
    }
    func resume() {
        pausedUntil = nil
        setState(enabled ? .waiting : .paused)
        if field != nil { showBadge(title: "e") }
        attempted = ""
        NotificationCenter.default.post(name: .reviewStateChanged, object: nil)
    }
    // A field from an app left behind can linger for one poll; only act on the app in front, unpaused.
    private var shortcutTargetReady: Bool {
        guard enabled, !isPaused, field != nil, let bundle = NSWorkspace.shared.frontmostApplication?.bundleIdentifier else { return false }
        return appList.allows(bundle)
    }
    func openCardFromShortcut() {
        guard shortcutTargetReady else { return }
        if selectionFix() != nil { selectionAction(); return }
        hoverOpened = false
        showPopover(issue: nil)
    }
    func rewriteFromShortcut() {
        guard shortcutTargetReady else { return }
        if rewriteRange != selection { rewriteClient?.cancel(); rewriteClient = nil; rewrites = []; rewritesState = .idle }
        rewriteRange = selection
        popoverTab = .rewrite; currentIssue = nil; hoverOpened = false
        showPopover(issue: nil)
    }
    func togglePauseFromShortcut() {
        if isPaused { resume() }
        else if enabled { pause(for: 3_600) }
        else { setEnabled(true) }
        NotificationCenter.default.post(name: .reviewStateChanged, object: nil)
    }
    func isAppEnabled(_ bundle: String) -> Bool { appList.allows(bundle) }
    func setAppEnabled(_ bundle: String, _ enabled: Bool) {
        var list = appList; list.setEnabled(bundle, enabled); store(list)
    }
    var isEnabled: Bool { enabled }
    var diagnostics: [String: Any] {
        var values: [String: Any] = ["issues": response?.issues.count ?? 0, "local": local.count, "rewrites": rewrites.count,
                                     "underlineCount": underlineWindows.count]
        if let localSeconds { values["localSeconds"] = (localSeconds * 100).rounded() / 100 }
        if let aiSeconds { values["aiSeconds"] = (aiSeconds * 100).rounded() / 100 }
        if let popoverSeconds { values["popoverSeconds"] = (popoverSeconds * 1000).rounded() / 1000 }
        values["popoverVisible"] = suggestions?.isVisible == true
        return values
    }
    private func setState(_ value: ReviewState) {
        if state != value { Trace.log("state \(state) -> \(value)"); state = value; NotificationCenter.default.post(name: .reviewStateChanged, object: nil) }
    }
    private func invalidate() {
        revision = UUID(); client?.cancel(); client = nil; response = nil; resolved = []
        languageToolClient?.cancel(); languageToolClient = nil; languageToolSuggestions = []; languageToolText = ""
        local = []; localChecked = ""; localSeconds = nil; aiSeconds = nil
        rewriteClient?.cancel(); rewriteClient = nil; rewrites = []; rewritesState = .idle; rewriteRange = nil
        selection = nil; selectionPanel?.orderOut(nil)
        currentIssue = nil
        underlineWindows.forEach { $0.orderOut(nil) }; underlineWindows.removeAll(); underlineLayout = []
        badge?.orderOut(nil)
        suggestions?.orderOut(nil)
    }
    private var geometryRequested: Set<pid_t> = []
    // Electron/Chromium only builds per-character text geometry (needed by AXBoundsForRange)
    // when an assistive app asks for it; native apps ignore this attribute.
    private func exposeTextGeometry(_ pid: pid_t) {
        guard geometryRequested.insert(pid).inserted else { return }
        let result = AXUIElementSetAttributeValue(AXUIElementCreateApplication(pid), "AXManualAccessibility" as CFString, kCFBooleanTrue)
        Trace.log("manualAccessibility pid=\(pid) result=\(result.rawValue)")
    }
    private func focused(in pid: pid_t) -> AXUIElement? {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.2)
        guard let ref = attribute(app, kAXFocusedUIElementAttribute), CFGetTypeID(ref) == AXUIElementGetTypeID() else { return nil }
        return unsafeBitCast(ref, to: AXUIElement.self)
    }
    private func poll() {
        guard enabled else { return }
        if isPaused { setState(.paused); return }
        guard PermissionMonitor.shared.trusted else { invalidate(); setState(.permission); return }
        guard let front = NSWorkspace.shared.frontmostApplication,
              let bundle = front.bundleIdentifier, appList.allows(bundle) else {
            // Do not read another app's tree or retain its text after leaving supported apps.
            if field != nil { invalidate(); field = nil; text = ""; attempted = "" }
            setState(.waiting); return
        }
        exposeTextGeometry(front.processIdentifier)
        guard let current = focused(in: front.processIdentifier),
              let role = attribute(current, kAXRoleAttribute) as? String,
              [kAXTextFieldRole, kAXTextAreaRole, kAXComboBoxRole].contains(role),
              (attribute(current, kAXSubroleAttribute) as? String) != kAXSecureTextFieldSubrole,
              (attribute(current, "AXProtectedContent") as? Bool) != true,
              let currentText = attribute(current, kAXValueAttribute) as? String else {
            invalidate(); field = nil; text = ""; attempted = ""; setState(.unsupported); return
        }
        // Never send unbounded editors or composition-in-progress.
        if let marked = attribute(current, "AXMarkedTextRange"), CFGetTypeID(marked) == AXValueGetTypeID() {
            var range = CFRange(); AXValueGetValue(unsafeBitCast(marked, to: AXValue.self), .cfRange, &range)
            if range.length > 0 {
                Trace.log("marked text location=\(range.location) length=\(range.length)")
                invalidate(); stableSince = Date(); return
            }
        }
        guard currentText.utf16.count <= 4000 else { invalidate(); setState(.long); return }
        let changedField = field.map { !CFEqual($0, current) } ?? true
        if changedField || currentText != text {
            if changedField { Trace.log("focus bundle=\(bundle) role=\(role) subrole=\(attribute(current, kAXSubroleAttribute) as? String ?? "-") length=\(currentText.utf16.count)") }
            invalidate(); field = current; pid = front.processIdentifier; fieldBundle = bundle; text = currentText; runCache = nil
            stableSince = Date(); attempted = ""; setState(.waiting)
        }
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        updateSelection()
        if localChecked != text, Date().timeIntervalSince(stableSince) > 0.3 { checkLocally() }
        let decision = ReviewScheduler.next(
            hasResponse: response != nil,
            requestInFlight: client != nil,
            attemptedCurrentText: attempted == text,
            hasLocal: !visibleSuggestions().isEmpty,
            stableSeconds: Date().timeIntervalSince(stableSince))
        switch decision {
        case .render: renderUnderlines()
        case .showBadge: showBadge(title: client != nil ? "…" : (state == .error ? "!" : "e"))
        case .wait: break
        case .analyze: analyze()
        }
    }
    private func analyze() {
        let original = text, version = revision
        attempted = original
        guard let request = makeClient() else {
            Trace.log("engine none length=\(original.utf16.count)")
            setState(.ready); renderUnderlines(); return
        }
        client = request; setState(.reviewing)
        if visibleSuggestions().isEmpty { showBadge(title: "…") }
        let language = L.language
        let flagged = Array(Set(local.filter(\.tentative).map(\.original))).sorted()
        DispatchQueue.global(qos: .userInitiated).async {
            let result = Result { try request.review(original, language: language, part: .issues, flagged: flagged) }
            DispatchQueue.main.async {
                guard self.enabled, self.revision == version, self.text == original else { return }
                self.client = nil
                switch result {
                case .success(let response):
                    self.response = response
                    self.resolved = LocalSuggestions.merge(local: self.local, remote: response.resolve(in: original))
                    self.aiSeconds = Date().timeIntervalSince(self.stableSince)
                    self.setState(.ready)
                    self.renderUnderlines()
                case .failure: self.setState(.error); self.showBadge(title: "!")
                }
                // An open selection card may show tentative guesses the AI just confirmed or replaced.
                if self.suggestions?.isVisible == true, self.popoverTab == .selection, self.acceptedAt == nil { self.showPopover(issue: nil) }
            }
        }
    }
    private var engineKind: EngineKind { Self.resolvedEngine }
    private func makeClient() -> ReviewEngine? { Self.makeEngine() }
    static var resolvedEngine: EngineKind {
        let executable = UserDefaults.standard.string(forKey: "opencode.executable") ?? OpenCodeLocator.defaultPath()
        return EngineChoice.resolve(saved: EngineSelection.saved,
                                    openCodeInstalled: FileManager.default.isExecutableFile(atPath: executable),
                                    appleAvailable: AppleIntelligenceReview.isAvailable)
    }
    static func makeEngine() -> ReviewEngine? {
        switch resolvedEngine {
        case .opencode:
            let executable = UserDefaults.standard.string(forKey: "opencode.executable") ?? OpenCodeLocator.defaultPath()
            let model = UserDefaults.standard.string(forKey: "opencode.model") ?? OpenCodeDefaults.model
            return OpenCodeReview(executable: executable, model: model)
        case .apple:
            return AppleIntelligenceReview()
        case .openai:
            guard let value = UserDefaults.standard.string(forKey: "openai.baseURL"),
                  let url = URL(string: value),
                  let model = UserDefaults.standard.string(forKey: "openai.model"), !model.isEmpty else { return nil }
            return try? OpenAICompatibleReview(baseURL: url, model: model, apiKey: Keychain.read(host: url.host ?? ""))
        case .none:
            return nil
        }
    }
    private func checkLocally() {
        localChecked = text
        let disabledRules = Set(UserDefaults.standard.stringArray(forKey: "rules.disabled") ?? [])
        ruleSuggestions = LocalSuggestions.fromRules(RuleEngine(disabled: disabledRules).check(text), in: text)
        spelling = []
        spellingSuggestions = spellingAndGrammar(text)
        rebuildLocal()
        checkLanguageTool(text)
        localSeconds = Date().timeIntervalSince(stableSince)
        renderUnderlines()
    }
    // Rules first, then LanguageTool, then the macOS dictionary guesses, then AI.
    private func rebuildLocal() {
        var merged = LocalSuggestions.merge(local: ruleSuggestions, remote: [])
        if !languageToolSuggestions.isEmpty {
            merged = LocalSuggestions.merge(local: merged + languageToolSuggestions, remote: [])
        }
        merged = LocalSuggestions.merge(local: merged + spellingSuggestions, remote: [])
        local = merged
        resolved = LocalSuggestions.merge(local: local, remote: response?.resolve(in: text) ?? [])
    }
    private func checkLanguageTool(_ source: String) {
        guard UserDefaults.standard.bool(forKey: "languagetool.enabled"), languageToolText != source else { return }
        let value = UserDefaults.standard.string(forKey: "languagetool.url") ?? "http://localhost:8081"
        guard let url = URL(string: value), let client = LanguageToolClient(baseURL: url) else { return }
        languageToolText = source
        languageToolClient?.cancel(); languageToolClient = client
        let version = revision
        DispatchQueue.global(qos: .userInitiated).async {
            let found = (try? client.check(source)) ?? []
            DispatchQueue.main.async {
                guard self.revision == version, self.text == source else { return }
                self.languageToolClient = nil
                self.languageToolSuggestions = found
                Trace.log("languagetool count=\(found.count)")
                self.rebuildLocal()
                self.renderUnderlines()
            }
        }
    }
    // macOS spelling and grammar checker: on device, no network.
    private func spellingAndGrammar(_ text: String) -> [ResolvedSuggestion] {
        let checker = NSSpellChecker.shared
        let ns = text as NSString
        let types = NSTextCheckingResult.CheckingType.spelling.rawValue | NSTextCheckingResult.CheckingType.grammar.rawValue
        let results = checker.check(text, range: NSRange(location: 0, length: ns.length), types: types, options: nil,
                                    inSpellDocumentWithTag: spellTag, orthography: nil, wordCount: nil)
        var found: [ResolvedSuggestion] = []
        for result in results {
            let language = result.orthography?.dominantLanguage ?? checker.language()
            if result.resultType == .spelling {
                let word = ns.substring(with: result.range)
                guard !dictionary.contains(word) else { continue }
                // Only `correction` is confident; the first of `guesses` is often a different word
                // ("wong" gives "song" before "wrong"), so it stays tentative until the AI answers.
                let confident = checker.correction(forWordRange: result.range, in: text, language: language, inSpellDocumentWithTag: spellTag)
                guard let guess = confident ?? checker.guesses(forWordRange: result.range, in: text, language: language, inSpellDocumentWithTag: spellTag)?.first,
                      let suggestion = LocalSuggestions.make(range: result.range, replacement: guess, explanation: L.t("Palavra fora do dicionário.", "Not in the dictionary."),
                                                             in: text, tentative: confident == nil)
                else { continue }
                found.append(suggestion); spelling.append(suggestion.issue)
            } else if result.resultType == .grammar {
                for detail in result.grammarDetails ?? [] {
                    guard let inner = (detail["NSGrammarRange"] as? NSValue)?.rangeValue,
                          let correction = (detail["NSGrammarCorrections"] as? [String])?.first else { continue }
                    let range = NSRange(location: result.range.location + inner.location, length: inner.length)
                    let why = detail["NSGrammarUserDescription"] as? String ?? L.t("Gramática", "Grammar")
                    if let suggestion = LocalSuggestions.make(range: range, replacement: correction, explanation: why, in: text) { found.append(suggestion) }
                }
            }
        }
        return found
    }
    private var dictionary: PersonalDictionary {
        PersonalDictionary(words: UserDefaults.standard.stringArray(forKey: "dictionary.words") ?? [])
    }
    private func requestRewrites() {
        guard rewritesState != .loading, rewritesState != .ready, !text.isEmpty else { return }
        let full = text, version = revision, language = L.language
        let target = rewriteRange.flatMap { NSMaxRange($0) <= (full as NSString).length ? $0 : nil }
        let original = target.map { (full as NSString).substring(with: $0) } ?? full
        let key = rewriteRange
        guard let request = makeClient() else {
            rewritesState = .unavailable
            if suggestions?.isVisible == true, popoverTab == .rewrite { showPopover(issue: nil) }
            return
        }
        rewriteClient = request; rewritesState = .loading
        DispatchQueue.global(qos: .userInitiated).async {
            let result = Result { try request.review(original, language: language, part: .rewrites) }
            DispatchQueue.main.async {
                guard self.revision == version, self.text == full, self.rewriteRange == key else { return }
                self.rewriteClient = nil
                switch result {
                case .success(let response): self.rewrites = response.rewrites; self.rewritesState = .ready
                case .failure: self.rewritesState = .failed
                }
                if self.suggestions?.isVisible == true, self.popoverTab == .rewrite { self.showPopover(issue: nil) }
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
    private var lastBoundsFailure = ""
    private var lastUnderlineTrace = ""
    private func bounds(_ range: NSRange) -> CGRect? {
        guard let field else { return nil }
        if let rect = axBounds(field, range) { return cocoaRect(rect) }
        // Chromium/Electron editors return an empty rect for the editor itself, but measure
        // ranges on their AXStaticText runs. Map the range onto those runs.
        for run in textRuns() {
            let overlap = NSIntersectionRange(range, run.range)
            guard overlap.length > 0 else { continue }
            if let rect = axBounds(run.element, NSRange(location: overlap.location - run.range.location, length: overlap.length)) {
                return cocoaRect(rect)
            }
            runCache = nil  // Run elements went stale (editor re-rendered); rebuild next time.
        }
        return nil
    }
    private func axBounds(_ element: AXUIElement, _ range: NSRange) -> CGRect? {
        guard let parameter = rangeValue(range) else { return nil }
        var ref: CFTypeRef?
        let error = AXUIElementCopyParameterizedAttributeValue(element, kAXBoundsForRangeParameterizedAttribute as CFString, parameter, &ref)
        var rect = CGRect.zero
        guard error == .success, let ref, CFGetTypeID(ref) == AXValueGetTypeID(),
              AXValueGetValue(unsafeBitCast(ref, to: AXValue.self), .cgRect, &rect), rect.width > 0, rect.height > 0 else {
            let failure = "bounds error=\(error.rawValue) rect=\(rect)"
            if failure != lastBoundsFailure { lastBoundsFailure = failure; Trace.log(failure) }
            return nil
        }
        return rect
    }
    private struct TextRun { let element: AXUIElement; let range: NSRange }
    private var runCache: (text: String, runs: [TextRun])?
    // Static text descendants of the field, each located in the field's value by order of appearance.
    private func textRuns() -> [TextRun] {
        if let cache = runCache, cache.text == text { return cache.runs }
        guard let field else { return [] }
        var leaves: [AXUIElement] = []
        func walk(_ element: AXUIElement, depth: Int) {
            guard depth < 12, leaves.count < 400 else { return }
            if attribute(element, kAXRoleAttribute) as? String == kAXStaticTextRole { leaves.append(element); return }
            for child in (attribute(element, kAXChildrenAttribute) as? [AXUIElement]) ?? [] { walk(child, depth: depth + 1) }
        }
        walk(field, depth: 0)
        let value = text as NSString
        var cursor = 0, runs: [TextRun] = []
        for leaf in leaves {
            guard let piece = attribute(leaf, kAXValueAttribute) as? String, !piece.isEmpty else { continue }
            let found = value.range(of: piece, options: [], range: NSRange(location: cursor, length: value.length - cursor))
            guard found.location != NSNotFound else { continue }
            runs.append(TextRun(element: leaf, range: found)); cursor = NSMaxRange(found)
        }
        Trace.log("textRuns leaves=\(leaves.count) mapped=\(runs.count)")
        runCache = (text, runs)
        return runs
    }
    private func showBadge(title: String) {
        guard let rect = fieldRect() else { return }
        if badge == nil {
            let panel = PassivePanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            panel.level = .floating; panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = true
            panel.hidesOnDeactivate = false
            let button = BadgeButton(frame: NSRect(x: 0, y: 0, width: 44, height: BadgeButton.height))
            button.target = self; button.action = #selector(showSuggestions)
            button.onDragEnd = { [weak self] origin in self?.storeBadgeOffset(origin) }
            panel.contentView = button; badge = panel; badgeButton = button
        }
        badgeButton?.status = title
        let width = badgeButton?.preferredWidth ?? 44
        let frame = badgeFrame(field: rect, width: width)
        if badge?.frame != frame { badge?.setFrame(frame, display: true); badge?.invalidateShadow() }
        badge?.orderFrontRegardless()
    }
    // Default spot: right after the last character, on its line, so the badge stays next to the text.
    // Falls back to the field's bottom-right corner when the text position is unknown.
    private func defaultBadgeOrigin(field rect: CGRect, width: CGFloat) -> NSPoint {
        let height = BadgeButton.height
        if let end = textEndRect() {
            let x = min(end.maxX + 10, rect.maxX - width - 2)
            return NSPoint(x: max(x, rect.minX), y: end.midY - height / 2)
        }
        let inside = rect.height >= height + 8
        return NSPoint(x: rect.maxX - width - (inside ? 4 : 0), y: inside ? rect.minY + 4 : rect.minY - height - 4)
    }
    private var endCache: (text: String, field: CGRect?, rect: CGRect)?
    private func textEndRect() -> CGRect? {
        let container = fieldRect()
        if let cache = endCache, cache.text == text, cache.field == container { return cache.rect }
        let value = text as NSString
        var end = value.length
        while end > 0, let scalar = UnicodeScalar(value.character(at: end - 1)), CharacterSet.whitespacesAndNewlines.contains(scalar) { end -= 1 }
        guard end > 0, let rect = bounds(value.rangeOfComposedCharacterSequence(at: end - 1)) else { return nil }
        endCache = (text, container, rect)
        return rect
    }
    private func badgeFrame(field rect: CGRect, width: CGFloat) -> NSRect {
        var origin = defaultBadgeOrigin(field: rect, width: width)
        if let bundle = fieldBundle, let offset = UserDefaults.standard.array(forKey: "badge.offset." + bundle) as? [Double], offset.count == 2 {
            origin.x += offset[0]; origin.y += offset[1]
        }
        var frame = NSRect(origin: origin, size: NSSize(width: width, height: BadgeButton.height))
        if let screen = NSScreen.screens.first(where: { $0.frame.intersects(rect) }) {
            let visible = screen.visibleFrame
            frame.origin.x = min(max(frame.minX, visible.minX), visible.maxX - frame.width)
            frame.origin.y = min(max(frame.minY, visible.minY), visible.maxY - frame.height)
        }
        return frame
    }
    // Remembers where the user dropped the badge, per app, relative to the field.
    private func storeBadgeOffset(_ origin: NSPoint) {
        guard let bundle = fieldBundle, let rect = fieldRect() else { return }
        let base = defaultBadgeOrigin(field: rect, width: badgeButton?.preferredWidth ?? 44)
        UserDefaults.standard.set([Double(origin.x - base.x), Double(origin.y - base.y)], forKey: "badge.offset." + bundle)
    }
    private func visibleSuggestions() -> [ResolvedSuggestion] {
        let words = dictionary
        let clarity = UserDefaults.standard.bool(forKey: "clarity.enabled")
        return resolved.filter {
            (clarity || $0.issue.category != .improvement) && !ignoreList.contains($0, in: text) && !words.filters($0.issue)
        }
    }
    private func visibleResponse() -> ReviewResponse? {
        guard response != nil || !resolved.isEmpty else { return nil }
        return ReviewResponse(issues: visibleSuggestions().map(\.issue), rewrites: rewrites)
    }
    private func range(for issue: ReviewIssue) -> NSRange? {
        if let hit = resolved.first(where: { $0.issue == issue }) { return hit.range }
        let fallback = (text as NSString).range(of: issue.original)
        return fallback.location == NSNotFound ? nil : fallback
    }
    private func renderUnderlines() {
        let suggestions = visibleSuggestions()
        // While the AI pass runs, show the local count if there is one; the spinner only when nothing is known yet.
        showBadge(title: suggestions.isEmpty ? (client != nil ? "…" : "e") : "\(suggestions.count)")
        let layout = underlineSpots(for: suggestions)
        let signature = "underlines local=\(local.count) suggestions=\(suggestions.count) spots=\(layout.count) length=\(text.utf16.count) field=\(fieldRect().map { "\($0)" } ?? "nil") frames=\(layout.map { "\($0.frame)" })"
        if signature != lastUnderlineTrace { lastUnderlineTrace = signature; Trace.log(signature) }
        // Polling re-renders every 0.5 s; recreating unchanged windows drops clicks that land mid-swap.
        guard layout != underlineLayout else { return }
        underlineWindows.forEach { $0.orderOut(nil) }; underlineWindows.removeAll()
        underlineLayout = layout
        for spot in layout {
            let issue = spot.issue
            let panel = PassivePanel(contentRect: spot.frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            panel.level = .floating; panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = false; panel.hidesOnDeactivate = false
            let button = UnderlineButton(title: "", target: self, action: #selector(selectUnderline(_:)))
            button.isBordered = false
            button.category = issue.category
            button.issue = issue
            button.onHover = { [weak self] sender in self?.hoverUnderline(sender) }
            button.setAccessibilityLabel(issue.original + ": " + issue.explanation)
            panel.contentView = button; panel.orderFrontRegardless(); underlineWindows.append(panel)
        }
        #if DEBUG
        if autoOpenPopover, let first = underlineWindows.first?.contentView as? UnderlineButton {
            autoOpenPopover = false
            DispatchQueue.main.async { first.performClick(nil) }
            if autoAccept {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
                    guard let self, let issue = self.currentIssue else { return }
                    Trace.log("auto-accept category=\(issue.category.rawValue)"); self.applyIssue(issue)
                }
            }
        }
        #endif
        NotificationCenter.default.post(name: .reviewStateChanged, object: nil)
    }
    private func underlineSpots(for suggestions: [ResolvedSuggestion]) -> [UnderlineSpot] {
        guard let clipping = fieldRect() else { return [] }
        var spots: [UnderlineSpot] = []
        for suggestion in suggestions {
            let range = suggestion.range
            // Map composed characters independently to avoid drawing across line wraps.
            var cursor = range.location, lines: [CGRect] = []
            while cursor < NSMaxRange(range), cursor - range.location < 160 {
                let composed = (text as NSString).rangeOfComposedCharacterSequence(at: cursor)
                let measured = bounds(composed)
                if let rect = measured, !rect.intersects(clipping) { Trace.log("bounds outside rect=\(rect) clip=\(clipping)") }
                if let rect = measured, rect.intersects(clipping) {
                    if let index = lines.firstIndex(where: { abs($0.minY - rect.minY) < 3 }) { lines[index] = lines[index].union(rect) }
                    else { lines.append(rect) }
                }
                cursor = NSMaxRange(composed)
            }
            for line in lines {
                let clipped = line.intersection(clipping)
                guard !clipped.isEmpty else { continue }
                spots.append(UnderlineSpot(frame: NSRect(x: clipped.minX, y: clipped.minY - 3, width: max(6, clipped.width), height: 7), issue: suggestion.issue))
            }
        }
        return spots
    }
    @objc func showSuggestions() {
        hoverOpened = false
        if selectionFix() != nil { selectionAction(); return }
        showPopover(issue: nil)
    }

    // Hover opens the card like a tooltip; it closes once the pointer leaves both the word and the card.
    // A click pins it open until the next action.
    private var hoverOpened = false
    private var hoverTimer: Timer?
    private func hoverUnderline(_ sender: UnderlineButton) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
            guard let self, let window = sender.window, window.isVisible,
                  window.frame.insetBy(dx: -2, dy: -4).contains(NSEvent.mouseLocation) else { return }
            if self.suggestions?.isVisible == true, self.currentIssue == sender.issue { return }
            if self.suggestions?.isVisible == true, !self.hoverOpened { return }
            self.open(sender, pinned: false)
        }
    }
    private func watchHover() {
        hoverTimer?.invalidate()
        var outside = 0
        hoverTimer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] timer in
            guard let self, self.hoverOpened, let card = self.suggestions, card.isVisible else { timer.invalidate(); return }
            let mouse = NSEvent.mouseLocation
            let overCard = card.frame.insetBy(dx: -8, dy: -8).contains(mouse)
            let overWord = self.underlineWindows.contains { $0.frame.insetBy(dx: -2, dy: -6).contains(mouse) }
            outside = overCard || overWord ? 0 : outside + 1
            if outside >= 3 { card.orderOut(nil); self.hoverOpened = false; timer.invalidate() }
        }
    }
    private func open(_ sender: UnderlineButton, pinned: Bool) {
        guard let issue = sender.issue else { return }
        currentIssue = issue; popoverTab = issue.category == .improvement ? .improvement : .correction
        showPopover(issue: issue)
        hoverOpened = !pinned
        if !pinned { watchHover() }
    }
    @objc private func selectUnderline(_ sender: UnderlineButton) {
        open(sender, pinned: true)
    }

    // Contextual popover anchored to the highlighted range, per the approved preview direction.
    private func showPopover(issue: ReviewIssue?) {
        guard field != nil else { return }
        let started = Date()
        defer { popoverSeconds = Date().timeIntervalSince(started); NotificationCenter.default.post(name: .reviewStateChanged, object: nil) }
        if let issue { currentIssue = issue; popoverTab = issue.category == .improvement ? .improvement : .correction }
        if let old = suggestions { old.orderOut(nil) }
        acceptedAt = nil; toast?.orderOut(nil)
        if popoverTab == .rewrite { requestRewrites() }
        let width: CGFloat = 420
        let (card, measured, selected) = makeCard(result: visibleResponse(), tab: popoverTab, current: currentIssue, undoAvailable: undoEntry != nil)
        currentIssue = selected

        let panel = PopoverPanel(contentRect: NSRect(x: 0, y: 0, width: width, height: 140), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .floating; panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = true
        panel.hidesOnDeactivate = false; panel.isMovableByWindowBackground = false
        panel.contentView = card
        card.layoutSubtreeIfNeeded()
        panel.setContentSize(NSSize(width: width, height: max(measured, card.fittingSize.height)))
        let selectionAnchor = popoverTab == .rewrite || popoverTab == .selection
            ? rewriteRange.flatMap { bounds($0) ?? bounds(NSRange(location: $0.location, length: 1)) } : nil
        let anchor = selectionAnchor ?? currentIssue.flatMap { anchorRect(for: $0) } ?? fieldRect()
        if let anchor { place(panel, above: anchor) } else { panel.center() }
        suggestions = panel
        panel.orderFrontRegardless()
        panel.invalidateShadow()
    }
    // Builds the contextual card from a review result so it can also be rendered for visual evidence.
    private func makeCard(result: ReviewResponse?, tab kind: CardTab, current: ReviewIssue?, undoAvailable: Bool) -> (NSView, CGFloat, ReviewIssue?) {
        let issues = result?.issues ?? []
        let corrections = issues.filter { $0.category == .correction }
        let improvements = issues.filter { $0.category == .improvement }
        var chosen = current
        var selectionData: (range: NSRange, fixed: String, count: Int, checking: Bool)?
        if kind == .selection, let range = rewriteRange, NSMaxRange(range) <= (text as NSString).length {
            let corrections = visibleSuggestions().filter { $0.issue.category == .correction }
            let applied = LocalSuggestions.applying(corrections, to: text, within: range)
            let guessing = corrections.contains { $0.tentative && NSIntersectionRange($0.range, range).length > 0 }
            if applied.applied > 0 { selectionData = (range, applied.text, applied.applied, guessing && client != nil) }
        }
        let body: ReviewCardModel.Body
        if acceptedAt != nil {
            body = .accepted(undo: undoAvailable)
        } else if let selectionData {
            body = .selectionFix(original: (text as NSString).substring(with: selectionData.range),
                                 fixed: selectionData.fixed, count: selectionData.count, checking: selectionData.checking)
        } else if kind == .rewrite {
            let destination = engineDestination
            switch rewritesState {
            case .failed: body = .rewritesFailed
            case .unavailable: body = .rewritesUnavailable
            case .ready: body = .rewritesReady(result?.rewrites ?? [], destination)
            default: body = (result?.rewrites.isEmpty == false) ? .rewritesReady(result?.rewrites ?? [], destination) : .rewritesLoading(destination)
            }
        } else {
            let pool = kind == .improvement ? improvements : corrections
            let selected = current.flatMap { item in pool.first(where: { $0.original == item.original && $0.replacement == item.replacement }) } ?? pool.first
            chosen = selected
            if let issue = selected, let index = pool.firstIndex(of: issue) {
                let isLocal = local.contains { $0.issue == issue }
                body = .issue(issue, index: index, total: pool.count, spelling: spelling.contains(issue),
                              destination: isLocal ? .thisMac : engineDestination)
            } else if result == nil {
                body = state == .error ? .reviewFailed : .checking
            } else if client != nil {
                body = .checking
            } else {
                body = .empty
            }
        }
        var actions = ReviewCardActions()
        actions.selectTab = { [weak self] key in
            guard let self else { return }
            if key == "rewrite", self.rewriteRange != nil, self.popoverTab != .rewrite, kind != .selection {
                self.rewriteRange = nil; self.rewriteClient?.cancel(); self.rewriteClient = nil; self.rewrites = []; self.rewritesState = .idle
            }
            self.acceptedAt = nil; self.popoverTab = CardTab(rawValue: key) ?? .correction; self.currentIssue = nil; self.showPopover(issue: nil)
        }
        actions.accept = { [weak self] in guard let self, let target = self.currentIssue ?? chosen else { return }; self.applyIssue(target) }
        actions.ignore = { [weak self] in
            guard let self, let issue = chosen else { return }
            if let suggestion = self.resolved.first(where: { $0.issue == issue }) {
                self.ignoreList.add(suggestion, in: self.text)
                UserDefaults.standard.set(self.ignoreList.storage, forKey: "review.ignoredKeys")
            }
            self.currentIssue = nil; self.renderUnderlines(); self.showPopover(issue: nil)
        }
        actions.addToDictionary = { [weak self] in
            guard let self, let issue = chosen else { return }
            var words = self.dictionary; words.add(issue.original)
            UserDefaults.standard.set(words.storage, forKey: "dictionary.words")
            self.currentIssue = nil; self.renderUnderlines(); self.showPopover(issue: nil)
        }
        let pool = kind == .improvement ? improvements : corrections
        actions.previous = { [weak self] in self?.step(pool: pool, delta: -1) }
        actions.next = { [weak self] in self?.step(pool: pool, delta: 1) }
        actions.useRewrite = { [weak self] rewrite in self?.applyRewrite(rewrite) }
        actions.retryRewrites = { [weak self] in guard let self else { return }; self.rewritesState = .idle; self.showPopover(issue: nil) }
        actions.retryReview = { [weak self] in guard let self else { return }; self.attempted = ""; self.suggestions?.orderOut(nil) }
        actions.undo = { [weak self] in
            guard let self else { return }
            self.acceptedAt = nil; self.suggestions?.orderOut(nil); self.undo()
        }
        if let selectionData {
            actions.applyAll = { [weak self] in self?.replace(selectionData.range, with: selectionData.fixed) }
        }
        actions.openSettings = { NotificationCenter.default.post(name: .openSettings, object: "engine") }
        actions.fixAll = { [weak self] in
            guard let self else { return }
            let corrections = self.visibleSuggestions().filter { $0.issue.category == .correction }
            let applied = LocalSuggestions.applying(corrections, to: self.text, within: nil)
            guard applied.applied > 0 else { return }
            Trace.log("fixAll count=\(applied.applied)")
            self.replace(NSRange(location: 0, length: (self.text as NSString).length), with: applied.text)
        }
        let model = ReviewCardModel(tab: kind.rawValue, corrections: corrections.count,
                                    improvements: improvements.count,
                                    showsClarity: UserDefaults.standard.bool(forKey: "clarity.enabled"), body: body)
        let (card, height) = ReviewCard.make(model, actions: actions)
        return (card, height, chosen)
    }
    var engineDestination: ReviewDestination {
        switch engineKind {
        case .apple, .none:
            return .thisMac
        case .openai:
            guard let value = UserDefaults.standard.string(forKey: "openai.baseURL"),
                  let url = URL(string: value), let host = url.host else { return .thisMac }
            let local = ["localhost", "127.0.0.1", "::1", "[::1]"].contains(host.lowercased())
            return ReviewDestination(onDevice: local, engine: local ? nil : host)
        case .opencode:
            return .engine(model: UserDefaults.standard.string(forKey: "opencode.model") ?? OpenCodeDefaults.model)
        }
    }
    private var toast: NSPanel?
    private func showAccepted(near anchor: CGRect?) {
        let stamp = Date()
        acceptedAt = stamp
        toast?.orderOut(nil)
        let (view, size) = ReviewCard.acceptedToast(undo: { [weak self] in
            guard let self else { return }
            self.acceptedAt = nil; self.toast?.orderOut(nil); self.undo()
        })
        let panel = PopoverPanel(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .floating; panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = true; panel.hidesOnDeactivate = false
        panel.contentView = view
        if let target = anchor ?? fieldRect() { place(panel, above: target) } else { panel.center() }
        panel.orderFrontRegardless(); panel.invalidateShadow()
        toast = panel
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in
            guard let self, self.acceptedAt == stamp else { return }
            self.acceptedAt = nil; self.toast?.orderOut(nil)
        }
    }
    // Deterministic render used to capture visual evidence without touching a real editor.
    // States: correction, selection, rewrite, rewrite-loading, rewrite-error, accepted, empty, checking.
    func renderSample(to path: String, tab: String = "correction") {
        let teh = ReviewIssue(original: "teh", replacement: "the", category: .correction, explanation: L.t("Palavra fora do dicionário.", "Not in the dictionary."))
        let sample = ReviewResponse(issues: [
            teh,
            ReviewIssue(original: "I has", replacement: "I have", category: .correction, explanation: L.t("“I” pede “have”.", "“I” takes “have”.")),
            ReviewIssue(original: "tomorow", replacement: "tomorrow", category: .correction, explanation: L.t("Palavra fora do dicionário.", "Not in the dictionary."))
        ], rewrites: tab == "rewrite" ? [
            RewriteOption(tone: L.t("Clara", "Clear"), text: "I've finished the draft. We can discuss it tomorrow."),
            RewriteOption(tone: L.t("Concisa", "Concise"), text: "The draft is done. Let's discuss it tomorrow."),
            RewriteOption(tone: L.t("Profissional", "Professional"), text: "I've completed the draft and suggest discussing it tomorrow.")
        ] : [])
        spelling = [teh]
        if tab == "badges" {
            let row = NSView(frame: NSRect(x: 0, y: 0, width: 200, height: 28))
            var x: CGFloat = 4
            for status in ["1", "12", "…", "e", "!"] {
                let b = BadgeButton(frame: .zero); b.status = status
                b.frame = NSRect(x: x, y: 4, width: b.preferredWidth, height: BadgeButton.height); row.addSubview(b); x += b.preferredWidth + 8
            }
            let window = NSWindow(contentRect: row.frame, styleMask: [.borderless], backing: .buffered, defer: false)
            window.backgroundColor = .white; window.contentView = row; row.layoutSubtreeIfNeeded()
            if let rep = row.bitmapImageRepForCachingDisplay(in: row.bounds) {
                row.cacheDisplay(in: row.bounds, to: rep)
                try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
            }
            return
        }
        if tab == "toast" {
            let (view, size) = ReviewCard.acceptedToast(undo: {})
            let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless], backing: .buffered, defer: false)
            window.isOpaque = false; window.backgroundColor = .clear; window.contentView = view; view.layoutSubtreeIfNeeded()
            if let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
                view.cacheDisplay(in: view.bounds, to: rep)
                try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
            }
            return
        }
        var selectionSample: ReviewResponse?
        if tab == "selection" {
            let source = "wrng messag tody"
            text = source
            rewriteRange = NSRange(location: 0, length: (source as NSString).length)
            let pairs = [("wrng", "wrong"), ("messag", "message"), ("tody", "today")]
            resolved = pairs.compactMap { pair in
                let range = (source as NSString).range(of: pair.0)
                return LocalSuggestions.make(range: range, replacement: pair.1, explanation: "", in: source)
            }
            selectionSample = ReviewResponse(issues: resolved.map(\.issue), rewrites: [])
        }
        let kind = tab.hasPrefix("rewrite") ? "rewrite" : tab == "selection" ? "selection" : "correction"
        rewritesState = ["rewrite": RewritesState.ready, "rewrite-error": .failed, "rewrite-unavailable": .unavailable][tab] ?? .loading
        acceptedAt = tab == "accepted" ? Date() : nil
        let result: ReviewResponse? = tab == "empty" ? ReviewResponse(issues: [], rewrites: []) : tab == "checking" ? nil : (selectionSample ?? sample)
        let (card, height, _) = makeCard(result: result, tab: CardTab(rawValue: kind) ?? .correction, current: nil, undoAvailable: true)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: ReviewCardView.width, height: height), styleMask: [.borderless], backing: .buffered, defer: false)
        window.isOpaque = false; window.backgroundColor = .clear
        window.contentView = card
        card.layoutSubtreeIfNeeded()
        guard let rep = card.bitmapImageRepForCachingDisplay(in: card.bounds) else { return }
        card.cacheDisplay(in: card.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
    private func step(pool: [ReviewIssue], delta: Int) {
        guard let current = currentIssue, let index = pool.firstIndex(where: { $0.original == current.original && $0.replacement == current.replacement }) else { return }
        let next = index + delta
        guard pool.indices.contains(next) else { return }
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
    private func applyRewrite(_ rewrite: RewriteOption) {
        replace(rewriteRange ?? NSRange(location: 0, length: (text as NSString).length), with: rewrite.text)
    }
    private func updateSelection() {
        guard let field, let ref = attribute(field, kAXSelectedTextRangeAttribute), CFGetTypeID(ref) == AXValueGetTypeID() else { hideSelection(); return }
        var cf = CFRange(); AXValueGetValue(unsafeBitCast(ref, to: AXValue.self), .cfRange, &cf)
        let range = NSRange(location: cf.location, length: cf.length)
        let value = text as NSString
        guard range.length > 0, NSMaxRange(range) <= value.length, range.length <= 1500,
              value.substring(with: range).split(whereSeparator: { $0.isWhitespace }).count >= 2 else { hideSelection(); return }
        selection = range
        // The rewrite card owns the pill's spot while it is open for this selection.
        if rewriteRange == range { selectionPanel?.orderOut(nil); return }
        let fixes = LocalSuggestions.applying(visibleSuggestions().filter { $0.issue.category == .correction },
                                              to: text, within: range).applied
        let last = value.rangeOfComposedCharacterSequence(at: NSMaxRange(range) - 1)
        guard let end = bounds(last) ?? fieldRect() else { return }
        if selectionPanel == nil {
            let button = SelectionButton(frame: .zero)
            button.onClick = { [weak self] in self?.selectionAction() }
            let panel = PassivePanel(contentRect: NSRect(origin: .zero, size: button.preferredSize), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            panel.level = .floating; panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = true; panel.hidesOnDeactivate = false
            panel.contentView = button; selectionPanel = panel
        }
        guard let panel = selectionPanel, let button = panel.contentView as? SelectionButton else { return }
        button.configure(fixCount: fixes)
        if panel.frame.size != button.preferredSize { panel.setContentSize(button.preferredSize) }
        let origin = NSPoint(x: end.maxX + 6, y: end.maxY + 4)
        // Polled every 0.5 s: only touch the window and the trace when something changed.
        if panel.isVisible, panel.frame.origin == origin, lastSelectionFixes == fixes { return }
        lastSelectionFixes = fixes
        panel.setFrameOrigin(origin)
        panel.orderFrontRegardless(); panel.invalidateShadow()
        Trace.log("selection length=\(range.length) fixes=\(fixes)")
        #if DEBUG
        if autoSelectionFix, fixes > 0 {
            autoSelectionFix = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                guard let self, self.selectionFix() != nil else { return }
                self.selectionAction()
                guard self.autoAccept else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                    guard let self, let range = self.rewriteRange, let fix = self.selectionFix(), fix.range == range else { return }
                    Trace.log("auto-apply selection count=\(fix.applied)"); self.replace(range, with: fix.text)
                }
            }
        }
        #endif
    }
    private var lastSelectionFixes = -1
    private func hideSelection() {
        guard selection != nil else { return }
        selection = nil; lastSelectionFixes = -1; selectionPanel?.orderOut(nil)
    }
    // Corrections inside the current selection, if any, decide between Fix and Rewrite.
    private func selectionFix() -> (range: NSRange, text: String, applied: Int)? {
        guard let range = selection else { return nil }
        let corrections = visibleSuggestions().filter { $0.issue.category == .correction }
        let result = LocalSuggestions.applying(corrections, to: text, within: range)
        return result.applied > 0 ? (range, result.text, result.applied) : nil
    }
    private func selectionAction() {
        guard let range = selection else { return }
        if let fix = selectionFix() {
            Trace.log("selectionFix count=\(fix.applied)")
            if rewriteRange != range { rewriteClient?.cancel(); rewriteClient = nil; rewrites = []; rewritesState = .idle }
            rewriteRange = range; popoverTab = .selection; currentIssue = nil; hoverOpened = false
            selectionPanel?.orderOut(nil)
            showPopover(issue: nil)
            return
        }
        rewriteSelection()
    }
    private func rewriteSelection() {
        guard let range = selection else { return }
        if rewriteRange != range { rewriteClient?.cancel(); rewriteClient = nil; rewrites = []; rewritesState = .idle }
        rewriteRange = range; popoverTab = .rewrite; currentIssue = nil; hoverOpened = false
        selectionPanel?.orderOut(nil)
        showPopover(issue: nil)
    }
    private func replace(_ range: NSRange, with replacement: String, undoing: Bool = false) {
        guard let field, let actual = attribute(field, kAXValueAttribute) as? String, actual == text,
              let front = NSWorkspace.shared.frontmostApplication,
              front.processIdentifier == pid || front.processIdentifier == ProcessInfo.processInfo.processIdentifier,
              let app = NSRunningApplication(processIdentifier: pid) else {
            Trace.log("replace stale valueMatches=\((attribute(field!, kAXValueAttribute) as? String) == text) front=\(NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? "-")")
            setState(.stale); invalidate(); return
        }
        app.activate(from: NSRunningApplication.current, options: [])
        _ = AXUIElementSetAttributeValue(field, kAXFocusedAttribute as CFString, kCFBooleanTrue)
        let expected = (actual as NSString).substring(with: range)
        let after = (actual as NSString).replacingCharacters(in: range, with: replacement)
        let entry = (field, pid, actual, after, NSRange(location: range.location, length: (replacement as NSString).length), expected)
        // Chromium/Electron editors apply focus and selection asynchronously; poll briefly before giving up.
        func select(attempt: Int) {
            let current = focused(in: pid)
            let sameField = current.map { CFEqual($0, field) } ?? false
            let setRange = rangeValue(range).map { AXUIElementSetAttributeValue(field, kAXSelectedTextRangeAttribute as CFString, $0) } ?? .failure
            let selected = attribute(field, kAXSelectedTextAttribute) as? String
            let ready = sameField && setRange == .success && selected == expected
            Trace.log("replace attempt=\(attempt) focused=\(current != nil) sameField=\(sameField) setRange=\(setRange.rawValue) selectedLength=\(selected?.utf16.count ?? -1) expectedLength=\(expected.utf16.count)")
            if ready { insert(); return }
            guard attempt < 8, attribute(field, kAXValueAttribute) as? String == actual else { setState(.unsupported); return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) { select(attempt: attempt + 1) }
        }
        func insert() {
            let setText = AXUIElementSetAttributeValue(field, kAXSelectedTextAttribute as CFString, replacement as CFString)
            // Some editors report success without applying the edit, so confirm against the value.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                let value = attribute(field, kAXValueAttribute) as? String
                Trace.log("replace setSelectedText=\(setText.rawValue) applied=\(value == after) changed=\(value != actual)")
                if value == after { self.finishReplace(entry, undoing: undoing); return }
                guard value == actual else { self.setState(.unsupported); self.invalidate(); self.attempted = ""; return }
                self.paste(replacement, into: field, actual: actual, after: after, entry: entry, undoing: undoing)
            }
        }
        select(attempt: 0)
    }
    private func paste(_ replacement: String, into field: AXUIElement, actual: String, after: String,
                       entry: (AXUIElement, pid_t, String, String, NSRange, String), undoing: Bool) {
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
            let applied = attribute(field, kAXValueAttribute) as? String == after
            Trace.log("replace paste applied=\(applied) changed=\((attribute(field, kAXValueAttribute) as? String) != actual) lengthNow=\((attribute(field, kAXValueAttribute) as? String)?.utf16.count ?? -1) expectedLength=\(after.utf16.count)")
            if applied { self.finishReplace(entry, undoing: undoing) } else { self.setState(.unsupported); self.invalidate(); self.attempted = "" }
        }
    }
    // After an undo there is nothing left to confirm, so no toast and no redo entry.
    private func finishReplace(_ entry: (AXUIElement, pid_t, String, String, NSRange, String), undoing: Bool) {
        undoEntry = undoing ? nil : entry
        let anchor = currentIssue.flatMap { anchorRect(for: $0) }
        invalidate(); attempted = ""
        suggestions?.orderOut(nil)
        if undoing { toast?.orderOut(nil) } else { showAccepted(near: anchor) }
    }
    private func undo() {
        guard let entry = undoEntry, attribute(entry.0, kAXValueAttribute) as? String == entry.3 else { undoEntry = nil; return }
        field = entry.0; pid = entry.1; text = entry.3
        undoEntry = nil
        replace(entry.4, with: entry.5, undoing: true)
    }
}
extension Notification.Name { static let reviewStateChanged = Notification.Name("Entrelinha.reviewStateChanged") }
