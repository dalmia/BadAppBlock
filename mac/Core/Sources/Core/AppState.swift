import Foundation

public enum PartnerStatus: String, Codable, Sendable { case none, pending, declined, accepted }

public enum UnlockStatus: String, Codable, Sendable { case none, pending, denied }

public struct AppState: Codable, Equatable, Sendable {
  public var blocks: [Block]
  public var partnerEmail: String?
  public var partnerStatus: PartnerStatus
  /// The partner's passkey public key, SPKI DER.
  public var partnerKey: Data?
  /// base64url
  public var partnerCredentialId: String?
  public var strictOn: Bool
  public var unlock: UnlockStatus
  public var unlockChallenge: Data?
  public var lastInviteSent: Date?

  public init(
    blocks: [Block] = [], partnerEmail: String? = nil, partnerStatus: PartnerStatus = .none,
    partnerKey: Data? = nil, partnerCredentialId: String? = nil, strictOn: Bool = false,
    unlock: UnlockStatus = .none, unlockChallenge: Data? = nil, lastInviteSent: Date? = nil
  ) {
    self.blocks = blocks
    self.partnerEmail = partnerEmail
    self.partnerStatus = partnerStatus
    self.partnerKey = partnerKey
    self.partnerCredentialId = partnerCredentialId
    self.strictOn = strictOn
    self.unlock = unlock
    self.unlockChallenge = unlockChallenge
    self.lastInviteSent = lastInviteSent
  }

  /// Covers add, edit, delete and switching a block on or off.
  public var canEditBlocks: Bool { !strictOn }
  public var canChangePartner: Bool { !strictOn }
  public var canTurnOnStrict: Bool { partnerStatus == .accepted && partnerKey != nil && !strictOn }
  public var canAskToUnlock: Bool { strictOn && unlock != .pending }

  public func canSendInvite(now: Date) -> Bool {
    !strictOn && secondsUntilInvite(now: now) == 0
  }

  /// Whole seconds until another invite may be sent, for the Resend countdown. 0 when it may.
  public func secondsUntilInvite(now: Date) -> Int {
    guard let last = lastInviteSent else { return 0 }
    return max(0, Int(last.addingTimeInterval(10 * 60).timeIntervalSince(now).rounded(.up)))
  }
}
