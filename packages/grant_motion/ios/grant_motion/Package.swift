// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_motion",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-motion", targets: ["grant_motion"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_motion",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
