# Clinique Chat - Project Context

## Stack
- Flutter ^3.12.1 (Web + Android + Windows)
- Supabase (Auth, PostgreSQL, Realtime, Storage)
- E2EE: RSA-2048 via pointycastle + asn1lib
- Firebase Cloud Messaging (push notifications)

## Commands
- `flutter analyze` — must pass before any commit (currently 0 issues)
- `flutter pub get` — after any pubspec change
- `flutter gen-l10n` — after any ARB file change
- `flutter run -d chrome` — web dev
- `flutter run -d windows` — desktop dev
- `docker compose up -d` — start self-hosted Supabase stack
- `.\scripts\setup.ps1` — full project setup (pub get, gen-l10n, analyze, optional Docker)
- `.\scripts\build_web.ps1` — build web release
- `.\scripts\build_android.ps1` — build Android APK
- `.\scripts\build_windows.ps1` — build Windows release
- `.\scripts\deploy_web.ps1` — build + deploy web to target directory
- `.\scripts\deploy_edge_function.ps1` — deploy Supabase Edge Function for push

## Database
- `supabase_schema.sql` must be executed in Supabase SQL Editor before first run (or mounted as init script in Docker)
- Profiles table stores only `public_key`; `private_key` stored client-side via `flutter_secure_storage` with `SharedPreferences` fallback (never sent to server)
- Development: Supabase project `iqymmaevavzbvvalwlay` (config.dart)
- Self-hosted: `docker compose up -d`, configure credentials in .env

## Locales
- English (base), Arabic (RTL), French
- ARB files in `lib/l10n/` — edit all 3 files, then `flutter gen-l10n`
- Locale switcher in drawer, persisted to SharedPreferences

## Key Architecture
- **AuthService**: signIn/signUp — signUp auto-generates RSA-2048 key pair; stores `public_key` in DB, `private_key` via `flutter_secure_storage` (never sent to server); tracks Realtime presence; initializes push notifications
- `storePrivateKey()` / `getMyPrivateKey()` — public methods for key management (used by profile key rotation)
- **ChatService**: sendMessage auto-encrypts private text; stream auto-decrypts (getPrivateMessages uses `async*`/`yield*` to `await _ensureInit()`); forwardMessage copies content with re-encryption; markAsRead updates `read_at`; conversationPreviews includes read status
- **EncryptionService**: RSA-2048 PKCS1 encrypt/decrypt with chunking for long messages; uses `Random.secure()` for key seeding
- **TypingService**: Realtime broadcast on channel `typing_{conversationId}`
- **PresenceService**: singleton tracking online users via Realtime presence channel `online_users`
- **PushNotificationService**: singleton managing FCM init, token registration, foreground local notifications, background tap navigation
- Single `messages` table for both private + group (CHECK constraint ensures exactly one of receiver_id/group_id); `read_at` column for read receipts; `forwarded_from` column for message forwarding
- All DB queries in `database_service.dart` are wrapped in try/catch returning null/[]
- `Future.wait` used for parallel Supabase queries in dashboard (and admin screen)

## Navigation
- `app_shell.dart`: Drawer + GlassBottomNav (4 tabs: Dashboard, Messages, Schedule, Profile)
- Drawer items: Dashboard(0), Messages(1), Schedule(2), Tasks→Dashboard, Staff→StaffScreen, Admin→AdminScreen (admin only), Settings(3), Dark Mode toggle, Language switcher, SignOut
- **Split-view** on desktop (>= 750px): Messages tab shows conversation sidebar + chat pane side by side (MessagesLayout)

## Read Receipts
- `messages.read_at` column set when recipient opens a chat
- Double-check icon (done_all) shown on read messages
- Unread bold + blue dot in conversations list

## Theme
- `themeModeNotifier` in `config.dart` drives dark/light/system mode
- `SwitchListTile` in drawer toggles dark mode (persisted via SharedPreferences)
- Theme definitions at `AppConfig.lightTheme` / `AppConfig.darkTheme`

## Loading States
- `Shimmer` widget for animated skeleton loading
- `DashboardShimmer` / `ConversationsShimmer` used in loading states

## Known Patterns
- Never use `withOpacity()` — use `withValues(alpha: ...)` instead
- Avatar backgrounds use `CachedNetworkImageProvider`, images use `CachedNetworkImage`
- Unused import `dart:io` is required for File operations in chat_screen
- Stream subscriptions must be stored as field and cancelled in dispose
- `flutter gen-l10n` must be run after editing ARB files to regenerate `app_localizations.dart`

## Known Limitations
- Supabase Realtime stream only supports one basic filter (eq/neq/lt/lte/gt/gte/inFilter) and no IS NULL or OR — `getPrivateMessages` uses `.stream()` without server filter (client-side `.where()` only); acceptable for clinic-scale workloads
- `private_key` stored via `flutter_secure_storage` (uses `SharedPreferences` as fallback on unsupported platforms)
- `flutter_secure_storage_web` uses `dart:html` — incompatible with Wasm builds; standard JS build works fine
- `notify_new_message()` trigger uses `SECURITY DEFINER` to bypass RLS on notification INSERT; the INSERT policy restricts to `auth.uid() = user_id` for direct API inserts
