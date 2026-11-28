// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_camera",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-camera", targets: ["grant_camera"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_camera",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
