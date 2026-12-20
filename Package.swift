// swift-tools-version: 5.10

import Foundation
import PackageDescription

let base = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
let library = ProcessInfo.processInfo.environment["CHAJDA_LIB"] ?? "Engine/target/release/libchajda.a"
let package = Package(
  name: "Chajda",
  platforms: [.macOS(.v14)],
  products: [.executable(name: "Chajda", targets: ["Chajda"])],
  targets: [
    .target(
      name: "CChajda",
      linkerSettings: [
        .unsafeFlags([base.appendingPathComponent(library).path])
      ]),
    .target(name: "ChajdaCore", dependencies: ["CChajda"]),
    .executableTarget(name: "Chajda", dependencies: ["ChajdaCore"]),
    .testTarget(name: "ChajdaCoreTests", dependencies: ["ChajdaCore"]),
  ]
)
