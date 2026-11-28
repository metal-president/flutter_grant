// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_exact_alarm",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-exact-alarm", targets: ["grant_exact_alarm"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_exact_alarm",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
