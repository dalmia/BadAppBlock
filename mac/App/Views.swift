import Core
import SwiftUI

// Colours from design/mockups/v1/index.md.
extension Color {
  init(hex: UInt32) {
    self.init(
      red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255,
      blue: Double(hex & 0xFF) / 255)
  }
  static let bg = Color(hex: 0x0E1220)
  static let card = Color(hex: 0x1A2034)
  static let line = Color(hex: 0x2A3150)
  static let ink = Color(hex: 0xF2F4FA)
  static let muted = Color(hex: 0xA9B0C6)
  static let accent = Color(hex: 0x2F62F0)
  static let off = Color(hex: 0x3A4260)
  static let wait = Color(hex: 0xFFC56B)
  static let no = Color(hex: 0xFF8A8A)
  static let hint = Color(hex: 0x8A92AA)
}

extension View {
  func box(_ fill: Color, radius: CGFloat, line: Color = .line) -> some View {
    background(fill, in: RoundedRectangle(cornerRadius: radius))
      .overlay(RoundedRectangle(cornerRadius: radius).strokeBorder(line))
  }
}

struct FilledButton: ButtonStyle {
  var height: CGFloat = 42
  var size: CGFloat = 14
  var fill = Color.accent
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(.system(size: size, weight: .semibold))
      .foregroundStyle(.white)
      .frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
      .background(fill, in: RoundedRectangle(cornerRadius: 10))
      .contentShape(Rectangle())
  }
}

struct OutlineButton: ButtonStyle {
  var ink = Color.ink
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(.system(size: 14, weight: .semibold))
      .foregroundStyle(ink)
      .frame(maxWidth: .infinity, minHeight: 42, maxHeight: 42)
      .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.line))
      .contentShape(Rectangle())
  }
}

struct Switch: View {
  let isOn: Bool
  var big = false
  let label: String
  let action: () -> Void

  var body: some View {
    let width: CGFloat = big ? 52 : 42
    let height: CGFloat = big ? 30 : 24
    let knob: CGFloat = big ? 24 : 18
    Button(action: action) {
      Capsule().fill(isOn ? Color.accent : Color.off)
        .frame(width: width, height: height)
        .overlay(alignment: isOn ? .trailing : .leading) {
          Circle().fill(.white).frame(width: knob, height: knob).padding(3)
        }
    }
    .buttonStyle(.plain)
    .accessibilityLabel(label)
    .accessibilityValue(isOn ? "On" : "Off")
  }
}

struct Dot: View {
  let text: String
  let color: Color
  var size: CGFloat = 13
  var body: some View {
    HStack(spacing: size > 13 ? 8 : 6) {
      Circle().fill(color).frame(width: 8, height: 8)
      Text(text)
    }
    .font(.system(size: size, weight: .semibold))
    .foregroundStyle(color)
  }
}

struct Field: View {
  let placeholder: String
  @Binding var text: String
  var size: CGFloat = 15
  var weight: Font.Weight = .regular
  var height: CGFloat = 42
  var fill = Color.card
  var line = Color.line

  var body: some View {
    TextField(
      "", text: $text,
      prompt: Text(placeholder).foregroundStyle(Color.hint)
    )
    .textFieldStyle(.plain)
    .font(.system(size: size, weight: weight))
    .foregroundStyle(Color.ink)
    .padding(.horizontal, 12)
    .frame(height: height)
    .box(fill, radius: 10, line: line)
    .accessibilityLabel(placeholder)
  }
}

// MARK: Window

struct RootView: View {
  enum Tab { case blocks, strict }
  @State private var tab = Tab.blocks
  @State private var editing: Block?

  var body: some View {
    VStack(spacing: 14) {
      HStack(spacing: 4) {
        tabButton("Blocks", .blocks)
        tabButton("Strict mode", .strict)
      }
      .padding(4)
      .box(.card, radius: 10)

      switch (tab, editing) {
      case (.blocks, nil): BlocksView(editing: $editing)
      case (.blocks, let block?): EditBlockView(draft: block, editing: $editing)
      case (.strict, _): StrictView()
      }
    }
    .padding(16)
    .frame(width: 480, height: 560)
    .background(Color.bg)
    .foregroundStyle(Color.ink)
  }

  private func tabButton(_ title: String, _ value: Tab) -> some View {
    Button {
      tab = value
      editing = nil
    } label: {
      Text(title)
        .font(.system(size: 14, weight: .semibold))
        .foregroundStyle(tab == value ? Color.white : Color.muted)
        .frame(maxWidth: .infinity, minHeight: 32, maxHeight: 32)
        .background(tab == value ? Color.accent : .clear, in: RoundedRectangle(cornerRadius: 7))
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
  }
}

// MARK: Blocks tab

struct BlocksView: View {
  @Environment(Model.self) private var model
  @Binding var editing: Block?

  var body: some View {
    let canEdit = model.state.canEditBlocks
    Group {
      if model.state.blocks.isEmpty {
        Text("No blocks yet")
          .font(.system(size: 14))
          .foregroundStyle(Color.muted)
          .frame(maxWidth: .infinity, maxHeight: .infinity)
          .overlay(
            RoundedRectangle(cornerRadius: 12)
              .strokeBorder(Color.line, style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
      } else {
        ScrollView {
          VStack(spacing: 8) {
            ForEach(model.state.blocks) { block in
              HStack(spacing: 12) {
                Button {
                  if canEdit { editing = block }
                } label: {
                  VStack(alignment: .leading, spacing: 2) {
                    Text(block.name).font(.system(size: 15, weight: .semibold))
                    Text(block.sites.count == 1 ? "1 website" : "\(block.sites.count) websites")
                      .font(.system(size: 13))
                      .foregroundStyle(Color.muted)
                  }
                  .frame(maxWidth: .infinity, alignment: .leading)
                  .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Switch(isOn: block.isOn, label: "\(block.name) on or off") {
                  model.toggleBlock(block.id)
                }
                .disabled(!canEdit)
                .opacity(canEdit ? 1 : 0.45)
              }
              .padding(.vertical, 12)
              .padding(.horizontal, 14)
              .box(.card, radius: 12)
            }
          }
        }
        .frame(maxHeight: .infinity, alignment: .top)
      }
    }

    Button("New block") { editing = Block(name: "", isOn: false) }
      .buttonStyle(FilledButton(height: 44, size: 15))
      .disabled(!canEdit)
      .opacity(canEdit ? 1 : 0.45)
  }
}

// MARK: Edit block

struct EditBlockView: View {
  @Environment(Model.self) private var model
  @State var draft: Block
  @Binding var editing: Block?
  @State private var typed = ""
  @State private var invalid = false
  @State private var askDelete = false

  var body: some View {
    HStack(spacing: 12) {
      Field(placeholder: "Block name", text: $draft.name, size: 16, weight: .semibold)
      Switch(isOn: draft.isOn, label: "Block on or off") { draft.isOn.toggle() }
    }

    HStack(spacing: 8) {
      Field(placeholder: "youtube.com", text: $typed, line: invalid ? .no : .line)
        .onSubmit(add)
        .onChange(of: typed) { invalid = false }
      Button("Add", action: add)
        .buttonStyle(FilledButton())
        .frame(width: 64)
    }

    ScrollView {
      if !draft.sites.isEmpty {
        VStack(spacing: 0) {
          ForEach(Array(draft.sites.enumerated()), id: \.element) { i, site in
            if i > 0 { Rectangle().fill(Color.line).frame(height: 1) }
            HStack {
              Text(site).font(.system(size: 15))
              Spacer()
              Button {
                draft.sites.removeAll { $0 == site }
              } label: {
                Text("×")
                  .font(.system(size: 20))
                  .foregroundStyle(Color.muted)
                  .frame(width: 36, height: 36)
                  .contentShape(Rectangle())
              }
              .buttonStyle(.plain)
              .accessibilityLabel("Remove \(site)")
            }
            .padding(.leading, 14)
            .padding(.trailing, 4)
            .frame(height: 44)
          }
        }
        .box(.card, radius: 12)
      }
    }
    .frame(maxHeight: .infinity, alignment: .top)

    if askDelete {
      VStack(alignment: .leading, spacing: 10) {
        Text("Delete \(draft.name)?").font(.system(size: 15, weight: .semibold))
        HStack(spacing: 8) {
          Button("Cancel") { askDelete = false }.buttonStyle(OutlineButton())
          Button("Delete") {
            model.deleteBlock(draft.id)
            editing = nil
          }
          .buttonStyle(FilledButton(fill: Color(hex: 0xD93B3B)))
        }
      }
      .padding(14)
      .box(.card, radius: 12, line: Color(hex: 0x5A2A33))
    } else {
      let isNew = !model.state.blocks.contains { $0.id == draft.id }
      let blank = draft.name.trimmingCharacters(in: .whitespaces).isEmpty
      HStack(spacing: 8) {
        // A new block is not saved yet, so there is nothing to confirm.
        Button("Delete") { if isNew { editing = nil } else { askDelete = true } }
          .buttonStyle(OutlineButton(ink: .no))
        Button("Save") {
          model.saveBlock(draft)
          editing = nil
        }
        .buttonStyle(FilledButton())
        .disabled(blank)
        .opacity(blank ? 0.45 : 1)
      }
    }
  }

  private func add() {
    guard let site = Site.normalize(typed) else {
      invalid = true
      return
    }
    if !draft.sites.contains(site) { draft.sites.append(site) }
    typed = ""
  }
}

// MARK: Strict mode tab

struct StrictView: View {
  @Environment(Model.self) private var model
  @State private var email = ""
  @State private var sending = false
  @State private var notSent = false
  @State private var asking = false
  @State private var askRemove = false

  var body: some View {
    let state = model.state
    let accepted = state.partnerStatus == .accepted

    VStack(spacing: 10) {
      HStack {
        Text("Partner").font(.system(size: 15, weight: .bold))
        Spacer()
        if notSent {
          Dot(text: "Not sent", color: .no)
        } else if state.partnerStatus != .none && state.canChangePartner && !askRemove {
          switch state.partnerStatus {
          case .pending: Dot(text: "Pending", color: .wait)
          case .declined: Dot(text: "Declined", color: .no)
          case .none, .accepted: EmptyView()
          }
          Button("Remove") { askRemove = true }
            .buttonStyle(.plain)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Color.no)
            .padding(.leading, 10)
        } else {
          switch state.partnerStatus {
          case .pending: Dot(text: "Pending", color: .wait)
          case .declined: Dot(text: "Declined", color: .no)
          case .none, .accepted: EmptyView()
          }
        }
      }
      HStack(spacing: 8) {
        // Once an invite is out, show the address that was sent, never stray typing.
        // It unlocks again when Resend is allowed, so a typo can be fixed.
        TimelineView(.periodic(from: .now, by: 1)) { context in
          let locked =
            accepted || !state.canChangePartner || sending
            || (state.partnerStatus == .pending && state.secondsUntilInvite(now: context.date) > 0)
          Field(
            placeholder: "Email", text: locked ? .constant(state.partnerEmail ?? email) : $email,
            height: 40, fill: .bg
          )
          .disabled(locked)
        }
        if !accepted {
          // Ticks every second so the button can count down to when it works again.
          TimelineView(.periodic(from: .now, by: 1)) { context in
            let wait = state.secondsUntilInvite(now: context.date)
            let canSend =
              state.canSendInvite(now: context.date) && !sending
              && !email.trimmingCharacters(in: .whitespaces).isEmpty
            let label =
              wait > 0
              ? "Resend in \(wait / 60):\(String(format: "%02d", wait % 60))"
              : state.partnerStatus == .pending ? "Resend" : "Invite"
            Button {
              send()
            } label: {
              ZStack {
                // Keeps the button the same width while the spinner shows.
                Text(label).opacity(sending ? 0 : 1)
                if sending { ProgressView().controlSize(.small).tint(.white) }
              }
              .font(.system(size: 14, weight: .semibold).monospacedDigit())
              .foregroundStyle(.white)
              .padding(.horizontal, 14)
              .frame(height: 40)
              .background(Color.accent, in: RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)
            .disabled(!canSend)
            .opacity(canSend || sending ? 1 : 0.4)
          }
          .fixedSize()
        }
      }
    }
    .padding(14)
    .box(.card, radius: 12)
    .onAppear { email = state.partnerEmail ?? "" }

    if askRemove {
      VStack(alignment: .leading, spacing: 10) {
        Text("Remove \(state.partnerEmail ?? "partner")?").font(
          .system(size: 15, weight: .semibold))
        HStack(spacing: 8) {
          Button("Cancel") { askRemove = false }.buttonStyle(OutlineButton())
          Button("Remove") {
            model.removePartner()
            email = ""
            askRemove = false
          }
          .buttonStyle(FilledButton(fill: Color(hex: 0xD93B3B)))
        }
      }
      .padding(14)
      .box(.card, radius: 12, line: Color(hex: 0x5A2A33))
    }

    HStack {
      Text("Strict mode").font(.system(size: 15, weight: .bold))
      Spacer()
      Switch(isOn: state.strictOn, big: true, label: "Strict mode on or off") {
        model.turnOnStrict()
      }
      .disabled(!state.canTurnOnStrict)
      .opacity(state.canTurnOnStrict ? 1 : 0.4)
    }
    .padding(14)
    .box(.card, radius: 12)

    Spacer()

    if state.strictOn && state.unlock == .pending {
      Dot(text: "Pending", color: .wait, size: 15).frame(height: 44)
    }
    if state.unlock == .denied {
      Dot(text: "Your request was denied", color: .no, size: 14)
        .padding(.vertical, 8)
        .padding(.horizontal, 14)
        .background(Color(hex: 0x3A1F28), in: Capsule())
    }
    if state.canAskToUnlock {
      Button {
        Task {
          asking = true
          await model.askToUnlock()
          asking = false
        }
      } label: {
        ZStack {
          Text("Ask to unlock").opacity(asking ? 0 : 1)
          if asking { ProgressView().controlSize(.small).tint(.white) }
        }
      }
      .buttonStyle(FilledButton(height: 44, size: 15))
      .disabled(asking)
    }
  }

  private func send() {
    Task {
      sending = true
      let sent = await model.invite(email.trimmingCharacters(in: .whitespaces))
      sending = false
      guard !sent else { return }
      notSent = true
      try? await Task.sleep(for: .seconds(4))
      notSent = false
    }
  }
}
