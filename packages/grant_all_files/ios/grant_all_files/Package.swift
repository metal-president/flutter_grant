// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_all_files",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-all-files", targets: ["grant_all_files"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_all_files",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
