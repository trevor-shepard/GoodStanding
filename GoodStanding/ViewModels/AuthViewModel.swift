import Foundation

@MainActor
final class AuthViewModel: ObservableObject {
    @Published var username: String = ""
    @Published var password: String = ""
    @Published var error: String?

    private let auth: AuthService

    init(auth: AuthService) { self.auth = auth }

    var isAuthenticated: Bool { auth.isAuthenticated }

    func login() async {
        error = await auth.login(username: username, password: password)
    }

    func logout() { auth.logout() }
}
