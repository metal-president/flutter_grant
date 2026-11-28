// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_notification_policy",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-notification-policy", targets: ["grant_notification_policy"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_notification_policy",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
