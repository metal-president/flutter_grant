// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_media_library",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-media-library", targets: ["grant_media_library"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_media_library",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
