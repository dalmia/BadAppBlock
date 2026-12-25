import Foundation

/// Listens for the app and tells it about sites blocked for a browser, so it can open the blocked page.
final class FilterListener: NSObject, NSXPCListenerDelegate, FilterIPC, @unchecked Sendable {
  static let shared = FilterListener()
  private let lock = NSLock()
  private var app: NSXPCConnection?

  func start() {
    let info = Bundle.main.object(forInfoDictionaryKey: "NetworkExtension") as? [String: Any]
    guard let name = info?["NEMachServiceName"] as? String else { return }
    let listener = NSXPCListener(machServiceName: name)
    listener.delegate = self
    listener.resume()
  }

  func listener(_ listener: NSXPCListener, shouldAcceptNewConnection c: NSXPCConnection) -> Bool {
    // Only the BadAppBlock app, signed by the same team, may connect.
    let appID = Bundle.main.object(forInfoDictionaryKey: "AppBundleID") as? String ?? ""
    let teamID = Bundle.main.object(forInfoDictionaryKey: "TeamID") as? String ?? ""
    c.setCodeSigningRequirement(
      "anchor apple generic and identifier \"\(appID)\" and certificate leaf[subject.OU] = \"\(teamID)\""
    )
    c.exportedInterface = NSXPCInterface(with: FilterIPC.self)
    c.exportedObject = self
    c.remoteObjectInterface = NSXPCInterface(with: AppIPC.self)
    c.invalidationHandler = { [weak self, weak c] in
      self?.lock.withLock { if self?.app === c { self?.app = nil } }
    }
    c.resume()
    log.info("The app connected")
    lock.withLock { app = c }
    return true
  }

  func register(_ reply: @escaping () -> Void) { reply() }

  func tell(_ site: String, browser: String) {
    let proxy = lock.withLock { app?.remoteObjectProxy as? AppIPC }
    log.info("Telling the app: \(proxy == nil ? "no app connected" : "sent", privacy: .public)")
    proxy?.blocked(site, browser: browser)
  }
}
