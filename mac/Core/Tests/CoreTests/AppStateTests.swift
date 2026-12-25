import Foundation
import Testing

@testable import Core

@Suite struct AppStateTests {
  let ready = AppState(
    partnerEmail: "p@example.com", partnerStatus: .accepted, partnerKey: Data([1]))

  @Test("a new state starts empty with strict mode off")
  func defaults() {
    let s = AppState()
    #expect(s.blocks.isEmpty && s.partnerEmail == nil && s.partnerStatus == .none)
    #expect(s.partnerKey == nil && s.partnerCredentialId == nil && !s.strictOn)
    #expect(s.unlock == .none && s.unlockChallenge == nil && s.lastInviteSent == nil)
  }

  @Test("blocks and partner can be changed only while strict mode is off")
  func editingLockedByStrict() {
    var s = ready
    #expect(s.canEditBlocks && s.canChangePartner)
    s.strictOn = true
    #expect(!s.canEditBlocks && !s.canChangePartner)
  }

  @Test("strict mode can be turned on only once a partner accepted and their passkey is saved")
  func strictNeedsAcceptedPartner() {
    #expect(ready.canTurnOnStrict)
    for status in [PartnerStatus.none, .pending, .declined] {
      var s = ready
      s.partnerStatus = status
      #expect(!s.canTurnOnStrict, "\(status)")
    }
    var noKey = ready
    noKey.partnerKey = nil
    #expect(!noKey.canTurnOnStrict)
    var on = ready
    on.strictOn = true
    #expect(!on.canTurnOnStrict)
  }

  @Test("an invite can be re-sent only 10 minutes after the last one")
  func inviteRateLimit() {
    let sent = Date(timeIntervalSince1970: 1_000_000)
    var s = AppState()
    #expect(s.canSendInvite(now: sent))
    s.lastInviteSent = sent
    #expect(!s.canSendInvite(now: sent.addingTimeInterval(599)))
    #expect(s.canSendInvite(now: sent.addingTimeInterval(600)))
    s.strictOn = true
    #expect(!s.canSendInvite(now: sent.addingTimeInterval(6000)))
  }

  @Test("asking to unlock works only in strict mode and not while a request waits")
  func askToUnlock() {
    var s = ready
    #expect(!s.canAskToUnlock)
    s.strictOn = true
    #expect(s.canAskToUnlock)
    s.unlock = .denied
    #expect(s.canAskToUnlock)
    s.unlock = .pending
    #expect(!s.canAskToUnlock)
  }

  @Test("the state survives being saved and loaded")
  func codableRoundTrip() throws {
    let s = AppState(
      blocks: [Block(name: "V", sites: ["youtube.com"])], partnerEmail: "p@example.com",
      partnerStatus: .accepted, partnerKey: Data([1, 2]), partnerCredentialId: "abc",
      strictOn: true,
      unlock: .pending, unlockChallenge: Data([3]), lastInviteSent: Date(timeIntervalSince1970: 5))
    let back = try JSONDecoder().decode(AppState.self, from: JSONEncoder().encode(s))
    #expect(back == s)
  }
}

@Test("the resend countdown runs from 10 minutes down to zero after an invite")
func resendCountdown() {
  let sent = Date(timeIntervalSince1970: 1_000_000)
  let state = AppState(lastInviteSent: sent)
  #expect(state.secondsUntilInvite(now: sent) == 600)
  #expect(state.secondsUntilInvite(now: sent.addingTimeInterval(19.2)) == 581)
  #expect(state.secondsUntilInvite(now: sent.addingTimeInterval(600)) == 0)
  #expect(state.secondsUntilInvite(now: sent.addingTimeInterval(9999)) == 0)
  #expect(AppState().secondsUntilInvite(now: sent) == 0)
}
