// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_full_screen_intent",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-full-screen-intent", targets: ["grant_full_screen_intent"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_full_screen_intent",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
