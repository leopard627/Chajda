import ChajdaCore
import XCTest

final class SmokeTests: XCTestCase {
  private let fm = FileManager.default
  private var root: URL!
  override func setUpWithError() throws {
    root = fm.temporaryDirectory.resolvingSymlinksInPath().appendingPathComponent(UUID().uuidString)
    try fm.createDirectory(at: root, withIntermediateDirectories: true)
  }
  override func tearDownWithError() throws { try fm.removeItem(at: root) }
  private func add(_ name: String) throws -> URL {
    let url = root.appendingPathComponent(name)
    try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try "견적서".write(to: url, atomically: false, encoding: .utf8)
    return url
  }
  func testFilenameOnly() throws {
    let target = try add("고객/견 적서.PDF".decomposedStringWithCanonicalMapping)
    _ = try add("소개.txt")
    _ = try add(".git/견적서.png")
    _ = try add("node_modules/견적서.png")
    _ = try add("dist/견적서.png")
    let index = try FileIndex(roots: [root.path])
    XCTAssertEqual(try index.scan().count, 3)
    for q in ["견적서", "견적서", "ㄱㅈㅅ", "ruswjrtj", "견적 서", "견적서 pdf"] {
      let m = try index.search(Query(q))
      XCTAssertEqual(m.total, 1, q)
      XCTAssertEqual(m.items.first?.path, target.path)
    }
    XCTAssertEqual(try index.search(Query("ruswjrtj")).alternative, "견적서")
    XCTAssertEqual(try index.search(Query("견적서 jpg")).total, 0)
    let all = try FileIndex(roots: [root.path], hidden: true, skipDev: false)
    _ = try all.scan()
    XCTAssertEqual(try all.search(Query("견적서")).total, 4)
  }
  func testScopeAndChanges() throws {
    let a = try add("A/alpha.txt")
    let b = try add("B/beta.txt")
    let index = try FileIndex(roots: [root.path, b.deletingLastPathComponent().path])
    XCTAssertEqual(try index.scan().counts, [4, 1])
    XCTAssertEqual(try index.search(Query("", root: 1)).total, 1)
    XCTAssertEqual(try index.search(Query("", kind: "folders")).total, 2)
    try fm.removeItem(at: a)
    let c = try add("A/설계.md")
    _ = try index.scan(changes: [c.path, a.path])
    XCTAssertEqual(try index.search(Query("alpha")).total, 0)
    XCTAssertEqual(try index.search(Query("설계")).total, 1)
    let dir = c.deletingLastPathComponent()
    try fm.removeItem(at: dir)
    _ = try index.scan(changes: [dir.path])
    XCTAssertEqual(try index.search(Query("설계")).total, 0)
    XCTAssertEqual(try index.search(Query("", limit: 1)).items.count, 1)
  }
  func testPackageAndSymlinkUpdates() throws {
    let index = try FileIndex(roots: [root.path])
    _ = try index.scan()
    let file = try add("견적서.pages/내부.txt")
    let package = file.deletingLastPathComponent()
    let link = root.appendingPathComponent("바로가기")
    try fm.createSymbolicLink(at: link, withDestinationURL: package)
    let stats = try index.scan(changes: [
      package.path, link.path, link.appendingPathComponent("내부.txt").path,
    ])
    XCTAssertEqual(stats.count, 2)
    XCTAssertEqual(try index.search(Query("내부")).total, 0)
    XCTAssertEqual(try index.search(Query("견적서 pages")).total, 1)
    XCTAssertEqual(try index.search(Query("바로가기")).total, 1)
  }
  func testFuzzyAndCache() throws {
    let folder = root.appendingPathComponent("Documents")
    let file = try add("Documents/견적서.pdf")
    let cache = root.appendingPathComponent("Cache/index.json")
    let first = try FileIndex(roots: [folder.path])
    _ = try first.scan()
    XCTAssertEqual(try first.search(Query("견젹서", fuzzy: false)).total, 0)
    XCTAssertTrue(try first.search(Query("견젹서 pdf")).fuzzy)
    try first.persist(to: cache)
    try fm.removeItem(at: file)
    let second = try FileIndex(roots: [folder.path])
    XCTAssertEqual(try second.restore(from: cache).count, 1)
    XCTAssertEqual(try second.search(Query("견젹서")).total, 1)
    XCTAssertEqual(try second.scan().count, 0)
    let incompatible = try FileIndex(roots: [folder.path], hidden: true)
    XCTAssertThrowsError(try incompatible.restore(from: cache))
    try Data("bad".utf8).write(to: cache)
    XCTAssertThrowsError(try second.restore(from: cache))
    _ = try add("Documents/견적서.pdf")
    _ = try add("Documents/견젹서.pdf")
    _ = try second.scan()
    let exact = try second.search(Query("견젹서"))
    XCTAssertEqual(exact.total, 1)
    XCTAssertFalse(exact.fuzzy)
  }
  func testMultilingualRankingAndCache() throws {
    _ = try add("Café.pdf")
    _ = try add("Cafe.pdf")
    _ = try add("Straße.doc")
    let index = try FileIndex(roots: [root.path])
    _ = try index.scan()
    let cache = root.appendingPathComponent("Cache/index.json")
    try index.persist(to: cache)
    // Upgrade a snapshot written before folded keys were introduced.
    var legacy = try XCTUnwrap(
      JSONSerialization.jsonObject(with: Data(contentsOf: cache)) as? [Any])
    legacy[0] = 1
    var tree = try XCTUnwrap(legacy[2] as? [String: Any])
    var dirs = try XCTUnwrap(tree["dirs"] as? [String: [[String: Any]]])
    for (dir, items) in dirs {
      dirs[dir] = items.map { $0.filter { $0.key != "simplified" } }
    }
    tree["dirs"] = dirs
    legacy[2] = tree
    try JSONSerialization.data(withJSONObject: legacy).write(to: cache)
    let restored = try FileIndex(roots: [root.path])
    _ = try restored.restore(from: cache)
    for query in ["Cafe", "Café"] {
      let hits = try restored.search(Query(query + " pdf", fuzzy: false))
      XCTAssertEqual(hits.total, 2)
      XCTAssertEqual(hits.items.first?.url.lastPathComponent, query + ".pdf")
      XCTAssertNil(hits.alternative)
      XCTAssertFalse(hits.fuzzy)
    }
    XCTAssertEqual(try restored.search(Query("STRASSE")).total, 1)
  }
}
