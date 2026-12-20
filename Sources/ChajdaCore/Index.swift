import CChajda
import Foundation

public struct Entry: Codable, Identifiable, Hashable, Sendable {
  public let path: String
  public let folder: Bool
  public let modified: TimeInterval
  public let bytes: Int64
  public var id: String { path }
  public var url: URL { URL(fileURLWithPath: path, isDirectory: folder) }
}
public struct Matches: Codable, Sendable {
  public var items: [Entry] = []
  public var total = 0
  public var fuzzy = false
  public var millis: Double = 0
  public var alternative: String?
  public var extensionFilter: String?
  public init() {}
}
public struct Counts: Codable, Sendable {
  public var count = 0
  public var skipped = 0
  public var counts: [Int] = []
  public init() {}
}
public struct Query: Codable, Sendable {
  var text: String
  var root: Int?
  var kind: String
  var order: String
  var limit: Int
  var fuzzy: Bool
  public init(
    _ text: String, root: Int? = nil, kind: String = "all",
    order: String = "relevance", limit: Int = 200, fuzzy: Bool = true
  ) {
    self.text = text
    self.root = root
    self.kind = kind
    self.order = order
    self.fuzzy = fuzzy
    self.limit = max(1, limit)
  }
}
private func json<T: Encodable>(_ item: T) throws -> String {
  String(decoding: try JSONEncoder().encode(item), as: UTF8.self)
}
private enum IndexError: Error { case engine }
/// Rust guards shared data. The scan queue serializes updates; ARC keeps the handle
/// alive through every call. Only result strings cross the ABI with ownership.
public final class FileIndex: @unchecked Sendable {
  private struct Options: Encodable {
    let roots: [String]
    let hidden: Bool
    let skip_dev: Bool
  }
  private let handle: OpaquePointer
  private let lock = NSLock()

  public init(roots: [String], hidden: Bool = false, skipDev: Bool = true) throws {
    let options = Options(roots: roots, hidden: hidden, skip_dev: skipDev)
    guard let handle = cj_new(try json(options)) else { throw IndexError.engine }
    self.handle = handle
  }
  deinit { cj_drop(handle) }
  public func cancel() { cj_cancel(handle) }
  public func scan(changes: [String] = []) throws -> Counts {
    lock.lock()
    defer { lock.unlock() }
    return try decode(cj_scan(handle, try json(changes)))
  }
  public func restore(from file: URL) throws -> Counts {
    lock.lock()
    defer { lock.unlock() }
    let data = try Data(contentsOf: file, options: .mappedIfSafe)
    return try data.withUnsafeBytes { bytes in
      try decode(cj_restore(handle, bytes.bindMemory(to: UInt8.self).baseAddress, bytes.count))
    }
  }
  public func persist(to file: URL) throws {
    guard let ptr = cj_snapshot(handle) else { throw IndexError.engine }
    defer { cj_free(ptr) }
    let dir = file.deletingLastPathComponent()
    try FileManager.default.createDirectory(
      at: dir, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
    try Data(bytesNoCopy: ptr, count: strlen(ptr), deallocator: .none).write(
      to: file, options: .atomic)
    try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
  }
  public func search(_ query: Query) throws -> Matches {
    try decode(cj_search(handle, try json(query)))
  }
  private func decode<T: Decodable>(_ ptr: UnsafeMutablePointer<CChar>?) throws -> T {
    guard let ptr else { throw IndexError.engine }
    defer { cj_free(ptr) }
    return try JSONDecoder().decode(T.self, from: Data(bytes: ptr, count: strlen(ptr)))
  }
}
