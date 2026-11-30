-- Bring production databases up to the case-access schema required by the API.
-- The Express service performs department authorization; this table is only
-- readable/writable with the server's service-role key.
ALTER TABLE public.cases
  ADD COLUMN IF NOT EXISTS owner_department text;

UPDATE public.cases AS c
SET owner_department = lower(trim(COALESCE(p.department, 'unassigned')))
FROM public.profiles AS p
WHERE p.id = c.created_by
  AND c.owner_department IS NULL;

UPDATE public.cases
SET owner_department = 'unassigned'
WHERE owner_department IS NULL;

ALTER TABLE public.cases
  ALTER COLUMN owner_department SET NOT NULL;

CREATE INDEX IF NOT EXISTS idx_cases_owner_department
  ON public.cases(owner_department);

CREATE TABLE IF NOT EXISTS public.case_department_access (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  case_id uuid NOT NULL REFERENCES public.cases(id) ON DELETE CASCADE,
  department text NOT NULL,
  permissions text[] NOT NULL DEFAULT ARRAY['view']::text[],
  grant_reason text NOT NULL,
  granted_by uuid NOT NULL REFERENCES public.profiles(id),
  active boolean NOT NULL DEFAULT true,
  expires_at timestamptz,
  revoked_at timestamptz,
  revoked_by uuid REFERENCES public.profiles(id),
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.case_department_access ENABLE ROW LEVEL SECURITY;

CREATE UNIQUE INDEX IF NOT EXISTS idx_case_department_access_case_department
  ON public.case_department_access(case_id, department);
CREATE INDEX IF NOT EXISTS idx_case_department_access_lookup
  ON public.case_department_access(case_id, department, active);

GRANT SELECT, INSERT, UPDATE ON public.case_department_access TO service_role;
