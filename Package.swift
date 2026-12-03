// swift-tools-version: 6.0
// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import PackageDescription
let package = Package(name: "Orexin", platforms: [.macOS(.v15)], products: [
    .executable(name: "orexin", targets: ["OrexinCLI"]),
    .executable(name: "OrexinApp", targets: ["OrexinApp"]),
    .executable(name: "OrexinCore", targets: ["OrexinCore"]),
    .executable(name: "OrexinPowerHelper", targets: ["OrexinPowerHelper"])
], targets: [
    .target(name: "OrexinKit"),
    .executableTarget(name: "OrexinCLI", dependencies: ["OrexinKit"]),
    .target(name: "OrexinPower"),
    .target(name: "OrexinRuntime", dependencies: ["OrexinKit", "OrexinPower"]),
    .executableTarget(name: "OrexinApp", dependencies: ["OrexinRuntime", "OrexinKit", "OrexinPower"]),
    .executableTarget(name: "OrexinCore", dependencies: ["OrexinRuntime"]),
    .executableTarget(name: "OrexinPowerHelper", dependencies: ["OrexinKit", "OrexinPower"]),
    .testTarget(name: "OrexinKitTests", dependencies: ["OrexinKit"]),
    .testTarget(name: "OrexinAppTests", dependencies: ["OrexinApp", "OrexinRuntime", "OrexinKit"])
])
