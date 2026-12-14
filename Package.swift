// swift-tools-version: 5.9
import PackageDescription

let package = Package(
  name: "RemMini", platforms: [.macOS(.v14)],
  targets: [.executableTarget(name: "RemMini", linkerSettings: [.linkedLibrary("sqlite3")])])
