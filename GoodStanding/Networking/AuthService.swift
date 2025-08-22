import Foundation

final class AuthService: ObservableObject {
    private let api: APIClient
    private let tokens: TokenStore
    @Published private(set) var isAuthenticated: Bool = false
    @Published private(set) var userId: String?

    init(api: APIClient, tokens: TokenStore) {
        self.api = api
        self.tokens = tokens
        // restore token
        if let _ = try? tokens.load() { isAuthenticated = true }
    }

    @MainActor
    func login(username: String, password: String) async -> String? {
        do {
            let res = try await api.login(username: username, password: password)
            print("res", res)
            try tokens.save(token: res.token)
            userId = res.userId
            isAuthenticated = true
            return nil
        } catch {
            isAuthenticated = false
            return error.localizedDescription
        }
    }

    func token() -> String? { try? tokens.load() }

    @MainActor
    func logout() {
        try? tokens.clear()
        isAuthenticated = false
        userId = nil
    }
}
