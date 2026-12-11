import Foundation

// Pure decision for one poll tick, extracted so the "local must not stop the AI" rule is tested.
public enum ReviewScheduler {
    public enum Next: Equatable {
        case render
        case showBadge
        case wait
        case analyze
    }

    public static func next(
        hasResponse: Bool,
        requestInFlight: Bool,
        attemptedCurrentText: Bool,
        hasLocal: Bool,
        stableSeconds: Double
    ) -> Next {
        if hasResponse { return .render }
        if requestInFlight { return hasLocal ? .render : .showBadge }
        if attemptedCurrentText { return hasLocal ? .render : .showBadge }
        if stableSeconds <= 1.2 { return hasLocal ? .render : .wait }
        return .analyze
    }
}
