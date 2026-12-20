import Carbon.HIToolbox
import ChajdaCore
import SwiftUI

@main struct ChajdaApp: App {
  @StateObject private var model = Model()
  @NSApplicationDelegateAdaptor(Delegate.self) private var delegate
  private var appDirection: LayoutDirection {
    let locale = Bundle.main.preferredLocalizations.first ?? "en"
    return Locale.Language(identifier: locale).characterDirection == .rightToLeft
      ? .rightToLeft : .leftToRight
  }
  var body: some Scene {
    Window(L("찾다"), id: "search") {
      MainView(model: model)
        .environment(\.layoutDirection, appDirection)
    }
    .defaultSize(width: 950, height: 610)
    .windowStyle(.hiddenTitleBar)
    .commands {
      CommandGroup(replacing: .newItem) {
        Button(L("검색창으로 이동")) { model.focusToken += 1 }.keyboardShortcut("f")
        Button(L("검색 위치 추가…")) { model.add() }.keyboardShortcut("o", modifiers: [.command, .shift])
        Button(L("새로고침")) { model.rebuild() }.keyboardShortcut("r")
        Divider()
        Button(L("열기")) { if let row = model.current { model.open(row) } }
          .keyboardShortcut("o").disabled(model.current == nil || model.searching)
        Button(L("Finder에서 보기")) { if let row = model.current { model.reveal(row) } }
          .keyboardShortcut(.return).disabled(model.current == nil || model.searching)
        Button(L("미리보기")) { if let row = model.current { Preview.shared.toggle(row.url) } }
          .keyboardShortcut("y").disabled(model.current == nil || model.searching)
        Button(L("경로 복사")) { if let row = model.current { model.copy(row) } }
          .keyboardShortcut("c", modifiers: [.command, .option]).disabled(
            model.current == nil || model.searching)
      }
      CommandGroup(replacing: .appSettings) {
        Button(L("검색 설정…")) { model.showOptions.toggle() }.keyboardShortcut(",")
      }
    }
    MenuBarExtra(L("찾다"), systemImage: "doc.text.magnifyingglass") {
      StatusMenu(model: model).environment(\.layoutDirection, appDirection)
    }
  }
}
final class Delegate: NSObject, NSApplicationDelegate {
  func applicationDidFinishLaunching(_ notification: Notification) {
    NSApp.setActivationPolicy(.regular)
    NSApp.activate(ignoringOtherApps: true)
  }
  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
  func applicationWillTerminate(_ notification: Notification) { Shortcut.shared.stop() }
}

struct MainView: View {
  @ObservedObject var model: Model
  @FocusState private var focused: Bool
  @State private var monitor: Any?
  var body: some View {
    HStack(spacing: 0) {
      SidePanel(model: model)
        .frame(width: 209)
        .background(Color.panel)
      Divider()
      VStack(spacing: 0) {
        searchBar.padding(.horizontal, 22).padding(.top, 28).padding(.bottom, 16)
        if model.landing || model.roots.isEmpty {
          Landing(model: model)
        } else {
          ResultList(model: model)
        }
        Divider()
        footer
      }
      .background(Color(nsColor: .textBackgroundColor))
    }
    .frame(minWidth: 855, minHeight: 520)
    .ignoresSafeArea(.container, edges: .top)
    .tint(.jade)
    .onAppear {
      model.start()
      if !model.demo || model.probe {
        let registered = Shortcut.shared.register(model.hotKey) { [weak model] in
          guard let model else { return }
          Preview.shared.close()
          QuickPanel.shared.toggle(model)
        }
        if !registered {
          model.hotKeyError = (model.hotKey?.label ?? "") + " · " + L("단축키 사용 중")
          model.hotKey = nil
        }
      }
      DispatchQueue.main.async { focused = true }
      if monitor == nil {
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
          if Preview.shared.owns(event.window) {
            switch event.keyCode {
            case 49, 53:
              Preview.shared.close()
              return nil
            case 125, 126:
              model.move(event.keyCode == 125 ? 1 : -1)
              return nil
            default: return event
            }
          }
          guard event.window?.isKeyWindow == true, !model.showOptions,
            event.window?.attachedSheet == nil, !(event.window is NSPanel),
            event.modifierFlags.intersection([.command, .option, .control, .shift]).isEmpty,
            (event.window?.firstResponder as? NSTextView)?.hasMarkedText() != true
          else { return event }
          switch event.keyCode {
          case 125, 126:
            guard !model.matches.items.isEmpty else { return event }
            model.move(event.keyCode == 125 ? 1 : -1)
          case 49:
            guard model.rowMode, !model.searching, let item = model.current else { return event }
            if !event.isARepeat { Preview.shared.toggle(item.url) }
          case 53:
            if Preview.shared.visible {
              Preview.shared.close()
              return nil
            }
            if !model.text.isEmpty {
              model.text = ""
            } else {
              model.scope = nil
              model.kind = .all
            }
            focused = true
          case 36, 76:
            if !model.searching, let item = model.current { model.open(item) } else { return event }
          default:
            model.rowMode = false
            return event
          }
          return nil
        }
      }
      #if DEBUG
        if model.probe { runProbe() } else if model.demo { takeDemoSnapshot() }
      #endif
    }
    .onDisappear {
      Preview.shared.close()
      if let monitor { NSEvent.removeMonitor(monitor) }
      monitor = nil
    }
    .onChange(of: model.selection) { _, _ in
      if Preview.shared.visible {
        if let entry = model.current {
          Preview.shared.update(entry.url)
        } else {
          Preview.shared.close()
        }
      }
    }
    .onChange(of: model.focusToken) { _, _ in
      focused = true
      model.rowMode = false
      DispatchQueue.main.async { (NSApp.keyWindow?.firstResponder as? NSTextView)?.selectAll(nil) }
    }
    .alert(
      L("찾다"),
      isPresented: Binding(get: { model.alert != nil }, set: { if !$0 { model.alert = nil } })
    ) {
      Button(L("확인")) { model.alert = nil }
    } message: {
      Text(model.alert ?? "")
    }
  }
  private var searchBar: some View {
    HStack(spacing: 12) {
      Image(systemName: "magnifyingglass").font(.system(size: 20, weight: .medium)).foregroundStyle(
        Color.jade)
      TextField(L("파일이나 폴더 이름 검색"), text: $model.text)
        .font(.system(size: 19)).textFieldStyle(.plain).focused($focused)
        .accessibilityLabel(L("파일 이름 검색"))
        .simultaneousGesture(TapGesture().onEnded { model.rowMode = false })
      if model.searching || model.busy {
        ProgressView().controlSize(.small)
      }
      if model.text.isEmpty {
        Hint(text: "⌘ F")
      } else {
        Button {
          model.text = ""
          focused = true
        } label: {
          Image(systemName: "xmark.circle.fill").font(.system(size: 17)).foregroundStyle(.secondary)
        }.buttonStyle(.plain).help(L("검색어 지우기 (Esc)"))
      }
    }
    .padding(.horizontal, 16).frame(height: 54)
    .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 13))
    .overlay(
      RoundedRectangle(cornerRadius: 13).stroke(
        focused ? Color.jade : .secondary.opacity(0.35), lineWidth: focused ? 1.6 : 1)
    )
    .shadow(color: Color.jade.opacity(focused ? 0.09 : 0), radius: 5, y: 2)
  }
  private var footer: some View {
    HStack(spacing: 6) {
      if model.copied {
        Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.jade)
        Text(L("경로를 복사했어요"))
      } else if model.counts.skipped > 0 || !model.watching && !model.roots.isEmpty {
        Button {
          model.showOptions = true
        } label: {
          Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
          Text(
            model.counts.skipped > 0
              ? String(format: L("열 수 없는 폴더 %@개"), model.counts.skipped.formatted()) : L("자동 갱신 꺼짐")
          )
        }.buttonStyle(.plain)
      } else if !model.landing {
        Text(String(format: "%.1f ms", model.matches.millis)).monospacedDigit()
      } else {
        Image(systemName: "lock").font(.caption)
        Text(L("이 Mac에서만 검색"))
      }
      Spacer()
      if model.landing {
        if let issue = model.hotKeyError {
          Text(issue).foregroundStyle(.orange)
        } else {
          Text(L("전역 단축키"))
        }
        ShortcutMenu(model: model).menuStyle(.borderlessButton)
      } else {
        Hint(text: "Space")
        Text(L("미리보기"))
      }
      Hint(text: "↑ ↓")
      Text(L("이동"))
      Hint(text: "↩").padding(.leading, 6)
      Text(L("열기"))
      Hint(text: "⌘ ↩").padding(.leading, 6)
      Text(L("Finder에서 보기"))
    }.lineLimit(1).minimumScaleFactor(0.8).font(.system(size: 11.5)).foregroundStyle(.secondary)
      .padding(.horizontal, 20).frame(height: 42)
  }
  #if DEBUG
    private func runProbe() {
      guard !model.probed else { return }
      model.probed = true
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
        guard let window = NSApp.windows.first(where: { $0.title == L("찾다") }),
          let row = model.current
        else { exit(2) }
        model.choose(nil)
        let first = HotKey(modifiers: HotKey.groups.last!, code: HotKey.letters[18])
        let other = HotKey(modifiers: HotKey.groups.last!, code: HotKey.letters[19])
        model.choose(first)
        guard Shortcut.shared.active == first else { exit(6) }
        var competitor: EventHotKeyRef?
        func reserveOther() -> Bool {
          RegisterEventHotKey(
            other.code, other.modifiers, EventHotKeyID(signature: 0x4348_4A45, id: 2),
            GetApplicationEventTarget(), 0, &competitor) == noErr
        }
        guard reserveOther() else { exit(7) }
        model.choose(other)
        guard model.hotKeyError != nil, Shortcut.shared.active == first else { exit(8) }
        UnregisterEventHotKey(competitor)
        competitor = nil
        model.choose(other)
        guard model.hotKeyError == nil, Shortcut.shared.active == other else { exit(9) }
        model.choose(nil)
        guard Shortcut.shared.active == nil, reserveOther() else { exit(10) }
        UnregisterEventHotKey(competitor)
        competitor = nil
        model.choose(first)
        print("Hotkey: enabled, conflict retained previous, reassigned, disabled, re-enabled")
        model.rowMode = true
        Preview.shared.toggle(row.url)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
          guard Preview.shared.visible else { exit(3) }
          print("Quick Look: visible")
          Preview.shared.close()
          window.performClose(nil)
          NSApp.deactivate()
          DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            guard !window.isVisible else { exit(4) }
            print("Background: running")
            let front = NSWorkspace.shared.frontmostApplication?.processIdentifier
            let original = model.text
            Shortcut.shared.invokeForTest()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
              let panel = QuickPanel.shared
              guard !window.isVisible, panel.ready,
                NSWorkspace.shared.frontmostApplication?.processIdentifier == front
              else { exit(5) }
              panel.typeForTest("ruswjrtj")
              DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                guard panel.checkForTest(), model.text == original else { exit(13) }
                Shortcut.shared.invokeForTest()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                  guard !panel.isVisible, !window.isVisible else { exit(14) }
                  print(
                    "Quick search: current screen, focus, foreground unchanged, six matches, preview, toggle"
                  )
                  Shortcut.shared.invokeForTest()
                  DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { panel.verifyReopen() }
                }
              }
            }
          }
        }
      }
    }
    private func takeDemoSnapshot() {
      guard let file = ProcessInfo.processInfo.environment["CHAJDA_DEMO_SHOT"] else { return }
      DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
        guard let view = NSApp.windows.first(where: { $0.title == L("찾다") })?.contentView,
          let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds)
        else {
          NSApp.terminate(nil)
          return
        }
        view.cacheDisplay(in: view.bounds, to: bitmap)
        try? bitmap.representation(using: .png, properties: [:])?.write(
          to: URL(fileURLWithPath: file))
        NSApp.terminate(nil)
      }
    }
  #endif
}
