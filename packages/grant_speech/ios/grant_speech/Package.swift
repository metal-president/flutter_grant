// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_speech",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-speech", targets: ["grant_speech"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_speech",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
