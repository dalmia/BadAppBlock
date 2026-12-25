import SwiftUI

@main
struct BadAppBlockApp: App {
  @State private var model = Model()

  var body: some Scene {
    MenuBarExtra("BadAppBlock", systemImage: "shield.lefthalf.filled") {
      RootView()
        .environment(model)
        .preferredColorScheme(.dark)
    }
    .menuBarExtraStyle(.window)
  }
}
