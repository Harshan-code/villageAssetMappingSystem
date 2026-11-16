# AGENTS.md

Village Asset Map: Flutter web app for village asset mapping and citizen grievances.
`README.md` is accurate for features and setup; this file covers how to work here.

## Commands

```powershell
flutter pub get
flutter run -d chrome          # offline demo mode; no credentials needed
flutter analyze
flutter test                   # only test in the repo
flutter build web --release
```

Live Supabase mode (keys are read via `--dart-define`, never commit them):

```powershell
flutter run -d chrome --dart-define=SUPABASE_URL=https://PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=KEY
```

- Dart `>=3.13.5` is required by `pubspec.yaml`; older SDKs fail `pub get`.
- `flutter analyze` currently exits 1 from pre-existing debt: 5 warnings (unused imports under `lib/widgets/admin/`) plus 11 infos. Do not treat the exit code by itself as your regression; fix only lint issues in code you touch.
- Run one test: `flutter test test/widget_test.dart` or `flutter test --plain-name "IssueParser detects English water issue"`.
- No codegen, build_runner, router package, or CI config. Analyzer covers `lib/` and `test/` only (`build/`, `web/`, `android/` are excluded).

## Architecture

- `lib/main.dart` initializes Supabase only when both `SUPABASE_*` values exist, then renders the role gate (`_RootGate`) that switches on `AppState.role`. There is no named-route/router layer.
- `AppState` (`lib/providers/app_state_provider.dart`) is the single `ChangeNotifier` for auth, active tab, filters, map tools, CRUD, and all derived analytics. Screens read it through `provider`.
- Persistence is abstracted by `AppRepository` (`lib/data/app_repository.dart`) with two implementations: `DemoRepository` and `SupabaseRepository`. A new persistence operation must be added to all three files.
- Live mode degrades silently: missing credentials, failed `Supabase.initialize`, or any failing fetch swaps in `DemoRepository` and surfaces an error toast. Keep every feature working in demo mode.
- Admin shell: `screens/admin_dashboard_screen.dart` switches on `AdminTab`; bodies are in `screens/tabs/`, matching sidebars in `widgets/admin/`. Citizen UI is separate (`screens/citizen_portal_screen.dart`, `widgets/citizen/`).

## Data conventions

- The database is snake_case; models map it in `fromJson`/`toJson` (`ward_number`, `unit_cost_inr`, …).
- Enums persist as **display labels**, not Dart enum names (`'Water'`, `'Needs Repair'`, `'In Progress'`). Unknown labels silently fall back (for example `AssetCategory.water`). Renaming an enum label breaks DB round-trips and seed data.
- `lib/data/demo_data.dart` and `supabase/seed.sql` mirror each other: 28 assets, 28 inventory rows, 16 grievances, 8 audit logs with fixed UUID prefixes (`1111…`, `2222…`, `3333…`, `4444…`). Update both when changing seed content.
- Repair estimates in `AppState` depend on exact inventory material names in `_primaryMaterialNames` (e.g. `'PVC Pipe 110mm'`); renaming those rows changes analysis totals.
- Apply `supabase/schema.sql` before `supabase/seed.sql`. Both are idempotent; schema creates the `grievance-photos` bucket and permissive demo RLS policies.

## Localization and UI

- Localization is a hand-maintained map in `core/localization/app_localizations.dart` (no ARB/gen-l10n). `t()` falls back to English, then the key itself. Add new keys to English at minimum.
- Tamil and Telugu translations are intentionally partial and fall back to English.
- Theme is Material 3 light only, driven by `core/theme/app_colors.dart` and `app_theme.dart`.

## Gotchas

- "Offline demo mode" only means data is local: map tiles come from OpenStreetMap/ArcGIS and demo photos from `picsum.photos`, so the map and photos still need network.
- Authentication is cosmetic: login only sets `AppState.role`; the staff access code is not validated and Supabase Auth is not wired in.
- The app is web-only in practice: `core/utils/web_download.dart` imports `package:web` unconditionally, so non-web targets need a conditional-import shim first.
- Browser geolocation falls back to the village centre (`12.2958, 76.6394`) when permission or HTTPS is unavailable.
- Do not edit generated output: `build/` (including `build/web`), `.dart_tool/`, `.flutter-plugins-dependencies`.
- Only `web/` and `android/` platform folders exist; do not add platform scaffolding unless asked.
