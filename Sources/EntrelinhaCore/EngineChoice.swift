import Foundation

public enum EngineKind: String, CaseIterable, Equatable {
    case opencode, apple, openai, none
}

public enum EngineChoice {
    // A saved choice wins; otherwise OpenCode, then Apple Intelligence, then local only.
    public static func resolve(saved: String?, openCodeInstalled: Bool, appleAvailable: Bool) -> EngineKind {
        if let saved, let kind = EngineKind(rawValue: saved) { return kind }
        if openCodeInstalled { return .opencode }
        if appleAvailable { return .apple }
        return .none
    }

    // Keys travel to remote hosts only over TLS; plain HTTP is loopback-only.
    public static func isAllowedBaseURL(_ url: URL) -> Bool {
        switch url.scheme?.lowercased() {
        case "https":
            return true
        case "http":
            let host = url.host?.lowercased()
            return host == "localhost" || host == "127.0.0.1" || host == "::1" || host == "[::1]"
        default:
            return false
        }
    }
}
