-- Support ticket ownership and manager replies.
ALTER TABLE public.support_tickets
  ADD COLUMN IF NOT EXISTS user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS admin_reply TEXT,
  ADD COLUMN IF NOT EXISTS replied_at TIMESTAMPTZ;

ALTER TABLE public.support_tickets ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Support tickets are viewable" ON public.support_tickets;
DROP POLICY IF EXISTS "Support tickets can be inserted" ON public.support_tickets;
DROP POLICY IF EXISTS "Customers and admins can view support tickets" ON public.support_tickets;
DROP POLICY IF EXISTS "Customers can create own support tickets" ON public.support_tickets;
DROP POLICY IF EXISTS "Admins can reply to support tickets" ON public.support_tickets;

CREATE POLICY "Customers and admins can view support tickets"
  ON public.support_tickets FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.is_current_user_admin());
CREATE POLICY "Customers can create own support tickets"
  ON public.support_tickets FOR INSERT TO authenticated
  WITH CHECK (user_id = auth.uid());
CREATE POLICY "Admins can reply to support tickets"
  ON public.support_tickets FOR UPDATE TO authenticated
  USING (public.is_current_user_admin())
  WITH CHECK (public.is_current_user_admin());

NOTIFY pgrst, 'reload schema';