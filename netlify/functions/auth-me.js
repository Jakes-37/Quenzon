import { adminClient } from '../lib/config.js';
import { ApiError, json, readJson, route } from '../lib/http.js';
import { currentUser } from '../lib/auth.js';
import { CUSTOMER_STATUSES, DIETS, LANGUAGES, validate } from '../lib/validate.js';

export const config = { path: '/api/auth/me' };

// Only these fields can be changed by the customer. Role, company and restaurant
// can only be changed by a super admin (see admin-users).
const editable = {
  full_name: { type: 'string', min: 2, max: 100 },
  phone: { type: 'phone' },
  customer_status: { type: 'enum', values: CUSTOMER_STATUSES },
  dietary_preference: { type: 'enum', values: DIETS },
  preferred_language: { type: 'enum', values: LANGUAGES },
};

export default route({
  GET: async (req) => {
    const { user, profile } = await currentUser(req);
    return json(200, { user: { id: user.id, email: user.email }, profile });
  },

  PATCH: async (req) => {
    const { user, profile } = await currentUser(req);
    const { data: changes, errors } = validate(await readJson(req), editable, { partial: true });
    if (errors) throw new ApiError(400, 'Please check the form', errors);
    if (Object.keys(changes).length === 0) throw new ApiError(400, 'Nothing to update');

    const { data, error } = await adminClient()
      .from('profiles').update(changes).eq('id', profile.id).select().single();
    if (error) throw error;
    return json(200, { user: { id: user.id, email: user.email }, profile: data });
  },
});
