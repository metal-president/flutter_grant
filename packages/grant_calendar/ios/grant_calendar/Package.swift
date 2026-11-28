// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_calendar",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-calendar", targets: ["grant_calendar"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_calendar",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
