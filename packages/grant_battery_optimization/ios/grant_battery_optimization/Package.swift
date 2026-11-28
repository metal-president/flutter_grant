// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_battery_optimization",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-battery-optimization", targets: ["grant_battery_optimization"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_battery_optimization",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
