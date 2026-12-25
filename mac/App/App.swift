import AppKit
import SwiftUI

@main
struct BadAppBlockApp: App {
  @NSApplicationDelegateAdaptor private var delegate: AppDelegate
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

/// Opening the app from Spotlight or Finder shows its menu bar window, whether it was running or not.
final class AppDelegate: NSObject, NSApplicationDelegate {
  func applicationDidFinishLaunching(_ notification: Notification) {
    // The menu bar icon appears a moment after launch.
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { Self.openMenuBarWindow() }
  }

  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
    Self.openMenuBarWindow()
    return false
  }

  /// SwiftUI has no call to open a menu bar window, so click the app's own menu bar icon.
  @MainActor static func openMenuBarWindow() {
    NSApp.activate()
    for window in NSApp.windows where window.className.contains("NSStatusBarWindow") {
      if let button = statusButton(in: window.contentView) {
        button.performClick(nil)
        return
      }
    }
  }

  @MainActor private static func statusButton(in view: NSView?) -> NSStatusBarButton? {
    guard let view else { return nil }
    if let button = view as? NSStatusBarButton { return button }
    for child in view.subviews {
      if let button = statusButton(in: child) { return button }
    }
    return nil
  }
}
