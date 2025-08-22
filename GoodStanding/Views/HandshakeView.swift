import SwiftUI

struct HandshakeView: View {
    @ObservedObject var store: HandshakeStore
    @ObservedObject var ble: BLEManager

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Status: \(ble.status)").font(.callout).foregroundStyle(.secondary)
                Spacer()
                Button("Start") { ble.start() }.buttonStyle(.borderedProminent)
                Button("Stop") { ble.stop() }.buttonStyle(.bordered)
            }

            GroupBox("Discovered Peers") {
                if ble.discoveredNames.isEmpty {
                    Text("None yet. Open the app on another iPhone and tap Start there too.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(ble.discoveredNames, id: \.self) { Text($0) }
                }
            }

            GroupBox("Handshakes") {
                if store.handshakes.isEmpty {
                    Text("No handshakes yet.").foregroundStyle(.secondary)
                } else {
                    List(store.handshakes) { h in
                        VStack(alignment: .leading) {
                            Text(h.userId).font(.headline)
                            Text("At: \(h.timestamp.formatted())")
                            Text("Expires: \(h.expiresAt.formatted())").foregroundStyle(.secondary)
                        }
                    }
                    .frame(height: 220)
                }
                Button("Clean Expired") { store.cleanupExpired() }
                    .buttonStyle(.bordered)
            }

            Spacer()
        }
        .padding()
        .navigationTitle("Handshake")
    }
}
