<p align="center">
  <img src="https://raw.githubusercontent.com/sangram-by/flutter_archkit/master/cover.svg" alt="Flutter ArchKit Logo" width="100%" />
</p>

# Flutter ArchKit

<p align="center">
  <strong>The Ultimate Flutter Architecture Generator, Feature Scaffolder, Code Generator & Multi-Flavor CLI Toolkit</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/flutter_archkit"><img src="https://img.shields.io/pub/v/flutter_archkit.svg?style=flat-square&color=0175C2" alt="Pub Version"></a>
  <a href="https://pub.dev/packages/flutter_archkit/score"><img src="https://img.shields.io/pub/points/flutter_archkit?style=flat-square&color=2E8B57&label=pub%20points" alt="Pub Points"></a>
  <a href="https://pub.dev/packages/flutter_archkit/score"><img src="https://img.shields.io/pub/likes/flutter_archkit?style=flat-square&color=blue" alt="Pub Likes"></a>
  <a href="https://opensource.org/licenses/MIT"><img src="https://img.shields.io/badge/License-MIT-blue.svg?style=flat-square" alt="License: MIT"></a>
  <a href="https://dart.dev"><img src="https://img.shields.io/badge/Dart-SDK%20%3E%3D3.0.0-0175C2.svg?style=flat-square" alt="Dart SDK"></a>
  <a href="https://flutter.dev"><img src="https://img.shields.io/badge/CLI-Flutter-teal.svg?style=flat-square" alt="Flutter CLI"></a>
</p>

---

## 📖 Overview

**`flutter_archkit`** is an enterprise-grade command-line interface (CLI) toolkit and code generator designed to eliminate architectural boilerplate and streamline Flutter app development. 

Whether starting a greenfield project or scaling an existing production codebase, `flutter_archkit` automates:
- 🏗️ **Project Scaffolding**: Interactive wizard for Clean Architecture, MVVM, or MVC.
- ⚡ **Feature Modules**: One-command feature generator matching your project's architecture and state management.
- 🧠 **`@Archkit` Code Generation**: Automatically writes cascading UseCases, Repositories, DataSources, and API calls from annotated presentation handlers.
- 🛣️ **Router Infrastructure**: Scaffolds Navigator 1.0/2.0, Go Router (with Bottom Navigation Shells), Auto Route, or GetX Routing.
- 🌐 **Network Layer**: Scaffolds production Dio HTTP client with generic `ApiResponse<T>`, custom `ApiException`, interceptors, and typed contracts.
- 🎯 **Multi-Flavor Environments**: Configures Android Flavors, iOS Schemes & `.xcconfig`, Dart `ServerConfig`, VS Code `launch.json`, and Android Studio run configurations.
- ✏️ **App & Package Renamer**: Changes the app name and package / bundle ID across Android, iOS, Web, macOS, Windows, and Linux.
- 🎨 **App Icon & Native Splash**: Writes Android and iOS launcher icons and splash screens from the same YAML (no extra packages). Supports adaptive icons, dark splash, Android 12 `auto_pad`, per-flavor overrides, validation, and automatic rollback.

---

## 📚 Documentation Guides & Topics

Explore dedicated, in-depth documentation guides for each architecture pattern and feature:

| Topic / Guide | Description |
| :--- | :--- |
| 🏗️ **[Clean Architecture Guide](doc/clean_architecture.md)** | Deep dive into Data, Domain, Presentation, & DI layers with BLoC, Cubit, Riverpod, Provider, & GetX. |
| 🎨 **[MVVM Architecture Guide](doc/mvvm_architecture.md)** | Deep dive into Models, Services, ViewModels, Views, and reactive state management integration. |
| 🏛️ **[MVC Architecture Guide](doc/mvc_architecture.md)** | Deep dive into Models, Controllers, Views, and lightweight action dispatching. |
| 🧠 **[`@Archkit` Code Generator Guide](doc/code_generation.md)** | Complete guide on annotating presentation handlers and cascading methods across domain/data layers. |
| 🛣️ **[Route Systems Guide](doc/routing.md)** | Comprehensive setup for Go Router (with Bottom Nav Shell), Auto Route, GetX Routing, Navigator 1.0/2.0. |
| 🌐 **[Production Network Layer Guide](doc/networking.md)** | Detailed guide for Dio HTTP client, `ApiResponse<T>`, `ApiException`, and interceptors. |
| 🎯 **[Multi-Flavor Setup Guide](doc/multi_flavor.md)** | Complete guide for `archkit flavor`, `flavor.yaml`, Android Gradle, iOS Xcode schemes, & IDE run targets. |
| 🎨 **[Branding Guide](doc/branding.md)** | App icon & native splash screen generation, per-flavor overrides, validation, and backup / rollback. |

---

## 📑 Table of Contents

- [Documentation Guides & Topics](#-documentation-guides--topics)
- [Features & Architecture Matrix](#-features--architecture-matrix)
- [CLI Command Cheat Sheet](#-cli-command-cheat-sheet)
- [Installation](#-installation)
- [Usage Guide](#-usage-guide)
  - [1. Creating a Project (`archkit create`)](#1-creating-a-project-archkit-create)
  - [2. Scaffolding Feature Modules (`archkit feature`)](#2-scaffolding-feature-modules-archkit-feature)
  - [3. Setting Up Route Systems (`archkit route`)](#3-setting-up-route-systems-archkit-route)
  - [4. Generating Network Layer (`archkit network`)](#4-generating-network-layer-archkit-network)
  - [5. `@Archkit` Code Generation (`archkit generate`)](#5-smart-archkit-code-generation-archkit-generate)
  - [6. Multi-Flavor Configuration (`archkit flavor`)](#6-multi-flavor-configuration-archkit-flavor)
  - [7. App & Package Renamer (`archkit rename`)](#7-app--package-renamer-archkit-rename)
  - [8. App Icon & Native Splash (`icon:` / `splash:`)](#8-app-icon--native-splash-icon--splash)
- [Directory Structures](#-directory-structures)
- [Example Application](#-example-application)
- [Contributing & Issues](#-contributing--issues)
- [License](#-license)

---

## 🧩 Features & Architecture Matrix

| Capability | Supported Technologies & Options |
| :--- | :--- |
| **Architectures** | **Clean Architecture** (Data / Domain / Presentation / DI), **MVVM** (Models / Services / ViewModels / Views), **MVC** (Models / Controllers / Views) |
| **State Management** | **BLoC**, **Cubit**, **Riverpod**, **Provider**, **GetX** |
| **Routing Systems** | **Navigator 1.0**, **Navigator 2.0**, **Go Router** (with StatefulShellRoute bottom navigation support), **Auto Route**, **GetX Routing** |
| **Networking** | **Dio 5.x**, Generic `ApiResponse<T>`, `ApiException`, Logging Interceptor, Auth Interceptors, `ApiInterface` contract |
| **Code Generation** | **`@Archkit` annotation parser**: Cascading generation of UseCases, Repositories, Remote DataSources, and Service interfaces |
| **Multi-Flavor** | **Android** (`flavor.gradle.kts`), **iOS** (XCConfig, Schemes, `project.pbxproj`), **Dart** (`ServerConfig`), **IDE Run Configs** (VS Code & Android Studio) |
| **App & Package Renamer** | **All 6 Platforms**: Android, iOS, Web, macOS, Windows, Linux + automated conversion to `flavor.yaml` |
| **App Icon & Native Splash** | Generated natively for Android and iOS (no extra packages): adaptive icons, dark-mode splash, Android 12 `auto_pad`, per-flavor overrides, validation, and rollback |
| **Configuration** | **Smart `.metadata` tracking**: Auto-detects project architecture without passing repetitive flags |

---

## ⚡ CLI Command Cheat Sheet

| Command | Aliases | Description | Example |
| :--- | :--- | :--- | :--- |
| `archkit create <app_name>` | `-c`, `--create` | Creates a new Flutter app with chosen architecture & state management | `archkit create my_app -a Clean -s Bloc` |
| `archkit feature <name>` | `-f`, `--feature` | Scaffolds a new feature module matching project architecture | `archkit feature auth` or `archkit -f profile` |
| `archkit route` | `-r`, `--route` | Scaffolds routing system & installs router dependencies | `archkit route -t "Go Router" --shell` |
| `archkit network` | `-n`, `--network` | Scaffolds production Dio HTTP network layer | `archkit network --override` |
| `archkit generate` | `g`, `gen`, `-g` | Generates domain & data layer methods for `@Archkit` annotations | `archkit g -p lib/features/auth` |
| `archkit flavor` | `-fl`, `--flavor` | Configures multi-flavor environments (Android, iOS, Dart, IDEs) | `archkit flavor --init` or `archkit -fl` |
| `archkit rename` | `-rn`, `--rename` | Renames app name and package/bundle ID across all 6 platforms, and generates app icon & native splash | `archkit rename --init` or `archkit rename --only icon,splash` |

---

## 📦 Installation

### Global Activation (Recommended)
Activate `flutter_archkit` globally to use the `archkit` CLI from anywhere in your terminal:

```bash
dart pub global activate flutter_archkit
```

> **Note**: Ensure your global pub cache bin path is added to your system's `PATH` environment variable.

### As a Project Dependency
Add `flutter_archkit` to your Flutter project's `pubspec.yaml` under `dev_dependencies` to utilize the `@Archkit` annotation and flavor generators:

```yaml
dev_dependencies:
  flutter_archkit: ^0.3.0
```

Then run:
```bash
flutter pub get
```

---

## 🚀 Usage Guide

### 1. Creating a Project (`archkit create`)

Scaffold a complete, production-ready Flutter application with interactive terminal prompts:

```bash
archkit create my_app
```

```text
? Select Architecture:
  ❯ Clean Architecture (Data, Domain, Presentation, DI)
    MVVM Architecture (Models, Services, ViewModels, Views)
    MVC Architecture (Models, Controllers, Views)

? Select State Management:
  ❯ Bloc
    Cubit
    Riverpod
    Provider
    GetX

? Organization Identifier: com.example
? Target Platforms: android, ios, web
```

#### Non-Interactive CLI Mode
Automate CI/CD or scripted project generation using command-line flags:

```bash
archkit create my_app \
  --org com.example \
  --architecture Clean \
  --state-management Bloc \
  --platforms android,ios,web
```

---

### 2. Scaffolding Feature Modules (`archkit feature`)

Generate modular, architecture-compliant feature packages in seconds. `archkit` automatically detects your project's architecture and state management from `.metadata`!

```bash
# Full command
archkit feature auth

# Or quick shortcut
archkit -f user_profile
```

**Clean Architecture Feature Output (`lib/features/auth/`):**
- `domain/entities/auth_entity.dart`
- `domain/repositories/auth_repository.dart`
- `domain/usecases/auth_usecase.dart`
- `data/models/auth_model.dart`
- `data/data_sources/auth_remote_datasource.dart` & `_impl.dart`
- `data/repositories/auth_repository_impl.dart`
- `presentation/bloc/auth_bloc.dart`, `auth_event.dart`, `auth_state.dart`
- `presentation/page/auth_page.dart`
- `di/auth_di.dart`

---

### 3. Setting Up Route Systems (`archkit route`)

Set up a robust navigation infrastructure tailored to your preferred routing engine:

```bash
archkit route
# Or alias
archkit r
```

#### Supported Route Engines:
1. **`Navigator 1.0`**: Traditional named routes with `RouteGenerator` and `MaterialPageRoute`.
2. **`Navigator 2.0`**: Declarative routing with custom `RouterDelegate` and `RouteInformationParser`.
3. **`Go Router`**: URL-driven routing supporting deep links, route redirection, and optional `StatefulShellRoute` bottom navigation.
4. **`Auto Route`**: Type-safe code-generated navigation.
5. **`GetX Routing`**: Lightweight `GetPage` navigation.

---

### 4. Generating Network Layer (`archkit network`)

Scaffold a battle-tested Dio network client architecture in `lib/core/network/` and `lib/core/util/`:

```bash
archkit network
# Or alias
archkit n
```

---

### 5. Smart `@Archkit` Code Generation (`archkit generate`)

Speed up development exponentially by designing your UI/Presentation layer first and generating all corresponding domain and data layer classes with a single command.

#### Step 1: Annotate your Presentation Method
Import `package:flutter_archkit/flutter_archkit.dart` and annotate event handlers or functions in your BLoC, Cubit, Riverpod Notifier, ViewModel, or Controller:

```dart
import 'package:flutter_archkit/flutter_archkit.dart';
import '../models/weather_model.dart';

class WeatherBloc extends Bloc<WeatherEvent, WeatherState> {
  WeatherBloc() : super(WeatherInitial()) {
    on<FetchWeatherEvent>(_onFetchWeather);
  }

  @Archkit(
    endpoint: '/weather',
    method: 'GET',
    returnType: WeatherModel,
  )
  Future<void> _onFetchWeather(
    FetchWeatherEvent event,
    Emitter<WeatherState> emit, {
    required String city,
    String? units,
  }) async {
    // Business logic...
  }
}
```

#### Step 2: Run Code Generator
```bash
# Run code generation on target feature
archkit generate --path lib/features/weather

# Or use shortcuts
archkit g -p lib/features/weather

# Preview changes without modifying files
archkit g -p lib/features/weather --dry-run
```

---

### 6. Multi-Flavor Configuration (`archkit flavor`)

Easily configure enterprise-grade multi-environment setups (e.g. `dev`, `staging`, `prod`) for both Android and iOS in seconds.

```bash
# Initialize flavor.yaml template
archkit flavor --init

# Validate syntax
archkit flavor --validate

# Generate Android, iOS, Dart, and IDE flavor files
# (and per-flavor icons / splash screens if flavor.yaml has brand, icon, or splash)
archkit flavor
```

---

### 7. App & Package Renamer (`archkit rename`)

Quickly change the application display name and package / bundle identifier across all Flutter platforms (**Android, iOS, Web, macOS, Windows, Linux**), or convert your rename settings into a multi-flavor `flavor.yaml` setup.

#### Step 1: Initialize `rename.yaml`
```bash
# Global CLI command
archkit rename --init

# Or shortcut
archkit -rn --init

# Or via Dart run
dart run flutter_archkit:rename --init
```

This creates a sample `rename.yaml` at your project root:

```yaml
# flutter_archkit App & Package Rename Configuration
app_name: "My Awesome App"
package_name: "com.example.my_awesome_app"

# Optional: Platform-specific overrides
# android:
#   app_name: "My Awesome App Android"
#   package_name: "com.example.my_awesome_app"
# ios:
#   app_name: "My Awesome App iOS"
#   bundle_id: "com.example.my_awesome_app"
# web:
#   app_name: "My Awesome App Web"
#   description: "My Awesome App Web Application"
# macos:
#   app_name: "My Awesome App macOS"
#   bundle_id: "com.example.my_awesome_app"
# windows:
#   app_name: "My Awesome App Windows"
# linux:
#   app_name: "My Awesome App Linux"
#   package_name: "com.example.my_awesome_app"

# Optional: app icon and native splash (see doc/branding.md)
# icon:
#   image: "assets/logo.png"
# splash:
#   color: "#FFFFFF"
#   image: "assets/logo.png"
```

#### Step 2: Apply the Rename Across All Platforms
```bash
archkit rename

# Or via Dart run
dart run flutter_archkit:rename

# Run only some steps: rename, icon, splash
archkit rename --only icon,splash
```

This automatically modifies:
- **Android**: `android/app/build.gradle.kts` / `build.gradle` (`applicationId` & `namespace`), `AndroidManifest.xml` (`package` & `android:label`), `strings.xml`, `MainActivity.kt` / `MainActivity.java` package declaration, and moves the file to the new directory structure.
- **iOS**: `ios/Runner/Info.plist` (`CFBundleDisplayName`, `CFBundleName`) and `ios/Runner.xcodeproj/project.pbxproj` (`PRODUCT_BUNDLE_IDENTIFIER`).
- **Web**: `web/index.html` (`<title>` & `<meta name="apple-mobile-web-app-title">`) and `web/manifest.json`.
- **macOS**: `macos/Runner/Configs/AppInfo.xcconfig` (`PRODUCT_NAME` & `PRODUCT_BUNDLE_IDENTIFIER`), `Info.plist`, and `project.pbxproj`.
- **Windows**: `windows/runner/Runner.rc` (`FileDescription`, `InternalName`, `ProductName`) and `windows/runner/main.cpp`.
- **Linux**: `linux/my_application.cc` (`gtk_header_bar_set_title`, `gtk_window_set_title`) and `linux/CMakeLists.txt` (`APPLICATION_ID`).

#### Step 3: Transition to Multi-Flavor Environments (`archkit flavor --init`)
If you decide to enable multi-flavor environments later, simply run:

```bash
archkit flavor --init
# Or via Dart run
dart run flutter_archkit:setup_flavor --init
```

`flutter_archkit` will **automatically detect** your existing `rename.yaml` (or `rename.yml`), generate a `flavor.yaml` pre-configured with `dev` and `prod` environments matching your desired app and package names, and **automatically remove `rename.yaml`**. Your `icon:` and `splash:` sections are carried over into a shared `brand:` section.

---

### 8. App Icon & Native Splash (`icon:` / `splash:`)

Generate Android and iOS launcher icons and native splash screens from `rename.yaml` or `flavor.yaml`. archkit writes the files itself: **no packages are added** to your app and **no external tool runs**.

```bash
# Icons + splash only (skip rename)
archkit rename --only icon,splash

# Per-flavor icons + splash (with or without flavor setup)
archkit flavor --only icon,splash
```

Minimal `rename.yaml` brand block:

```yaml
icon:
  image: "assets/logo.png"                 # 1024x1024 PNG recommended
  adaptive_background: "#1E78DC"           # hex color or image path
  adaptive_foreground: "assets/logo.png"   # prefer a transparent PNG
  remove_alpha_ios: true

splash:
  color: "#1E78DC"
  image: "assets/logo.png"
  dark_color: "#0B2A4F"
  auto_pad: true                           # pads the Android 12 circle icon
```

In `flavor.yaml`, put shared settings under `brand:` and override per flavor:

```yaml
brand:
  icon:
    image: "assets/logo.png"
  splash:
    color: "#1E78DC"
    auto_pad: true

flavors:
  dev:
    # ...
    icon:
      image: "assets/logo_dev.png"
    splash:
      color: "#E67814"
```

What you get:

| Platform | Output |
| :--- | :--- |
| **Android icons** | `mipmap-* / ic_launcher.png`, adaptive `ic_launcher.xml`, optional monochrome |
| **Android splash** | `launch_background.xml` (+ `drawable-v21`), `LaunchTheme`, Android 12 `values-v31`, dark variants |
| **iOS icons** | `AppIcon` or `AppIcon-<flavor>` asset set |
| **iOS splash** | `LaunchScreen` / `LaunchScreen<Flavor>.storyboard` + image sets |

Safety defaults:

- Config is validated first (missing files, bad colors, unknown keys); every problem is reported at once.
- The project is backed up and **rolled back automatically** if any step fails (`--no-backup` to skip).
- Leftover files from older icon / splash tools (duplicate colors, density overrides) are cleaned so the build does not fail or hide the new assets.
- Web, Windows, and macOS are skipped with a warning for now.

See the full **[Branding Guide](doc/branding.md)** for every key, flags, and troubleshooting.

---

## 📁 Directory Structures

- 🏗️ **Clean Architecture Details**: [doc/clean_architecture.md](doc/clean_architecture.md)
- 🎨 **MVVM Architecture Details**: [doc/mvvm_architecture.md](doc/mvvm_architecture.md)
- 🏛️ **MVC Architecture Details**: [doc/mvc_architecture.md](doc/mvc_architecture.md)

---

## 🌟 Example Application

A full reference application demonstrating Clean Architecture, MVVM, MVC, Network Layer, Routing, and Flavor configurations is available in the [`example/`](example/) directory.

To run the example app:
```bash
cd example
flutter pub get
flutter run
```

---

## 🤝 Contributing & Issues

Contributions, feature suggestions, and bug reports are welcome!
- 🐛 **Report Issues**: [GitHub Issue Tracker](https://github.com/sangram-by/flutter_archkit/issues)
- 💡 **Source Code**: [GitHub Repository](https://github.com/sangram-by/flutter_archkit)

---

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
