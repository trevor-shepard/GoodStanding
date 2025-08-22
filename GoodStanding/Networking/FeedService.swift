import Foundation

final class FeedService: ObservableObject {
    private let api: APIClient
    private let auth: AuthService
    @Published private(set) var items: [FeedItem] = []
    @Published private(set) var errorMessage: String?

    init(api: APIClient, auth: AuthService) {
        self.api = api
        self.auth = auth
    }

    @MainActor
    func refresh() async {
        guard let token = auth.token() else { errorMessage = "No token"; return }
        do {
            let list = try await api.fetchFeed(token: token)
            items = list.sorted { $0.createdAt > $1.createdAt }
            self.errorMessage = nil
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }
}
