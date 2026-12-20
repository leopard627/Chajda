import Foundation
import XCTest

final class LanguageTests: XCTestCase {
  func testTranslations() throws {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
      .deletingLastPathComponent()
      .deletingLastPathComponent().appendingPathComponent("Resources")
    let folders = try FileManager.default.contentsOfDirectory(
      at: root, includingPropertiesForKeys: nil
    )
    .filter { $0.pathExtension == "lproj" }
    XCTAssertGreaterThanOrEqual(
      Set(folders.map { $0.deletingPathExtension().lastPathComponent.split(separator: "-")[0] })
        .count, 30)
    func load(_ url: URL) throws -> [String: String] {
      let data = try Data(contentsOf: url)
      return try XCTUnwrap(
        PropertyListSerialization.propertyList(from: data, format: nil) as? [String: String])
    }
    for table in ["Localizable.strings", "InfoPlist.strings"] {
      let source = try load(root.appendingPathComponent("en.lproj/" + table))
      for dir in folders {
        let target = try load(dir.appendingPathComponent(table))
        XCTAssertEqual(Set(source.keys), Set(target.keys), dir.lastPathComponent)
        for (key, value) in target {
          XCTAssertFalse(value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
          XCTAssertEqual(value.filter { $0 == "%" }.count, source[key]?.filter { $0 == "%" }.count)
          XCTAssertEqual(value.contains("%@"), source[key]?.contains("%@"))
          XCTAssertFalse(value.contains("#"), dir.lastPathComponent + " " + key)
        }
      }
    }
  }
}
