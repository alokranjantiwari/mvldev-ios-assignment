import ProjectDescription

let project = Project(
    name: "MVLAirQualityBooking",
    targets: [
        .target(
            name: "MVLAirQualityBooking",
            destinations: .iOS,
            product: .app,
            bundleId: "dev.tuist.MVLAirQualityBooking",
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": [
                        "UIColorName": "",
                        "UIImageName": "",
                    ],
                ]
            ),
            buildableFolders: [
                "MVLAirQualityBooking/Sources",
                "MVLAirQualityBooking/Resources",
            ],
            dependencies: []
        ),
        .target(
            name: "MVLAirQualityBookingTests",
            destinations: .iOS,
            product: .unitTests,
            bundleId: "dev.tuist.MVLAirQualityBookingTests",
            infoPlist: .default,
            buildableFolders: [
                "MVLAirQualityBooking/Tests"
            ],
            dependencies: [.target(name: "MVLAirQualityBooking")]
        ),
    ]
)
