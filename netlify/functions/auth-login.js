import { adminClient, anonClient } from '../lib/config.js';
import { ApiError, json, readJson, route } from '../lib/http.js';
import { sessionPayload } from '../lib/auth.js';
import { validate } from '../lib/validate.js';

export const config = { path: '/api/auth/login' };

export default route({
  POST: async (req) => {
    const { data: input, errors } = validate(await readJson(req), {
      email: { type: 'email', required: true },
      password: { type: 'string', required: true, max: 72 },
    });
    if (errors) throw new ApiError(400, 'Enter your email and password', errors);

    const { data, error } = await anonClient().auth.signInWithPassword(input);
    if (error) {
      if (error.code === 'email_not_confirmed') throw new ApiError(403, 'Please confirm your email first, then log in');
      if (error.status && error.status < 500) throw new ApiError(401, 'Invalid email or password');
      throw error;
    }

    const { data: profile, error: profileError } = await adminClient()
      .from('profiles').select('*').eq('id', data.user.id).maybeSingle();
    if (profileError) throw profileError;

    return json(200, {
      session: sessionPayload(data.session),
      user: { id: data.user.id, email: data.user.email },
      profile,
    });
  },
});
