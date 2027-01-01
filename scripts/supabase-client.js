// Public browser configuration only. RLS is the security boundary.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.90.0";
export const SUPABASE_URL = "https://qzzsrehkgzusicswbysh.supabase.co";
export const SUPABASE_PUBLISHABLE_KEY = "sb_publishable_0j1qIbr2gmS5oRa9YFowIg__-fRslLU";
export const supabase = createClient(SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY, {
  auth: { persistSession: true, autoRefreshToken: true, detectSessionInUrl: true }
});
