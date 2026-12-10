<p align="center"><img src="store/keepsub-app-icon.svg" width="96" height="96" alt="KeepSub logo"></p>

# KeepSub

A small subscription tracker for Android and Chrome with Catalog Admin styling (Rain and Nord themes). No account, backend, or cloud sync. Subscriptions and preferences stay in a local SQLite database.

**Source version: `v0.1.0-beta.4`** · [Releases](https://github.com/bunnyvibe9/KeepSub/releases) · [Android beta APK](https://github.com/bunnyvibe9/KeepSub/releases/tag/v0.1.0-beta.4) · [Privacy policy](PRIVACY.md) · [Report an issue](https://github.com/bunnyvibe9/KeepSub/issues)

## Download

Download `KeepSub-0.1.0-beta.4-android.apk` and its `.sha256` file from the [latest beta release](https://github.com/bunnyvibe9/KeepSub/releases/tag/v0.1.0-beta.4). Open the APK on an Android 7.0+ phone and allow installation from the app you used to download it if Android asks. To verify the file on a computer, place both downloads in the same folder and run `shasum -a 256 -c KeepSub-0.1.0-beta.4-android.sha256`.

This is an early release. The signed APK was tested on an Android 15 emulator; a physical-device acceptance pass is still pending. There is no cloud sync. Settings can save and restore a local backup file; keep it somewhere private, since backups are not encrypted. Uninstalling the app or clearing its storage removes its entries.

<p>
<img src="store/screenshots/phone/1-home.png" width="180" alt="Home">
<img src="store/screenshots/phone/2-calendar.png" width="180" alt="Calendar">
<img src="store/screenshots/phone/3-subscriptions.png" width="180" alt="Subscriptions">
<img src="store/screenshots/phone/7-home-dark.png" width="180" alt="Home, dark theme">
</p>

## Design system

All screens use the Catalog Admin palette and component styling, adapted for Flutter. Settings offers Rain Light, Rain Dark, Nord Light, Nord Dark, and System (Rain following device brightness). Existing light/dark preferences remain compatible. Phones retain bottom navigation; windows at least 1000 logical pixels wide use a sidebar.

See [design-system notes](docs/design-system.md) for token mapping and mobile/accessibility adaptations.

## Run

The project is pinned to **Flutter 3.44.6 stable / Dart 3.12.2** using FVM. For Android, install the Android SDK and JDK 17 or newer, and use a device or emulator. iOS is not configured.

```sh
fvm use 3.44.6
fvm flutter pub get
fvm flutter run
```

Without FVM, use a compatible stable Flutter SDK and omit `fvm` from the commands. Generated Drift code is included. After changing the tables:

```sh
fvm dart run build_runner build
```

To try the five example subscriptions, use an empty database and opt in explicitly:

```sh
fvm flutter run --dart-define=SUBTRACK_DEMO=true
```

The Home screen labels this as a demo build. Seeding is disabled in profile/release builds even if the flag is supplied. Demo entries remain ordinary local data after creation.

### Chrome

On a fresh checkout or after dependency changes, prepare the browser database runtime:

```sh
fvm flutter pub get
bash tool/prepare_web.sh
fvm flutter run -d web-server --web-hostname localhost --web-port 8080
```

Open [http://localhost:8080](http://localhost:8080) in Chrome. Reuse the same URL and browser profile: changing the host or port opens a separate database, and clearing site data removes the local copy. Use **Settings → Backup** to download or restore a JSON backup. Renewal reminders are Android-only.

For Chrome debugging, `fvm flutter run -d chrome` also works after preparing the runtime. Use the fixed URL above to keep the same database between runs.

## Build and verify

```sh
fvm flutter analyze
fvm flutter test
fvm flutter build apk --release
fvm flutter build appbundle --release
```

The installable APK is `build/app/outputs/flutter-apk/app-release.apk`. The Google Play bundle is `build/app/outputs/bundle/release/app-release.aab`.

Release builds use the local upload key in `android/upload-keystore.jks`; its password is read from `android/upload-keystore.password`. Both files are excluded from Git. Back up both securely before publishing—the repository alone cannot reproduce a signed update without them.

To build the browser version, run `bash tool/prepare_web.sh` after fetching dependencies, then `fvm flutter build web --no-web-resources-cdn`. Serve `build/web/` over HTTP on localhost or HTTPS when deployed; do not open `index.html` as a file.

Tests cover monthly/yearly/custom renewals, month-end anchors, leap years, money validation, actual monthly totals, SQLite CRUD and persistence, transactional rollback, pause/cancel behavior, reminder timing and daylight saving, UI CRUD, search, calendar selection, saved themes, and small-phone/tablet layouts with large text.

The original beta release was verified with 28 passing tests, a clean analyzer, signed AAB/APK builds, and a cold-start smoke test of the signed APK. Android 15 emulator checks covered startup, notification permission denial/grant, the native alarm queue, cancellation of all reminders, theme persistence across process restart, and a fresh release install without sample data.

## Project structure

```text
lib/
  main.dart
  app/
    app.dart                     # Lifecycle, reminders, saved theme
    router.dart                  # Home / Calendar / Subscriptions + detail routes
    theme/
      app_colors.dart
      app_theme.dart
      app_typography.dart
  core/
    database/
      app_database.dart
      app_database.g.dart        # Generated Drift models and queries
      database_provider.dart
      date_converter.dart
      tables/
        subscriptions.dart
        preferences.dart
    notifications/
      notification_service.dart
    utils/
      money.dart
      renewal_dates.dart
    widgets/
      primer_widgets.dart
      subscription_widgets.dart
  features/
    home/{presentation,providers}/
    calendar/{presentation,providers}/
    settings/{presentation,providers}/
    subscriptions/
      data/                      # Repository and opt-in demo seed
      domain/                    # Enums, input values, payment calculations
      presentation/              # List, shared Add/Edit form, detail, actions
      providers/
test/
  renewal_and_money_test.dart
  subscription_repository_test.dart
  notification_test.dart
  app_test.dart
android/
```

## Dependencies

| Package | Purpose |
| --- | --- |
| `flutter_riverpod` | Providers and reactive application state |
| `go_router` | Navigation with exactly three main destinations |
| `drift`, `drift_flutter` | Typed local SQLite database |
| `table_calendar` | Monthly renewal calendar |
| `intl` | Currency and date formatting |
| `flutter_local_notifications` | Android renewal reminders |
| `timezone`, `flutter_timezone` | Device timezone and DST-aware scheduling |
| `url_launcher` | Open an optional service website in the browser |
| `drift_dev`, `build_runner` | Development-only database code generation |

Exact resolved versions are in `pubspec.lock`. Riverpod does not use code generation.

## Renewal and cost behavior

- Prices are stored as integer minor units plus currency codes. THB is the default; USD, EUR, GBP, JPY, SGD, AUD, and CAD are also supported. Totals for different currencies remain separate; there is no exchange-rate API.
- Home shows actual renewal amounts due in the selected calendar month. Use the arrows to view another month. Yearly/custom subscriptions appear only when due, rather than being spread across all months.
- Renewals use calendar arithmetic and retain their original day: January 31 → February 28/29 → March 31. Date-only storage keeps payment dates stable when the device timezone changes.
- A payment remains due throughout its date. Past dates advance on app startup, resume, and midnight while open. Catch-up is transactional and idempotent.
- History records scheduled renewal dates, not verified payments. Earlier amounts and currencies are retained after edits. Deleting a subscription also deletes its history.
- Pausing/cancelling excludes future costs and reminders. Resuming skips paused periods. Turning auto renew off leaves one final payment, then marks the tracker entry cancelled.
- Cancelling in KeepSub does not cancel billing with the service provider.
- Data is stored locally. Android automatic backup and device transfer are disabled; uninstalling or clearing app storage removes the app's data. Use Settings to export or restore an unencrypted JSON backup, and keep it somewhere private. Restore replaces all existing data and turns reminders off until re-enabled.

## Android notifications

Reminders are off initially. Enable them in Settings to request Android 13+ notification permission. Denial leaves the toggle off and offers a link to Android notification settings.

Reminders are scheduled for approximately **9 AM local time**, 1, 3, or 7 calendar days before a payment. Inexact scheduling avoids an unnecessary exact-alarm permission. Editing, pausing, cancelling, deleting, or changing reminder settings replaces the scheduled queue. Tapping a reminder opens that subscription.

The app queues the next 12 renewals per active service, retaining the earliest 400 reminders to stay below common Android alarm limits. Opening/resuming the app refreshes this queue and the device timezone. If a reminder time has already passed, it is skipped. Android power management may delay delivery; reopen the app after changing timezone or force-stopping it.

Configuration includes `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, the plugin's scheduling/boot receivers, Java 17 desugaring, a monochrome notification icon, and a resource-retention rule for release builds. No internet permission is declared in the release manifest. The debug/profile manifests retain Flutter's development connection permission.

Reference: [flutter_local_notifications Android setup](https://pub.dev/packages/flutter_local_notifications#-android-setup).

## Google Play handoff

The app includes an in-app privacy policy. [PRIVACY.md](PRIVACY.md) contains the same source text, and [store/privacy-policy.html](store/privacy-policy.html) is a standalone page ready to host at a public HTTPS URL. Complete the remaining account-owned steps in [store/PLAY_CONSOLE_CHECKLIST.md](store/PLAY_CONSOLE_CHECKLIST.md).


## Feedback and licensing

Report bugs through [GitHub Issues](https://github.com/bunnyvibe9/KeepSub/issues). Do not include subscription names, notes, or other personal data in a public issue. No source-code license has been selected yet; public access to this repository does not grant permission to reuse or redistribute its source code.
