import { createClient } from '@supabase/supabase-js';

const options = {
  auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false },
};

function need(name) {
  const value = process.env[name];
  if (!value) throw new Error(`Missing environment variable ${name}`);
  return value;
}

// Client with the public key: used for login, sign-up and public reads.
// Row Level Security applies to everything it does.
export function anonClient() {
  return createClient(need('SUPABASE_URL'), need('SUPABASE_ANON_KEY'), options);
}

// Client with the secret key: bypasses Row Level Security.
// Only use it after checking who is calling, and never expose its key to the browser.
let admin;
export function adminClient() {
  admin ??= createClient(need('SUPABASE_URL'), need('SUPABASE_SERVICE_ROLE_KEY'), options);
  return admin;
}
