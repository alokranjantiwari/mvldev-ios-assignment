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

                    "WAQI_API_TOKEN": "$(WAQI_API_TOKEN)",
                    "WAQI_BASE_URL": "$(WAQI_BASE_URL)",

                    "NSLocationWhenInUseUsageDescription":
                        "Used to show air quality at your current location.",

                    "NSLocationAlwaysAndWhenInUseUsageDescription":
                        "Used to show air quality at your current location.",
                ]
            ),

            sources: ["MVLAirQualityBooking/Sources/**"],

            resources: ["MVLAirQualityBooking/Resources/**"],

            dependencies: [
                .external(name: "Alamofire"),
            ],

            settings: .settings(
                configurations: [
                    .debug(
                        name: "Debug",
                        xcconfig: "Configurations/Debug.xcconfig"
                    ),

                    .release(
                        name: "Release",
                        xcconfig: "Configurations/Release.xcconfig"
                    ),
                ]
            )
        ),

        .target(
            name: "MVLAirQualityBookingTests",
            destinations: .iOS,
            product: .unitTests,
            bundleId: "dev.tuist.MVLAirQualityBookingTests",

            infoPlist: .default,

            sources: ["MVLAirQualityBooking/Tests/**"],

            dependencies: [
                .target(name: "MVLAirQualityBooking")
            ]
        ),
    ]
)