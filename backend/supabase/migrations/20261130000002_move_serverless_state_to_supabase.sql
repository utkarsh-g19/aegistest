-- Persist account lifecycle and access requests in Supabase. Vercel function
-- filesystems are ephemeral/read-only and cannot be used as application state.
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS email text;

UPDATE public.profiles AS p
SET email = lower(u.email)
FROM auth.users AS u
WHERE u.id = p.id
  AND (p.email IS NULL OR p.email <> lower(u.email));

CREATE UNIQUE INDEX IF NOT EXISTS idx_profiles_email_lower
  ON public.profiles (lower(email))
  WHERE email IS NOT NULL;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'profiles' AND column_name = 'status'
  ) THEN
    ALTER TABLE public.profiles ADD COLUMN status text;
    UPDATE public.profiles SET status = 'active' WHERE status IS NULL;
    ALTER TABLE public.profiles ALTER COLUMN status SET DEFAULT 'pending';
    ALTER TABLE public.profiles ALTER COLUMN status SET NOT NULL;
    ALTER TABLE public.profiles ADD CONSTRAINT profiles_status_check
      CHECK (status IN ('pending', 'active', 'suspended', 'deactivated'));
  END IF;
END $$;

CREATE TABLE IF NOT EXISTS public.access_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  full_name text NOT NULL,
  official_email text NOT NULL,
  badge_number text,
  department text NOT NULL,
  designation text NOT NULL,
  jurisdiction text NOT NULL,
  requested_role text NOT NULL CHECK (requested_role IN ('investigating_officer', 'forensic_officer', 'court_clerk', 'auditor')),
  reason text NOT NULL,
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected')),
  reviewed_by uuid REFERENCES public.profiles(id),
  reviewed_at timestamptz,
  review_notes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

UPDATE public.access_requests
SET official_email = lower(official_email)
WHERE official_email <> lower(official_email);

ALTER TABLE public.access_requests ENABLE ROW LEVEL SECURITY;
CREATE INDEX IF NOT EXISTS idx_access_requests_email_status
  ON public.access_requests(official_email, status);
CREATE INDEX IF NOT EXISTS idx_access_requests_status
  ON public.access_requests(status);
GRANT SELECT, INSERT, UPDATE ON public.access_requests TO service_role;
