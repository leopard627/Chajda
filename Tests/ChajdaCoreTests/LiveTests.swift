import ChajdaCore
import XCTest

final class LiveTests: XCTestCase {
  func testFSEvents() throws {
    let fm = FileManager.default
    let dir = fm.temporaryDirectory.resolvingSymlinksInPath().appendingPathComponent(
      UUID().uuidString)
    try fm.createDirectory(at: dir, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: dir) }
    let nested = dir.appendingPathComponent("고객 자료")
    try fm.createDirectory(at: nested, withIntermediateDirectories: true)
    let index = try FileIndex(roots: [dir.path])
    let added = expectation(description: "watcher detected a new document")
    let removed = expectation(description: "watcher detected rename")
    var phase = 0
    let monitor = try XCTUnwrap(
      Watcher(roots: [dir.path]) { paths in
        do {
          _ = try index.scan(changes: paths)
          let found = try index.search(Query("견적서")).total
          if phase == 0 && found == 1 {
            phase = 1
            added.fulfill()
          }
          if phase == 1 && found == 0 {
            phase = 2
            removed.fulfill()
          }
        } catch { XCTFail("event update failed") }
      })
    _ = try index.scan()
    let old = nested.appendingPathComponent("견적서.txt")
    let new = nested.appendingPathComponent("계약서.txt")
    try "test".write(to: old, atomically: false, encoding: .utf8)
    wait(for: [added], timeout: 6)
    try fm.moveItem(at: old, to: new)
    wait(for: [removed], timeout: 6)
    XCTAssertEqual(try index.search(Query("계약서")).total, 1)
    withExtendedLifetime(monitor) {}
  }
  func testLocalSampleIfRequested() throws {
    guard ProcessInfo.processInfo.environment["CHAJDA_SAMPLE"] == "1" else { return }
    let fm = FileManager.default
    let places: [FileManager.SearchPathDirectory] = [
      .desktopDirectory, .documentDirectory, .downloadsDirectory,
    ]
    let roots = places.compactMap {
      fm.urls(for: $0, in: .userDomainMask).first?.resolvingSymlinksInPath().path
    }
    let index = try FileIndex(roots: roots)
    let start = Date()
    let s = try index.scan()
    print(
      "INDEX", s.count, s.counts, "skipped", s.skipped, "seconds", Date().timeIntervalSince(start))
    let target = try index.search(Query("견적서", limit: 10000))
    let all = Set(target.items.map(\.path))
    for term in ["견적서", "견적서", "ruswjrtj", "견적 서", "ㄱㅈㅅ", "견적서 pdf"] {
      let m = try index.search(Query(term, limit: 10000))
      print("SEARCH", term, m.total, String(format: "%.2f ms", m.millis))
      if term.contains("pdf") {
        XCTAssertTrue(m.items.allSatisfy { $0.url.pathExtension.lowercased() == "pdf" })
      } else {
        XCTAssertTrue(all.isSubset(of: Set(m.items.map(\.path))))
      }
    }
    for i in roots.indices { print("SCOPE", i, try index.search(Query("견적서", root: i)).total) }
  }
}
