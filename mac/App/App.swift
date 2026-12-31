import AppKit
import SwiftUI

@main
struct BadAppBlockApp: App {
  @NSApplicationDelegateAdaptor private var delegate: AppDelegate

  var body: some Scene {
    MenuBarExtra("BadAppBlock", systemImage: "shield.lefthalf.filled") {
      RootView()
        .environment(delegate.model)
        .preferredColorScheme(.dark)
    }
    .menuBarExtraStyle(.window)
  }
}

/// Opening the app from Spotlight or Finder shows the same screen as a normal window,
/// whether it was running or not. A crowded menu bar can hide the menu bar icon.
@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
  let model = Model()
  private var window: NSWindow?

  func applicationDidFinishLaunching(_ notification: Notification) {
    // Opened at login: only the menu bar icon shows.
    let launch = NSAppleEventManager.shared().currentAppleEvent?.paramDescriptor(
      forKeyword: keyAEPropData)
    if launch?.enumCodeValue != keyAELaunchedAsLogInItem { showWindow() }
  }

  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
    showWindow()
    return false
  }

  private func showWindow() {
    if window == nil {
      let content = RootView().environment(model).preferredColorScheme(.dark)
      let window = NSWindow(contentViewController: NSHostingController(rootView: content))
      window.title = "BadAppBlock"
      window.styleMask = [.titled, .closable]
      window.isReleasedWhenClosed = false
      window.center()
      // Like the menu bar window, it closes when you click anywhere else.
      NotificationCenter.default.addObserver(
        forName: NSWindow.didResignKeyNotification, object: window, queue: .main
      ) { note in (note.object as? NSWindow)?.orderOut(nil) }
      self.window = window
    }
    NSApp.activate()
    window?.makeKeyAndOrderFront(nil)
  }
}
