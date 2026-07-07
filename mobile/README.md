# Mend (mobile)

**Before you send it, make it better.**

Mend is a private AI copilot for difficult messages. Paste the message you received
(or the one you're about to send) and Mend gives you a sharp, scannable read: what
you're really trying to say, how it might land, the risk, the best next move, and a
reply you can copy in one tap.

> **A note on the visual design.** The intended look references an internal "Mend"
> design system that could not be imported into this environment. The theme here is
> an original, faithful interpretation of the brief: a calm, private, confident
> advisor — warm off-white surfaces, deep-ink text, a muted teal primary, soft
> rounded cards, and full light/dark support.

## Requirements

- Flutter **3.16+** (Dart **>=3.2 <4.0**), stable channel
- An Android emulator / iOS simulator or device
- The Mend backend running and reachable (see the `backend/` folder)

## Running

```bash
cd mobile
flutter pub get

# Android emulator (10.0.2.2 maps to your host machine — this is the default)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1
```

If the platform folders are incomplete on your machine, generate the native
scaffolding once (this preserves the app label and the manifest/plist entries that
ship in this repo):

```bash
flutter create .
flutter pub get
```

### Pointing at the backend

`API_BASE_URL` is read at build time via `--dart-define` and defaults to
`http://10.0.2.2:3000/api/v1`.

| Target                         | API_BASE_URL                          |
| ------------------------------ | ------------------------------------- |
| Android emulator → host        | `http://10.0.2.2:3000/api/v1`         |
| iOS simulator → host           | `http://localhost:3000/api/v1`        |
| Physical device on same LAN    | `http://<your-machine-ip>:3000/api/v1`|
| Staging / prod                 | `https://api.yourhost.com/api/v1`     |

```bash
flutter run --dart-define=API_BASE_URL=http://localhost:3000/api/v1
```

> Cleartext HTTP to the dev backend is permitted on iOS via
> `NSAllowsLocalNetworking`. For production use HTTPS.

## Sign-in (dev)

Auth is passwordless. Enter your email → Mend requests a magic link. In development
the backend returns the token directly, so it's pre-filled on the token screen —
just tap **Continue**. Tokens are stored in the platform keychain/keystore via
`flutter_secure_storage`, and the API client refreshes the access token
automatically on a 401.

## Architecture

- **State:** Riverpod (`flutter_riverpod`)
- **Routing:** `go_router` (auth-gated redirect + bottom-nav shell)
- **HTTP:** `dio` with an interceptor that attaches `Authorization: Bearer <token>`,
  unwraps the `{ data, error, meta }` envelope, and throws a typed `ApiException`
- **Secure storage:** `flutter_secure_storage`
- **Screenshots:** `image_picker`

```
lib/
  main.dart                 app entrypoint (ProviderScope)
  app.dart                  MaterialApp.router + theme
  core/                     config, theme, api client, token store, enums, errors
  models/                   immutable models with fromJson/toJson
  data/                     repositories (one per domain)
  providers/                Riverpod providers, controllers, router
  features/                 one folder per screen/flow
  widgets/                  reusable UI (buttons, cards, banners, chips, …)
```

## The canonical flow

**input → output → value → memory**

1. **Home** — paste a message (or upload a screenshot), optionally tag who it's about.
2. **Analyze** — a thoughtful, branded loading state. If a goal is needed, pick one
   of the seven goals, then re-analyze.
3. **Output** (the centerpiece) — the read, what they may hear, the risk, a
   prominent "I wouldn't send this yet" banner when appropriate, the best next move,
   a copy-able reply, a pushback reply, tone adjustments (with a compare history),
   and — only _after_ the value is delivered — an optional memory suggestion.
4. **Outcome** — "How did it go?" captures what actually happened.

Other surfaces: **History**, **People**, **Memory**, **Settings** (memory defaults,
privacy toggles, export, delete, sign out).

## Privacy

Raw messages are treated as ephemeral and expire by default; only memories you
explicitly approve are durable. This is reflected in the onboarding and settings
copy.
