-- Calm Band: Normal & Emergency Messaging (006_messaging_and_emergency_chat.sql)

-- 1. Conversations table (direct between connected users, or emergency-scoped)
CREATE TABLE IF NOT EXISTS public.conversations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  kind TEXT NOT NULL CHECK (kind IN ('direct', 'emergency')),
  alert_id UUID UNIQUE REFERENCES public.stress_alerts(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (
    (kind = 'direct' AND alert_id IS NULL)
    OR (kind = 'emergency' AND alert_id IS NOT NULL)
  )
);

-- 2. Conversation participants
CREATE TABLE IF NOT EXISTS public.conversation_participants (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  conversation_id UUID NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  last_read_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (conversation_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_conv_participants_user
  ON public.conversation_participants(user_id, conversation_id);

-- 3. Messages
CREATE TABLE IF NOT EXISTS public.messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  conversation_id UUID NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
  sender_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  body TEXT NOT NULL CHECK (length(trim(body)) > 0),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_messages_conversation_created
  ON public.messages(conversation_id, created_at ASC);

GRANT SELECT, INSERT, UPDATE ON public.conversations TO authenticated;
GRANT SELECT, UPDATE ON public.conversation_participants TO authenticated;
GRANT SELECT, INSERT ON public.messages TO authenticated;

ALTER TABLE public.conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.conversation_participants ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;

-- Helper to check conversation membership without circular RLS
CREATE OR REPLACE FUNCTION public.is_conversation_participant(p_conversation_id UUID)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT auth.uid() IS NOT NULL AND EXISTS (
    SELECT 1 FROM public.conversation_participants cp
    WHERE cp.conversation_id = p_conversation_id AND cp.user_id = auth.uid()
  );
$$;

REVOKE ALL ON FUNCTION public.is_conversation_participant(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_conversation_participant(UUID) TO authenticated;

CREATE POLICY conversations_select_participant ON public.conversations
  FOR SELECT USING (public.is_conversation_participant(id));

CREATE POLICY participants_select_conversation ON public.conversation_participants
  FOR SELECT USING (public.is_conversation_participant(conversation_id));

CREATE POLICY participants_update_own_read ON public.conversation_participants
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

CREATE POLICY messages_select_participant ON public.messages
  FOR SELECT USING (public.is_conversation_participant(conversation_id));

CREATE POLICY messages_insert_participant ON public.messages
  FOR INSERT WITH CHECK (
    auth.uid() = sender_id
    AND public.is_conversation_participant(conversation_id)
  );

-- 4. Get or create a direct conversation between two accepted connections
CREATE OR REPLACE FUNCTION public.get_or_create_direct_conversation(p_other_user_id UUID)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_conv_id UUID;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;
  IF p_other_user_id = auth.uid() THEN
    RAISE EXCEPTION 'Cannot message yourself';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.user_connections
    WHERE user_a = least(auth.uid(), p_other_user_id)
      AND user_b = greatest(auth.uid(), p_other_user_id)
  ) THEN
    RAISE EXCEPTION 'You must be connected with this user before messaging';
  END IF;

  SELECT c.id INTO v_conv_id
  FROM public.conversations c
  JOIN public.conversation_participants p1 ON p1.conversation_id = c.id AND p1.user_id = auth.uid()
  JOIN public.conversation_participants p2 ON p2.conversation_id = c.id AND p2.user_id = p_other_user_id
  WHERE c.kind = 'direct'
  LIMIT 1;

  IF v_conv_id IS NOT NULL THEN
    RETURN v_conv_id;
  END IF;

  INSERT INTO public.conversations (kind) VALUES ('direct') RETURNING id INTO v_conv_id;
  INSERT INTO public.conversation_participants (conversation_id, user_id)
  VALUES (v_conv_id, auth.uid()), (v_conv_id, p_other_user_id)
  ON CONFLICT DO NOTHING;

  RETURN v_conv_id;
END;
$$;

REVOKE ALL ON FUNCTION public.get_or_create_direct_conversation(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_or_create_direct_conversation(UUID) TO authenticated;

-- 5. Get or create an emergency conversation scoped to a stress_alert
CREATE OR REPLACE FUNCTION public.get_or_create_emergency_conversation(p_alert_id UUID)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_conv_id UUID;
  v_wearer_id UUID;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  IF NOT (public.is_alert_wearer(p_alert_id) OR public.is_alert_recipient(p_alert_id)) THEN
    RAISE EXCEPTION 'Not authorized for this emergency conversation';
  END IF;

  SELECT wearer_id INTO v_wearer_id FROM public.stress_alerts WHERE id = p_alert_id;
  IF v_wearer_id IS NULL THEN
    RAISE EXCEPTION 'Alert not found';
  END IF;

  SELECT id INTO v_conv_id FROM public.conversations WHERE alert_id = p_alert_id;
  IF v_conv_id IS NULL THEN
    INSERT INTO public.conversations (kind, alert_id)
    VALUES ('emergency', p_alert_id)
    ON CONFLICT (alert_id) DO UPDATE SET updated_at = now()
    RETURNING id INTO v_conv_id;
  END IF;

  INSERT INTO public.conversation_participants (conversation_id, user_id)
  VALUES (v_conv_id, v_wearer_id), (v_conv_id, auth.uid())
  ON CONFLICT DO NOTHING;

  RETURN v_conv_id;
END;
$$;

REVOKE ALL ON FUNCTION public.get_or_create_emergency_conversation(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_or_create_emergency_conversation(UUID) TO authenticated;

ALTER PUBLICATION supabase_realtime ADD TABLE public.messages;
ALTER PUBLICATION supabase_realtime ADD TABLE public.conversations;
