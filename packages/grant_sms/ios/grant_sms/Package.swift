// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_sms",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-sms", targets: ["grant_sms"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_sms",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
