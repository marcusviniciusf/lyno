import AppKit
import ApplicationServices
final class PermissionMonitor {
    static let shared = PermissionMonitor()
    // Set by --assume-trusted so renders can show the granted state.
    static var assumeTrusted = false
    private var actual = AXIsProcessTrusted()
    var trusted: Bool { Self.assumeTrusted || actual }
    private var timer: Timer?
    private init() {}
    func start() {
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in self?.refresh() }
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(refresh), name: NSWorkspace.didActivateApplicationNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(refresh), name: NSApplication.didBecomeActiveNotification, object: nil)
        refresh()
    }
    @objc func refresh() {
        let next = AXIsProcessTrusted()
        if next != actual {
            actual = next
            NotificationCenter.default.post(name: .accessibilityChanged, object: nil)
        }
    }
    // Adds Entrelinha to the Accessibility list (so the user only flips the switch), then opens the pane.
    func request() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
        openSettings()
    }
    func openSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") { NSWorkspace.shared.open(url) }
    }
}
