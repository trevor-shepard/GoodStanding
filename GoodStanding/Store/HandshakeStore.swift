import Foundation
import Combine

final class HandshakeStore: ObservableObject {
    @Published private(set) var handshakes: [Handshake] = []
    private let key = "handshakes_v1"
    private let idKey = "local_user_id"

    init() { load() }

    var localUserId: String {
        if let existing = UserDefaults.standard.string(forKey: idKey) { return existing }
        let new = UUID().uuidString
        UserDefaults.standard.set(new, forKey: idKey)
        return new
    }

    func add(_ h: Handshake) {
        var list = handshakes
        list.removeAll { $0.userId == h.userId }
        list.append(h)
        handshakes = list.sorted { $0.timestamp > $1.timestamp }
        save()
    }

    func cleanupExpired() {
        let now = Date()
        handshakes.removeAll { $0.expiresAt <= now }
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(handshakes) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let list = try? JSONDecoder().decode([Handshake].self, from: data)
        else { return }
        handshakes = list
    }
}
