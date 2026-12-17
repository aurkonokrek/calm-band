-- Calm Band: Windows WNS & Notification Preferences (004_windows_wns_and_notification_prefs.sql)

-- 1. Add user-level notification preference to public.profiles
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS notifications_enabled BOOLEAN NOT NULL DEFAULT true;

-- 2. Extend fcm_device_tokens.platform to support 'windows' (WNS Channel URIs)
ALTER TABLE public.fcm_device_tokens
  DROP CONSTRAINT IF EXISTS fcm_device_tokens_platform_check;

ALTER TABLE public.fcm_device_tokens
  ADD CONSTRAINT fcm_device_tokens_platform_check
  CHECK (platform IN ('android', 'ios', 'web', 'windows'));
