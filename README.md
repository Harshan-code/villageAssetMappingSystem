# Village Asset Map

**Village Asset Map** is a production-grade Flutter Web app for *Village Asset Mapping & Geo-Spatial Governance* ("Village Asset Map" demo context, Mysuru). It provides an executive Material 3 light UI for administrators and a multilingual citizen portal for reporting infrastructure issues.

## Features

- **Admin Command Center** (top navigation, 4 tabs)
  - **Map**: geospatial toolbar, category/condition/ward filters, add/edit assets with auto GPS capture, measurement, search/quick jump, floating card drawers.
  - **Analysis**: ward/category scope, budget toggles, KPIs, repair-cost estimator driven by `inventory_prices.unit_cost_inr`, priority queue, charts.
  - **Inventory**: filters, official price registry, CSV/XLSX bulk import, manual item manager.
  - **Grievances**: status feed/filters, triage table, status updates, photo verification inspector.
- **Citizen Portal**: interactive village map, prominent **Report Issue / ಸಮಸ್ಯೆ ವರದಿ** FAB, multilingual speech-to-text/NLP reporting (Kannada, Hindi, Tamil, Telugu, English), photo upload, auto GPS, Google Maps navigation, nearby assets and complaint tracking.
- **Offline demo fallback**: fully functional seeded demo data when Supabase is not configured or unavailable.
- **Live mode**: optional Supabase/PostgreSQL backend with storage bucket for grievance photos.

## Tech stack

- Flutter 3.x / Dart 3.x (Chrome/web target)
- State: `provider`
- Map: `flutter_map` + `latlong2`
- Charts: `fl_chart`
- Backend (optional): `supabase_flutter`
- Utilities: `geolocator`, `speech_to_text`, `file_picker`, `csv`/`excel`, `url_launcher`, `intl`

## Project structure

```text
lib/
  main.dart                     # entry, Supabase init/fallback, role routing
  config/                       # Supabase config (dart-define)
  core/                         # theme, localization, NLP, utils
  data/                         # repository interfaces + demo/supabase impls, demo seed
  models/                       # asset, inventory, grievance, audit, enums
  providers/app_state_provider.dart
  screens/                      # login, admin dashboard, citizen portal, tabs
  widgets/                      # admin/citizen/common UI
supabase/
  schema.sql                    # tables, FKs, indexes, RLS, grievance-photos bucket/policies
  seed.sql                      # DemoData-aligned seed (28/28/16/8)
web/
  index.html, manifest.json     # Village Asset Map branding/meta
```

## Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) with web support enabled
- Google Chrome (recommended)
- Optional for live mode: a [Supabase](https://supabase.com) project

## Run (offline demo mode — default)

No credentials required. The app loads the local demo registry if Supabase config is missing or unreachable.

```powershell
flutter pub get
flutter run -d chrome
```

## Run / build (live Supabase mode)

1. Create a Supabase project.
2. In the Supabase SQL editor, run `supabase/schema.sql`, then `supabase/seed.sql` (seed is optional but keeps demo/live parity).
3. Confirm the `grievance-photos` storage bucket exists (created by `schema.sql`) and that photo URLs are accessible as expected by your policies.
4. Create the three administrator accounts in **Authentication → Users** (enable *Auto Confirm User*):
   `harshan@villageassetmap.gov.in`, `gagan@villageassetmap.gov.in`, `avanish@villageassetmap.gov.in`.
   Live admin sign-in verifies these credentials through Supabase Auth.
5. Provide credentials via `--dart-define` (**never commit keys**):

```powershell
flutter run -d chrome ^
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co ^
  --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
```

Production web build:

```powershell
flutter build web --release ^
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co ^
  --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
```

## Authentication

- **Live mode:** administrator passwords are checked with Supabase Auth
  (`signInWithPassword`). Create the three users listed above and confirm their
  emails (or disable email confirmation for the demo). Invalid credentials,
  unconfirmed emails and rate limits are reported on the sign-in card.
- **Offline demo mode:** a per-profile passcode is required instead. These are
  for local testing only and are shown by **Use demo passcode** on the login
  card:

  | Profile | Demo passcode |
  | --- | --- |
  | Harshan | `Vam-Harshan#26` |
  | Gagan | `Vam-Gagan#26` |
  | Avanish | `Vam-Avanish#26` |

- Signing out clears both the local session and the Supabase Auth session.
- Citizen access is intentionally anonymous: name and phone are optional and
  are used only on submitted grievances.

## Database / storage notes

Exact tables and columns (see `supabase/schema.sql`):

- `assets(id,name,category,condition,latitude,longitude,ward_number,population_served,created_at)`
- `inventory_prices(id,material_name,category,unit_metric,unit_cost_inr,stock_quantity)`
- `grievances(id,asset_id,citizen_name,contact_number,description,photo_url,status,urgency_score,created_at)` with `asset_id -> assets(id)` foreign key
- `audit_logs(id,admin_id,action_type,timestamp)`
- Storage bucket: `grievance-photos`

`schema.sql` enables RLS with permissive demo-friendly policies. **Harden authentication, RLS, and storage policies before production use.**

## Quality checks

```powershell
flutter analyze
flutter test
flutter build web
```

## Notes

- Speech-to-text availability depends on browser support/permissions; the report dialog falls back to typed input.
- Browser geolocation may require HTTPS/permission; the app falls back to the village center when GPS is unavailable.
- Keep all features usable in offline demo mode when modifying repositories or state logic.
