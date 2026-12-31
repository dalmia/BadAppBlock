import AppKit
import Core
import Foundation
import NetworkExtension
import Observation
import ServiceManagement
import SystemExtensions
import os

private let log = Logger(subsystem: "BadAppBlock", category: "app")

/// Holds the app state, saves it, sends the blocklist to the filter and talks to the server.
@MainActor @Observable
final class Model: NSObject {
  private(set) var state: AppState
  private let folder: URL
  private let device: Device
  private let blockedPage = BlockedPage()
  private let server = URL(
    string: Bundle.main.object(forInfoDictionaryKey: "ServerURL") as! String)!

  struct Device: Codable {
    let deviceId: String
    let deviceSecret: String
  }

  override init() {
    folder = URL.applicationSupportDirectory.appending(path: "BadAppBlock")
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let stateFile = folder.appending(path: "state.json")
    let deviceFile = folder.appending(path: "device.json")
    var state =
      (try? Data(contentsOf: stateFile)).flatMap {
        try? JSONDecoder().decode(AppState.self, from: $0)
      } ?? AppState()
    // "Your request was denied" only shows for 5 seconds, so it does not survive a restart.
    if state.unlock == .denied { state.unlock = .none }
    self.state = state
    if let data = try? Data(contentsOf: deviceFile),
      let device = try? JSONDecoder().decode(Device.self, from: data)
    {
      self.device = device
    } else {
      device = Device(deviceId: UUID().uuidString, deviceSecret: Base64URL.encode(Self.random32()))
      try? JSONEncoder().encode(device).write(to: deviceFile, options: .atomic)
    }
    super.init()
    addToLoginItemsOnce()

    let request = OSSystemExtensionRequest.activationRequest(
      forExtensionWithIdentifier: (Bundle.main.bundleIdentifier ?? "") + ".filter", queue: .main)
    request.delegate = self
    OSSystemExtensionManager.shared.submitRequest(request)
    blockedPage.start()
    blockedPage.update(sites: Blocklist(blocks: state.blocks).hosts)

    Task {
      while true {
        await checkStatus()
        try? await Task.sleep(for: .seconds(60))
      }
    }

    // Also check the moment the window opens, so a partner's answer shows straight away.
    NotificationCenter.default.addObserver(
      forName: NSWindow.didBecomeKeyNotification, object: nil, queue: .main
    ) { [weak self] _ in
      MainActor.assumeIsolated { self?.windowOpened() }
    }
  }

  private func windowOpened() {
    Task { await checkStatus() }
  }

  // MARK: Blocks

  func saveBlock(_ block: Block) {
    guard state.canEditBlocks else { return }
    if let i = state.blocks.firstIndex(where: { $0.id == block.id }) {
      state.blocks[i] = block
    } else {
      state.blocks.append(block)
    }
    blocksChanged()
  }

  func deleteBlock(_ id: UUID) {
    guard state.canEditBlocks else { return }
    state.blocks.removeAll { $0.id == id }
    blocksChanged()
  }

  func toggleBlock(_ id: UUID) {
    guard state.canEditBlocks, let i = state.blocks.firstIndex(where: { $0.id == id }) else {
      return
    }
    state.blocks[i].isOn.toggle()
    blocksChanged()
  }

  private func blocksChanged() {
    save()
    blockedPage.update(sites: Blocklist(blocks: state.blocks).hosts)
    Task { await saveFilter() }
  }

  private func saveFilter() async {
    let manager = NEFilterManager.shared()
    try? await manager.loadFromPreferences()
    let config = NEFilterProviderConfiguration()
    config.filterSockets = true
    config.filterPackets = false
    config.organization = "BadAppBlock"
    config.vendorConfiguration = ["hosts": Blocklist(blocks: state.blocks).hosts]
    manager.providerConfiguration = config
    manager.localizedDescription = "BadAppBlock"
    manager.isEnabled = true
    try? await manager.saveToPreferences()
  }

  // MARK: Partner and strict mode

  /// True when the server sent the invite.
  @discardableResult func invite(_ email: String) async -> Bool {
    guard state.canSendInvite(now: .now) else { return false }
    let ownerName = NSFullUserName().split(separator: " ").first.map(String.init) ?? NSUserName()
    guard
      await post(
        "invite",
        [
          "deviceId": device.deviceId, "deviceSecret": device.deviceSecret,
          "ownerName": ownerName, "partnerEmail": email,
        ]) != nil
    else { return false }
    state.partnerEmail = email
    state.partnerStatus = .pending
    state.lastInviteSent = .now
    save()
    return true
  }

  /// Forgets the partner so someone else can be invited. Only while strict mode is off.
  func removePartner() {
    guard state.canChangePartner else { return }
    state.partnerEmail = nil
    state.partnerStatus = .none
    state.partnerKey = nil
    state.partnerCredentialId = nil
    save()
  }

  func turnOnStrict() {
    guard state.canTurnOnStrict else { return }
    state.strictOn = true
    save()
    Task { await checkStatus() }
  }

  /// True when the server sent the unlock request.
  @discardableResult func askToUnlock() async -> Bool {
    guard state.canAskToUnlock else { return false }
    let challenge = Self.random32()
    state.unlockChallenge = challenge
    save()
    guard
      await post(
        "unlock",
        [
          "deviceId": device.deviceId, "deviceSecret": device.deviceSecret,
          "challenge": Base64URL.encode(challenge),
        ]) != nil
    else { return false }
    state.unlock = .pending
    save()
    return true
  }

  private struct StatusReply: Decodable {
    struct Partner: Decodable {
      let status: String
      let credentialId: String?
      let publicKey: String?
    }
    struct Unlock: Decodable {
      let status: String
      let assertion: Assertion?
    }
    struct Assertion: Decodable {
      let authenticatorData: String
      let clientDataJSON: String
      let signature: String
    }
    let partner: Partner?
    let unlock: Unlock?
  }

  private func checkStatus() async {
    log.info("Checking the server")
    guard
      let data = await post(
        "status",
        [
          "deviceId": device.deviceId, "deviceSecret": device.deviceSecret,
          "strict": state.strictOn,
        ]
      ),
      let reply = try? JSONDecoder().decode(StatusReply.self, from: data)
    else { return }

    // Once a partner has accepted, their key never changes, so the server cannot swap it.
    if let partner = reply.partner, state.partnerStatus != .accepted {
      if partner.status == "accepted", let id = partner.credentialId,
        let key = partner.publicKey.flatMap(Base64URL.decode)
      {
        state.partnerStatus = .accepted
        state.partnerKey = key
        state.partnerCredentialId = id
      } else if partner.status == "declined" {
        state.partnerStatus = .declined
      }
    }

    if let unlock = reply.unlock, state.unlock == .pending {
      if unlock.status == "approved" {
        if let a = unlock.assertion, let key = state.partnerKey,
          let challenge = state.unlockChallenge,
          let authenticatorData = Base64URL.decode(a.authenticatorData),
          let clientDataJSON = Base64URL.decode(a.clientDataJSON),
          let signature = Base64URL.decode(a.signature),
          Passkey.verify(
            publicKey: key, authenticatorData: authenticatorData, clientDataJSON: clientDataJSON,
            signature: signature, expectedChallenge: challenge)
        {
          state.strictOn = false
          state.unlockChallenge = nil
        }
        state.unlock = .none
      } else if unlock.status == "expired" {
        // The partner did not answer in time. Offer Ask to unlock again.
        state.unlock = .none
      } else if unlock.status == "denied" {
        state.unlock = .denied
        Task {
          try? await Task.sleep(for: .seconds(5))
          if state.unlock == .denied {
            state.unlock = .none
            save()
          }
        }
      }
    }
    save()
  }

  /// Returns the reply body, or nil on any network error or a status other than 200.
  private func post(_ path: String, _ body: [String: Any]) async -> Data? {
    var request = URLRequest(url: server.appending(path: path))
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.httpBody = try? JSONSerialization.data(withJSONObject: body)
    guard let (data, response) = try? await URLSession.shared.data(for: request),
      (response as? HTTPURLResponse)?.statusCode == 200
    else { return nil }
    return data
  }

  private func save() {
    try? JSONEncoder().encode(state).write(
      to: folder.appending(path: "state.json"), options: .atomic)
  }

  // MARK: Open at login

  private func addToLoginItemsOnce() {
    let key = "addedToLoginItems"
    guard
      LoginItem.shouldAdd(
        appPath: Bundle.main.bundlePath, alreadyAdded: UserDefaults.standard.bool(forKey: key))
    else { return }
    do {
      if SMAppService.mainApp.status != .enabled { try SMAppService.mainApp.register() }
      UserDefaults.standard.set(true, forKey: key)
      log.info("Added to Open at Login")
    } catch {
      log.error("Could not add to Open at Login: \(error, privacy: .public)")
    }
  }

  private static func random32() -> Data {
    Data((0..<32).map { _ in UInt8.random(in: .min ... .max) })
  }
}

extension Model: OSSystemExtensionRequestDelegate {
  nonisolated func request(
    _ request: OSSystemExtensionRequest,
    actionForReplacingExtension existing: OSSystemExtensionProperties,
    withExtension ext: OSSystemExtensionProperties
  ) -> OSSystemExtensionRequest.ReplacementAction { .replace }

  nonisolated func requestNeedsUserApproval(_ request: OSSystemExtensionRequest) {
    log.info("The blocker is waiting for approval in System Settings")
  }

  nonisolated func request(
    _ request: OSSystemExtensionRequest, didFinishWithResult result: OSSystemExtensionRequest.Result
  ) {
    Task { @MainActor in await saveFilter() }
  }

  nonisolated func request(_ request: OSSystemExtensionRequest, didFailWithError error: Error) {
    log.error("The blocker could not be installed: \(error, privacy: .public)")
  }
}
