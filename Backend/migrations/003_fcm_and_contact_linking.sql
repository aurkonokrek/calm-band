-- Calm Band: FCM Device Tokens & Contact Account Linking (003_fcm_and_contact_linking.sql)

-- 1. FCM device tokens (per-user, multi-device support)
CREATE TABLE IF NOT EXISTS public.fcm_device_tokens (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  token TEXT NOT NULL,
  platform TEXT NOT NULL DEFAULT 'android'
    CHECK (platform IN ('android', 'ios', 'web')),
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  last_seen_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (user_id, token)
);

CREATE INDEX IF NOT EXISTS idx_fcm_device_tokens_user_active
  ON public.fcm_device_tokens(user_id, is_active);

GRANT SELECT, INSERT, UPDATE, DELETE ON public.fcm_device_tokens TO authenticated;
ALTER TABLE public.fcm_device_tokens ENABLE ROW LEVEL SECURITY;

CREATE POLICY fcm_tokens_select_own ON public.fcm_device_tokens
  FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY fcm_tokens_insert_own ON public.fcm_device_tokens
  FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY fcm_tokens_update_own ON public.fcm_device_tokens
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY fcm_tokens_delete_own ON public.fcm_device_tokens
  FOR DELETE USING (auth.uid() = user_id);

-- 2. Allow invitees to view their own pending contact invitations by email
CREATE POLICY invitations_invitee_select ON public.contact_invitations
  FOR SELECT USING (
    auth.uid() IS NOT NULL
    AND lower(invitee_email) = lower(coalesce(auth.jwt() ->> 'email', ''))
  );

-- 3. Secure RPC to create a contact invitation (prevents duplicate pending invites)
CREATE OR REPLACE FUNCTION public.create_contact_invitation(
  p_emergency_contact_id UUID,
  p_invitee_email TEXT
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_invitation_id UUID;
  v_email TEXT := lower(trim(p_invitee_email));
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  IF v_email = '' OR position('@' IN v_email) = 0 THEN
    RAISE EXCEPTION 'Valid invitee email is required';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.emergency_contacts ec
    WHERE ec.id = p_emergency_contact_id AND ec.wearer_id = auth.uid()
  ) THEN
    RAISE EXCEPTION 'Not authorized to invite for this contact';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.contact_invitations ci
    WHERE ci.emergency_contact_id = p_emergency_contact_id
      AND ci.status = 'pending'
      AND ci.expires_at > now()
  ) THEN
    RAISE EXCEPTION 'A pending invitation already exists for this contact';
  END IF;

  INSERT INTO public.contact_invitations (
    wearer_id,
    emergency_contact_id,
    invitee_email,
    token_hash,
    status,
    expires_at
  )
  VALUES (
    auth.uid(),
    p_emergency_contact_id,
    v_email,
    encode(extensions.gen_random_bytes(24), 'hex'),
    'pending',
    now() + interval '7 days'
  )
  RETURNING id INTO v_invitation_id;

  RETURN v_invitation_id;
END;
$$;

REVOKE ALL ON FUNCTION public.create_contact_invitation(UUID, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.create_contact_invitation(UUID, TEXT) TO authenticated;

-- 4. Secure RPC to accept or decline a contact invitation
CREATE OR REPLACE FUNCTION public.respond_to_contact_invitation(
  p_invitation_id UUID,
  p_accept BOOLEAN
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_inv RECORD;
  v_caller_email TEXT := lower(coalesce(auth.jwt() ->> 'email', ''));
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  SELECT * INTO v_inv
  FROM public.contact_invitations
  WHERE id = p_invitation_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invitation not found';
  END IF;

  IF lower(v_inv.invitee_email) <> v_caller_email THEN
    RAISE EXCEPTION 'Not authorized to respond to this invitation';
  END IF;

  IF v_inv.status <> 'pending' THEN
    RAISE EXCEPTION 'Invitation is no longer pending';
  END IF;

  IF v_inv.expires_at <= now() THEN
    UPDATE public.contact_invitations
    SET status = 'expired'
    WHERE id = p_invitation_id;
    RAISE EXCEPTION 'Invitation has expired';
  END IF;

  IF p_accept THEN
    UPDATE public.emergency_contacts
    SET contact_user_id = auth.uid(),
        email = v_caller_email,
        updated_at = now()
    WHERE id = v_inv.emergency_contact_id;

    UPDATE public.contact_invitations
    SET status = 'accepted'
    WHERE id = p_invitation_id;
  ELSE
    UPDATE public.contact_invitations
    SET status = 'revoked'
    WHERE id = p_invitation_id;
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION public.respond_to_contact_invitation(UUID, BOOLEAN) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.respond_to_contact_invitation(UUID, BOOLEAN) TO authenticated;
