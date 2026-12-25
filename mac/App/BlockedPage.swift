import AppKit
import Foundation
import os

private let log = Logger(subsystem: "com.dalmia.badappblock", category: "blocked-page")

/// Connects to the blocker and opens the blocked page in the browser when it blocks a site.
final class BlockedPage: NSObject, AppIPC, @unchecked Sendable {
  private var connection: NSXPCConnection?
  private var lastShown: [String: Date] = [:]
  private let queue = DispatchQueue(label: "BlockedPage")

  func start() {
    queue.async { self.connect() }
  }

  private func connect() {
    guard let name = Bundle.main.object(forInfoDictionaryKey: "FilterMachService") as? String
    else { return }
    let c = NSXPCConnection(machServiceName: name, options: [])
    c.remoteObjectInterface = NSXPCInterface(with: FilterIPC.self)
    c.exportedInterface = NSXPCInterface(with: AppIPC.self)
    c.exportedObject = self
    // The blocker may not be running yet, or may restart. Try again shortly.
    c.invalidationHandler = { [weak self] in
      log.info("Connection to the blocker closed, retrying")
      self?.queue.asyncAfter(deadline: .now() + 5) { self?.connect() }
    }
    // The blocker restarted (for example after an update). Say hello again so it knows the app.
    c.interruptionHandler = { [weak self] in
      log.info("The blocker restarted, registering again")
      self?.queue.asyncAfter(deadline: .now() + 2) { self?.register() }
    }
    c.resume()
    connection = c
    register()
  }

  /// The blocker only learns about the app once the app sends it something.
  private func register() {
    let proxy =
      connection?.remoteObjectProxyWithErrorHandler {
        log.error("Blocker link error: \($0, privacy: .public)")
      } as? FilterIPC
    proxy?.register { log.info("Registered with the blocker") }
  }

  func blocked(_ site: String, browser: String) {
    log.info("Blocker says \(site, privacy: .public) was blocked in \(browser, privacy: .public)")
    queue.async {
      // A site loads many things at once. Show the page at most once per site every 30 seconds.
      if let last = self.lastShown[site], Date.now.timeIntervalSince(last) < 30 { return }
      self.lastShown[site] = .now
      // The page lives on our server, so the address bar shows a normal web address.
      guard let server = Bundle.main.object(forInfoDictionaryKey: "ServerURL") as? String,
        var parts = URLComponents(string: server + "/blocked")
      else { return }
      parts.fragment = site
      guard let url = parts.url else { return }
      // Runs on this queue, not the main one, so the menu bar window never freezes while a
      // browser takes its time to answer.
      let replaced = Self.replaceTab(site: site, browser: browser, with: url)
      // The site can be blocked before the browser has put its address in the tab. Look again.
      self.queue.asyncAfter(deadline: .now() + 1.5) {
        if !Self.replaceTab(site: site, browser: browser, with: url) && !replaced {
          DispatchQueue.main.async { NSWorkspace.shared.open(url) }
        }
      }
    }
  }

  /// Browsers that let another app change a tab's address. Firefox does not.
  private static let scriptable = [
    "com.apple.Safari", "com.google.Chrome", "company.thebrowser.Browser",
    "com.microsoft.edgemac", "com.brave.Browser",
  ]

  /// Loads the blocked page into every tab of the browser that shows the blocked site.
  /// The first time, macOS asks the person to let BadAppBlock control that browser.
  /// False if the browser cannot be controlled, permission was refused, or no tab matched.
  private static func replaceTab(site: String, browser: String, with url: URL) -> Bool {
    guard scriptable.contains(browser) else { return false }
    let source = """
      with timeout of 5 seconds
      tell application id "\(browser)"
        set found to false
        repeat with w in windows
          repeat with t in tabs of w
            set u to URL of t
            if u contains "://\(site)" or u contains ".\(site)" then
              set URL of t to "\(url.absoluteString)"
              set found to true
            end if
          end repeat
        end repeat
        return found
      end tell
      end timeout
      """
    var error: NSDictionary?
    let result = NSAppleScript(source: source)?.executeAndReturnError(&error)
    if let error { log.error("Could not replace the tab: \(error, privacy: .public)") }
    return result?.booleanValue == true
  }
}
