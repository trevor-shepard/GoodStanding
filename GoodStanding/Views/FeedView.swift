import SwiftUI

struct FeedView: View {
    @ObservedObject var vm: FeedViewModel

    var body: some View {
        List {
            if let err = vm.error {
                Text("Error: \(err)").foregroundStyle(.red)
            }
            ForEach(vm.items) { item in
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.author).font(.headline)
                    Text(item.text)
                    Text(item.createdAt.formatted()).font(.caption).foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
            }
        }
        .navigationTitle("Feed")
        .task { await vm.refresh() }
        .refreshable { await vm.refresh() }
    }
}
