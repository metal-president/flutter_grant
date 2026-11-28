// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_local_network",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-local-network", targets: ["grant_local_network"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_local_network",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
