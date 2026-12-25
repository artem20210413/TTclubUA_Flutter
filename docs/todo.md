# TODO — code review 2026-12-16 (mobile app)

> A Ukrainian translation lives in `todo.uk.md`. This file is the canonical source.

Source: code review of 2026-12-16 (app on `release_1.4.4.36`).
Backend items live in the Laravel repo, `docs/todo.md`.

`[x]` done (with where), `[ ]` open.

## From the review

- [x] **Single 401 handling.** When a session was revoked ("Це не я" in Telegram) or a member was deactivated, the app didn't log out.
  Done in `release_1.4.4.38` (`6ba2721`):
  - `AuthAwareClient` over `http` and a shared `dio` with an error interceptor;
  - on 401 the token is cleared without logout, and the app opens `/login` once.
  
  Not covered: uploads via `request.send()` (12 places), see below.
- [ ] The token is stored in `SharedPreferences`; move to `flutter_secure_storage`.
- [ ] Two HTTP clients (`http` and `dio`) → one client with base URL, headers, timeouts and an error interceptor. Partly done: shared `api` and `dio` instances in `lib/api/api_client.dart`.
- [ ] Timeouts exist only in `city.dart`; other requests can hang.
- [ ] `CHECK_API` shows the raw server response body to the user.
- [ ] The `ttclubua://login-tg-code` link can be intercepted by another Android app, and a planted link with someone else's code logs into their account. Keep only https App Links and ask for confirmation.
- [ ] 46 `print` calls, some printing server responses. Replace with a logger under `kDebugMode`.
- [ ] No Crashlytics or Sentry, so crashes on users' devices are invisible.
- [ ] Large screens of 600–800 lines with many `setState`: `User.dart`, `UpdateUserScreen.dart`, `FinanceScreen.dart`, `Calendar.dart`. Split into widgets, move logic out.
- [ ] `main` hasn't moved since October 2025; work happens on release branches. `version` in `pubspec.yaml` (`1.4.1+26`) doesn't match the real version (1.4.4.38).
- [ ] Only 4 tests.
- [ ] Add `google-services.json` to `android/.gitignore` explicitly (it isn't in git now, but isn't ignored either).

## Also found (2026-12-17)

- [ ] Uploads (`request.send()` in `lib/api/routs`, 12 places) bypass `AuthAwareClient`. Switch to `api.send(request)` so 401 is handled there too.
- [ ] Once the backend returns 409 instead of 401 for `registration/{id}/approve` and `/change-active`, drop those paths from the exception in `lib/api/api_client.dart`.
- [ ] Android: the `high_importance_channel` notification channel is created only when the first push arrives with the app open; until then pushes land in the "Miscellaneous" channel with no banner. Create the channel at startup (`createNotificationChannel`) and fix its name and description ("Фа-фа" instead of "draws and news").
