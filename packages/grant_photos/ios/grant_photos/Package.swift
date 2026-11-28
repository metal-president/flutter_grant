// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_photos",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-photos", targets: ["grant_photos"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_photos",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
