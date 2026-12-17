-- Account bans: profile state is managed only by platform administrators.
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS is_banned BOOLEAN NOT NULL DEFAULT FALSE;

CREATE OR REPLACE FUNCTION public.prevent_profile_role_escalation()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
BEGIN
  IF auth.uid() IS NOT NULL
     AND (NEW.role IS DISTINCT FROM OLD.role
          OR NEW.is_banned IS DISTINCT FROM OLD.is_banned)
     AND NOT public.is_current_user_admin() THEN
    RAISE EXCEPTION 'Only administrators can change user roles or ban status.';
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS prevent_profile_role_escalation ON public.profiles;
CREATE TRIGGER prevent_profile_role_escalation
  BEFORE UPDATE OF role, is_banned ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.prevent_profile_role_escalation();

NOTIFY pgrst, 'reload schema';

-- SECURITY DEFINER avoids profile RLS recursion in cart/review write policies.
CREATE OR REPLACE FUNCTION public.is_current_user_banned()
RETURNS BOOLEAN
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = public, auth
AS $$
  SELECT COALESCE((
    SELECT p.is_banned FROM public.profiles p WHERE p.id = auth.uid()
  ), FALSE);
$$;
REVOKE ALL ON FUNCTION public.is_current_user_banned() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_current_user_banned() TO authenticated;

DROP POLICY IF EXISTS "Users can insert their cart items" ON public.cart_items;
CREATE POLICY "Active users can insert their cart items" ON public.cart_items
  FOR INSERT TO authenticated
  WITH CHECK (auth.uid() = user_id AND NOT public.is_current_user_banned());

DROP POLICY IF EXISTS "Users can update their cart items" ON public.cart_items;
CREATE POLICY "Active users can update their cart items" ON public.cart_items
  FOR UPDATE TO authenticated
  USING (auth.uid() = user_id AND NOT public.is_current_user_banned())
  WITH CHECK (auth.uid() = user_id AND NOT public.is_current_user_banned());

DROP POLICY IF EXISTS "Anyone can post reviews" ON public.reviews;
CREATE POLICY "Active users can post reviews" ON public.reviews
  FOR INSERT TO authenticated
  WITH CHECK (NOT public.is_current_user_banned());

NOTIFY pgrst, 'reload schema';