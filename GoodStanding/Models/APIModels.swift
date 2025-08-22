import Foundation

struct LoginRequest: Codable {
    let username: String
    let password: String
}

struct LoginResponse: Codable {
    let token: String          // Bearer token
    let user: User
}

struct User: Codable {
    let id: String
    let username: String
    let email: String

    let firstName: String?
    let lastName: String?
    let bio: String?
    let profileImageUrl: String?

    let connectionLengthPreference: Int
    let isActive: Bool
    let createdAt: Date
    let updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case username
        case email
        case firstName = "first_name"
        case lastName = "last_name"
        case bio
        case profileImageUrl = "profile_image_url"
        case connectionLengthPreference = "connection_length_preference"
        case isActive = "is_active"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct FeedItem: Codable, Identifiable {
    let id: String
    let author: String
    let text: String
    let createdAt: Date
}
