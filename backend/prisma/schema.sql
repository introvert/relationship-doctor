-- ============================================================================
-- Mend — canonical PostgreSQL DDL (reference).
-- This is the source-of-truth DDL. The Prisma schema mirrors it. Numeric-range
-- CHECK constraints that Prisma cannot express are authoritative here and are
-- also enforced by DTO validation in the application layer.
-- Requires: PostgreSQL 13+ (pgcrypto/gen_random_uuid available by default on 13+).
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ─────────────────────────── ENUM TYPES ───────────────────────────
CREATE TYPE default_memory_mode AS ENUM ('use_once_only','ask_each_time','save_privately');
CREATE TYPE sensitive_memory_default AS ENUM ('use_once_only','save_privately');
CREATE TYPE relationship_category AS ENUM ('romantic_partner','family','parent_child','friend','roommate','boss','employee','cofounder','client','ex','other');
CREATE TYPE session_source AS ENUM ('web_app','ios_app','android_app','share_sheet','browser_extension','gmail_addon','keyboard_extension','slack_personal','teams_personal');
CREATE TYPE session_type AS ENUM ('reply','screenshot','voice_vent','conversation_prep','repair','boundary','apology','understand');
CREATE TYPE session_status AS ENUM ('active','completed','archived','deleted');
CREATE TYPE goal AS ENUM ('de_escalate','get_clarity','repair','hold_boundary','say_no','take_accountability','end_conversation');
CREATE TYPE stakes_level AS ENUM ('low','medium','high');
CREATE TYPE session_memory_mode AS ENUM ('use_once_only','ask_each_time','save_privately','save_to_person');
CREATE TYPE retention_policy AS ENUM ('delete_after_processing','session_only','user_saved','approved_memory_source');
CREATE TYPE input_type AS ENUM ('pasted_text','screenshot','voice_audio','voice_transcript','typed_context');
CREATE TYPE ocr_status AS ENUM ('not_needed','pending','completed','failed');
CREATE TYPE output_type AS ENUM ('main','adjustment','regeneration');
CREATE TYPE recommended_next_move AS ENUM ('reply','pause','clarify','apologize','set_boundary','de_escalate','ask_accountability','move_to_live_conversation','document','do_not_engage','seek_support');
CREATE TYPE quality_status AS ENUM ('normal','low_confidence','user_flagged','regenerated','hidden');
CREATE TYPE outcome_status AS ENUM ('better_than_expected','okay','worse','did_not_send','still_pending');
CREATE TYPE feedback_category AS ENUM ('too_harsh','too_soft','wrong_read','too_long','not_actionable','very_helpful','other');
CREATE TYPE memory_suggestion_status AS ENUM ('pending','approved','edited_and_approved','rejected','expired');
CREATE TYPE sensitivity AS ENUM ('normal','sensitive','highly_sensitive');
CREATE TYPE memory_type AS ENUM ('what_works','what_escalates','sensitive_topic','communication_preference','user_pattern','relationship_pattern','boundary','repair_strategy','context_fact','avoidance');
CREATE TYPE memory_status AS ENUM ('active','archived','deleted');
CREATE TYPE subscription_provider AS ENUM ('stripe','apple','google','manual');
CREATE TYPE plan AS ENUM ('free','plus','pro','team');
CREATE TYPE subscription_status AS ENUM ('active','trialing','past_due','canceled','expired');
CREATE TYPE ai_purpose AS ENUM ('analyze_session','generate_adjustment','generate_memory_suggestion','ocr_cleanup','summarize_session');
CREATE TYPE ai_status AS ENUM ('success','failed','timeout','blocked');
CREATE TYPE actor_type AS ENUM ('user','system','admin','service');
CREATE TYPE data_job_type AS ENUM ('export','delete_sessions','delete_memories','delete_all');
CREATE TYPE data_job_status AS ENUM ('pending','processing','completed','failed');

-- ─────────────────────────── TABLES ───────────────────────────
CREATE TABLE users (
  id                       UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email                    TEXT NOT NULL UNIQUE,
  display_name             TEXT,
  magic_token              TEXT,
  magic_token_expires_at   TIMESTAMPTZ,
  email_verified_at        TIMESTAMPTZ,
  last_login_at            TIMESTAMPTZ,
  timezone                 TEXT NOT NULL DEFAULT 'UTC',
  status                   TEXT NOT NULL DEFAULT 'active',
  created_at               TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at               TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_users_email ON users(email);

CREATE TABLE user_settings (
  id                       UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id                  UUID NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
  default_memory_mode      default_memory_mode NOT NULL DEFAULT 'ask_each_time',
  sensitive_memory_default sensitive_memory_default NOT NULL DEFAULT 'use_once_only',
  default_input_language   TEXT NOT NULL DEFAULT 'en',
  default_output_language  TEXT NOT NULL DEFAULT 'en',
  default_tone             TEXT,
  telemetry_opt_in         BOOLEAN NOT NULL DEFAULT true,
  auto_delete_screenshots  BOOLEAN NOT NULL DEFAULT true,
  created_at               TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at               TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE people (
  id                       UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id                  UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  display_name             TEXT NOT NULL,
  relationship_category    relationship_category NOT NULL,
  relationship_subtype     TEXT,
  pronouns                 TEXT,
  notes                    TEXT,
  default_memory_mode      session_memory_mode,
  is_archived              BOOLEAN NOT NULL DEFAULT false,
  created_at               TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at               TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_people_user ON people(user_id);
CREATE INDEX idx_people_user_archived ON people(user_id, is_archived);

CREATE TABLE sessions (
  id                       UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id                  UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  person_id                UUID REFERENCES people(id) ON DELETE SET NULL,
  source                   session_source,
  session_type             session_type NOT NULL,
  status                   session_status NOT NULL DEFAULT 'active',
  selected_goal            goal,
  stakes_level             stakes_level,
  memory_mode              session_memory_mode NOT NULL DEFAULT 'ask_each_time',
  retention_policy         retention_policy NOT NULL DEFAULT 'session_only',
  input_language           TEXT NOT NULL DEFAULT 'en',
  output_language          TEXT NOT NULL DEFAULT 'en',
  person_display_name_snapshot          TEXT,
  person_relationship_category_snapshot relationship_category,
  person_relationship_subtype_snapshot  TEXT,
  completed_at             TIMESTAMPTZ,
  expires_at               TIMESTAMPTZ,
  deleted_at               TIMESTAMPTZ,
  created_at               TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at               TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_sessions_user_created ON sessions(user_id, created_at DESC);
CREATE INDEX idx_sessions_user_status ON sessions(user_id, status);
CREATE INDEX idx_sessions_person ON sessions(person_id);

CREATE TABLE session_inputs (
  id                       UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id               UUID NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
  user_id                  UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  input_type               input_type NOT NULL,
  retention_policy         retention_policy NOT NULL DEFAULT 'session_only',
  raw_text                 TEXT,
  typed_context            TEXT,
  file_url                 TEXT,
  ocr_status               ocr_status,
  ocr_text                 TEXT,
  input_hash               TEXT,
  content_fingerprint      TEXT,
  char_count               INTEGER CHECK (char_count IS NULL OR char_count >= 0),
  language                 TEXT,
  expires_at               TIMESTAMPTZ,
  purged_at                TIMESTAMPTZ,
  created_at               TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at               TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_session_inputs_session ON session_inputs(session_id);
CREATE INDEX idx_session_inputs_user ON session_inputs(user_id);

CREATE TABLE session_outputs (
  id                       UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id               UUID NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
  user_id                  UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  output_type              output_type NOT NULL DEFAULT 'main',
  adjustment_type          TEXT,
  base_output_id           UUID REFERENCES session_outputs(id) ON DELETE SET NULL,
  retention_policy         retention_policy NOT NULL DEFAULT 'session_only',
  quality_status           quality_status NOT NULL DEFAULT 'normal',
  here_is_the_read         TEXT,
  they_may_hear            TEXT,
  risk_summary             TEXT,
  recommended_next_move    recommended_next_move,
  next_move_confidence     NUMERIC(4,3) CHECK (next_move_confidence IS NULL OR (next_move_confidence >= 0 AND next_move_confidence <= 1)),
  stakes_level             stakes_level,
  should_not_send          BOOLEAN NOT NULL DEFAULT false,
  do_not_send_reason       TEXT,
  best_reply               TEXT,
  pushback_reply           TEXT,
  variants                 JSONB,
  structured_payload       JSONB,
  model_name               TEXT,
  prompt_version           TEXT,
  copied_at                TIMESTAMPTZ,
  selected_at              TIMESTAMPTZ,
  user_edited_output       TEXT,
  expires_at               TIMESTAMPTZ,
  created_at               TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at               TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_session_outputs_session ON session_outputs(session_id);
CREATE INDEX idx_session_outputs_user ON session_outputs(user_id);

CREATE TABLE outcomes (
  id                       UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id               UUID NOT NULL UNIQUE REFERENCES sessions(id) ON DELETE CASCADE,
  user_id                  UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  outcome_status           outcome_status NOT NULL,
  selected_goal            goal,
  goal_achieved            BOOLEAN,
  used_suggested_reply     BOOLEAN,
  relationship_impact      INTEGER CHECK (relationship_impact IS NULL OR (relationship_impact >= 1 AND relationship_impact <= 5)),
  note                     TEXT,
  created_at               TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at               TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_outcomes_user ON outcomes(user_id);

CREATE TABLE output_feedback (
  id                       UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  output_id                UUID NOT NULL REFERENCES session_outputs(id) ON DELETE CASCADE,
  user_id                  UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  rating                   INTEGER CHECK (rating IS NULL OR (rating >= 1 AND rating <= 5)),
  feedback_category        feedback_category,
  note                     TEXT,
  created_at               TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_output_feedback_output ON output_feedback(output_id);
CREATE INDEX idx_output_feedback_user ON output_feedback(user_id);

CREATE TABLE memory_suggestions (
  id                       UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id                  UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  session_id               UUID REFERENCES sessions(id) ON DELETE SET NULL,
  person_id                UUID REFERENCES people(id) ON DELETE SET NULL,
  memory_type              memory_type NOT NULL,
  content                  TEXT NOT NULL,
  sensitivity              sensitivity NOT NULL DEFAULT 'normal',
  confidence               NUMERIC(4,3) CHECK (confidence IS NULL OR (confidence >= 0 AND confidence <= 1)),
  status                   memory_suggestion_status NOT NULL DEFAULT 'pending',
  approved_memory_id       UUID,
  expires_at               TIMESTAMPTZ,
  created_at               TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at               TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_memory_suggestions_user_status ON memory_suggestions(user_id, status);
CREATE INDEX idx_memory_suggestions_session ON memory_suggestions(session_id);

CREATE TABLE memories (
  id                       UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id                  UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  person_id                UUID REFERENCES people(id) ON DELETE SET NULL,
  memory_type              memory_type NOT NULL,
  content                  TEXT NOT NULL,
  sensitivity              sensitivity NOT NULL DEFAULT 'normal',
  status                   memory_status NOT NULL DEFAULT 'active',
  source_suggestion_id     UUID,
  usage_count              INTEGER NOT NULL DEFAULT 0 CHECK (usage_count >= 0),
  last_used_at             TIMESTAMPTZ,
  created_at               TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at               TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_memories_user_status ON memories(user_id, status);
CREATE INDEX idx_memories_user_person_status ON memories(user_id, person_id, status);

-- FK added after both tables exist
ALTER TABLE memory_suggestions
  ADD CONSTRAINT fk_memory_suggestions_approved_memory
  FOREIGN KEY (approved_memory_id) REFERENCES memories(id) ON DELETE SET NULL;

CREATE TABLE output_memory_refs (
  id                       UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  output_id                UUID NOT NULL REFERENCES session_outputs(id) ON DELETE CASCADE,
  memory_id                UUID NOT NULL REFERENCES memories(id) ON DELETE CASCADE,
  user_id                  UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at               TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (output_id, memory_id)
);
CREATE INDEX idx_output_memory_refs_memory ON output_memory_refs(memory_id);

CREATE TABLE subscriptions (
  id                       UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id                  UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  provider                 subscription_provider NOT NULL,
  plan                     plan NOT NULL DEFAULT 'free',
  status                   subscription_status NOT NULL DEFAULT 'active',
  external_customer_id     TEXT,
  external_subscription_id TEXT,
  current_period_start     TIMESTAMPTZ,
  current_period_end       TIMESTAMPTZ,
  cancel_at_period_end     BOOLEAN NOT NULL DEFAULT false,
  created_at               TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at               TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_subscriptions_user_status ON subscriptions(user_id, status);

CREATE TABLE usage_events (
  id                       UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id                  UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  event_type               TEXT NOT NULL,
  session_id               UUID,
  output_id                UUID,
  event_metadata           JSONB,
  created_at               TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_usage_events_user_type ON usage_events(user_id, event_type);
CREATE INDEX idx_usage_events_user_created ON usage_events(user_id, created_at DESC);

CREATE TABLE ai_runs (
  id                       UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id                  UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  session_id               UUID,
  output_id                UUID,
  purpose                  ai_purpose NOT NULL,
  provider                 TEXT NOT NULL,
  model_name               TEXT,
  status                   ai_status NOT NULL,
  prompt_version           TEXT,
  input_tokens             INTEGER CHECK (input_tokens IS NULL OR input_tokens >= 0),
  output_tokens            INTEGER CHECK (output_tokens IS NULL OR output_tokens >= 0),
  latency_ms               INTEGER CHECK (latency_ms IS NULL OR latency_ms >= 0),
  error_code               TEXT,
  created_at               TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_ai_runs_user_purpose ON ai_runs(user_id, purpose);
CREATE INDEX idx_ai_runs_session ON ai_runs(session_id);

CREATE TABLE audit_logs (
  id                       UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id                  UUID REFERENCES users(id) ON DELETE SET NULL,
  actor_type               actor_type NOT NULL,
  actor_id                 TEXT,
  action                   TEXT NOT NULL,
  target_type              TEXT,
  target_id                TEXT,
  metadata                 JSONB,
  ip_address               TEXT,
  created_at               TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_audit_logs_user_action ON audit_logs(user_id, action);
CREATE INDEX idx_audit_logs_target ON audit_logs(target_type, target_id);

CREATE TABLE data_jobs (
  id                       UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id                  UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  job_type                 data_job_type NOT NULL,
  status                   data_job_status NOT NULL DEFAULT 'pending',
  params                   JSONB,
  result_url               TEXT,
  error                    TEXT,
  started_at               TIMESTAMPTZ,
  completed_at             TIMESTAMPTZ,
  created_at               TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at               TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_data_jobs_user_status ON data_jobs(user_id, status);

CREATE TABLE prompt_versions (
  id                       UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name                     TEXT NOT NULL,
  version                  TEXT NOT NULL,
  purpose                  ai_purpose NOT NULL,
  template                 TEXT NOT NULL,
  model_name               TEXT,
  is_active                BOOLEAN NOT NULL DEFAULT true,
  created_at               TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (name, version)
);
CREATE INDEX idx_prompt_versions_purpose_active ON prompt_versions(purpose, is_active);
