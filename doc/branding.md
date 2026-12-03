# 🎨 Branding Guide: App Icon & Native Splash Screen

`archkit rename` and `archkit flavor` can generate **launcher icons** and **native splash screens** from the same YAML file that holds your app name and package / bundle ID. One file describes the whole brand.

archkit writes the Android and iOS files itself. It adds **no packages** to your `pubspec.yaml` and runs **no external tool**. Icons and splash screens are produced from your images with the `image` package that archkit already uses, and the Xcode project is edited with `dart_xcodeproj`.

Only **Android and iOS** are generated. Web, Windows and macOS are skipped with a warning.

`archkit` validates your config, writes the files, and rolls everything back if something fails.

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

If a config has no `icon:` / `splash:` section, that step is skipped.

---

## 🖼️ `icon:` Reference

| Key | Type | Description |
| :--- | :--- | :--- |
| `image` | path | Main icon image (1024x1024 PNG recommended). Used for every platform unless overridden. |
| `android_image` / `ios_image` | path | Platform-specific replacements for `image`. |
| `android` / `ios` | bool | Enable or disable a platform (default: enabled when its folder exists). |
| `adaptive_background` | hex color or path | Android adaptive icon background. A hex color is written as a color resource; a path is written as a drawable. |
| `adaptive_foreground` | path | Android adaptive icon foreground. Must be paired with `adaptive_background`. |
| `adaptive_monochrome` | path | Android 13+ themed icon layer. |
| `min_sdk_android` | int | Recorded as an XML comment in the adaptive icon file. It does not change any output. |
| `remove_alpha_ios` | bool | Flatten the iOS marketing icon onto `ios_background_color` (App Store rules forbid transparency). |
| `ios_background_color` | hex color | Background used with `remove_alpha_ios` (default `#FFFFFF`). |
| `web` / `windows` / `macos` | bool | Not generated yet. archkit prints a warning and skips them. |

### What gets written

- **Android** (`android/app/src/main/res/`):
  - `mipmap-mdpi` to `mipmap-xxxhdpi/ic_launcher.png` (48 to 192 px).
  - `drawable-*/ic_launcher_foreground.png` (adaptive layers, 108 to 432 px). The logo is inset by 16dp on each side of the 108dp layer, so it stays inside the visible area on every launcher mask.
  - `mipmap-anydpi-v26/ic_launcher.xml` (the adaptive icon), plus `ic_launcher_monochrome` when set.
  - `values/ic_launcher_background.xml` for a hex background, or `drawable-*/ic_launcher_background.png` for an image.
- **iOS** (`ios/Runner/Assets.xcassets/AppIcon.appiconset/`): the full set of 18 sizes with a matching `Contents.json`.

The adaptive inset is fixed at 16dp and is not a YAML option.

For a clean adaptive icon, use a **transparent** `adaptive_foreground` PNG. A source image with a solid background will show as a square inside the adaptive background color.

---

## 💦 `splash:` Reference

| Key | Type | Description |
| :--- | :--- | :--- |
| `color` | hex color | Background color (default `#FFFFFF`). |
| `image` | path | Centered splash image. |
| `dark_color` / `dark_image` | hex color / path | Dark mode variants (Android `drawable-night` and `values-night-v31`, iOS dark appearance). |
| `gravity` | string | Android image gravity (`center`, `fill`, `bottom`, ...). |
| `ios_content_mode` | string | iOS content mode (`center`, `scaleAspectFit`, ...). Default `center`. |
| `fullscreen` | bool | Hide the status bar during the splash (Android). |
| `android` / `ios` / `web` | bool | Enable or disable a platform. `web` is not generated yet. |
| `branding` / `branding_dark` | path | Image shown at the bottom. |
| `branding_mode` | string | `bottom`, `bottomRight` or `bottomLeft`. |
| `branding_bottom_padding` | number | Padding below the branding image. |
| `auto_pad` | bool | Pad the Android 12 splash image automatically (see below). |
| `scaling` | number in (0, 1] | Scale used by `auto_pad` (default `0.65`). |
| `android_12` | map | Android 12 overrides: `color`, `image`, `dark_color`, `dark_image`, `icon_background_color`, `icon_background_color_dark`, `branding`, `branding_dark`. |

Any Android 12 value you do not set falls back to the main `color` / `image`.

### What gets written

- **Android** (`android/app/src/main/res/`):
  - `drawable/launch_background.xml` and `drawable-v21/launch_background.xml` (same content; Flutter's template ships a `v21` copy that would otherwise win on API 21+).
  - `drawable-night/launch_background.xml` and `drawable-night-v21/launch_background.xml` when a dark color or image is set.
  - `drawable-nodpi/launch_image*.png` and `launch_branding*.png` for the images.
  - `values/styles.xml`: the `LaunchTheme` style gets its `windowBackground` set. Other styles and items in the file are kept.
  - `values-v31/styles.xml` and `values-night-v31/styles.xml`: the Android 12 splash attributes, with `drawable-nodpi/android12splash*.png` as the icon.
- **iOS** (`ios/Runner/`):
  - `Base.lproj/LaunchScreen.storyboard` (`LaunchScreen<Flavor>.storyboard` for flavors). The logo is left out when there is no `image`.
  - `Assets.xcassets/LaunchBackground.imageset` (with a dark variant when `dark_color` is set) and `Assets.xcassets/LaunchImage.imageset` (1x, 2x and 3x, with a dark variant when `dark_image` is set).
  - The storyboard is added to the `Runner` target's resources.

### `auto_pad` (Android 12 only)

Android 12 crops the splash icon into a circle, which cuts off logos that fill the whole image. With `auto_pad: true`, archkit places the Android 12 image on a transparent 1152x1152 canvas (keeping its aspect ratio, scaled by `scaling`) and writes the result straight into `drawable-nodpi/android12splash.png`. Your source assets are never modified.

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

- **Android**: `android/app/src/<flavor>/res/` with its own launcher icons and splash resources. Android merges these over `main`.
- **iOS icons**: an `AppIcon-<flavor>` asset set. Each `Debug-<flavor>`, `Profile-<flavor>` and `Release-<flavor>` build configuration gets `ASSETCATALOG_COMPILER_APPICON_NAME` pointing at it.
- **iOS splash**: a `LaunchScreen<Flavor>.storyboard` (for example `LaunchScreenDev`) with its own `LaunchImage<Flavor>` and `LaunchBackground<Flavor>` sets. archkit then sets `LAUNCH_SCREEN_STORYBOARD` in `ios/Flutter/{Debug,Profile,Release}-<flavor>.xcconfig` and sets `UILaunchStoryboardName` in `Info.plist` to `$(LAUNCH_SCREEN_STORYBOARD)`. This step is idempotent and only runs when per-flavor storyboards exist.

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

### Cleanup of leftover files from other tools

If the project was previously branded with `flutter_launcher_icons` or `flutter_native_splash`, archkit removes the files that would break the build or hide the new assets:

- A duplicate `ic_launcher_background` color in `values/colors.xml` (Android fails with "Duplicate resources").
- Density and night copies of `android12splash.png` / `launch_image.png` outside `drawable-nodpi` (those folders win over `nodpi` on most devices).
- Stale `drawable-night*` launch backgrounds when no dark splash is configured.

Unused older assets such as `splash.png` or `background.png` are left alone; delete them by hand if you no longer need them.

---

## 🔍 Troubleshooting

| Symptom | Fix |
| :--- | :--- |
| `file not found` during validation | Paths are relative to the project root. Check the spelling and that the file is committed. |
| Android build: `Duplicate resources` for `ic_launcher_background` | Re-run `archkit rename --only icon` (or `archkit flavor --only icon`). archkit removes the old color definition automatically. |
| Android 12 splash icon looks cropped | Enable `auto_pad: true` and tune `scaling`. |
| Adaptive icon shows a square inside a colored circle | Use a transparent PNG for `adaptive_foreground`, or set `adaptive_background` to the same color as the logo background. |
| Device still shows the old icon or splash | Uninstall the app (launchers cache icons), then `flutter clean` and reinstall. |
| Icon or splash skipped for web, Windows or macOS | Expected. Only Android and iOS are generated for now. |
| iOS build still shows the old icon | Clean the build (`flutter clean`), then check that the `*-<flavor>` build configurations in Xcode use the `AppIcon-<flavor>` set. |
| iOS splash storyboard not listed in Xcode | Open `ios/Runner.xcworkspace` once to confirm the file is in the Runner target's resources. |
| Run refuses to start because of `.archkit_backup` | A previous run was interrupted. Restore from or delete that folder first. |
| `flutter` not found | Not needed for brand generation. archkit only uses it for project creation and the `fvm` fallback there. |
