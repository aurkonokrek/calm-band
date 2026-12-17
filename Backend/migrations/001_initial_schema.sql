-- Calm Band: Initial Supabase Schema (001_initial_schema.sql)
-- Supports flexible multi-role accounts (Wearer + Emergency Contact),
-- independent contact relationships, alert lifecycle, and future hardware telemetry.

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 1. User profiles (1:1 with auth.users; flexible multi-role capability)
CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name TEXT NOT NULL DEFAULT '',
  email TEXT UNIQUE,
  can_act_as_wearer BOOLEAN NOT NULL DEFAULT true,
  can_act_as_contact BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 2. Emergency contacts (independently managed per wearer)
CREATE TABLE IF NOT EXISTS public.emergency_contacts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  wearer_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  contact_user_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  name TEXT NOT NULL,
  phone TEXT NOT NULL,
  email TEXT,
  relationship TEXT NOT NULL,
  is_primary BOOLEAN NOT NULL DEFAULT false,
  priority_order INTEGER NOT NULL DEFAULT 1 CHECK (priority_order >= 1),
  can_receive_automatic_panic BOOLEAN NOT NULL DEFAULT true,
  can_receive_manual_sos BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_emergency_contacts_wearer
  ON public.emergency_contacts(wearer_id);
CREATE INDEX IF NOT EXISTS idx_emergency_contacts_user
  ON public.emergency_contacts(contact_user_id);

-- 3. Contact invitations (secure token-based account linking)
CREATE TABLE IF NOT EXISTS public.contact_invitations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  wearer_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  emergency_contact_id UUID NOT NULL REFERENCES public.emergency_contacts(id) ON DELETE CASCADE,
  invitee_email TEXT NOT NULL,
  token_hash TEXT NOT NULL UNIQUE,
  status TEXT NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'accepted', 'revoked', 'expired')),
  expires_at TIMESTAMPTZ NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 4. Stress alerts (shared lifecycle across Wearer and Emergency Contacts)
CREATE TABLE IF NOT EXISTS public.stress_alerts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  wearer_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  trigger_source TEXT NOT NULL
    CHECK (trigger_source IN (
      'automatic_panic_detection',
      'manual_sos',
      'confirmed_stress_prompt'
    )),
  status TEXT NOT NULL
    CHECK (status IN (
      'pending_confirmation',
      'dispatched',
      'acknowledged_by_contact',
      'resolved',
      'cancelled_by_wearer'
    )),
  requires_confirmation BOOLEAN NOT NULL DEFAULT false,
  heart_rate_snapshot_bpm INTEGER CHECK (heart_rate_snapshot_bpm >= 0),
  note TEXT,
  is_simulated BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  dispatched_at TIMESTAMPTZ,
  acknowledged_at TIMESTAMPTZ,
  acknowledged_by_contact_id UUID REFERENCES public.emergency_contacts(id) ON DELETE SET NULL,
  resolved_at TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_stress_alerts_wearer_created
  ON public.stress_alerts(wearer_id, created_at DESC);

-- 5. Alert recipients (per-contact delivery & acknowledgment tracking)
CREATE TABLE IF NOT EXISTS public.alert_recipients (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  alert_id UUID NOT NULL REFERENCES public.stress_alerts(id) ON DELETE CASCADE,
  emergency_contact_id UUID NOT NULL REFERENCES public.emergency_contacts(id) ON DELETE CASCADE,
  notification_status TEXT NOT NULL DEFAULT 'pending'
    CHECK (notification_status IN ('pending', 'sent', 'failed', 'acknowledged')),
  notified_at TIMESTAMPTZ,
  acknowledged_at TIMESTAMPTZ,
  UNIQUE (alert_id, emergency_contact_id)
);

-- 6. Biometric readings (optional snapshot/history storage; hardware-compatible)
CREATE TABLE IF NOT EXISTS public.biometric_readings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  wearer_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  heart_rate_bpm INTEGER NOT NULL CHECK (heart_rate_bpm >= 0),
  hrv_ms DOUBLE PRECISION,
  gsr_microsiemens DOUBLE PRECISION,
  skin_temp_celsius DOUBLE PRECISION,
  signal_quality DOUBLE PRECISION NOT NULL DEFAULT 1.0
    CHECK (signal_quality >= 0.0 AND signal_quality <= 1.0),
  stress_score DOUBLE PRECISION NOT NULL DEFAULT 0.0
    CHECK (stress_score >= 0.0 AND stress_score <= 100.0),
  stress_level TEXT NOT NULL
    CHECK (stress_level IN ('low', 'moderate', 'elevated', 'high')),
  is_simulated BOOLEAN NOT NULL DEFAULT false,
  source_label TEXT,
  recorded_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_biometric_readings_wearer_time
  ON public.biometric_readings(wearer_id, recorded_at DESC);

-- 7. Wearable devices (paired device metadata)
CREATE TABLE IF NOT EXISTS public.wearable_devices (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  wearer_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  device_name TEXT NOT NULL,
  device_identifier TEXT,
  transport_type TEXT NOT NULL DEFAULT 'simulated',
  connection_status TEXT NOT NULL DEFAULT 'disconnected',
  last_connected_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
