# Pilot

A minimalist, aviation-inspired analog watch face for the Garmin Instinct 2,
developed using Monkey C and the Garmin Connect IQ SDK.

Designed for readability, visual simplicity and battery efficiency on a
monochrome memory-in-pixel display.

## Preview

![Pilot Watch Face](docs/images/watchFace.png)

## Features

### Analog Dial

- Full-screen dial following the physical display boundaries.
- Aviation-inspired hour markers.
- Distinctive hollow 12 o'clock marker.
- Skeleton hour hand and solid minute hand.
- Minute-level timekeeping without a seconds hand.

### Solar Information

- Automatic sunrise and sunset calculation.
- Displays the next solar event and its local time.
- Dynamic sun and moon position around the secondary dial.
- Automatic day and night transitions.
- Cached location data without active GPS requests.

### Weather

- Current temperature.
- Weather condition icons.
- Day and night weather representations.
- Cached weather information.
- Support for metric and imperial temperature units.

### Secondary Dial

- Day of the week.
- Day of the month.
- Solar and lunar position indicator.

## Device Compatibility

| Property | Value |
|----------|-------|
| Device | Garmin Instinct 2 |
| Tested firmware | 17.22 |
| Display resolution | 176 × 176 |
| Display type | Monochrome MIP |
| Language | Monkey C |
| Platform | Garmin Connect IQ |

## Design Principles

- Prioritize analog time readability.
- Maintain a consistent and balanced layout.
- Minimize unnecessary display updates.
- Reuse cached information whenever possible.
- Avoid active GPS acquisition.
- Minimize runtime memory allocations.
- Keep visual elements readable at native resolution.

## Refresh Strategy

| Component | Refresh interval |
|-----------|------------------|
| Hour and minute hands | 1 minute |
| Weather conditions | 15 minutes |
| Solar position | 30 minutes |
| Sunrise and sunset | Daily or location change |
| Day and date | Local date change |
| Dial geometry | Layout initialization |

Refresh intervals describe application-level calculations and cache
updates. Actual rendering is controlled by the Connect IQ runtime.

## Project Structure

```text
GarminAnalog/
├── docs/
│   └── images/
├── resources/
│   ├── drawables/
│   ├── settings/
│   └── strings/
├── source/
│   ├── PilotWatchFace.mc
│   └── PilotView.mc
├── .gitignore
├── manifest.xml
├── monkey.jungle
└── README.md
```

## Development

### Prerequisites

- Visual Studio Code
- Garmin Connect IQ SDK Manager
- Garmin Monkey C extension
- Garmin Instinct 2 device profile
- Developer signing key

### Building

1. Clone the repository.
2. Open the project in Visual Studio Code.
3. Configure the Connect IQ SDK and developer signing key.
4. Select the Instinct 2 target device.
5. Run the project using the Connect IQ Simulator.

### Installing on the Watch

1. Build the application for the Instinct 2.
2. Connect the watch to your computer using a USB data cable.
3. Copy the generated `.prg` file into `GARMIN/APPS/`.
4. Safely disconnect the watch.
5. Select Pilot from the watch face menu.

## Permissions

| Permission | Purpose |
|------------|---------|
| Positioning | Access weather observation location for solar calculations |

The watch face does not initiate active GPS tracking.

## Battery Optimization

Pilot uses several strategies to reduce unnecessary processing.

- No continuously updating seconds hand.
- No application-managed periodic timers.
- Precalculated dial marker geometry.
- Cached weather information.
- Cached sunrise and sunset calculations.
- Persisted solar data across application restarts.
- Reduced frequency of orbital position calculations.
- No direct network requests.
- No active GPS acquisition.

Battery consumption depends on device configuration, firmware,
connectivity and usage patterns.

## Known Limitations

- Weather availability depends on Garmin weather synchronization.
- Solar calculations depend on previously available location data.
- Solar position represents relative progress through daylight or
  nighttime rather than precise astronomical positioning.
- Analog hands may temporarily obscure weather and solar information.
- Designed specifically for the Garmin Instinct 2 display geometry.

## Performance

| Metric | Result |
|--------|--------|
| Simulator memory usage | ~21.2 KB |
| Simulator memory limit | 59.9 KB |
| Memory utilization | ~35% |

Memory measurements are based on observed simulator results and may
vary between builds and SDK versions.

## Roadmap

- [x] Full-screen analog dial
- [x] Custom aviation-inspired markers
- [x] Weather integration
- [x] Sunrise and sunset calculations
- [x] Dynamic sun and moon indicator
- [x] Persistent solar caching

## License

Copyright © 2026 [Your Full Name]. All rights reserved.

This project is proprietary software. Unauthorized reproduction,
modification, redistribution or commercial use is prohibited.

See [LICENSE](LICENSE) for additional details.

## Acknowledgements

Developed using Garmin Connect IQ and Monkey C.

Garmin and Instinct are trademarks of Garmin Ltd. or its subsidiaries.
This project is independently developed and is not affiliated with
or endorsed by Garmin.
