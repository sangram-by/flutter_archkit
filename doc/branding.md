# 🎨 Branding Guide: App Icon & Native Splash Screen

`archkit rename` and `archkit flavor` can generate **launcher icons** and **native splash screens** from the same YAML file that holds your app name and package / bundle ID. One file describes the whole brand.

Icon and splash generation is delegated to the well-tested [`flutter_launcher_icons`](https://pub.dev/packages/flutter_launcher_icons) and [`flutter_native_splash`](https://pub.dev/packages/flutter_native_splash) packages. `archkit` validates your config, writes their config files for you, runs them, and rolls everything back if something fails.

---

## ⚡ Quick Start

```bash
# 1. Create rename.yaml (contains commented icon: and splash: blocks)
archkit rename --init

# 2. Edit rename.yaml, then check it (also checks that image files exist)
archkit rename --validate

# 3. Apply rename + icon + splash in one run
archkit rename
```

```yaml
# rename.yaml
app_name: "My Awesome App"
package_name: "com.example.my_awesome_app"

icon:
  image: "assets/logo.png"
  adaptive_background: "#1E78DC"
  adaptive_foreground: "assets/logo_foreground.png"
  remove_alpha_ios: true

splash:
  color: "#1E78DC"
  image: "assets/logo.png"
  dark_color: "#0B2A4F"
  auto_pad: true
```

`flutter_launcher_icons` and `flutter_native_splash` are added to your `dev_dependencies` automatically (`dart pub add --dev`) when they are missing. If `dart` is not on your `PATH`, `archkit` falls back to `fvm dart`.

---

## 🧭 Choosing What Runs (`--only`)

```bash
archkit rename --only icon            # only launcher icons
archkit rename --only splash          # only native splash
archkit rename --only rename,icon     # name/package + icons
```

`archkit flavor` accepts `--only flavor,icon,splash` the same way.

| Flag | Default | Meaning |
| :--- | :--- | :--- |
| `--only` | all | Run a subset of steps (`rename`, `icon`, `splash`; for flavor: `flavor`, `icon`, `splash`). |
| `--[no-]backup` | `--backup` | Back up the project before changing it and restore it if a step fails. |
| `--keep-configs` | off | Keep the generated `flutter_launcher_icons*.yaml` and `flutter_native_splash*.yaml` in the project root (handy for debugging). They are deleted by default. |

If a config has no `icon:` / `splash:` section, that step is skipped.

---

## 🖼️ `icon:` Reference

| Key | Type | Description |
| :--- | :--- | :--- |
| `image` | path | Main icon image (1024x1024 PNG recommended). |
| `android_image` / `ios_image` | path | Platform-specific replacements for `image`. |
| `android` / `ios` | bool | Enable or disable a platform (default: both enabled, if the folder exists). |
| `adaptive_background` | hex color or path | Android adaptive icon background. |
| `adaptive_foreground` | path | Android adaptive icon foreground. Must be paired with `adaptive_background`. |
| `adaptive_monochrome` | path | Android 13 themed icon layer. |
| `min_sdk_android` | int | Default `21`. |
| `remove_alpha_ios` | bool | Strip transparency for the iOS App Store. |
| `ios_background_color` | hex color | Used with `remove_alpha_ios`. |
| `web` / `windows` / `macos` | bool | Generate icons for those platforms from `image`. |

## 💦 `splash:` Reference

| Key | Type | Description |
| :--- | :--- | :--- |
| `color` | hex color | Background color (default `#FFFFFF`). |
| `image` | path | Centered splash image. |
| `dark_color` / `dark_image` | hex color / path | Dark mode variants. |
| `gravity` | string | Android image gravity (`center`, `fill`, `bottom`, ...). |
| `ios_content_mode` | string | iOS content mode (`center`, `scaleAspectFit`, ...). |
| `fullscreen` | bool | Hide the status bar during the splash. |
| `android` / `ios` / `web` | bool | Enable or disable a platform. |
| `branding` / `branding_dark` | path | Image shown at the bottom. |
| `branding_mode` | string | `bottom`, `bottomRight` or `bottomLeft`. |
| `branding_bottom_padding` | number | Padding below the branding image. |
| `auto_pad` | bool | Pad the Android 12 splash image automatically (see below). |
| `scaling` | number in (0, 1] | Scale used by `auto_pad` (default `0.65`). |
| `android_12` | map | Android 12 overrides: `color`, `image`, `dark_color`, `dark_image`, `icon_background_color`, `icon_background_color_dark`, `branding`, `branding_dark`. |

When Android is enabled, an `android_12:` block is always emitted. Any value you do not set falls back to the main `color` / `image`.

### `auto_pad` (Android 12 only)

Android 12 crops the splash icon into a circle, which cuts off logos that fill the whole image. With `auto_pad: true`, `archkit` places the Android 12 image on a transparent 1152x1152 canvas (keeping its aspect ratio, scaled by `scaling`), writes the result to `.dart_tool/archkit/`, and points `flutter_native_splash` at it. Your source assets are never modified, and the temporary files are removed afterwards.

Only the Android 12 images are padded. The regular splash images on every platform are left untouched.

---

## 🎯 Brand in `flavor.yaml` (shared + per-flavor overrides)

In `flavor.yaml`, put the content every flavor shares in a top-level `brand:` section. A flavor can override any key under its own `icon:` / `splash:`. Overrides are **deep-merged** over the shared brand, so you only write what differs.

```yaml
brand:
  icon:
    image: "assets/logo.png"
    adaptive_background: "#1E78DC"
    adaptive_foreground: "assets/logo.png"
  splash:
    color: "#1E78DC"
    image: "assets/logo.png"
    auto_pad: true

flavors:
  dev:
    app:
      name: "My App [DEV]"
    android:
      applicationId: "com.example.app.dev"
    ios:
      bundleId: "com.example.app.dev"
    icon:
      image: "assets/logo_dev.png"        # different icon for dev
      adaptive_foreground: "assets/logo_dev.png"
    splash:
      color: "#E67814"                     # different splash color for dev

  prod:
    app:
      name: "My App"
    android:
      applicationId: "com.example.app"
    ios:
      bundleId: "com.example.app"
```

`prod` has no overrides, so it uses the shared `brand:` as is.

```bash
archkit flavor --validate   # validates every flavor's merged icon/splash
archkit flavor              # flavor setup + per-flavor icons + per-flavor splash
```

### What gets generated per flavor

- **Android**: `android/app/src/<flavor>/res/` with its own launcher icons and splash resources.
- **iOS icons**: an `AppIcon-<flavor>` asset set, selected through the `ASSETCATALOG_COMPILER_APPICON_NAME` setting of each `*-<flavor>` build configuration.
- **iOS splash**: a `LaunchScreen<Flavor>.storyboard` for each flavor. `archkit` then sets `LAUNCH_SCREEN_STORYBOARD` in `ios/Flutter/{Debug,Profile,Release}-<flavor>.xcconfig` and sets `UILaunchStoryboardName` in `Info.plist` to `$(LAUNCH_SCREEN_STORYBOARD)`. This step is idempotent and only runs when per-flavor storyboards exist.

### Converting `rename.yaml` to `flavor.yaml`

`archkit flavor --init` detects an existing `rename.yaml` and moves your `icon:` and `splash:` sections into the shared `brand:` section of the new `flavor.yaml`, so nothing is lost.

---

## 🛡️ Safety: Validation, Backup & Rollback

**Validation** runs before anything is touched and reports every problem at once, with full key paths:

```text
❌ Brand Configuration Error: Found 2 problems:
   - icon.image: file not found at "assets/nope.png".
   - splash.color: "white" is not a hex color such as "#FFFFFF".
```

Checked: unknown keys and wrong types, missing image files, hex colors, `scaling` range, Android `gravity`, iOS `ios_content_mode`, `branding_mode`, incomplete adaptive icon pairs, and configs that disable every platform. In flavor mode each problem is prefixed with the flavor name, for example `[dev] icon.image: ...`.

**Backup & rollback**: before the run, `archkit` copies `pubspec.yaml`, `android/`, `ios/`, `web/`, `macos/`, `windows/` and `linux/` into `.archkit_backup/` (in flavor mode it also includes `lib/main.dart`, `lib/core/config`, `.vscode` and `.run`). Build and dependency folders (`build`, `.gradle`, `Pods`, `.symlinks`, `DerivedData`, `.dart_tool`) are skipped. If any step fails, the project is restored and files that did not exist before the run are removed. On success the backup is deleted.

If a previous run was interrupted and left `.archkit_backup/` behind, the next run refuses to start so a good backup is never overwritten. Restore from it by hand (or delete it) and run again.

Use `--no-backup` to skip this safety net (for example when the project is already under version control).

---

## 🔍 Troubleshooting

| Symptom | Fix |
| :--- | :--- |
| `file not found` during validation | Paths are relative to the project root. Check the spelling and that the file is committed. |
| Android 12 splash icon looks cropped | Enable `auto_pad: true` and tune `scaling`. |
| Need to see the generated worker configs | Run with `--keep-configs`. |
| `flutter` not found | Install Flutter or `fvm`; `archkit` tries `fvm flutter` / `fvm dart` as a fallback. |
| Run refuses to start because of `.archkit_backup` | A previous run was interrupted. Restore from or delete that folder first. |
