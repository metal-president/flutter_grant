// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_bluetooth",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-bluetooth", targets: ["grant_bluetooth"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_bluetooth",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
