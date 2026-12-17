-- Calm Band: User Identity, Account Connections, Notification Center & Preferences
-- Migration: 005_identity_connections_notifications.sql

-- 1. Extend public.profiles with username, calmband_id, and persisted preferences
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS username TEXT,
  ADD COLUMN IF NOT EXISTS calmband_id TEXT,
  ADD COLUMN IF NOT EXISTS theme_mode TEXT NOT NULL DEFAULT 'system'
    CHECK (theme_mode IN ('system', 'light', 'dark')),
  ADD COLUMN IF NOT EXISTS contact_default_active_only BOOLEAN NOT NULL DEFAULT false;

-- Enforce lowercase alphanumeric+underscore usernames (3-24 chars)
ALTER TABLE public.profiles
  DROP CONSTRAINT IF EXISTS profiles_username_format_check;
ALTER TABLE public.profiles
  ADD CONSTRAINT profiles_username_format_check
  CHECK (username IS NULL OR username ~ '^[a-z0-9_]{3,24}$');

CREATE UNIQUE INDEX IF NOT EXISTS idx_profiles_username_unique
  ON public.profiles (lower(username))
  WHERE username IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS idx_profiles_calmband_id_unique
  ON public.profiles (calmband_id)
  WHERE calmband_id IS NOT NULL;

-- Generator for unique Calm Band IDs (CB-XXXXXX)
CREATE OR REPLACE FUNCTION public.generate_calmband_id()
RETURNS TEXT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_candidate TEXT;
BEGIN
  LOOP
    v_candidate := 'CB-' || lpad(((floor(random() * 900000) + 100000)::int)::text, 6, '0');
    EXIT WHEN NOT EXISTS (
      SELECT 1 FROM public.profiles WHERE calmband_id = v_candidate
    );
  END LOOP;
  RETURN v_candidate;
END;
$$;

-- Backfill existing profiles without regenerating existing IDs
UPDATE public.profiles
SET calmband_id = public.generate_calmband_id()
WHERE calmband_id IS NULL;

-- Update handle_new_user() to assign calmband_id on signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  INSERT INTO public.profiles (id, full_name, email, calmband_id)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data ->> 'full_name', ''),
    NEW.email,
    public.generate_calmband_id()
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;

-- 2. Make phone optional on emergency_contacts (account-to-account linking)
ALTER TABLE public.emergency_contacts
  ALTER COLUMN phone DROP NOT NULL;

-- 3. Connection requests & accepted connections
CREATE TABLE IF NOT EXISTS public.connection_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  requester_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  recipient_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  status TEXT NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'accepted', 'declined', 'cancelled')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (requester_id <> recipient_id)
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_connection_requests_pending_pair
  ON public.connection_requests (least(requester_id, recipient_id), greatest(requester_id, recipient_id))
  WHERE status = 'pending';

CREATE TABLE IF NOT EXISTS public.user_connections (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_a UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  user_b UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (user_a < user_b),
  UNIQUE (user_a, user_b)
);

GRANT SELECT, INSERT, UPDATE, DELETE ON public.connection_requests TO authenticated;
GRANT SELECT, DELETE ON public.user_connections TO authenticated;
ALTER TABLE public.connection_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_connections ENABLE ROW LEVEL SECURITY;

CREATE POLICY conn_req_select_participants ON public.connection_requests
  FOR SELECT USING (auth.uid() = requester_id OR auth.uid() = recipient_id);

CREATE POLICY user_conn_select_participants ON public.user_connections
  FOR SELECT USING (auth.uid() = user_a OR auth.uid() = user_b);

CREATE POLICY user_conn_delete_participants ON public.user_connections
  FOR DELETE USING (auth.uid() = user_a OR auth.uid() = user_b);

-- 4. Persistent Notification Center table
CREATE TABLE IF NOT EXISTS public.notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  type TEXT NOT NULL CHECK (type IN (
    'connection_request',
    'connection_accepted',
    'emergency_sos',
    'automatic_panic',
    'alert_acknowledged',
    'alert_resolved',
    'account_info'
  )),
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  is_read BOOLEAN NOT NULL DEFAULT false,
  reference_id TEXT,
  route TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_notifications_user_created
  ON public.notifications (user_id, created_at DESC);

GRANT SELECT, UPDATE, DELETE ON public.notifications TO authenticated;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

CREATE POLICY notifications_select_own ON public.notifications
  FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY notifications_update_own ON public.notifications
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY notifications_delete_own ON public.notifications
  FOR DELETE USING (auth.uid() = user_id);

-- 5. Narrowly scoped user discovery RPC (never exposes email)
CREATE OR REPLACE FUNCTION public.search_calmband_users(p_query TEXT)
RETURNS TABLE (
  id UUID,
  full_name TEXT,
  username TEXT,
  calmband_id TEXT
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT p.id, p.full_name, p.username, p.calmband_id
  FROM public.profiles p
  WHERE auth.uid() IS NOT NULL
    AND p.id <> auth.uid()
    AND length(trim(p_query)) >= 2
    AND (
      (p.username IS NOT NULL AND lower(p.username) LIKE lower(regexp_replace(trim(p_query), '^@', '')) || '%')
      OR (p.calmband_id IS NOT NULL AND upper(p.calmband_id) = upper(trim(p_query)))
    )
  LIMIT 15;
$$;

REVOKE ALL ON FUNCTION public.search_calmband_users(TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.search_calmband_users(TEXT) TO authenticated;

-- 6. Send connection request RPC
CREATE OR REPLACE FUNCTION public.send_connection_request(p_recipient_id UUID)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_req_id UUID;
  v_sender_name TEXT;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;
  IF p_recipient_id = auth.uid() THEN
    RAISE EXCEPTION 'Cannot connect to yourself';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.user_connections
    WHERE user_a = least(auth.uid(), p_recipient_id)
      AND user_b = greatest(auth.uid(), p_recipient_id)
  ) THEN
    RAISE EXCEPTION 'Already connected';
  END IF;

  INSERT INTO public.connection_requests (requester_id, recipient_id, status)
  VALUES (auth.uid(), p_recipient_id, 'pending')
  RETURNING id INTO v_req_id;

  SELECT COALESCE(NULLIF(full_name, ''), username, calmband_id, 'A Calm Band user')
  INTO v_sender_name
  FROM public.profiles WHERE id = auth.uid();

  INSERT INTO public.notifications (user_id, type, title, body, reference_id, route)
  VALUES (
    p_recipient_id,
    'connection_request',
    'New Connection Request',
    v_sender_name || ' wants to connect with you on Calm Band.',
    v_req_id::text,
    '/connections'
  );

  RETURN v_req_id;
END;
$$;

REVOKE ALL ON FUNCTION public.send_connection_request(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.send_connection_request(UUID) TO authenticated;

-- 7. Respond to connection request RPC (accept / decline / cancel)
CREATE OR REPLACE FUNCTION public.respond_connection_request(
  p_request_id UUID,
  p_action TEXT
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_req RECORD;
  v_responder_name TEXT;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  SELECT * INTO v_req FROM public.connection_requests
  WHERE id = p_request_id FOR UPDATE;

  IF NOT FOUND OR v_req.status <> 'pending' THEN
    RAISE EXCEPTION 'Pending connection request not found';
  END IF;

  IF p_action = 'cancel' THEN
    IF v_req.requester_id <> auth.uid() THEN
      RAISE EXCEPTION 'Only the requester can cancel';
    END IF;
    UPDATE public.connection_requests
    SET status = 'cancelled', updated_at = now()
    WHERE id = p_request_id;
    RETURN;
  END IF;

  IF v_req.recipient_id <> auth.uid() THEN
    RAISE EXCEPTION 'Only the recipient can accept or decline';
  END IF;

  IF p_action = 'accept' THEN
    UPDATE public.connection_requests
    SET status = 'accepted', updated_at = now()
    WHERE id = p_request_id;

    INSERT INTO public.user_connections (user_a, user_b)
    VALUES (least(v_req.requester_id, v_req.recipient_id), greatest(v_req.requester_id, v_req.recipient_id))
    ON CONFLICT DO NOTHING;

    SELECT COALESCE(NULLIF(full_name, ''), username, calmband_id, 'Your contact')
    INTO v_responder_name
    FROM public.profiles WHERE id = auth.uid();

    INSERT INTO public.notifications (user_id, type, title, body, reference_id, route)
    VALUES (
      v_req.requester_id,
      'connection_accepted',
      'Connection Accepted',
      v_responder_name || ' accepted your connection request.',
      p_request_id::text,
      '/connections'
    );
  ELSIF p_action = 'decline' THEN
    UPDATE public.connection_requests
    SET status = 'declined', updated_at = now()
    WHERE id = p_request_id;
  ELSE
    RAISE EXCEPTION 'Invalid action';
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION public.respond_connection_request(UUID, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.respond_connection_request(UUID, TEXT) TO authenticated;

-- 8. Enable Realtime on connection_requests and notifications
ALTER PUBLICATION supabase_realtime ADD TABLE public.connection_requests;
ALTER PUBLICATION supabase_realtime ADD TABLE public.notifications;
