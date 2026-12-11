import Foundation
extension Notification.Name {
    static let interfaceLanguageChanged = Notification.Name("Entrelinha.interfaceLanguageChanged")
    static let accessibilityChanged = Notification.Name("Entrelinha.accessibilityChanged")
    static let openSettings = Notification.Name("Entrelinha.openSettings")
    static let updateAvailable = Notification.Name("Entrelinha.updateAvailable")
    static let showOnboarding = Notification.Name("Entrelinha.showOnboarding")
}
enum L {
    // Test hooks set this for one launch; it is never saved, so the user's choice (or "system") survives.
    nonisolated(unsafe) static var override: String?
    static var selection: String { override ?? UserDefaults.standard.string(forKey: "ui.language") ?? "system" }
    static func resolved(selection: String, preferred: [String]) -> String {
        if selection == "pt" || selection == "en" { return selection }
        return preferred.first(where: { $0.hasPrefix("pt") || $0.hasPrefix("en") })?.hasPrefix("pt") == true ? "pt" : "en"
    }
    static var language: String { resolved(selection: selection, preferred: Locale.preferredLanguages) }
    static func t(_ pt: String, _ en: String) -> String { language == "pt" ? pt : en }
    static func set(_ value: String) {
        UserDefaults.standard.set(value, forKey: "ui.language")
        NotificationCenter.default.post(name: .interfaceLanguageChanged, object: nil)
    }
}
