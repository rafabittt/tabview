import Foundation

/// Apps that never get a preview, by bundle identifier. Matching ignores case;
/// the ids keep the spelling they were added with, so they can still be looked up.
struct ExclusionList: Equatable, Sendable {
    private(set) var bundleIDs: [String]

    /// Never previewed, whatever the user's list says.
    static let builtIn: Set<String> = ["com.apple.dock", "io.github.rafabittt.tabview"]

    init(_ ids: [String] = []) {
        bundleIDs = []
        for id in ids { insert(id) }
    }

    func contains(_ bundleID: String?) -> Bool {
        guard let id = bundleID.map(Self.key), !id.isEmpty else { return false }
        return Self.builtIn.contains(id) || bundleIDs.contains { Self.key($0) == id }
    }

    /// Adds an app. Returns `false` if it was already listed or the id is empty.
    @discardableResult
    mutating func insert(_ bundleID: String) -> Bool {
        let trimmed = bundleID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !bundleIDs.contains(where: { Self.key($0) == Self.key(trimmed) }) else { return false }
        bundleIDs.append(trimmed)
        bundleIDs.sort { Self.key($0) < Self.key($1) }
        return true
    }

    mutating func remove(_ bundleID: String) {
        let id = Self.key(bundleID)
        bundleIDs.removeAll { Self.key($0) == id }
    }

    private static func key(_ id: String) -> String {
        id.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
