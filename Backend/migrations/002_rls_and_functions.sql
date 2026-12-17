-- Calm Band: RLS Policies, Integrity Triggers & Privileged RPCs (002_rls_and_functions.sql)

-- Least-privilege table grants
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM anon, authenticated;
GRANT SELECT, UPDATE ON public.profiles TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.emergency_contacts TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.contact_invitations TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.stress_alerts TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.alert_recipients TO authenticated;
GRANT SELECT, INSERT, DELETE ON public.biometric_readings TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.wearable_devices TO authenticated;

-- Enable RLS on all tables
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.emergency_contacts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.contact_invitations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.stress_alerts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.alert_recipients ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.biometric_readings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.wearable_devices ENABLE ROW LEVEL SECURITY;

-- 1. Automatic profile creation on Supabase Auth signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  INSERT INTO public.profiles (id, full_name, email)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data ->> 'full_name', ''),
    NEW.email
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.handle_new_user() FROM PUBLIC;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Prevent ordinary users from mutating role capability flags directly
CREATE OR REPLACE FUNCTION public.protect_profile_roles()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  NEW.can_act_as_wearer := OLD.can_act_as_wearer;
  NEW.can_act_as_contact := OLD.can_act_as_contact;
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.protect_profile_roles() FROM PUBLIC;

DROP TRIGGER IF EXISTS trg_protect_profile_roles ON public.profiles;
CREATE TRIGGER trg_protect_profile_roles
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.protect_profile_roles();

-- 2. Non-circular RLS helper functions
CREATE OR REPLACE FUNCTION public.is_alert_wearer(p_alert_id UUID)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT auth.uid() IS NOT NULL AND EXISTS (
    SELECT 1 FROM public.stress_alerts a
    WHERE a.id = p_alert_id AND a.wearer_id = auth.uid()
  );
$$;

REVOKE ALL ON FUNCTION public.is_alert_wearer(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_alert_wearer(UUID) TO authenticated;

CREATE OR REPLACE FUNCTION public.is_alert_recipient(p_alert_id UUID)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT auth.uid() IS NOT NULL AND EXISTS (
    SELECT 1
    FROM public.alert_recipients ar
    JOIN public.emergency_contacts ec ON ec.id = ar.emergency_contact_id
    WHERE ar.alert_id = p_alert_id AND ec.contact_user_id = auth.uid()
  );
$$;

REVOKE ALL ON FUNCTION public.is_alert_recipient(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_alert_recipient(UUID) TO authenticated;

-- 3. Integrity trigger: alert_recipients must belong to same wearer as stress_alerts
CREATE OR REPLACE FUNCTION public.validate_alert_recipient_wearer()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_alert_wearer UUID;
  v_contact_wearer UUID;
BEGIN
  SELECT wearer_id INTO v_alert_wearer FROM public.stress_alerts WHERE id = NEW.alert_id;
  SELECT wearer_id INTO v_contact_wearer FROM public.emergency_contacts WHERE id = NEW.emergency_contact_id;
  IF v_alert_wearer IS NULL OR v_contact_wearer IS NULL OR v_alert_wearer <> v_contact_wearer THEN
    RAISE EXCEPTION 'alert_recipients wearer mismatch';
  END IF;
  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.validate_alert_recipient_wearer() FROM PUBLIC;

DROP TRIGGER IF EXISTS trg_validate_alert_recipient_wearer ON public.alert_recipients;
CREATE TRIGGER trg_validate_alert_recipient_wearer
  BEFORE INSERT ON public.alert_recipients
  FOR EACH ROW EXECUTE FUNCTION public.validate_alert_recipient_wearer();

-- 4. Alert lifecycle state-transition & immutability trigger
CREATE OR REPLACE FUNCTION public.validate_stress_alert_update()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  -- Immutable fields
  IF NEW.wearer_id <> OLD.wearer_id
     OR NEW.trigger_source <> OLD.trigger_source
     OR NEW.heart_rate_snapshot_bpm IS DISTINCT FROM OLD.heart_rate_snapshot_bpm
     OR NEW.created_at <> OLD.created_at THEN
    RAISE EXCEPTION 'Immutable stress_alerts fields cannot be modified';
  END IF;

  -- Permitted status transitions
  IF NEW.status <> OLD.status THEN
    IF OLD.status = 'pending_confirmation' AND NEW.status IN ('dispatched', 'cancelled_by_wearer') THEN
      RETURN NEW;
    ELSIF OLD.status = 'dispatched' AND NEW.status IN ('acknowledged_by_contact', 'resolved', 'cancelled_by_wearer') THEN
      RETURN NEW;
    ELSIF OLD.status = 'acknowledged_by_contact' AND NEW.status = 'resolved' THEN
      RETURN NEW;
    ELSE
      RAISE EXCEPTION 'Invalid alert status transition from % to %', OLD.status, NEW.status;
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.validate_stress_alert_update() FROM PUBLIC;

DROP TRIGGER IF EXISTS trg_validate_stress_alert_update ON public.stress_alerts;
CREATE TRIGGER trg_validate_stress_alert_update
  BEFORE UPDATE ON public.stress_alerts
  FOR EACH ROW EXECUTE FUNCTION public.validate_stress_alert_update();

-- 5. Privileged RPCs for Emergency Contact acknowledgment & resolution
CREATE OR REPLACE FUNCTION public.acknowledge_stress_alert(p_alert_id UUID)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_contact_id UUID;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  SELECT ec.id INTO v_contact_id
  FROM public.alert_recipients ar
  JOIN public.emergency_contacts ec ON ec.id = ar.emergency_contact_id
  WHERE ar.alert_id = p_alert_id AND ec.contact_user_id = auth.uid()
  LIMIT 1;

  IF v_contact_id IS NULL THEN
    RAISE EXCEPTION 'Not authorized to acknowledge this alert';
  END IF;

  UPDATE public.stress_alerts
  SET status = 'acknowledged_by_contact',
      acknowledged_at = now(),
      acknowledged_by_contact_id = v_contact_id
  WHERE id = p_alert_id AND status = 'dispatched';

  UPDATE public.alert_recipients
  SET notification_status = 'acknowledged',
      acknowledged_at = now()
  WHERE alert_id = p_alert_id AND emergency_contact_id = v_contact_id;
END;
$$;

REVOKE ALL ON FUNCTION public.acknowledge_stress_alert(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.acknowledge_stress_alert(UUID) TO authenticated;

CREATE OR REPLACE FUNCTION public.resolve_stress_alert(p_alert_id UUID)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  IF NOT (public.is_alert_wearer(p_alert_id) OR public.is_alert_recipient(p_alert_id)) THEN
    RAISE EXCEPTION 'Not authorized to resolve this alert';
  END IF;

  UPDATE public.stress_alerts
  SET status = 'resolved',
      resolved_at = now()
  WHERE id = p_alert_id AND status IN ('dispatched', 'acknowledged_by_contact');
END;
$$;

REVOKE ALL ON FUNCTION public.resolve_stress_alert(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.resolve_stress_alert(UUID) TO authenticated;

-- 6. RLS Policies (SELECT, INSERT, UPDATE, DELETE)
CREATE POLICY profiles_select_own ON public.profiles
  FOR SELECT USING (auth.uid() = id);
CREATE POLICY profiles_update_own ON public.profiles
  FOR UPDATE USING (auth.uid() = id) WITH CHECK (auth.uid() = id);

CREATE POLICY contacts_wearer_all ON public.emergency_contacts
  FOR ALL USING (auth.uid() = wearer_id) WITH CHECK (auth.uid() = wearer_id);
CREATE POLICY contacts_linked_select ON public.emergency_contacts
  FOR SELECT USING (auth.uid() = contact_user_id);

CREATE POLICY invitations_wearer_all ON public.contact_invitations
  FOR ALL USING (auth.uid() = wearer_id) WITH CHECK (auth.uid() = wearer_id);

CREATE POLICY alerts_wearer_all ON public.stress_alerts
  FOR ALL USING (auth.uid() = wearer_id) WITH CHECK (auth.uid() = wearer_id);
CREATE POLICY alerts_recipient_select ON public.stress_alerts
  FOR SELECT USING (public.is_alert_recipient(id));

CREATE POLICY recipients_wearer_all ON public.alert_recipients
  FOR ALL USING (public.is_alert_wearer(alert_id))
  WITH CHECK (public.is_alert_wearer(alert_id));
CREATE POLICY recipients_contact_select ON public.alert_recipients
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.emergency_contacts ec
      WHERE ec.id = emergency_contact_id AND ec.contact_user_id = auth.uid()
    )
  );

CREATE POLICY readings_wearer_all ON public.biometric_readings
  FOR ALL USING (auth.uid() = wearer_id) WITH CHECK (auth.uid() = wearer_id);

CREATE POLICY devices_wearer_all ON public.wearable_devices
  FOR ALL USING (auth.uid() = wearer_id) WITH CHECK (auth.uid() = wearer_id);

-- 7. Enable Realtime on stress_alerts (filtered by RLS)
ALTER PUBLICATION supabase_realtime ADD TABLE public.stress_alerts;
