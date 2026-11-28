// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_health",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-health", targets: ["grant_health"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_health",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
