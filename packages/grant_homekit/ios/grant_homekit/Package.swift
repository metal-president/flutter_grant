// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_homekit",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-homekit", targets: ["grant_homekit"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_homekit",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
