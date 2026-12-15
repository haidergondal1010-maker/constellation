# Constellation

**A Flutter application for local-network visibility and monitoring.**

Constellation brings together local network information, connected-device discovery, internet performance measurements, and device history in one Android-focused application. Router-management operations are a future, capability-dependent extension; they are not assumed to work with every router.

> **Project status:** Active development. The repository contains working application features, but functionality and compatibility are still being developed and tested. Availability can depend on Android permissions, the local network, device behavior, and background-execution restrictions.

## Current capabilities

- **Network dashboard:** Displays available local network details and connectivity/performance information.
- **Device discovery:** Scans the local network for responding devices and presents the discovered results.
- **Device organization:** Supports saved device preferences and friendly labels, with device history and topology presentation.
- **Network monitoring:** Provides latency and internet speed measurements, including monitoring-related screens and services.
- **Automation:** Supports configurable scan/speed-test behavior, periodic scheduling, background traffic monitoring, and notification quick actions.
- **Appearance:** Supports system, light, and dark theme selection.

Actual discovery results and measurements vary with the network, Android permissions, and device/router configuration. A scan cannot guarantee that every device on a network will be visible.

## Technology

- **Framework:** Flutter
- **Language:** Dart
- **Primary target:** Android
- **Background work:** Workmanager
- **Local preferences:** Shared Preferences
- **Networking and device information:** Flutter networking/platform packages and the project's native integration package
- **Testing:** Flutter Test and Flutter Analyze

Package versions and the complete dependency list are maintained in [`pubspec.yaml`](pubspec.yaml).

## Architecture

The project follows a **feature-first, layered architecture**. App composition and navigation live in `lib/app/`; feature-specific domain models, data services, and presentation code live under `lib/features/`.

```text
lib/
├── main.dart
├── app/                 # App startup composition, navigation, theme
└── features/
    ├── dashboard/       # Network overview
    ├── devices/         # Discovery, device preferences/history, topology
    ├── network/         # Connectivity, network details, speed tests
    ├── monitoring/      # Latency and background monitoring
    └── settings/        # Automation settings and preferences UI
```

See [`docs/architecture.md`](docs/architecture.md) for the layer responsibilities, dependency rules, data flow, and testing strategy.

## Requirements

- Flutter SDK compatible with the Dart SDK constraint in `pubspec.yaml`
- Git
- VS Code, Android Studio, or another Flutter-compatible editor
- Android device with USB debugging enabled, or an Android emulator

## Setup

Clone the repository:

```bash
git clone https://github.com/haidergondal1010-maker/constellation.git
cd constellation
```

Install dependencies and verify the environment:

```bash
flutter pub get
flutter doctor
```

Connect an Android device or start an emulator, then run:

```bash
flutter devices
flutter run
```

Grant the requested Android permissions when prompted. Network discovery and background behavior may be limited by the device, Android version, Wi-Fi configuration, and power-management settings.

## Development checks

Before submitting changes, run:

```bash
flutter analyze
flutter test
```

Keep new code within the appropriate feature and layer. Add or update tests when changing service behavior, persistence, background work, or user-visible interactions. See the architecture guide for dependency rules.

## Router compatibility and limitations

Router features are not universal. Manufacturers expose different management protocols and permissions, and some routers provide no supported interface for particular operations. Any future router-management functionality must check adapter capabilities and clearly communicate unsupported operations.

Local network discovery is best-effort: network isolation, firewalls, sleeping devices, private/randomized MAC addresses, and Android permission restrictions can affect results. Background tasks and notifications are also subject to Android scheduling and permission policies.

## Repository documentation

- [`docs/architecture.md`](docs/architecture.md) — architecture, layers, dependencies, and testing
- [`LICENSE.txt`](LICENSE.txt) — license terms

## License

See [`LICENSE.txt`](LICENSE.txt).
