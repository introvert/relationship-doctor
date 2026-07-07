# Mend — Private AI Copilot for Difficult Messages

> **Before you send it, make it better.**

Mend helps people say the hard thing well. Paste a difficult message (or upload a
screenshot), and Mend tells you what you're really trying to say, what the other
person may hear, the risk, the best next move, exactly what to try, and what to say
if they push back — then, only after delivering value, offers to remember what works
with each important person.

This monorepo contains two applications, each in its own folder:

| Folder      | App                         | Stack                                    |
| ----------- | --------------------------- | ---------------------------------------- |
| `backend/`  | Mend API                    | NestJS · TypeScript · Prisma · PostgreSQL |
| `mobile/`   | Mend mobile app             | Flutter · Dart · Riverpod · go_router    |

## Core principles

- **input → output → value → memory** — deliver value first, ask to remember second.
- **Raw input is temporary; approved memory is durable.** Pasted text and screenshots
  expire by default; only user-approved memories persist.
- **Judgment, not just rewriting** — Mend can recommend *pausing* instead of sending.
- **Explainable memory** — the app can always answer "why did it suggest this?"
- **Row-level privacy** — users only ever see their own data; no raw content in analytics or logs.

## Quick start

### Backend
```bash
cd backend
cp .env.example .env          # set DATABASE_URL; ANTHROPIC_API_KEY is optional
npm install
npx prisma generate
npx prisma db push            # or: npm run prisma:migrate
npm run seed                  # optional demo data
npm run start:dev             # http://localhost:3000/api/v1
```
Without an `ANTHROPIC_API_KEY`, the backend uses a deterministic mock AI provider so
the full flow works offline. With a key set, it calls Claude (`claude-opus-4-8` by
default) and expects the structured AI output contract.

See `backend/README.md` for the full env reference and an end-to-end curl walkthrough.

### Mobile
```bash
cd mobile
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1
```
`10.0.2.2` is the Android emulator's alias for the host machine. See `mobile/README.md`.

## Product surface (MVP)

Paste message → immediate analysis → the signature output:

```
Here's the read
You are trying to say:  ____
They may hear:          ____
The risk:               ____
Best next move:         ____
Try this:               "____"
If they push back:      "____"
Adjust: [De-escalate] [Hold boundary] [Take accountability] [Make warmer] [Make shorter] [Make professional]
Memory: [Remember] [Edit] [No]
```

## Design note

The intended visual language references a "Mend" Claude Design project that could not
be imported in this (non-interactive) environment. The Flutter theme is a faithful
original interpretation of the spec's screens and brand.
