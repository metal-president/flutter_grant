// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_nearby_wifi",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-nearby-wifi", targets: ["grant_nearby_wifi"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_nearby_wifi",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
