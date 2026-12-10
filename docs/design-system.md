# Catalog Admin design system

Reference: `catalog-admin-react-design-system/src/styles/tokens.css` and `components.css` in the sibling project. This is a Flutter adaptation, not a React dependency.

## Shared styling

- `lib/app/theme/app_colors.dart`: Rain/Nord light and dark palettes. CSS background maps to `surfaceContainer` (scaffold), surface to `surface` (cards/dialogs), input to `surfaceContainerLowest`, surface-2/3 to low/high containers, chip to highest container, and accent-soft to `primaryContainer`.
- `lib/app/theme/app_theme.dart`: global controls, navigation, tabs, dialogs, date picker and feedback. Cards use 10px corners, controls 8px, badges pill corners.
- `lib/app/theme/app_typography.dart`: 22px page titles, 28px totals and weighted labels. Uses the platform sans-serif font without network font loading or new dependencies.
- `lib/core/widgets/primer_widgets.dart`: existing shared widget API retained to avoid unnecessary renames; its rendering now follows Catalog styling.
- `lib/core/widgets/subscription_widgets.dart`: accent-backed service icons, pill category/status badges and themed list rows.

## Screen coverage

Home (overview/stat card/payment rows), Calendar (schedule card/selected dates/payment rows), Subscriptions (search/filter controls/service cards), detail (summary card/tabs/history/notes), add/edit (form panel/fields/date picker/actions), Settings (theme selector/reminders/currency), and Privacy (readable section cards) all use the same theme.

At widths of 1000 logical pixels or more, the three main destinations use a branded navigation rail. Compact layouts keep bottom navigation. Existing routes, local data, reminder logic, and subscription workflows are unchanged.

## Deliberate platform adaptations

- Keep 48px minimum button targets instead of the web's 34px controls; allow text scaling and wrapping. Retain mobile lists rather than forcing a wide admin table.
- Use the Nord Light strong accent for filled controls to provide readable white text. Status badge text is darkened/lightened separately from its tint for AA contrast.
- System follows device brightness using Rain. Named theme IDs persist in the existing preferences column; legacy `light`/`dark` values resolve to Rain. No database migration is required.
- Settings has all four named themes. No new font/network/package dependency.

## Verification

Use the pinned SDK: `.fvm/flutter_sdk/bin/flutter analyze` and `.fvm/flutter_sdk/bin/flutter test`.

Widget tests cover all screens in all four themes at 320×640 and 1200×800 with 2× text, existing CRUD/search/calendar flows, sidebar navigation, and persisted/legacy theme values. Theme tests check text/button/status contrast and minimum button targets. Device screenshot comparison and release APK validation are separate from these automated checks.
