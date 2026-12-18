import { createClient } from '@supabase/supabase-js';

// These two values come from the file named ".env.local" in your project folder.
const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
const key =
  process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY ?? process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;

// True only when both values were filled in with real values (not the placeholder text).
export const isSupabaseConfigured = Boolean(url && key && url.startsWith('https://'));

// The one shared connection to your database. Import it anywhere with:
//   import { supabase } from '@/lib/supabase';
export const supabase = createClient(
  isSupabaseConfigured ? (url as string) : 'https://not-configured.invalid',
  isSupabaseConfigured ? (key as string) : 'not-configured'
);
