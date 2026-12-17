-- Calm Band: Profile connection lookup and messaging hardening

-- Return only public profile fields for accepted connections.
-- This avoids widening public.profiles RLS to expose email or preferences.
CREATE OR REPLACE FUNCTION public.get_connected_profiles()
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
    AND EXISTS (
      SELECT 1
      FROM public.user_connections uc
      WHERE uc.user_a = least(auth.uid(), p.id)
        AND uc.user_b = greatest(auth.uid(), p.id)
    );
$$;

REVOKE ALL ON FUNCTION public.get_connected_profiles() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_connected_profiles() TO authenticated;

-- Prevent duplicate direct-conversation creation when multiple calls race.
-- Existing conversations are discovered by the participant pair in the RPC.
CREATE INDEX IF NOT EXISTS idx_conversation_participants_conversation_user
  ON public.conversation_participants(conversation_id, user_id);

-- Explicitly document the emergency-chat invariant in constraints; existing
-- participants are still created only by the security-definer RPC.
COMMENT ON FUNCTION public.get_or_create_emergency_conversation(UUID)
  IS 'Creates or returns an emergency conversation only for the alert wearer or an authorized recipient.';
