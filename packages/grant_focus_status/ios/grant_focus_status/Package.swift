// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_focus_status",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-focus-status", targets: ["grant_focus_status"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_focus_status",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
