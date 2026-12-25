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

  /// The blocked sites right now. The app sets this whenever blocks change.
  private var sites: [String] = []

  /// Called by the app when blocks change. Checks open tabs at once, then every 5 seconds.
  func update(sites: [String]) {
    queue.async {
      let first = self.sites.isEmpty && self.timer == nil
      self.sites = sites
      self.checkTabs()
      if first { self.startTimer() }
    }
  }

  private var timer: DispatchSourceTimer?

  /// A browser can show a blocked site from its own saved copy without connecting, which the
  /// blocker never sees. So open tabs are checked every 5 seconds too.
  private func startTimer() {
    let t = DispatchSource.makeTimerSource(queue: queue)
    t.schedule(deadline: .now() + 5, repeating: 5)
    t.setEventHandler { [weak self] in self?.checkTabs() }
    t.resume()
    timer = t
  }

  func blocked(_ site: String, browser: String) {
    log.info("Blocker says \(site, privacy: .public) was blocked in \(browser, privacy: .public)")
    queue.async {
      if Self.scriptable.contains(browser) {
        // The site can be blocked before the browser has put its address in the tab. Look again.
        self.checkTabs()
        self.queue.asyncAfter(deadline: .now() + 1.5) { self.checkTabs() }
        return
      }
      // Firefox cannot be told to change a tab, so open the page in a new one,
      // at most once per site every 30 seconds.
      if let last = self.lastShown[site], Date.now.timeIntervalSince(last) < 30 { return }
      self.lastShown[site] = .now
      if let url = Self.pageURL(site) { DispatchQueue.main.async { NSWorkspace.shared.open(url) } }
    }
  }

  /// The quote page on our server, so the address bar shows a normal web address.
  private static func pageURL(_ site: String) -> URL? {
    guard let server = Bundle.main.object(forInfoDictionaryKey: "ServerURL") as? String,
      var parts = URLComponents(string: server + "/blocked")
    else { return nil }
    parts.fragment = site
    return parts.url
  }

  /// Browsers that let another app change a tab's address. Firefox does not.
  private static let scriptable = [
    "com.apple.Safari", "com.google.Chrome", "company.thebrowser.Browser",
    "com.microsoft.edgemac", "com.brave.Browser",
  ]

  /// Turns every tab showing a blocked site into the quote page, in every open browser that
  /// allows it. Runs on this queue, never the main one, so the window never freezes.
  /// Browsers that are not open are left alone, so this never opens one.
  private func checkTabs() {
    guard !sites.isEmpty, let page = Self.pageURL("x")?.absoluteString.dropLast(1) else { return }
    let list = sites.map { "\"\($0)\"" }.joined(separator: ", ")
    for browser in Self.scriptable
    where !NSRunningApplication.runningApplications(withBundleIdentifier: browser).isEmpty {
      let source = """
        with timeout of 5 seconds
        tell application id "\(browser)"
          repeat with w in windows
            try
              repeat with t in tabs of w
                set u to URL of t
                if u does not start with "\(page)" then
                  repeat with s in {\(list)}
                    if u contains ("://" & s) or u contains ("." & s) then
                      set URL of t to "\(page)" & s
                      exit repeat
                    end if
                  end repeat
                end if
              end repeat
            end try
          end repeat
        end tell
        end timeout
        """
      var error: NSDictionary?
      NSAppleScript(source: source)?.executeAndReturnError(&error)
      if let error {
        log.error(
          "Could not check tabs in \(browser, privacy: .public): \(error, privacy: .public)")
      }
    }
  }
}
