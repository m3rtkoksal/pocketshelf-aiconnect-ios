import SwiftUI

struct RootTabView: View {
    var body: some View {
        TabView {
            ShelfListView()
                .tabItem { Label("Shelf", systemImage: "books.vertical") }
            AIConnectView()
                .tabItem { Label("AI Connect", systemImage: "sparkles") }
            BridgeLogView()
                .tabItem { Label("Bridge Log", systemImage: "list.bullet.rectangle") }
        }
        .tint(Color(red: 0.45, green: 0.28, blue: 0.16))
    }
}
