// Public browser configuration only. RLS is the security boundary.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.90.0";
export const SUPABASE_URL = "https://otdyfoainhtptnfkfbjd.supabase.co";
export const SUPABASE_PUBLISHABLE_KEY = "sb_publishable_-35GWDmCW77B-ZXX2eI8rA_vhe7v_Wn";
export const supabase = createClient(SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY, {
  auth: { persistSession: true, autoRefreshToken: true, detectSessionInUrl: true }
});
