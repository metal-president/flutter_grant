// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_siri",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-siri", targets: ["grant_siri"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_siri",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
