# Constellation

**A Flutter-based network monitoring and router management application.**

Constellation aims to provide a clear view of a local network, helping users understand connected devices, monitor connectivity, and manage supported router functions from a single mobile interface.

> **Project status:** Early development. Features are being implemented incrementally; planned capabilities are not necessarily available yet.

## Overview

Managing a home or small network can involve switching between router administration pages and separate tools to inspect devices or diagnose connectivity problems. Constellation is being developed to bring useful network information and supported management operations into one application.

The project is built with Flutter and is initially focused on Android.

## Planned Features

- **Network dashboard:** Connectivity status, latency measurements, throughput tests, and historical graphs.
- **Device discovery:** Identify devices visible on the local network and display available network information.
- **Device management:** Assign friendly names, maintain device history, and flag unfamiliar devices when sufficient information is available.
- **Network visualization:** Present discovered devices and relevant network relationships in a visual topology.
- **Router integration:** Support selected router-management operations through compatible router interfaces.
- **Notifications:** Report relevant connectivity changes and newly observed devices.

These are development goals, not a claim that every feature is already implemented.

## Technology Stack

- **Framework:** Flutter
- **Language:** Dart
- **Target platform:** Android initially
- **Version control:** Git
- **Project hosting:** GitHub

Additional packages, storage technologies, and router integrations will be documented as they are selected and implemented.

## Architecture

Constellation is being developed using a feature-based, layered architecture intended to separate:

- Presentation and user interface
- Application logic and domain models
- Data access and network services
- Android platform integration
- Router-specific adapters

The architecture will evolve as the project requirements become clearer. See [`docs/architecture.md`](docs/architecture.md) once the initial architecture document has been added.

## Getting Started

### Prerequisites

- Flutter SDK
- Dart SDK (included with Flutter)
- Git
- VS Code or another compatible editor
- An Android device or a configured Android emulator

### Setup

Clone the repository:

```bash
git clone https://github.com/haidergondal1010-maker/constellation.git
cd constellation
```

Install the project dependencies:

```bash
flutter pub get
```

Check the development environment:

```bash
flutter doctor
```

Connect an Android device with USB debugging enabled, or start an emulator, and run:

```bash
flutter devices
flutter run
```

The app's network-discovery and router-management capabilities will depend on the implementation, Android permissions, network configuration, and supported router interfaces.

## Development

Before submitting changes, run:

```bash
flutter analyze
flutter test
```

`flutter analyze` checks the code for potential issues, while `flutter test` runs the automated tests.

Tests and documentation will be expanded as features are implemented.

## Roadmap

1. Establish the project foundation and architecture.
2. Build the application shell and reusable UI components.
3. Implement dashboard data models and presentation.
4. Investigate and implement local network discovery.
5. Add monitoring and measurement history.
6. Implement device labels and history.
7. Design router adapters and integrate a supported router.
8. Improve reliability, security, testing, and documentation.
9. Publish a stable release when the implemented features are ready.

## Limitations

Router capabilities differ by manufacturer, model, firmware, and management interface. Some operations may not be available through a given router.

Android permissions, network isolation, and device privacy features can also limit which devices and identifiers the application can discover. Constellation will document tested capabilities and known limitations as development progresses.

## License

See the LICENSE.txt file for the terms that apply to this project, if a license has been selected and added.
