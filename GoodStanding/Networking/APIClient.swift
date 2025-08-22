import Foundation


final class APIClient {
    let baseURL: URL
    init(baseURL: URL) { self.baseURL = baseURL }

    func login(username: String, password: String) async throws -> LoginResponse {
        let url = baseURL.appendingPathComponent("/auth/login")
        print("url: \(url)")
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONEncoder().encode(LoginRequest(username: username, password: password))
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw NSError(domain: "API", code: 1, userInfo: [NSLocalizedDescriptionKey: "Login failed"])
        }
        return try JSONDecoder().decode(LoginResponse.self, from: data)
    }

    func fetchFeed(token: String) async throws -> [FeedItem] {
        let url = baseURL.appendingPathComponent("/feed")
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw NSError(domain: "API", code: 2, userInfo: [NSLocalizedDescriptionKey: "Fetch feed failed"])
        }
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        return try dec.decode([FeedItem].self, from: data)
    }
}

// Helper to read config from Info.plist
enum AppConfig {
    static var baseURL: URL {
        if let s = Bundle.main.object(forInfoDictionaryKey: "API_BASE_URL") as? String,
           let u = URL(string: s) { return u }
        return URL(string: "https://api.example.com")!
    }
    static var useMock: Bool {
        (Bundle.main.object(forInfoDictionaryKey: "USE_MOCK_API") as? Bool) ?? false
    }
}
