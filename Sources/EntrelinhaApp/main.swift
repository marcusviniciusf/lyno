import AppKit
import EntrelinhaCore
import ApplicationServices

final class EntrelinhaApp: NSObject, NSApplicationDelegate, NSMenuDelegate {
    var statusItem: NSStatusItem!
    var accessItem: NSMenuItem!
    var menuOpened = false
    var reviewItem: NSMenuItem!
    var updateItem: NSMenuItem?
    var updateURL: URL?
    var pauseItems: [NSMenuItem] = []
    var resumeItem: NSMenuItem?
    var disableItem: NSMenuItem?
    lazy var settings = SettingsController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        // A monochrome L and underline remain legible on either menu bar appearance.
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            let mark = NSBezierPath()
            mark.lineWidth = 2.4
            mark.lineCapStyle = .round
            mark.lineJoinStyle = .round
            mark.move(to: NSPoint(x: 9, y: 16))
            mark.line(to: NSPoint(x: 5.5, y: 6))
            mark.line(to: NSPoint(x: 14, y: 6))
            mark.move(to: NSPoint(x: 4, y: 2))
            mark.line(to: NSPoint(x: 12.5, y: 2))
            NSColor.black.setStroke()
            mark.stroke()
            return true
        }
        image.isTemplate = true
        statusItem.button?.image = image
        statusItem.button?.toolTip = "Lyno"
        statusItem.button?.setAccessibilityLabel(L.t("Lyno, assistente de escrita", "Lyno writing assistant"))
        NotificationCenter.default.addObserver(self, selector: #selector(buildMenus), name: .interfaceLanguageChanged, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(refreshAccess), name: .accessibilityChanged, object: nil)
        NativeReview.shared.start()
        NotificationCenter.default.addObserver(self, selector: #selector(refreshReview), name: .reviewStateChanged, object: nil)
        PermissionMonitor.shared.start()
        // "Check while typing" survives relaunches; on by default.
        let savedReview = UserDefaults.standard.object(forKey: "review.enabled") as? Bool ?? true
        #if DEBUG
        let forcedReview = CommandLine.arguments.contains("--review-on")
        #else
        let forcedReview = false
        #endif
        NativeReview.shared.setEnabled(forcedReview || savedReview)
        NotificationCenter.default.addObserver(self, selector: #selector(openSettingsPage), name: .openSettings, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(refreshUpdate), name: .updateAvailable, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(showOnboarding), name: .showOnboarding, object: nil)
        #if DEBUG
        if let index = CommandLine.arguments.firstIndex(of: "--engine"), CommandLine.arguments.count > index + 1 {
            EngineSelection.override = CommandLine.arguments[index + 1]
        }
        if CommandLine.arguments.contains("--open-popover") { NativeReview.shared.autoOpenPopover = true }
        // Asks macOS to list Lyno under Accessibility, as the "Allow access" button does.
        if CommandLine.arguments.contains("--request-access") { PermissionMonitor.shared.request() }
        if CommandLine.arguments.contains("--select-fix") { NativeReview.shared.autoSelectionFix = true }
        if CommandLine.arguments.contains("--select-fix-apply") { NativeReview.shared.autoSelectionFix = true; NativeReview.shared.autoAccept = true }
        if CommandLine.arguments.contains("--accept-first") { NativeReview.shared.autoOpenPopover = true; NativeReview.shared.autoAccept = true }
        #endif
        Shortcuts.register()
        buildMenus()
        UpdateChecker.shared.checkIfDue()
        if UserDefaults.standard.bool(forKey: "onboarding.completed") { settings.show() } else { OnboardingController.shared.show() }
        DispatchQueue.main.async { self.recordOwnMenuState() }
    }
    @objc func buildMenus() {
        let main = NSMenu(), root = NSMenuItem(), submenu = NSMenu(title: "Lyno")
        for (title, action, key) in [(L.t("Abrir Lyno…", "Open Lyno…"), #selector(showWindow), ""),
                                     (L.t("Ajustes…", "Settings…"), #selector(showWindow), ","),
                                     (L.t("Mostrar menu na barra", "Show menu bar menu"), #selector(showStatusMenu), "")] {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: key); item.target = self; submenu.addItem(item)
        }
        submenu.addItem(.separator())
        let quitItem = NSMenuItem(title: L.t("Sair do Lyno", "Quit Lyno"), action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self; submenu.addItem(quitItem); root.submenu = submenu; main.addItem(root); NSApp.mainMenu = main
        // Native status menu: checkable review toggle, actionable permission row, standard shortcuts.
        let menu = NSMenu(title: "Lyno"); menu.delegate = self
        reviewItem = NSMenuItem(title: L.t("Revisar ao digitar", "Check while typing"), action: #selector(toggleReview), keyEquivalent: "")
        reviewItem.target = self; menu.addItem(reviewItem)
        accessItem = NSMenuItem(title: "", action: #selector(requestAccess), keyEquivalent: ""); accessItem.target = self; menu.addItem(accessItem)
        let update = NSMenuItem(title: "", action: #selector(openUpdate), keyEquivalent: "")
        update.target = self; update.isHidden = true; updateItem = update; menu.addItem(update)
        menu.addItem(.separator())
        pauseItems = [
            NSMenuItem(title: L.t("Pausar por 1 hora", "Pause for 1 hour"), action: #selector(pauseHour), keyEquivalent: ""),
            NSMenuItem(title: L.t("Pausar até amanhã", "Pause until tomorrow"), action: #selector(pauseTomorrow), keyEquivalent: "")
        ]
        for item in pauseItems { item.target = self; menu.addItem(item) }
        let resume = NSMenuItem(title: L.t("Retomar", "Resume"), action: #selector(resumeReview), keyEquivalent: "")
        resume.target = self; resume.isHidden = true; resumeItem = resume; menu.addItem(resume)
        let disable = NSMenuItem(title: "", action: #selector(disableFrontApp), keyEquivalent: "")
        disable.target = self; disableItem = disable; menu.addItem(disable)
        menu.addItem(.separator())
        menu.addItem(.separator())
        let settingsItem = NSMenuItem(title: L.t("Ajustes…", "Settings…"), action: #selector(showWindow), keyEquivalent: ",")
        settingsItem.target = self; menu.addItem(settingsItem)
        menu.addItem(.separator())
        let quit = NSMenuItem(title: L.t("Sair do Lyno", "Quit Lyno"), action: #selector(quit), keyEquivalent: "q")
        quit.target = self; menu.addItem(quit)
        statusItem.menu = menu; refreshAccess(); refreshReview()
    }
    @objc func refreshAccess() {
        let trusted = PermissionMonitor.shared.trusted
        accessItem?.title = trusted ? L.t("Acessibilidade ligada", "Accessibility on") : L.t("Acessibilidade desligada · Permitir…", "Accessibility off · Allow…")
        accessItem?.image = NSImage(systemSymbolName: trusted ? "checkmark.circle" : "exclamationmark.triangle", accessibilityDescription: nil)
        recordOwnMenuState()
    }
    @objc func toggleReview() { NativeReview.shared.setEnabled(!NativeReview.shared.isEnabled) }
    @objc func pauseHour() { NativeReview.shared.pause(for: 3_600); refreshPause() }
    @objc func pauseTomorrow() { NativeReview.shared.pauseUntilTomorrow(); refreshPause() }
    @objc func resumeReview() { NativeReview.shared.resume(); refreshPause() }
    @objc func disableFrontApp() {
        if let bundle = NSWorkspace.shared.frontmostApplication?.bundleIdentifier { NativeReview.shared.setAppEnabled(bundle, false) }
        refreshPause()
    }
    func refreshPause() {
        let paused = NativeReview.shared.isPaused
        for item in pauseItems { item.isHidden = paused }
        resumeItem?.isHidden = !paused
        statusItem.button?.alphaValue = paused ? 0.4 : 1
        if let front = NSWorkspace.shared.frontmostApplication {
            disableItem?.title = L.t("Desativar em \(front.localizedName ?? "app")", "Disable in \(front.localizedName ?? "app")")
        }
        recordOwnMenuState()
    }
    @objc func refreshUpdate() {
        guard let release = UpdateChecker.shared.available else { return }
        updateItem?.title = L.t("Atualização disponível: \(release.tag)", "Update available: \(release.tag)")
        updateItem?.isHidden = false
        updateURL = release.url
        recordOwnMenuState()
    }
    @objc func openUpdate() { if let updateURL { NSWorkspace.shared.open(updateURL) } }
    @objc func refreshReview() { reviewItem?.state = NativeReview.shared.isEnabled ? .on : .off; refreshPause() }
    @objc func showWindow() { settings.show() }
    @objc func openSettingsPage(_ note: Notification) { settings.show(page: note.object as? String ?? "overview") }
    @objc func showOnboarding() { OnboardingController.shared.show() }
    @objc func openPermissions() { PermissionMonitor.shared.openSettings() }
    @objc func requestAccess() { PermissionMonitor.shared.trusted ? PermissionMonitor.shared.openSettings() : PermissionMonitor.shared.request() }
    @objc func showStatusMenu() { DispatchQueue.main.async { self.statusItem.button?.performClick(nil) } }
    func menuWillOpen(_ menu: NSMenu) { menuOpened = true; PermissionMonitor.shared.refresh(); refreshAccess(); refreshPause() }
    func recordOwnMenuState() {
        let state: [String: Any] = ["name": "Lyno", "statusItemVisible": statusItem.isVisible,
                                  "buttonWindowVisible": statusItem.button?.window?.isVisible ?? false,
                                  "menuOpened": menuOpened, "accessibilityTrusted": PermissionMonitor.shared.trusted,
                                  "interfaceLanguage": L.language, "languagePreference": L.selection,
                                  "reviewState": NativeReview.shared.state.rawValue, "reviewEnabled": NativeReview.shared.isEnabled,
                                  "reviewDiagnostics": NativeReview.shared.diagnostics]
        let target = Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("lyno-ui-state.json")
        if let data = try? JSONSerialization.data(withJSONObject: state, options: [.sortedKeys]) { try? data.write(to: target, options: .atomic) }
    }
    @objc func quit() { NSApp.terminate(nil) }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool { settings.show(); return true }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}
let app = NSApplication.shared
#if DEBUG
if let index = CommandLine.arguments.firstIndex(of: "--render-popover") {
    let path = CommandLine.arguments.count > index + 1 ? CommandLine.arguments[index + 1] : "work/popover-sample.png"
    let tab = CommandLine.arguments.firstIndex(of: "--tab").flatMap { CommandLine.arguments.count > $0 + 1 ? CommandLine.arguments[$0 + 1] : nil } ?? "correction"
    if let lang = CommandLine.arguments.firstIndex(of: "--lang").flatMap({ CommandLine.arguments.count > $0 + 1 ? CommandLine.arguments[$0 + 1] : nil }) {
        L.override = lang
    }
    if CommandLine.arguments.contains("--dark") { NSApp.appearance = NSAppearance(named: .darkAqua) }
    if CommandLine.arguments.contains("--light") { NSApp.appearance = NSAppearance(named: .aqua) }
    NativeReview.shared.renderSample(to: path, tab: tab)
    print(path)
    exit(0)
}
if let index = CommandLine.arguments.firstIndex(of: "--add-app"), CommandLine.arguments.count > index + 1 {
    let urls = CommandLine.arguments[(index + 1)...].prefix { !$0.hasPrefix("--") }.map { URL(fileURLWithPath: $0) }
    let added = SettingsController.addApps(at: urls)
    print("added:", added.joined(separator: ","))
    print("review allows:", NativeReview.shared.appList.all.filter { NativeReview.shared.appList.allows($0) }.joined(separator: ","))
    exit(added.isEmpty ? 1 : 0)
}
if CommandLine.arguments.contains("--ax-status") {
    print(AXIsProcessTrusted() ? "accessibility: trusted" : "accessibility: not trusted")
    exit(0)
}
if let index = CommandLine.arguments.firstIndex(of: "--press"), CommandLine.arguments.count > index + 2 {
    let page = CommandLine.arguments[index + 1], target = CommandLine.arguments[index + 2]
    let pressed = SettingsController().press(label: target, on: page)
    print(pressed ? "pressed \(target)" : "not found \(target)")
    print("review allows:", NativeReview.shared.appList.all.filter { NativeReview.shared.appList.allows($0) }.joined(separator: ","))
    exit(pressed ? 0 : 1)
}
if CommandLine.arguments.contains("--assume-trusted") { PermissionMonitor.assumeTrusted = true }
if let index = CommandLine.arguments.firstIndex(of: "--render-settings") {
    if let engine = CommandLine.arguments.firstIndex(of: "--engine"), CommandLine.arguments.count > engine + 1 {
        EngineSelection.override = CommandLine.arguments[engine + 1]
    }
    let path = CommandLine.arguments.count > index + 1 ? CommandLine.arguments[index + 1] : "work/settings-sample.png"
    let page = CommandLine.arguments.firstIndex(of: "--page").flatMap { CommandLine.arguments.count > $0 + 1 ? CommandLine.arguments[$0 + 1] : nil } ?? "apps"
    let appearance = CommandLine.arguments.contains("--dark") ? "dark" : CommandLine.arguments.contains("--light") ? "light" : nil
    let controller = SettingsController()
    if CommandLine.arguments.contains("--load-models") { controller.loadModelsAndWait() }
    controller.render(to: path, page: page, appearance: appearance)
    print(path)
    exit(0)
}
// Test hook: `--review-once <issues|rewrites> <text> [--engine <kind>] [--flagged a,b]` runs one review on synthetic text and prints the JSON.
if let index = CommandLine.arguments.firstIndex(of: "--review-once"), CommandLine.arguments.count > index + 2 {
    if let engine = CommandLine.arguments.firstIndex(of: "--engine"), CommandLine.arguments.count > engine + 1 {
        EngineSelection.override = CommandLine.arguments[engine + 1]
    }
    let part: ReviewPart = CommandLine.arguments[index + 1] == "rewrites" ? .rewrites : .issues
    let source = CommandLine.arguments[index + 2]
    let flagged = CommandLine.arguments.firstIndex(of: "--flagged").flatMap { CommandLine.arguments.count > $0 + 1 ? CommandLine.arguments[$0 + 1] : nil }?
        .split(separator: ",").map(String.init) ?? []
    guard let client = NativeReview.makeEngine() else { print("engine=none"); exit(2) }
    let started = Date()
    do {
        let response = try client.review(source, language: L.language, part: part, flagged: flagged)
        let data = try JSONEncoder().encode(response)
        print("engine=\(type(of: client)) seconds=\(String(format: "%.2f", Date().timeIntervalSince(started)))")
        print(String(decoding: data, as: UTF8.self))
        exit(0)
    } catch {
        print("engine=\(type(of: client)) error=\(error)")
        exit(1)
    }
}
#endif
let delegate = EntrelinhaApp()
app.delegate = delegate
app.setActivationPolicy(.regular)
#if DEBUG
// Diagnostic: `--probe <bundle-id> <file>` dumps the focused element's structure and text geometry. Never reads text.
if let index = CommandLine.arguments.firstIndex(of: "--probe"), CommandLine.arguments.count > index + 2 {
    let bundle = CommandLine.arguments[index + 1], out = CommandLine.arguments[index + 2]
    var lines: [String] = []
    func get(_ e: AXUIElement, _ n: String) -> CFTypeRef? { var v: CFTypeRef?; return AXUIElementCopyAttributeValue(e, n as CFString, &v) == .success ? v : nil }
    func rect(_ v: CFTypeRef?) -> String {
        guard let v, CFGetTypeID(v) == AXValueGetTypeID() else { return "nil" }
        var r = CGRect.zero; AXValueGetValue(v as! AXValue, .cgRect, &r); return "\(r)"
    }
    func frame(_ e: AXUIElement) -> String {
        var p = CGPoint.zero, s = CGSize.zero
        if let v = get(e, kAXPositionAttribute) { AXValueGetValue(v as! AXValue, .cgPoint, &p) }
        if let v = get(e, kAXSizeAttribute) { AXValueGetValue(v as! AXValue, .cgSize, &s) }
        return "\(CGRect(origin: p, size: s))"
    }
    if let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundle).first {
        let element = AXUIElementCreateApplication(app.processIdentifier)
        lines.append("manual=\(AXUIElementSetAttributeValue(element, "AXManualAccessibility" as CFString, kCFBooleanTrue).rawValue) enhanced=\(AXUIElementSetAttributeValue(element, "AXEnhancedUserInterface" as CFString, kCFBooleanTrue).rawValue)")
        Thread.sleep(forTimeInterval: 1.5)
        if let f = get(element, kAXFocusedUIElementAttribute) {
            let field = f as! AXUIElement
            var names: CFArray?; AXUIElementCopyParameterizedAttributeNames(field, &names)
            lines.append("role=\(get(field, kAXRoleAttribute) ?? "-" as CFString) frame=\(frame(field)) chars=\(get(field, kAXNumberOfCharactersAttribute) ?? 0 as CFNumber)")
            lines.append("params=\((names as? [String]) ?? [])")
            for (loc, len) in [(0, 1), (2, 3), (15, 3)] {
                var r = CFRange(location: loc, length: len); let pv = AXValueCreate(.cfRange, &r)!
                var out: CFTypeRef?; let err = AXUIElementCopyParameterizedAttributeValue(field, kAXBoundsForRangeParameterizedAttribute as CFString, pv, &out)
                lines.append("boundsForRange(\(loc),\(len)) err=\(err.rawValue) rect=\(rect(out))")
            }
            var marker: CFTypeRef?
            let me = AXUIElementCopyParameterizedAttributeValue(field, "AXTextMarkerRangeForUIElement" as CFString, field, &marker)
            var mb: CFTypeRef?
            let be = marker.map { AXUIElementCopyParameterizedAttributeValue(field, "AXBoundsForTextMarkerRange" as CFString, $0, &mb) }
            lines.append("markerRange err=\(me.rawValue) bounds err=\(be?.rawValue ?? -1) rect=\(rect(mb))")
            func param(_ name: String, _ arg: CFTypeRef) -> CFTypeRef? { var v: CFTypeRef?; return AXUIElementCopyParameterizedAttributeValue(field, name as CFString, arg, &v) == .success ? v : nil }
            if let start = get(field, "AXStartTextMarker") {
                for (loc, len) in [(0, 1), (2, 3), (15, 3), (44, 4)] {
                    var a: CFTypeRef = start
                    for _ in 0..<loc { if let n = param("AXNextTextMarkerForTextMarker", a) { a = n } }
                    var b: CFTypeRef = a
                    for _ in 0..<len { if let n = param("AXNextTextMarkerForTextMarker", b) { b = n } }
                    let range = param("AXTextMarkerRangeForUnorderedTextMarkers", [a, b] as CFArray)
                    let length = range.flatMap { param("AXLengthForTextMarkerRange", $0) }
                    lines.append("marker(\(loc),\(len)) length=\(length ?? "nil" as CFString) rect=\(rect(range.flatMap { param("AXBoundsForTextMarkerRange", $0) }))")
                }
            } else { lines.append("no AXStartTextMarker") }
            func leaf(_ e: AXUIElement) -> AXUIElement? {
                if (get(e, kAXRoleAttribute) as? String) == "AXStaticText" { return e }
                for k in (get(e, kAXChildrenAttribute) as? [AXUIElement]) ?? [] { if let hit = leaf(k) { return hit } }
                return nil
            }
            if let text = leaf(field) {
                func p2(_ name: String, _ arg: CFTypeRef) -> (AXError, CFTypeRef?) { var v: CFTypeRef?; let e = AXUIElementCopyParameterizedAttributeValue(text, name as CFString, arg, &v); return (e, v) }
                var r = CFRange(location: 2, length: 3); let pv = AXValueCreate(.cfRange, &r)!
                let b = p2(kAXBoundsForRangeParameterizedAttribute, pv)
                lines.append("leaf boundsForRange(2,3) err=\(b.0.rawValue) rect=\(rect(b.1))")
                let own = p2("AXTextMarkerRangeForUIElement", text)
                lines.append("leaf ownRange bounds=\(rect(own.1.flatMap { param("AXBoundsForTextMarkerRange", $0) }))")
                lines.append("leaf startMarker=\(get(text, "AXStartTextMarker") != nil)")
                // Marker at a screen point near the leaf's first character, then step forward.
                var pos = CGPoint.zero; if let v = get(text, kAXPositionAttribute) { AXValueGetValue(v as! AXValue, .cgPoint, &pos) }
                let point = AXValueCreate(.cgPoint, [CGPoint(x: pos.x + 1, y: pos.y + 8)])!
                if let m = param("AXTextMarkerForPosition", point) {
                    for (loc, len) in [(0, 1), (2, 3), (15, 3)] {
                        var a: CFTypeRef = m
                        for _ in 0..<loc { if let n = param("AXNextTextMarkerForTextMarker", a) { a = n } }
                        var c: CFTypeRef = a
                        for _ in 0..<len { if let n = param("AXNextTextMarkerForTextMarker", c) { c = n } }
                        let range = param("AXTextMarkerRangeForUnorderedTextMarkers", [a, c] as CFArray)
                        lines.append("pointMarker(\(loc),\(len)) rect=\(rect(range.flatMap { param("AXBoundsForTextMarkerRange", $0) }))")
                    }
                } else { lines.append("no marker for position") }
            }
            func walk(_ e: AXUIElement, _ depth: Int) {
                guard depth < 4, let kids = get(e, kAXChildrenAttribute) as? [AXUIElement] else { return }
                for k in kids.prefix(8) {
                    lines.append(String(repeating: "  ", count: depth + 1) + "\(get(k, kAXRoleAttribute) ?? "-" as CFString) frame=\(frame(k))")
                    walk(k, depth + 1)
                }
            }
            walk(field, 0)
        } else { lines.append("no focused element") }
    } else { lines.append("app not running") }
    try? lines.joined(separator: "\n").write(toFile: out, atomically: true, encoding: .utf8)
    exit(0)
}
#endif

app.run()

