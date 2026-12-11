import Foundation

// Apps whose fields Entrelinha may read. Nothing outside this list is ever read.
// - validated: tested apps, on by default
// - detected: known writing apps found on this Mac, off until the user turns them on
// - added: apps the user picked, on by default
public struct AppList: Equatable {
    public let validated: [String]
    public let detected: [String]
    public private(set) var added: [String]
    public private(set) var disabled: Set<String>
    public private(set) var enabled: Set<String>

    public init(validated: [String], detected: [String] = [], added: [String] = [],
                disabled: Set<String> = [], enabled: Set<String> = []) {
        self.validated = validated
        self.detected = detected.filter { !validated.contains($0) }
        self.added = []
        self.disabled = disabled
        self.enabled = enabled
        for id in added { add(id) }
    }

    public var all: [String] { validated + detected.filter { !added.contains($0) } + added }

    public func visible(isInstalled: (String) -> Bool) -> [String] {
        all.filter(isInstalled)
    }

    public func isOnByDefault(_ id: String) -> Bool {
        validated.contains(id) || added.contains(id)
    }

    public func allows(_ id: String) -> Bool {
        guard all.contains(id) else { return false }
        return isOnByDefault(id) ? !disabled.contains(id) : enabled.contains(id)
    }

    public func canRemove(_ id: String) -> Bool {
        added.contains(id)
    }

    public mutating func add(_ id: String) {
        guard !id.isEmpty, !id.contains(where: \.isWhitespace), !validated.contains(id), !added.contains(id) else { return }
        added.append(id)
        disabled.remove(id)
    }

    public mutating func remove(_ id: String) {
        guard canRemove(id) else { return }
        added.removeAll { $0 == id }
        disabled.remove(id)
        enabled.remove(id)
    }

    public mutating func setEnabled(_ id: String, _ on: Bool) {
        if isOnByDefault(id) {
            if on { disabled.remove(id) } else { disabled.insert(id) }
        } else {
            if on { enabled.insert(id) } else { enabled.remove(id) }
        }
    }
}
