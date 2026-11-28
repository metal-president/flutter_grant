// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_phone",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-phone", targets: ["grant_phone"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_phone",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
