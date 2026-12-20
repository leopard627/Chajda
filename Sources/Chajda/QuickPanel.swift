import ChajdaCore
import Combine
import Quartz
import SwiftUI
import UniformTypeIdentifiers

/// Keep the main window's filters, selection and responder untouched on its own Space.
@MainActor
final class QuickPanel: NSPanel, NSTextFieldDelegate, ObservableObject {
  static let shared = QuickPanel()
  override var canBecomeKey: Bool { true }
  override var canBecomeMain: Bool { false }

  fileprivate let field = NSTextField()
  @Published fileprivate var results = Matches()
  @Published fileprivate var selected = 0
  @Published fileprivate var previewing = false
  @Published fileprivate var pending = false
  @Published fileprivate var expanded = false
  private var rowMode = false
  private var area = NSRect.zero
  private var job: Task<Void, Never>?
  private var updates: AnyCancellable?
  private var clicks: Any?
  private var keys: Any?
  private weak var model: Model?
  private var targetScreen: NSScreen? {
    NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
  }

  private init() {
    super.init(
      contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
      backing: .buffered, defer: false)
    isReleasedWhenClosed = false
    isFloatingPanel = true
    level = .floating
    collectionBehavior = [
      .canJoinAllSpaces, .canJoinAllApplications, .fullScreenAuxiliary, .transient, .ignoresCycle,
    ]
    hidesOnDeactivate = false
    isOpaque = false
    backgroundColor = .clear
    hasShadow = true
    animationBehavior = .none
    title = L("파일 이름 검색")
    field.delegate = self
    field.isBordered = false
    field.drawsBackground = false
    field.focusRingType = .none
    field.usesSingleLineMode = true
    field.font = .systemFont(ofSize: 23)
    field.placeholderString = L("파일이나 폴더 이름 검색")
    field.setAccessibilityLabel(L("파일 이름 검색"))
    field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    NSWorkspace.shared.notificationCenter.addObserver(
      self, selector: #selector(screenChanged),
      name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
    NotificationCenter.default.addObserver(
      self, selector: #selector(screenChanged),
      name: NSApplication.didChangeScreenParametersNotification, object: nil)
  }

  @objc private func screenChanged() { dismiss() }
  override func resignKey() {
    super.resignKey()
    dismiss()
  }

  func toggle(_ model: Model) {
    if isVisible {
      dismiss()
      return
    }
    guard let screen = targetScreen else { return }
    self.model = model
    area = screen.visibleFrame
    resize()
    let locale = Bundle.main.preferredLocalizations.first ?? "en"
    let rtl = Locale.Language(identifier: locale).characterDirection == .rightToLeft
    #if DEBUG
      if model.probe, ProcessInfo.processInfo.environment["CHAJDA_PROBE_DARK"] == "1" {
        appearance = NSAppearance(named: .darkAqua)
      }
    #endif
    let host = NSHostingView(
      rootView: QuickView(panel: self, model: model)
        .environment(\.layoutDirection, rtl ? .rightToLeft : .leftToRight))
    host.sizingOptions = []
    contentView = host
    host.layoutSubtreeIfNeeded()
    orderFrontRegardless()
    makeKey()
    makeFirstResponder(field)
    updates = model.$counts.dropFirst().receive(on: DispatchQueue.main).sink { [weak self] _ in
      self?.search(refresh: true)
    }
    clicks = NSEvent.addGlobalMonitorForEvents(matching: [
      .leftMouseDown, .rightMouseDown, .otherMouseDown,
    ]) { [weak self] _ in self?.dismiss() }
    keys = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown, .rightMouseDown]) {
      [weak self] event in
      guard let self else { return event }
      if event.type != .keyDown {
        if event.window !== self && !self.frame.contains(NSEvent.mouseLocation) {
          self.dismiss()
        } else if event.window === self {
          self.rowMode = false
        }
        return event
      }
      guard self.isKeyWindow, (self.field.currentEditor() as? NSTextView)?.hasMarkedText() != true
      else { return event }
      return self.handle(
        event.keyCode, event.modifierFlags.intersection([.command, .option, .shift, .control]),
        event.isARepeat) ? nil : event
    }
  }

  func dismiss() {
    guard model != nil else { return }
    model = nil
    if let clicks { NSEvent.removeMonitor(clicks) }
    if let keys { NSEvent.removeMonitor(keys) }
    clicks = nil
    keys = nil
    updates = nil
    job?.cancel()
    job = nil
    orderOut(nil)
    contentView = nil
    field.stringValue = ""
    results = Matches()
    selected = 0
    expanded = false
    previewing = false
    rowMode = false
    pending = false
  }

  private func resize() {
    let width = min(660, area.width - 24)
    let height = min(
      area.height - 24,
      expanded ? 114 + CGFloat(previewing ? 360 : max(1, min(results.items.count, 7)) * 54) : 68)
    // Anchor the field while the list grows downwards.
    let top = area.maxY - min(area.height * 0.18, max(12, area.height - 504))
    setFrame(
      NSRect(x: area.midX - width / 2, y: top - height, width: width, height: height).integral,
      display: true)
  }

  func controlTextDidChange(_ obj: Notification) { search() }

  private func search(refresh: Bool = false) {
    job?.cancel()
    let text = field.stringValue
    if !refresh {
      rowMode = false
      previewing = false
    }
    guard let model, let index = model.index,
      !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    else {
      results = Matches()
      pending = false
      expanded = false
      selected = 0
      resize()
      return
    }
    pending = true
    let query = Query(text, limit: 200, fuzzy: model.fuzzy)
    job = Task { [weak self] in
      try? await Task.sleep(for: .milliseconds(25))
      guard !Task.isCancelled else { return }
      let matches =
        await Task.detached(priority: .userInitiated) { try? index.search(query) }.value
        ?? Matches()
      guard let self, !Task.isCancelled, self.model?.index === index else { return }
      let path = refresh ? self.current?.path : nil
      self.results = matches
      self.selected = matches.items.firstIndex { $0.path == path } ?? 0
      if self.current == nil { self.previewing = false }
      self.pending = false
      self.expanded = true
      self.resize()
    }
  }

  fileprivate var current: Entry? {
    results.items.indices.contains(selected) ? results.items[selected] : nil
  }
  fileprivate func choose(_ i: Int) {
    guard !pending, results.items.indices.contains(i) else { return }
    rowMode = true
    selected = i
    makeFirstResponder(field)
  }

  fileprivate func open(_ entry: Entry, reveal: Bool = false) {
    guard !pending, let model else { return }
    dismiss()
    if reveal { model.reveal(entry) } else { model.open(entry) }
  }

  private func handle(_ key: UInt16, _ flags: NSEvent.ModifierFlags, _ repeating: Bool = false)
    -> Bool
  {
    switch (key, flags) {
    case (53, []), (13, .command):
      if previewing {
        previewing = false
        resize()
      } else {
        dismiss()
      }
    case (125, []), (126, []):
      choose(min(max(0, selected + (key == 125 ? 1 : -1)), results.items.count - 1))
    case (36, []), (76, []), (31, .command), (36, .command), (76, .command):
      if let current { open(current, reveal: flags == .command && key != 31) }
    case (8, [.command, .option]):
      if let current, !pending {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(current.path, forType: .string)
        dismiss()
      }
    case (49, []) where rowMode || previewing, (16, .command):
      if current != nil && !pending && !repeating {
        previewing.toggle()
        resize()
      }
    case (3, .command), (0, .command): field.selectText(nil)
    case (9, .command): field.currentEditor()?.paste(nil)
    case (7, .command): field.currentEditor()?.cut(nil)
    case (8, .command): field.currentEditor()?.copy(nil)
    default:
      rowMode = false
      if previewing {
        previewing = false
        resize()
      }
      return false
    }
    return true
  }

  #if DEBUG
    var ready: Bool {
      isVisible && isKeyWindow && isOnActiveSpace && screen == targetScreen
        && field.currentEditor() != nil
    }
    func typeForTest(_ text: String) {
      field.currentEditor()?.insertText(text)
    }
    func verifyReopen() {
      guard ready, field.stringValue.isEmpty, !expanded else { exit(15) }
      captureForTest("CHAJDA_QUICK_EMPTY_SHOT")
      typeForTest("preview")
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
        guard self.current?.url.lastPathComponent == "preview.txt",
          self.handle(16, .command), self.previewing
        else { exit(16) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
          guard self.ready, self.handle(53, []), !self.previewing, self.isVisible,
            self.handle(53, []), !self.isVisible
          else { exit(17) }
          print("Quick search: fresh query, Quick Look, Escape twice")
          NSApp.terminate(nil)
        }
      }
    }
    private func captureForTest(_ key: String) {
      if let file = ProcessInfo.processInfo.environment[key],
        let view = contentView,
        let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds)
      {
        view.cacheDisplay(in: view.bounds, to: bitmap)
        try? bitmap.representation(using: .png, properties: [:])?.write(
          to: URL(fileURLWithPath: file))
      }
    }
    func checkForTest() -> Bool {
      guard ready, results.items.count == 6, !pending else { return false }
      captureForTest("CHAJDA_QUICK_SHOT")
      return handle(125, []) && selected == 1 && handle(49, []) && previewing && handle(53, [])
        && !previewing && ready
    }
  #endif
}

private struct InputField: NSViewRepresentable {
  let field: NSTextField
  func makeNSView(context: Context) -> NSTextField { field }
  func updateNSView(_ view: NSTextField, context: Context) {}
}
private struct InlinePreview: NSViewRepresentable {
  let url: URL
  func makeNSView(context: Context) -> NSView {
    QLPreviewView(frame: .zero, style: .normal) ?? NSView()
  }
  func updateNSView(_ view: NSView, context: Context) {
    (view as? QLPreviewView)?.previewItem = url as NSURL
  }
  static func dismantleNSView(_ view: NSView, coordinator: ()) { (view as? QLPreviewView)?.close() }
}

private struct QuickView: View {
  @ObservedObject var panel: QuickPanel
  @ObservedObject var model: Model
  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 14) {
        HStack(spacing: 5) {
          ChajdaIcon(size: 42)
          Text(L("찾다")).font(.system(size: 17, weight: .semibold)).fixedSize()
        }
        Divider().frame(height: 24)
        InputField(field: panel.field).frame(height: 30).frame(maxWidth: .infinity)
        if panel.pending || model.busy { ProgressView().controlSize(.small) }
        Button {
          panel.dismiss()
        } label: {
          Hint(text: "esc")
        }.buttonStyle(.plain)
      }.padding(.leading, 12).padding(.trailing, 18).frame(height: 68)
      if panel.expanded {
        Divider()
        if panel.previewing, let entry = panel.current {
          InlinePreview(url: entry.url).allowsHitTesting(false)
        } else if panel.results.items.isEmpty {
          Text(model.busy ? L("파일 목록 만드는 중") : L("일치하는 이름이 없습니다")).foregroundStyle(.secondary)
            .frame(maxHeight: .infinity)
        } else {
          list
        }
        Divider()
        HStack(spacing: 6) {
          Text(String(format: L("%@개"), panel.results.total.formatted())).foregroundStyle(
            Color.jade)
          if panel.results.fuzzy { Text(L("비슷한 이름 찾기")) }
          Spacer()
          Hint(text: "⌘ Y")
          Text(L("미리보기"))
          Hint(text: "↩").padding(.leading, 6)
          Text(L("열기"))
          Hint(text: "⌘ ↩").padding(.leading, 6)
          Text(L("Finder에서 보기"))
        }.font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8)
          .padding(.horizontal, 18).frame(height: 36)
      }
    }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
      .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 18))
      .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.secondary.opacity(0.22)))
  }
  private var list: some View {
    ScrollViewReader { proxy in
      ScrollView {
        LazyVStack(spacing: 0) {
          ForEach(Array(panel.results.items.enumerated()), id: \.element.id) { i, entry in
            HStack(spacing: 12) {
              Image(
                nsImage: NSWorkspace.shared.icon(
                  for: entry.folder
                    ? .folder : UTType(filenameExtension: entry.url.pathExtension) ?? .data)
              ).resizable().frame(width: 32, height: 32)
              VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: entry.url.lastPathComponent).font(.system(size: 15, weight: .medium))
                Text(verbatim: "\u{2066}" + entry.parentLabel(demo: model.demo) + "\u{2069}").font(
                  .system(size: 12)
                ).foregroundStyle(.secondary)
              }.lineLimit(1).truncationMode(.middle)
              Spacer()
              if panel.selected == i { Image(systemName: "return").foregroundStyle(Color.jade) }
            }.padding(.horizontal, 14).frame(height: 54)
              .background(
                panel.selected == i ? Color.jade.opacity(0.13) : .clear,
                in: RoundedRectangle(cornerRadius: 10)
              )
              .contentShape(Rectangle()).onTapGesture(count: 2) { panel.open(entry) }.onTapGesture {
                panel.choose(i)
              }
              .accessibilityAddTraits(panel.selected == i ? .isSelected : [])
              .accessibilityAction { panel.open(entry) }.id(entry.path)
          }
        }.padding(.horizontal, 8)
      }.onChange(of: panel.current?.path) { _, path in if let path { proxy.scrollTo(path) } }
    }.padding(.vertical, 4)
  }
}
