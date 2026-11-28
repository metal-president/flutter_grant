// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_microphone",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-microphone", targets: ["grant_microphone"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_microphone",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
