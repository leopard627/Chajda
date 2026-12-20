import Carbon.HIToolbox
import SwiftUI

/// Store physical key codes, never user input. Offer only modified combinations.
struct HotKey: Hashable, Codable {
  let modifiers: UInt32
  let code: UInt32
  static let space = UInt32(kVK_Space)
  static let presets = [
    optionKey, controlKey | optionKey, controlKey | shiftKey, optionKey | shiftKey,
  ].map {
    HotKey(modifiers: UInt32($0), code: space)
  }
  static let groups = [
    controlKey | optionKey, controlKey | cmdKey, optionKey | shiftKey,
    controlKey | optionKey | cmdKey,
  ].map(UInt32.init)
  static let letters: [UInt32] = [
    0, 11, 8, 2, 14, 3, 5, 4, 34, 38, 40, 37, 46, 45, 31, 35, 12, 15, 1, 17, 32, 9, 13, 7, 16, 6,
  ]
  var allowed: Bool {
    Self.presets.contains(self) || (Self.groups.contains(modifiers) && Self.letters.contains(code))
  }
  static func symbols(_ flags: UInt32) -> String {
    [(controlKey, "⌃"), (optionKey, "⌥"), (shiftKey, "⇧"), (cmdKey, "⌘")].compactMap {
      flags & UInt32($0.0) != 0 ? $0.1 : nil
    }.joined()
  }
  // Match the user's Latin keyboard layout (e.g. AZERTY) even while an IME is active.
  static func letter(_ code: UInt32) -> String {
    if code == space { return "Space" }
    let source = TISCopyCurrentASCIICapableKeyboardLayoutInputSource().takeRetainedValue()
    if let raw = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) {
      let data = Unmanaged<CFData>.fromOpaque(raw).takeUnretainedValue()
      let layout = UnsafeRawPointer(CFDataGetBytePtr(data)).assumingMemoryBound(
        to: UCKeyboardLayout.self)
      var state: UInt32 = 0
      var length = 0
      var characters = [UniChar](repeating: 0, count: 8)
      if UCKeyTranslate(
        layout, UInt16(code), UInt16(kUCKeyActionDisplay), 0, UInt32(LMGetKbdType()),
        UInt32(kUCKeyTranslateNoDeadKeysMask), &state, characters.count, &length, &characters)
        == noErr, length > 0
      {
        return String(decoding: characters.prefix(length), as: UTF16.self).uppercased()
      }
    }
    guard let i = letters.firstIndex(of: code) else { return "?" }
    return String(UnicodeScalar(65 + i)!)
  }
  var label: String { Self.symbols(modifiers) + " " + Self.letter(code) }
  static var saved: HotKey? {
    guard let data = UserDefaults.standard.data(forKey: "globalHotKey"),
      let key = try? JSONDecoder().decode(HotKey.self, from: data), key.allowed
    else { return nil }
    return key
  }
}

struct ShortcutMenu: View {
  @ObservedObject var model: Model
  var body: some View {
    Menu {
      Button {
        model.choose(nil)
      } label: {
        if model.hotKey == nil { Label(L("끔"), systemImage: "checkmark") } else { Text(L("끔")) }
      }
      Divider()
      ForEach(HotKey.presets, id: \.self) { key in choice(key) }
      Divider()
      ForEach(HotKey.groups, id: \.self) { flags in
        Menu(HotKey.symbols(flags) + " A–Z") {
          ForEach(HotKey.letters, id: \.self) { code in choice(HotKey(modifiers: flags, code: code))
          }
        }
      }
    } label: {
      HStack(spacing: 5) {
        Image(systemName: model.hotKeyError == nil ? "keyboard" : "exclamationmark.triangle")
        Text(model.hotKey?.label ?? L("끔"))
      }
    }
    .fixedSize()
    .help(L("전역 단축키"))
    .accessibilityLabel(L("전역 단축키"))
    .accessibilityValue(model.hotKey?.label ?? L("끔"))
  }
  @ViewBuilder private func choice(_ key: HotKey) -> some View {
    Button {
      model.choose(key)
    } label: {
      if model.hotKey == key { Label(key.label, systemImage: "checkmark") } else { Text(key.label) }
    }
  }
}
