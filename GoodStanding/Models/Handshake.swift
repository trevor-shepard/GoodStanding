import Foundation

struct Handshake: Codable, Identifiable, Equatable {
    let id: UUID
    let userId: String
    let timestamp: Date
    let expiresAt: Date

    init(userId: String, timestamp: Date = Date(), ttlDays: Int = 7) {
        self.id = UUID()
        self.userId = userId
        self.timestamp = timestamp
        self.expiresAt = Calendar.current.date(byAdding: .day, value: ttlDays, to: timestamp)!
    }
}

struct HandshakePayload: Codable {
    let userId: String
    let timestamp: Date
}
