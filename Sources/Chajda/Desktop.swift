import AppKit
import Carbon.HIToolbox
import Quartz
import SwiftUI

/// A registered shortcut works without observing other applications' keyboard input.
@MainActor
final class Shortcut {
  static let shared = Shortcut()
  private var key: EventHotKeyRef?
  private var handler: EventHandlerRef?
  private var show: (() -> Void)?

  private(set) var active: HotKey?
  func register(_ choice: HotKey?, show: @escaping () -> Void) -> Bool {
    self.show = show
    if choice == nil { return change(nil) }
    if handler == nil {
      var type = EventTypeSpec(
        eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
      let result = InstallEventHandler(
        GetApplicationEventTarget(),
        { _, event, _ in
          var id = EventHotKeyID()
          guard let event,
            GetEventParameter(
              event, EventParamName(kEventParamDirectObject),
              EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
              == noErr,
            id.signature == 0x4348_4A44, id.id == 1
          else { return OSStatus(eventNotHandledErr) }
          DispatchQueue.main.async { Shortcut.shared.show?() }
          return noErr
        }, 1, &type, nil, &handler)
      if result != noErr { return false }
    }
    return change(choice)
  }
  // Reserve the new combination before relinquishing the current one.
  func change(_ choice: HotKey?) -> Bool {
    if active == choice { return true }
    var candidate: EventHotKeyRef?
    if let choice {
      guard choice.allowed, handler != nil else { return false }
      let id = EventHotKeyID(signature: 0x4348_4A44, id: 1)
      guard
        RegisterEventHotKey(
          choice.code, choice.modifiers, id, GetApplicationEventTarget(), 0, &candidate) == noErr
      else { return false }
    }
    if let key, UnregisterEventHotKey(key) != noErr {
      if let candidate { UnregisterEventHotKey(candidate) }
      return false
    }
    key = candidate
    active = choice
    return true
  }
  func select(_ choice: HotKey?) -> Bool {
    guard let action = show else { return false }
    return register(choice, show: action)
  }
  #if DEBUG
    func invokeForTest() {
      var event: EventRef?
      var id = EventHotKeyID(signature: 0x4348_4A44, id: 1)
      guard active != nil,
        CreateEvent(
          nil, OSType(kEventClassKeyboard), UInt32(kEventHotKeyPressed), GetCurrentEventTime(), 0,
          &event) == noErr,
        let event
      else { exit(11) }
      defer { ReleaseEvent(event) }
      guard
        SetEventParameter(
          event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
          MemoryLayout<EventHotKeyID>.size, &id) == noErr,
        SendEventToEventTarget(event, GetApplicationEventTarget()) == noErr
      else { exit(12) }
    }
  #endif
  func stop() {
    if let key { UnregisterEventHotKey(key) }
    key = nil
    active = nil
    if let handler { RemoveEventHandler(handler) }
    handler = nil
    show = nil
  }
}

@MainActor
struct StatusMenu: View {
  @ObservedObject var model: Model
  @Environment(\.openWindow) var openWindow
  var body: some View {
    Button(L("검색창 열기")) { show() }
    Text(
      model.busy ? L("파일 목록 만드는 중") : String(format: L("%@개 색인됨"), model.counts.count.formatted()))
    if let issue = model.hotKeyError { Text(issue) }
    Menu(L("전역 단축키") + " · " + (model.hotKey?.label ?? L("끔"))) {
      Button(L("끔")) { model.choose(nil) }
      ForEach(HotKey.presets, id: \.self) { key in
        Button(key.label) { model.choose(key) }
      }
    }
    Divider()
    Button(L("새로고침")) { model.rebuild() }
    Button(L("검색 설정…")) {
      show()
      model.showOptions = true
    }
    Divider()
    Button(L("찾다 종료")) { NSApp.terminate(nil) }.keyboardShortcut("q")
  }
  func show() {
    QuickPanel.shared.dismiss()
    NSApp.activate(ignoringOtherApps: true)
    openWindow(id: "search")
    model.focusToken += 1
  }
}

@MainActor final class Preview {
  static let shared = Preview()
  private var panel: NSPanel?
  private var view: QLPreviewView?
  var visible: Bool { panel?.isVisible == true }
  func toggle(_ url: URL) {
    if visible {
      close()
      return
    }
    close()
    let window = NSPanel(
      contentRect: NSRect(x: 0, y: 0, width: 680, height: 500),
      styleMask: [.titled, .closable, .resizable, .utilityWindow], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.isFloatingPanel = true
    window.hidesOnDeactivate = true
    window.center()
    guard let bounds = window.contentView?.bounds,
      let preview = QLPreviewView(frame: bounds, style: .normal)
    else { return }
    preview.autoresizingMask = [.width, .height]
    window.contentView = preview
    panel = window
    view = preview
    update(url)
    window.makeKeyAndOrderFront(nil)
  }
  func update(_ url: URL) {
    panel?.title = url.lastPathComponent
    view?.previewItem = url as NSURL
  }
  func owns(_ window: NSWindow?) -> Bool { panel != nil && window === panel }
  func close() {
    view?.close()
    panel?.close()
    panel = nil
    view = nil
  }
}
