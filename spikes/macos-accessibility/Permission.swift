import AppKit
import ApplicationServices
final class PermissionMonitor {
    static let shared = PermissionMonitor()
    private(set) var trusted = AXIsProcessTrusted()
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
        if next != trusted {
            trusted = next
            NotificationCenter.default.post(name: .accessibilityChanged, object: nil)
        }
    }
    func openSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") { NSWorkspace.shared.open(url) }
    }
}
