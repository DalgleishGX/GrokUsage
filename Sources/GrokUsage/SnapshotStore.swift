import Foundation

enum SnapshotStore {
    private static let key = "lastUsageSnapshot"

    static func load() -> UsageSnapshot? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        guard var snapshot = try? JSONDecoder().decode(UsageSnapshot.self, from: data) else { return nil }
        snapshot.products = ProductNames.remap(snapshot.products)
        return snapshot
    }

    static func save(_ snapshot: UsageSnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
}
