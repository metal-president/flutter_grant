// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "grant_install_packages",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "grant-install-packages", targets: ["grant_install_packages"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "grant_install_packages",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
