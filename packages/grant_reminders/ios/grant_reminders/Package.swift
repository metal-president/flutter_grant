// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_reminders",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-reminders", targets: ["grant_reminders"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_reminders",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
