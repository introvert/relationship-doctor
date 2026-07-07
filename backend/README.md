# Mend — Backend

A private AI copilot for difficult messages. Production-oriented **NestJS 10 + TypeScript (strict)** backend with **Prisma + PostgreSQL**, JWT (magic-link) auth, row-level user isolation, a global response envelope, retention/privacy controls, and a pluggable AI pipeline (real Anthropic provider **or** a deterministic offline mock).

---

## Stack

- NestJS 10, TypeScript strict
- Prisma ORM + PostgreSQL (UUID PKs, `timestamptz`, Postgres enums)
- JWT auth (magic-link, dev-friendly), global `JwtAuthGuard` + `@Public()`
- `class-validator` / `class-transformer` with global `ValidationPipe({ whitelist: true, transform: true })`
- Global response envelope: **every** response is `{ "data": <payload|null>, "error": <null|{code,message,details}>, "meta": {} }`
- Global prefix `api/v1`, CORS enabled, `@nestjs/throttler` rate limiting
- Local disk "object storage" for screenshots + stub OCR

---

## Prerequisites

- Node 22+
- PostgreSQL 13+ (or use `docker-compose`)

---

## Setup

```bash
cd backend
cp .env.example .env          # edit as needed
npm install
npx prisma generate
```

### Point at a database and create the schema

`prisma db push` is the fastest path (no migration history needed):

```bash
npm run db:push      # prisma db push — creates all tables from schema.prisma
npm run seed         # seeds demo user + settings + person "Alex" + prompt version
```

> The canonical hand-written DDL (with all `CHECK` constraints and indexes) lives in
> [`prisma/schema.sql`](prisma/schema.sql). `schema.prisma` mirrors it. Numeric-range
> checks (ratings 1–5, confidence 0–1, …) are enforced in `schema.sql` **and** in DTO validation.

### Run

```bash
npm run start:dev    # watch mode
# or
npm run build && npm start
```

Server: `http://localhost:3000/api/v1`

### Run everything with Docker

```bash
docker compose up --build
# app on :3000, postgres on :5432 (schema auto-pushed on boot)
```

---

## AI provider: with or without a key

The AI provider is selected at boot from env:

- **`ANTHROPIC_API_KEY` set** → `AnthropicAiProvider` calls the Anthropic Messages API
  (`ANTHROPIC_MODEL`, default `claude-opus-4-8`) and defensively parses strict JSON.
- **`ANTHROPIC_API_KEY` empty** → `MockAiProvider`, a deterministic, **network-free**
  heuristic. The whole app works end-to-end with no key: it detects accusatory language
  (`never`, `always`, `you clearly`, profanity, shouting), raises stakes, may set
  `should_not_send`, and generates a softened `best_reply`, a `pushback_reply`, two variants
  (warmer / shorter), and a plausible memory suggestion tuned to the relationship category.

No configuration change is needed to switch — just set or unset the key.

---

## Environment variables (`.env.example`)

| Var | Purpose |
|---|---|
| `DATABASE_URL` | Postgres connection string |
| `JWT_SECRET` / `JWT_REFRESH_SECRET` | Access / refresh signing secrets |
| `JWT_ACCESS_TTL` / `JWT_REFRESH_TTL` | Token lifetimes |
| `MAGIC_LINK_TTL` | Magic-token lifetime (seconds) |
| `ANTHROPIC_API_KEY` | Empty → mock provider; set → real Anthropic calls |
| `ANTHROPIC_MODEL` | Default `claude-opus-4-8` |
| `ANTHROPIC_BASE_URL` | Default `https://api.anthropic.com` |
| `PORT` | HTTP port (default 3000) |
| `STORAGE_DIR` | Local screenshot storage dir |

---

## Privacy & retention

- Raw message content is **never logged**; `ai_runs` store no prompts, only metadata (provider, model, token counts, latency, status).
- `usage_events.event_metadata` contains only counts / enums / ids — no raw content.
- Retention defaults: pasted text → `session_only` (expires in 30 days); screenshots → `delete_after_processing`.
- Expired / purged input & output content is **not** surfaced by read endpoints (`content_available: false`).
- Every query is scoped by the authenticated `userId` — a user can never read another user's rows.

---

## Response envelope

Every response (success or error) is:

```json
{ "data": null, "error": null, "meta": {} }
```

- Success: `data` holds the payload, `error` is `null`.
- List endpoints put pagination in `meta`.
- Errors: `data` is `null`, `error` is `{ "code", "message", "details?" }`.

---

## End-to-end curl walkthrough

Assumes the server is running on `http://localhost:3000` and `jq` is installed.

```bash
BASE=http://localhost:3000/api/v1

# 0) Health (public)
curl -s $BASE/health | jq

# 1) Request a magic token (dev returns it inline)
MT=$(curl -s -X POST $BASE/auth/magic-link \
  -H 'content-type: application/json' \
  -d '{"email":"demo@mend.test"}' | jq -r '.data.magic_token')
echo "magic_token=$MT"

# 2) Verify -> access + refresh tokens
TOKENS=$(curl -s -X POST $BASE/auth/verify \
  -H 'content-type: application/json' \
  -d "{\"email\":\"demo@mend.test\",\"magic_token\":\"$MT\"}")
ACCESS=$(echo "$TOKENS" | jq -r '.data.access_token')
AUTH="Authorization: Bearer $ACCESS"

# 3) Who am I
curl -s $BASE/me -H "$AUTH" | jq

# 4) Create a person (or reuse the seeded "Alex")
PERSON=$(curl -s -X POST $BASE/people -H "$AUTH" -H 'content-type: application/json' \
  -d '{"display_name":"Alex","relationship_category":"romantic_partner"}')
PERSON_ID=$(echo "$PERSON" | jq -r '.data.id')

# 5) Create a session
SESSION=$(curl -s -X POST $BASE/sessions -H "$AUTH" -H 'content-type: application/json' \
  -d "{\"session_type\":\"reply\",\"person_id\":\"$PERSON_ID\",\"source\":\"web_app\"}")
SESSION_ID=$(echo "$SESSION" | jq -r '.data.id')
echo "session=$SESSION_ID"

# 6) Add the incoming message as text
curl -s -X POST $BASE/sessions/$SESSION_ID/inputs/text -H "$AUTH" -H 'content-type: application/json' \
  -d '{"raw_text":"You never listen to me and you always make it about yourself. Whatever."}' | jq

# 7) Analyze  (the core endpoint)
RESULT=$(curl -s -X POST $BASE/sessions/$SESSION_ID/analyze -H "$AUTH" -H 'content-type: application/json' \
  -d '{"selected_goal":"de_escalate"}')
echo "$RESULT" | jq
OUTPUT_ID=$(echo "$RESULT" | jq -r '.data.output_id')
SUGGESTION_ID=$(echo "$RESULT" | jq -r '.data.memory_suggestion.id')

# 7b) Adjust the reply (e.g. make it warmer)
curl -s -X POST $BASE/sessions/$SESSION_ID/adjust -H "$AUTH" -H 'content-type: application/json' \
  -d "{\"base_output_id\":\"$OUTPUT_ID\",\"adjustment_type\":\"make_warmer\"}" | jq

# 8) Mark the output copied
curl -s -X POST $BASE/outputs/$OUTPUT_ID/copied -H "$AUTH" | jq

# 8b) Why this output? (used memories + next move)
curl -s $BASE/outputs/$OUTPUT_ID/explanation -H "$AUTH" | jq

# 9) Record the outcome
curl -s -X POST $BASE/sessions/$SESSION_ID/outcome -H "$AUTH" -H 'content-type: application/json' \
  -d '{"outcome_status":"better_than_expected","goal_achieved":true,"relationship_impact":4}' | jq

# 10) Approve the memory suggestion -> creates a memory
curl -s -X POST $BASE/memory-suggestions/$SUGGESTION_ID/approve -H "$AUTH" -H 'content-type: application/json' \
  -d '{}' | jq

# 11) See stored memories
curl -s $BASE/memories -H "$AUTH" | jq

# 12) Entitlements (plan limits + usage)
curl -s $BASE/entitlements -H "$AUTH" | jq
```

### Screenshot input (multipart, stub OCR)

```bash
curl -s -X POST $BASE/sessions/$SESSION_ID/inputs/screenshot \
  -H "$AUTH" \
  -F 'file=@/path/to/screenshot.png' \
  -F 'retention_policy=delete_after_processing' | jq
```

---

## Endpoint map (all under `/api/v1`)

| Area | Endpoints |
|---|---|
| Auth (public) | `POST /auth/magic-link`, `POST /auth/verify`, `POST /auth/refresh` |
| Users | `GET/PATCH /me`, `GET/PATCH /me/settings`, `POST /me/export`, `POST /me/delete-data`, `GET /data-jobs/:id` |
| People | `GET/POST /people`, `GET/PATCH/DELETE /people/:id`, `GET /people/:id/memories` |
| Sessions | `POST/GET /sessions`, `GET/DELETE /sessions/:id`, `POST /sessions/:id/goal`, `POST /sessions/:id/complete` |
| Inputs | `POST /sessions/:id/inputs/text`, `POST /sessions/:id/inputs/screenshot` |
| Analysis | `POST /sessions/:id/analyze`, `POST /sessions/:id/adjust` |
| Outputs | `GET /outputs/:id`, `GET /outputs/:id/explanation`, `POST /outputs/:id/copied`, `POST /outputs/:id/selected`, `POST /outputs/:id/feedback` |
| Outcome | `POST/GET /sessions/:id/outcome` |
| Memory | `GET /memories`, `GET /memories/:id`, `GET /memories/:id/usage`, `PATCH/DELETE /memories/:id`, `POST /memory-suggestions/:id/approve`, `POST /memory-suggestions/:id/reject` |
| Billing | `GET /entitlements`, `GET /billing/plan`, `POST /billing/checkout`, `POST /billing/portal` |
| Health (public) | `GET /health` |

---

## Scripts

| Script | Description |
|---|---|
| `npm run build` | Compile (nest build / tsc) |
| `npm start` / `npm run start:dev` | Run / watch |
| `npm run prisma:generate` | Generate Prisma client |
| `npm run prisma:migrate` | `prisma migrate dev` |
| `npm run db:push` | `prisma db push` (no migration history) |
| `npm run seed` | Seed demo data |
| `npm run lint` | ESLint |
