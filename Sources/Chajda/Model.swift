import ChajdaCore
import SwiftUI

enum Kind: String, CaseIterable {
  case all, files, folders
  var title: String {
    switch self {
    case .all: return L("전체")
    case .files: return L("파일")
    case .folders: return L("폴더")
    }
  }
}
enum Sort: String, CaseIterable {
  case relevance, date, name, size
  var title: String {
    switch self {
    case .relevance: return L("관련도순")
    case .date: return L("최근 수정순")
    case .name: return L("이름순")
    case .size: return L("큰 용량순")
    }
  }
}

@MainActor
final class Model: ObservableObject {
  @Published var text = "" { didSet { if text != oldValue { update() } } }
  @Published var kind: Kind = .all { didSet { update() } }
  @Published var sort: Sort = .relevance { didSet { update() } }
  @Published var scope: Int? { didSet { update() } }
  @Published var roots: [String] = []
  @Published var counts = Counts()
  @Published var matches = Matches()
  @Published var busy = false
  @Published var searching = false
  @Published var watching = true
  @Published var selection: String?
  @Published var alert: String?
  @Published var showOptions = false
  @Published var focusToken = 0
  @Published var hidden = false
  @Published var skipDev = true
  @Published var copied = false
  @Published var rowMode = false
  @Published var hotKey = HotKey.saved
  @Published var hotKeyError: String?
  func choose(_ choice: HotKey?) {
    guard Shortcut.shared.select(choice) else {
      hotKeyError = (choice?.label ?? "") + " · " + L("단축키 사용 중")
      return
    }
    hotKey = choice
    hotKeyError = nil
    if !demo {
      UserDefaults.standard.set(
        choice.flatMap { try? JSONEncoder().encode($0) }, forKey: "globalHotKey")
    }
  }
  @Published var cacheError = false
  @Published var persist = UserDefaults.standard.object(forKey: "persist") as? Bool ?? true
  @Published var fuzzy = UserDefaults.standard.object(forKey: "fuzzy") as? Bool ?? true {
    didSet {
      if !demo { UserDefaults.standard.set(fuzzy, forKey: "fuzzy") }
      update()
    }
  }
  private let cache = URL.applicationSupportDirectory.appendingPathComponent(
    "io.alpsoft.chajda/index-v1.json")
  private var pendingSave: DispatchWorkItem?

  private(set) var index: FileIndex?
  private var watcher: Watcher?
  private var scans = DispatchQueue(label: "chajda.indexing", qos: .utility)
  private let searches = DispatchQueue(label: "chajda.searching", qos: .userInitiated)
  private var pending: DispatchWorkItem?
  private var request = 0
  private var limit = 200
  private var updates: Set<String> = []
  private var fullRefresh = false
  private var queued = false
  private var generation = 0
  private(set) var demo = false
  #if DEBUG
    var probed = false
    var probe: Bool { demo && ProcessInfo.processInfo.environment["CHAJDA_PROBE"] == "1" }
  #else
    var probe: Bool { false }
  #endif

  init() {
    let prefs = UserDefaults.standard
    let fm = FileManager.default
    let places: [FileManager.SearchPathDirectory] = [
      .desktopDirectory, .documentDirectory, .downloadsDirectory,
    ]
    roots =
      prefs.stringArray(forKey: "roots")
      ?? places.compactMap {
        fm.urls(for: $0, in: .userDomainMask).first?.resolvingSymlinksInPath().path
      }
    hidden = prefs.bool(forKey: "hidden")
    skipDev = prefs.object(forKey: "skipDev") as? Bool ?? true
    #if DEBUG
      if let location = ProcessInfo.processInfo.environment["CHAJDA_DEMO_ROOT"] {
        demo = true
        roots = ["Desktop", "Documents", "Downloads"].map { location + "/" + $0 }
        text = ProcessInfo.processInfo.environment["CHAJDA_DEMO_QUERY"] ?? ""
      }
    #endif
  }
  var current: Entry? { matches.items.first { $0.path == selection } }
  var landing: Bool {
    text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && scope == nil && kind == .all
  }
  var selectedCount: Int {
    if let scope, counts.counts.indices.contains(scope) { return counts.counts[scope] }
    return counts.count
  }
  func start() {
    if index == nil { rebuild(restore: true) }
  }
  func rebuild(restore: Bool = false) {
    pendingSave?.cancel()
    cacheError = false
    let file = cache
    if !demo && (!restore || !persist) {
      scans.async { [weak self] in
        do { try FileManager.default.removeItem(at: file) } catch CocoaError.fileNoSuchFile {} catch
        { DispatchQueue.main.async { [weak self] in self?.cacheError = true } }
      }
    }
    generation += 1
    index?.cancel()
    watcher = nil
    updates.removeAll()
    fullRefresh = false
    queued = false
    pending?.cancel()
    request += 1
    counts = Counts()
    matches = Matches()
    searching = false
    guard let next = try? FileIndex(roots: roots, hidden: hidden, skipDev: skipDev) else {
      alert = L("검색 엔진을 시작할 수 없습니다.")
      return
    }
    index = next
    busy = true
    watcher = Watcher(roots: roots) { [weak self] paths in
      self?.changed(paths)
    }
    watching = watcher != nil || roots.isEmpty
    if restore && persist && !demo {
      scans.async { [weak self] in
        guard let cached = try? next.restore(from: file) else { return }
        DispatchQueue.main.async { [weak self] in
          guard let self, self.index === next else { return }
          self.counts = cached
          self.update(reset: false)
        }
      }
    }
    scan(next, [])
  }
  private func changed(_ paths: [String]) {
    let directory = cache.deletingLastPathComponent().path
    let relevant = paths.filter { $0 != directory && !$0.hasPrefix(directory + "/") }
    if !paths.isEmpty && relevant.isEmpty { return }
    if paths.isEmpty || relevant.count > 512 { fullRefresh = true }
    if !fullRefresh {
      updates.formUnion(relevant)
      if updates.count > 512 { fullRefresh = true }
    }
    guard !queued else { return }
    queued = true
    let marker = generation
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) { [weak self] in
      guard let self, marker == self.generation, let index = self.index else { return }
      let batch = self.fullRefresh ? [] : Array(self.updates)
      self.queued = false
      self.updates.removeAll()
      self.fullRefresh = false
      self.scan(index, batch)
    }
  }
  private func scan(_ active: FileIndex, _ changes: [String]) {
    scans.async { [weak self] in
      let result = try? active.scan(changes: changes)
      DispatchQueue.main.async { [weak self] in
        guard let self, self.index === active else { return }
        self.busy = false
        if let result {
          self.counts = result
          self.scheduleSave(active, first: changes.isEmpty)
          self.update(reset: false)
        } else {
          self.alert = L("목록을 갱신하지 못했습니다. 검색 위치를 확인하고 다시 시도하세요.")
        }
      }
    }
  }
  private func scheduleSave(_ active: FileIndex, first: Bool) {
    guard persist, !demo else { return }
    pendingSave?.cancel()
    let file = cache
    let job = DispatchWorkItem { [weak self] in
      do { try active.persist(to: file) } catch {
        DispatchQueue.main.async { [weak self] in
          if self?.index === active { self?.cacheError = true }
        }
      }
    }
    pendingSave = job
    scans.asyncAfter(deadline: .now() + (first ? 0 : 1.5), execute: job)
  }
  func update(reset: Bool = true) {
    pending?.cancel()
    request += 1
    let number = request
    if reset {
      rowMode = false
      limit = 200
      selection = nil
    }
    guard let active = index, !landing else {
      matches = Matches()
      selection = nil
      searching = false
      return
    }
    let q = Query(
      text, root: scope, kind: kind.rawValue, order: sort.rawValue, limit: limit, fuzzy: fuzzy)
    searching = true
    let job = DispatchWorkItem { [weak self] in
      let result = try? active.search(q)
      DispatchQueue.main.async { [weak self] in
        guard let self, self.request == number else { return }
        self.searching = false
        self.matches = result ?? Matches()
        if self.current == nil { self.selection = self.matches.items.first?.path }
      }
    }
    pending = job
    searches.asyncAfter(deadline: .now() + .milliseconds(reset ? 45 : 0), execute: job)
  }
  func more() {
    limit += 200
    update(reset: false)
  }
  func changeScope(_ newScope: Int?) {
    scope = newScope
    focusToken += 1
  }
  func move(_ delta: Int) {
    let rows = matches.items
    guard !rows.isEmpty else { return }
    rowMode = true
    let pos = rows.firstIndex { $0.path == selection } ?? 0
    if delta > 0 && pos == rows.count - 1 && rows.count < matches.total { more() }
    selection = rows[min(max(0, pos + delta), rows.count - 1)].path
  }
  func add() {
    let panel = NSOpenPanel()
    panel.canChooseFiles = false
    panel.canChooseDirectories = true
    panel.allowsMultipleSelection = true
    panel.prompt = L("검색 위치 추가")
    guard panel.runModal() == .OK else { return }
    var added = false
    for url in panel.urls {
      let path = url.resolvingSymlinksInPath().standardizedFileURL.path
      if !roots.contains(path) {
        roots.append(path)
        added = true
      }
    }
    if added { save() }
  }
  func remove(_ i: Int) {
    guard roots.indices.contains(i) else { return }
    scope = nil
    roots.remove(at: i)
    save()
  }
  func save() {
    if !demo {
      let prefs = UserDefaults.standard
      prefs.set(persist, forKey: "persist")
      prefs.set(roots, forKey: "roots")
      prefs.set(hidden, forKey: "hidden")
      prefs.set(skipDev, forKey: "skipDev")
    }
    rebuild()
  }
  func reveal(_ entry: Entry) {
    NSWorkspace.shared.activateFileViewerSelecting([entry.url])
  }
  func open(_ entry: Entry) {
    guard NSWorkspace.shared.open(entry.url) else {
      alert = L("파일을 열지 못했습니다. 이동하거나 삭제된 항목일 수 있습니다.")
      return
    }
  }
  func copy(_ entry: Entry) {
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(entry.path, forType: .string)
    copied = true
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { self.copied = false }
  }
}
