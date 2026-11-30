import AppKit
import ApplicationServices

final class EntrelinhaApp: NSObject, NSApplicationDelegate, NSMenuDelegate {
    var statusItem: NSStatusItem!
    var accessItem: NSMenuItem!
    var menuOpened = false
    var reviewItem: NSMenuItem!
    lazy var settings = SettingsController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            NSColor.black.setFill()
            for rect in [NSRect(x: 2, y: 13, width: 14, height: 2), NSRect(x: 5, y: 8, width: 11, height: 2), NSRect(x: 2, y: 3, width: 14, height: 2)] {
                NSBezierPath(roundedRect: rect, xRadius: 1, yRadius: 1).fill()
            }
            return true
        }
        image.isTemplate = true
        statusItem.button?.image = image
        statusItem.button?.toolTip = "Entrelinha"
        statusItem.button?.setAccessibilityLabel("Entrelinha")
        NotificationCenter.default.addObserver(self, selector: #selector(buildMenus), name: .interfaceLanguageChanged, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(refreshAccess), name: .accessibilityChanged, object: nil)
        NativeReview.shared.start()
        NotificationCenter.default.addObserver(self, selector: #selector(refreshReview), name: .reviewStateChanged, object: nil)
        PermissionMonitor.shared.start()
        buildMenus()
        settings.show()
        DispatchQueue.main.async { self.recordOwnMenuState() }
    }
    @objc func buildMenus() {
        let main = NSMenu(), root = NSMenuItem(), submenu = NSMenu(title: "Entrelinha")
        for (title, action, key) in [(L.t("Abrir Entrelinha…", "Open Entrelinha…"), #selector(showWindow), ""),
                                     (L.t("Configurações…", "Settings…"), #selector(showWindow), ","),
                                     (L.t("Mostrar menu na barra", "Show menu bar menu"), #selector(showStatusMenu), "")] {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: key); item.target = self; submenu.addItem(item)
        }
        submenu.addItem(.separator())
        let quitItem = NSMenuItem(title: L.t("Sair do Entrelinha", "Quit Entrelinha"), action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self; submenu.addItem(quitItem); root.submenu = submenu; main.addItem(root); NSApp.mainMenu = main
        let menu = NSMenu(title: "Entrelinha"); menu.delegate = self
        menu.addItem(NSMenuItem(title: "Entrelinha", action: nil, keyEquivalent: ""))
        accessItem = NSMenuItem(title: "", action: nil, keyEquivalent: ""); menu.addItem(accessItem)
        menu.addItem(.separator())
        reviewItem = NSMenuItem(title: L.t("Revisão automática", "Automatic review"), action: #selector(toggleReview), keyEquivalent: "")
        reviewItem.target = self; menu.addItem(reviewItem)
        for (title, action) in [(L.t("Abrir Entrelinha…", "Open Entrelinha…"), #selector(showWindow)),
                                (L.t("Configurações…", "Settings…"), #selector(showWindow)),
                                (L.t("Abrir Ajustes de Acessibilidade…", "Open Accessibility Settings…"), #selector(openPermissions)),
                                (L.t("Sair do Entrelinha", "Quit Entrelinha"), #selector(quit))] {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: ""); item.target = self; menu.addItem(item)
        }
        statusItem.menu = menu; refreshAccess(); refreshReview()
    }
    @objc func refreshAccess() {
        accessItem?.title = PermissionMonitor.shared.trusted ? L.t("Acessibilidade: autorizada", "Accessibility: granted") : L.t("Acessibilidade: pendente", "Accessibility: pending")
        recordOwnMenuState()
    }
    @objc func toggleReview() { NativeReview.shared.setEnabled(!NativeReview.shared.isEnabled) }
    @objc func refreshReview() { reviewItem?.state = NativeReview.shared.isEnabled ? .on : .off; recordOwnMenuState() }
    @objc func showWindow() { settings.show() }
    @objc func openPermissions() { PermissionMonitor.shared.openSettings() }
    @objc func showStatusMenu() { DispatchQueue.main.async { self.statusItem.button?.performClick(nil) } }
    func menuWillOpen(_ menu: NSMenu) { menuOpened = true; PermissionMonitor.shared.refresh(); refreshAccess() }
    func recordOwnMenuState() {
        let state: [String: Any] = ["name": "Entrelinha", "statusItemVisible": statusItem.isVisible,
                                  "buttonWindowVisible": statusItem.button?.window?.isVisible ?? false,
                                  "menuOpened": menuOpened, "accessibilityTrusted": PermissionMonitor.shared.trusted,
                                  "interfaceLanguage": L.language, "languagePreference": L.selection,
                                  "reviewState": NativeReview.shared.state, "reviewEnabled": NativeReview.shared.isEnabled,
                                  "reviewDiagnostics": NativeReview.shared.diagnostics]
        let target = Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("entrelinha-ui-state.json")
        if let data = try? JSONSerialization.data(withJSONObject: state, options: [.sortedKeys]) { try? data.write(to: target, options: .atomic) }
    }
    @objc func quit() { NSApp.terminate(nil) }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool { settings.show(); return true }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}
let app = NSApplication.shared
if let index = CommandLine.arguments.firstIndex(of: "--render-popover") {
    let path = CommandLine.arguments.count > index + 1 ? CommandLine.arguments[index + 1] : "work/popover-sample.png"
    let tab = CommandLine.arguments.firstIndex(of: "--tab").flatMap { CommandLine.arguments.count > $0 + 1 ? CommandLine.arguments[$0 + 1] : nil } ?? "correction"
    if let lang = CommandLine.arguments.firstIndex(of: "--lang").flatMap({ CommandLine.arguments.count > $0 + 1 ? CommandLine.arguments[$0 + 1] : nil }) {
        UserDefaults.standard.set(lang, forKey: "ui.language")
    }
    if CommandLine.arguments.contains("--dark") { NSApp.appearance = NSAppearance(named: .darkAqua) }
    if CommandLine.arguments.contains("--light") { NSApp.appearance = NSAppearance(named: .aqua) }
    NativeReview.shared.renderSample(to: path, tab: tab)
    print(path)
    exit(0)
}
if let index = CommandLine.arguments.firstIndex(of: "--render-settings") {
    let path = CommandLine.arguments.count > index + 1 ? CommandLine.arguments[index + 1] : "work/settings-sample.png"
    let page = CommandLine.arguments.firstIndex(of: "--page").flatMap { CommandLine.arguments.count > $0 + 1 ? CommandLine.arguments[$0 + 1] : nil } ?? "apps"
    let appearance = CommandLine.arguments.contains("--dark") ? "dark" : CommandLine.arguments.contains("--light") ? "light" : nil
    let controller = SettingsController()
    if CommandLine.arguments.contains("--load-models") { controller.loadModelsAndWait() }
    controller.render(to: path, page: page, appearance: appearance)
    print(path)
    exit(0)
}
let delegate = EntrelinhaApp()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
