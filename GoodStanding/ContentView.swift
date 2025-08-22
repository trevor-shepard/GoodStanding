import SwiftUI

struct ContentView: View {
    // Build API client
    private let api: APIClient = APIClient(baseURL: AppConfig.baseURL)
    private let tokenStore: TokenStore = KeychainTokenStore()

    @StateObject private var store = HandshakeStore()
    @StateObject private var authVM: AuthViewModel
    @StateObject private var feedVM: FeedViewModel
    @StateObject private var ble: BLEManager

    init() {
        let auth = AuthService(api: APIClient(baseURL: AppConfig.baseURL), tokens: KeychainTokenStore())
        _authVM = StateObject(wrappedValue: AuthViewModel(auth: auth))
        _feedVM = StateObject(wrappedValue: FeedViewModel(feed: FeedService(api: APIClient(baseURL: AppConfig.baseURL), auth: auth)))
        _ble = StateObject(wrappedValue: BLEManager(store: HandshakeStore()))
    }

    var body: some View {
        TabView {
            NavigationStack {
                if authVM.isAuthenticated {
                    FeedView(vm: feedVM)
                        .toolbar {
                            Button("Logout") { authVM.logout() }
                        }
                } else {
                    LoginView(vm: authVM)
                }
            }
            .tabItem { Label("Feed", systemImage: "list.bullet.rectangle") }

            NavigationStack {
                HandshakeView(store: store, ble: ble)
            }
            .tabItem { Label("Handshake", systemImage: "dot.radiowaves.left.and.right") }
        }
    }
}
