// swift-tools-version: 6.0
// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import PackageDescription
let package = Package(name: "Orexin", platforms: [.macOS(.v15)], products: [
    .executable(name: "orexin", targets: ["OrexinCLI"]),
    .executable(name: "OrexinApp", targets: ["OrexinApp"]),
    .executable(name: "OrexinPowerHelper", targets: ["OrexinPowerHelper"])
], targets: [
    .target(name: "OrexinKit"),
    .executableTarget(name: "OrexinCLI", dependencies: ["OrexinKit"]),
    .target(name: "OrexinPower"),
    .executableTarget(name: "OrexinApp", dependencies: ["OrexinKit", "OrexinPower"]),
    .executableTarget(name: "OrexinPowerHelper", dependencies: ["OrexinKit", "OrexinPower"]),
    .testTarget(name: "OrexinKitTests", dependencies: ["OrexinKit"]),
    .testTarget(name: "OrexinAppTests", dependencies: ["OrexinApp", "OrexinKit"])
])
