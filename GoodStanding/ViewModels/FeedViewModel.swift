import Foundation

@MainActor
final class FeedViewModel: ObservableObject {
    @Published private(set) var items: [FeedItem] = []
    @Published var error: String?

    private let feed: FeedService

    init(feed: FeedService) { self.feed = feed }

    func refresh() async {
        await feed.refresh()
        items = feed.items
        error = feed.errorMessage
    }
}
