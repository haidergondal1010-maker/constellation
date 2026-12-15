# Constellation — Architecture

## 1. Purpose and scope

Constellation is a Flutter application for local-network visibility, connected-device discovery, and network monitoring. Router administration is capability-dependent: the application must not assume that every router exposes the same controls or management protocol.

This document describes the architecture that exists in the repository today. It distinguishes implemented boundaries from architectural directions that may be introduced later.

## 2. Architectural style

The codebase uses a **feature-first, layered structure**. Each feature owns its domain models, data/services, and presentation code. The application entry point and cross-feature navigation live under `lib/app/`.

This is currently a pragmatic layered architecture, not strict Clean Architecture: some presentation classes call feature services directly, and explicit repository/use-case abstractions are not present everywhere. New code should preserve the separation of concerns without adding interfaces or layers that do not provide a concrete benefit.

## 3. Source layout

```text
lib/
├── main.dart                         # Flutter bootstrap and background worker init
├── app/
│   ├── app.dart                      # MaterialApp, app-level settings lifecycle
│   ├── app_shell.dart                # Main navigation shell and notification actions
│   ├── router.dart                   # Route names
│   └── theme.dart                    # Application themes
└── features/
    ├── dashboard/
    │   └── presentation/             # Dashboard screen and its UI
    ├── devices/
    │   ├── domain/models/             # Device types and history records/events
    │   ├── data/services/             # Discovery, preferences, history and workers
    │   └── presentation/
    │       ├── pages/                 # Device list and history screens
    │       └── widgets/               # Device topology visualization
    ├── network/
    │   ├── domain/models/             # Network device, status and measurement models
    │   ├── data/services/             # Connectivity, speed tests, network information
    │   └── presentation/pages/        # Network screen entry point
    ├── monitoring/
    │   ├── domain/models/             # Monitoring samples
    │   ├── data/services/             # Latency and background monitoring
    │   └── presentation/              # Monitoring controllers and screens
    └── settings/
        ├── domain/models/             # Automation settings model
        ├── data/services/             # Settings persistence
        └── presentation/pages/        # Settings screen
```

### Layer responsibilities

- **Presentation** owns pages, widgets, layout, user input, and presentation state. It should not contain low-level platform or network protocol implementation.
- **Domain** owns feature concepts and models that should not depend on Flutter widgets or platform plugins.
- **Data** owns persistence, network access, background workers, schedulers, and platform-facing service implementations.
- **App** owns application composition: startup, global theme/settings state, top-level navigation, and notification-action routing.

## 4. Application startup and composition

`main.dart` initializes Flutter and Workmanager, then starts `ConstellationApp`.

`ConstellationApp` in `app/app.dart` owns app-wide theme and automation-settings lifecycle. It loads persisted settings, restores configured background work/notification behavior, and passes the current values and callbacks into `AppShell`.

`AppShell` in `app/app_shell.dart` owns the main navigation shell. It keeps the primary pages in an `IndexedStack`, handles notification quick actions, and forwards app-level settings and refresh requests to the relevant feature screens.

Feature screens are kept in their feature folders. Small screen entry-point wrappers (such as `NetworkPage`) exist where the app shell needs a stable feature-facing page API.

## 5. Feature boundaries and current data flow

### Dashboard

The dashboard composes network information, connectivity, internet measurements, and latency services to present the current network overview. Service dependencies can be injected for testing.

### Devices

The devices feature coordinates local discovery, scan snapshots, saved device preferences, device labels, and history. Device presentation uses domain models and data services; topology rendering is isolated in a reusable widget.

Device labels and preferences should continue to use stable device identity (such as a MAC address when available), rather than treating a changing IP address as permanent identity.

### Network and monitoring

The network feature provides connectivity state, local network information, speed-test services, and traffic statistics. Monitoring owns latency sampling, background traffic monitoring, and monitoring presentation/controllers.

### Settings

Settings presentation edits the `AutomationSettings` model. The app-level settings coordinator persists changes and updates the relevant schedulers and background monitoring service.

## 6. Dependency rules

Use these rules when adding or moving code:

1. Keep each feature's code inside `lib/features/<feature>/` unless it is genuinely app-wide.
2. Keep widgets and `BuildContext` out of domain models and data services.
3. Keep plugin calls, HTTP requests, persistence, and platform channels out of presentation widgets where practical; put them in the owning feature's data/services layer.
4. Do not make one feature import another feature's private implementation details. If cross-feature coordination becomes substantial, introduce a clear public service/API or an app-level coordinator.
5. Keep app-wide navigation, theme, and cross-feature notification routing in `lib/app/`; do not move feature-specific UI into `app.dart`.
6. Prefer constructor injection for services that need test doubles. Avoid creating global service locators or adding abstractions without a testability or maintenance reason.
7. Keep background entry points and worker callback requirements explicit; do not move or rename them without updating their platform registration and tests.
8. Keep router-specific behavior behind adapters/capability checks if router integration is added. Unsupported operations must be unavailable or clearly reported, not simulated.

## 7. State and persistence

- Persist user preferences through the settings/device preference services, not directly from reusable widgets.
- Keep transient UI state in the relevant page/controller.
- Keep app-wide state (theme and automation configuration) in the app composition layer until a dedicated state-management solution is justified.
- Treat background work as asynchronous and failure-prone. Report failures without leaving the UI in a misleading state.

## 8. Testing strategy

- **Unit tests:** domain behavior, parsing/recognition, service logic, and model behavior.
- **Widget tests:** page rendering, user interactions, loading/error states, and injected fake services.
- **Integration/manual tests:** Android permissions, local network discovery, Workmanager scheduling, notifications, and device-specific behavior.

Run the checks from the repository root:

```bash
flutter analyze
flutter test
```

Tests involving real network discovery or Android background execution should use controlled test doubles where possible; they should not depend on a particular router or LAN being available in CI.

## 9. Future architectural improvements

Introduce repositories/use cases only when a feature has multiple data sources, complex orchestration, or a meaningful need to isolate its domain from service implementations. A router integration should be a separate capability-aware adapter module. If app-level settings orchestration grows further, move it into a dedicated app coordinator/service with tests.
