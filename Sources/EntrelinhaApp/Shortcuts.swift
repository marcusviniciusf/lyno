import AppKit
import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    static let openCard = Self("openCard", initial: .init(.e, modifiers: [.control, .option]))
    static let rewriteSelection = Self("rewriteSelection", initial: .init(.r, modifiers: [.control, .option]))
    static let pauseReview = Self("pauseReview", initial: .init(.p, modifiers: [.control, .option]))
}

enum Shortcuts {
    @MainActor
    static func register() {
        KeyboardShortcuts.onKeyUp(for: .openCard) { NativeReview.shared.openCardFromShortcut() }
        KeyboardShortcuts.onKeyUp(for: .rewriteSelection) { NativeReview.shared.rewriteFromShortcut() }
        KeyboardShortcuts.onKeyUp(for: .pauseReview) { NativeReview.shared.togglePauseFromShortcut() }
        // Hotkeys are system-wide; only claim ⌃⌥E/⌃⌥R while an enabled app is in front, so other apps keep them.
        scope(NSWorkspace.shared.frontmostApplication)
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            MainActor.assumeIsolated { scope(app) }
        }
    }

    @MainActor
    private static func scope(_ app: NSRunningApplication?) {
        let allowed = app?.bundleIdentifier.map { NativeReview.shared.isAppEnabled($0) } ?? false
        if allowed { KeyboardShortcuts.enable(.openCard, .rewriteSelection) } else { KeyboardShortcuts.disable(.openCard, .rewriteSelection) }
    }
}
