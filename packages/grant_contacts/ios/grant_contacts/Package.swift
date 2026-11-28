// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_contacts",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-contacts", targets: ["grant_contacts"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_contacts",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
