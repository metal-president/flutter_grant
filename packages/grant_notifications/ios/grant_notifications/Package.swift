// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_notifications",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-notifications", targets: ["grant_notifications"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_notifications",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
