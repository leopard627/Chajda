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

  func register(show: @escaping () -> Void) -> Bool {
    self.show = show
    if key != nil { return true }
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
    let id = EventHotKeyID(signature: 0x4348_4A44, id: 1)
    return RegisterEventHotKey(
      UInt32(kVK_Space), UInt32(optionKey), id,
      GetApplicationEventTarget(), 0, &key) == noErr
  }
  #if DEBUG
    func invokeForTest() { show?() }
  #endif
  func stop() {
    if let key { UnregisterEventHotKey(key) }
    key = nil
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
    if model.hotKeyUnavailable { Text(L("⌥ Space 사용 중")) }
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
