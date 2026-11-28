// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant", targets: ["grant"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
