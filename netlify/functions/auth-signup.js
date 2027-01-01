import { adminClient, anonClient } from '../lib/config.js';
import { ApiError, json, readJson, route } from '../lib/http.js';
import { sessionPayload } from '../lib/auth.js';
import { CUSTOMER_STATUSES, DIETS, LANGUAGES, validate } from '../lib/validate.js';

export const config = { path: '/api/auth/signup' };

const rules = {
  email: { type: 'email', required: true },
  password: { type: 'password', required: true },
  full_name: { type: 'string', required: true, min: 2, max: 100 },
  phone: { type: 'phone', required: true },
  customer_status: { type: 'enum', values: CUSTOMER_STATUSES, required: true },
  dietary_preference: { type: 'enum', values: DIETS, required: true },
  preferred_language: { type: 'enum', values: LANGUAGES, default: 'en' },
};

export default route({
  POST: async (req) => {
    const { data: input, errors } = validate(await readJson(req), rules);
    if (errors) throw new ApiError(400, 'Please check the form', errors);

    const { data, error } = await anonClient().auth.signUp({
      email: input.email,
      password: input.password,
      options: { data: { full_name: input.full_name } },
    });
    if (error) {
      if (error.code === 'user_already_exists') throw new ApiError(409, 'An account with this email already exists');
      if (error.code === 'weak_password') throw new ApiError(400, 'Please choose a stronger password');
      if (error.status && error.status < 500) throw new ApiError(400, error.message);
      throw error;
    }
    // When the email is already registered, Supabase answers with a user that has no identities.
    if (!data.user || data.user.identities?.length === 0) {
      throw new ApiError(409, 'An account with this email already exists');
    }

    // A database trigger already created the profile with the name. Add the other details.
    const { error: profileError } = await adminClient()
      .from('profiles')
      .update({
        phone: input.phone,
        customer_status: input.customer_status,
        dietary_preference: input.dietary_preference,
        preferred_language: input.preferred_language,
      })
      .eq('id', data.user.id);
    if (profileError) {
      console.error(profileError);
      throw new ApiError(500, 'Your account was created but we could not save your details. Please log in and update your profile.');
    }

    return json(201, {
      message: data.session ? 'Account created' : 'Account created. Please check your email to confirm it, then log in.',
      user: { id: data.user.id, email: data.user.email },
      session: sessionPayload(data.session),
      needs_email_confirmation: !data.session,
    });
  },
});
