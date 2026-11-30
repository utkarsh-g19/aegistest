-- Make privileged role checks compatible with databases where profiles.role
-- is the user_role enum rather than text. This fixes audit-log RLS reads too.
CREATE OR REPLACE FUNCTION public.is_privileged_role(allowed_roles text[])
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.profiles
    WHERE id = auth.uid()
      AND role::text = ANY(allowed_roles)
  );
$$;
