import { adminClient, anonClient } from './config.js';
import { ApiError } from './http.js';

export function bearerToken(req) {
  const match = /^Bearer\s+(.+)$/i.exec(req.headers.get('authorization') || '');
  return match ? match[1] : null;
}

export function sessionPayload(session) {
  if (!session) return null;
  return {
    access_token: session.access_token,
    refresh_token: session.refresh_token,
    expires_at: session.expires_at,
    expires_in: session.expires_in,
    token_type: session.token_type,
  };
}

// Who is calling? Checks the login token with Supabase, then loads their profile.
export async function currentUser(req) {
  const token = bearerToken(req);
  if (!token) throw new ApiError(401, 'Please log in');
  const { data, error } = await anonClient().auth.getUser(token);
  if (error || !data?.user) throw new ApiError(401, 'Your session has expired. Please log in again.');
  const { data: profile, error: profileError } = await adminClient()
    .from('profiles').select('*').eq('id', data.user.id).maybeSingle();
  if (profileError) throw profileError;
  if (!profile) throw new ApiError(401, 'Account not found');
  return { user: data.user, profile };
}

// Same as currentUser, but the caller must have one of the given roles.
export async function requireRole(req, roles) {
  const ctx = await currentUser(req);
  if (!roles.includes(ctx.profile.role)) throw new ApiError(403, 'You do not have permission to do this');
  return ctx;
}
