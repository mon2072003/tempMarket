-- Account roles are limited to customers and platform administrators.
-- Existing vendor or unknown role values are normalized to customer.
UPDATE public.profiles
SET role = 'customer'
WHERE role IS NULL OR role NOT IN ('customer', 'admin');

ALTER TABLE public.profiles
  ALTER COLUMN role SET DEFAULT 'customer';

ALTER TABLE public.profiles
  DROP CONSTRAINT IF EXISTS profiles_role_check;
ALTER TABLE public.profiles
  ADD CONSTRAINT profiles_role_check
  CHECK (role IN ('customer', 'admin')) NOT VALID;
ALTER TABLE public.profiles
  VALIDATE CONSTRAINT profiles_role_check;

NOTIFY pgrst, 'reload schema';