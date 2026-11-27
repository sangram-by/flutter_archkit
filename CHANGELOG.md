## 0.3.0

* **App Icon & Native Splash Screen (`archkit rename` / `archkit flavor`)**:
  * `rename.yaml` now accepts `icon:` and `splash:` sections. `archkit rename` renames the app and generates launcher icons and the native splash screen in one run.
  * Icon and splash generation is delegated to `flutter_launcher_icons` and `flutter_native_splash`. Both are added with `dart pub add` when missing, so generation does not require Windows Developer Mode. If `dart` is not found, `fvm dart` is used as a fallback.
  * `flavor.yaml` gains a shared top-level `brand:` section (`icon:` / `splash:`) and per-flavor `icon:` / `splash:` overrides that are deep-merged over it. `archkit flavor` generates per-flavor icons and splash screens.
  * Per-flavor iOS support: `AppIcon-<flavor>` asset sets, `LaunchScreen<Flavor>.storyboard`, `LAUNCH_SCREEN_STORYBOARD` in each flavor `.xcconfig`, and `UILaunchStoryboardName` in `Info.plist`.
  * Converting `rename.yaml` to `flavor.yaml` (`archkit flavor --init`) now carries `icon:` and `splash:` into the `brand:` section.
  * Validation (`--validate` and before every run) reports all problems at once with full key paths: unknown keys, wrong types, missing image files, invalid hex colors, `scaling` range, gravity, content mode, branding mode, incomplete adaptive icon pairs.
  * Automatic backup and rollback of `pubspec.yaml` and platform folders if any step fails. Build and dependency folders are skipped. A leftover `.archkit_backup` stops the next run.
  * New flags on both commands: `--only` (select steps), `--[no-]backup`, and `--keep-configs`.
  * `splash.auto_pad` pads the Android 12 splash image (transparent 1152x1152 canvas, `scaling` default `0.65`) so it is not cropped by the circular mask. Only the Android 12 images are padded.
  * Added the `image` package dependency (used for `auto_pad`).
  * New guide: `doc/branding.md`.

## 0.2.2

* **Package & App Name Renamer (`archkit rename` / `archkit -rn` / `dart run flutter_archkit:rename`)**:
  * Added automated cross-platform renaming for app display name and package/bundle identifier across all 6 platforms:
    * **Android**: `android/app/build.gradle.kts`, `build.gradle`, `AndroidManifest.xml`, `strings.xml`, package statement in `MainActivity.kt` / `MainActivity.java`, and automatic directory hierarchy migration.
    * **iOS**: `ios/Runner/Info.plist` (`CFBundleDisplayName`, `CFBundleName`) and `ios/Runner.xcodeproj/project.pbxproj` (`PRODUCT_BUNDLE_IDENTIFIER`).
    * **Web**: `web/index.html` (`<title>`, `<meta apple-mobile-web-app-title>`) and `web/manifest.json`.
    * **macOS**: `macos/Runner/Configs/AppInfo.xcconfig`, `Info.plist`, and `project.pbxproj`.
    * **Windows**: `windows/runner/Runner.rc` and `windows/runner/main.cpp`.
    * **Linux**: `linux/my_application.cc` and `linux/CMakeLists.txt`.
  * Added `rename.yaml` configuration specification supporting global values and optional platform overrides.
  * Added `--flavor` / `--to-flavor` flag to convert `rename.yaml` directly into multi-flavor `flavor.yaml` (`dev` & `prod` environments).
  * Added auto-detection in `archkit flavor --init` and `setup_flavor` to detect existing `rename.yaml` and seamlessly prefill/convert it into `flavor.yaml`.
  * Added direct executable `dart run flutter_archkit:rename`.

## 0.2.1

* **Bug Fixes & Generator Enhancements (`archkit generate`)**:
  * Fixed regex method detection to parse Riverpod providers, top-level variable declarations, and `StateNotifier` / `Notifier` class methods.
  * Added automatic injection of `final DioNetwork api = DioNetwork();` and required Dio imports into `RemoteDataSourceImpl` classes when missing during code generation.
  * Updated `CleanRiverpodTemplate` to generate structured `StateNotifier` classes (`StateNotifier<AsyncValue<String>>`) with `StateNotifierProvider`, ensuring state management consistency across Bloc, Cubit, GetX, Provider, and Riverpod.
  * Added `--path` / `-p` option to `archkit feature` command to allow target project directory specification.
  * Preserved clean architecture method signature forwarding for positional and required named parameters across all tiers.

## 0.2.0

* **`@Archkit` Presentation-to-Data Code Generator (`archkit generate` / `archkit g` / `archkit gen` / `archkit -g`)**:
  * Added automated Clean Architecture cascading method generator across Domain and Data layers:
    * Automatically generates UseCases (`lib/features/<name>/domain/usecases/`), Repositories (`domain/repositories/` & `data/repositories/`), and DataSources (`data/data_sources/`) from `@Archkit` or `@archkit` annotated methods in presentation controllers, BLoCs, Cubits, Riverpod providers, or ViewModels.
    * Added cascading method generation for MVVM (`lib/services/`) and MVC (`lib/controllers/` & `lib/providers/`) architectures.
  * Added `@Archkit` annotation (`package:flutter_archkit/flutter_archkit.dart`) with metadata parameters:
    * `endpoint`: Target API endpoint path (e.g. `'/weather'`, `'/users'`).
    * `method`: HTTP request method (`'GET'`, `'POST'`, `'PUT'`, `'DELETE'`, `'PATCH'`).
    * `returnType`: Inner generic type for `ApiResponse<T>` (e.g. `User`, `List<Product>`).
  * Intelligent signature forwarding for method arguments (positional and required named parameters) across all architectural tiers.
  * Added `--dry-run` flag to preview proposed method injections and target files without modifying disk.
  * Added target path selector via `--path` / `-p` option, positional arguments, or interactive CLI prompt.

## 0.1.0

* **Route Setup Generator (`archkit route` / `archkit r` / `archkit setup-route`)**:
  * Added automated routing scaffolding supporting 5 router engines: Navigator 1.0, Navigator 2.0, Go Router, Auto Route, and GetX Routing.
  * Added support for `StatefulShellRoute` (bottom navigation shell) for Go Router.
  * Automated `pubspec.yaml` dependency injection (`go_router`, `auto_route`, `get`, etc.) and `.metadata` configuration persistence.
* **Network Generator (`archkit network` / `archkit n` / `archkit net`)**:
  * Added production-ready Dio network layer generator (`lib/core/network/` & `lib/core/util/`).
  * Scaffolds `ApiResponse<T>` generic wrapper, custom `ApiException`, typed `ApiInterface`, `DioServices`, `DioNetwork`, custom interceptors (`ApiInterceptor`, `LoggingInterceptor`), and `typedefs.dart`.
  * Automatically adds `dio: ^5.4.3` to project `pubspec.yaml`.

## 0.0.3

* Updated `flavor.yaml` schema with structured `app.name`, `app.baseUrl`, `android.applicationId`, and `ios.bundleId` definitions.
* Improved Android flavor generator (`android/app/flavor.gradle.kts`) with explicit `applicationId` and idempotency block replacements.
* Fixed iOS Xcode project patcher (`project.pbxproj`) to inherit full target `buildSettings` (`INFOPLIST_FILE`, `SWIFT_VERSION`, `PRODUCT_BUNDLE_IDENTIFIER`, bridging headers) across all flavor build configurations.
* Added auto-upgrade for `IPHONEOS_DEPLOYMENT_TARGET = 16.0` in `project.pbxproj`.
* Added CocoaPods target xcconfig inclusions (`Pods-Runner.<config>-<flavor>.xcconfig` and `Pods-Runner.<mode>.xcconfig`).
* Added FVM fallback support in `ProcessService` for `flutter create` and `pub get`.
* Fixed runtime environment switch logic bug in generated `lib/core/config/server_config.dart`.
* Added Android Studio / IntelliJ IDEA 1-click run configuration generator (`.run/<flavor>.run.xml`).
* Added `--validate` and `--init` flags to `setup_flavor` CLI tool.
* Updated SDK constraint compatibility to `">=3.0.0 <4.0.0"`.

## 0.0.2

* Fixed CLI setup issue and package metadata updates.

## 0.0.1

* Initial release of `flutter_archkit`.
* Interactive project generator (`archkit create`) supporting Clean, MVVM, and MVC architectures.
* Integrated state management templates for Bloc, Cubit, Riverpod, Provider, and GetX.
* Feature module generator (`archkit feature <name>` / `archkit -f <name>`) for dynamic feature scaffolding.
* Automatic project architecture detection via `.metadata` configuration persistence.
* Automated multi-flavor generator for Flutter applications (`setup_flavor`).
