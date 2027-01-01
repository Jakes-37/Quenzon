import { adminClient } from '../lib/config.js';
import { ApiError, dbFail, json, readJson, route } from '../lib/http.js';
import { requireRole } from '../lib/auth.js';
import { STAFF_ROLES, isUuid, validate } from '../lib/validate.js';

export const config = { path: ['/api/restaurants', '/api/restaurants/:id'] };

const fields = (partial) => ({
  name: { type: 'string', required: !partial, min: 2, max: 120 },
  phone: { type: 'phone' },
  is_active: { type: 'bool' },
});

export default route({
  GET: async (req) => {
    await requireRole(req, STAFF_ROLES);
    const { data, error } = await adminClient().from('restaurants').select('*').order('name');
    if (error) throw error;
    return json(200, { restaurants: data });
  },

  POST: async (req) => {
    await requireRole(req, STAFF_ROLES);
    const { data: restaurant, errors } = validate(await readJson(req), fields(false));
    if (errors) throw new ApiError(400, 'Please check the restaurant details', errors);
    const { data, error } = await adminClient().from('restaurants').insert(restaurant).select().single();
    if (error) throw error;
    return json(201, { restaurant: data });
  },

  PATCH: async (req, context) => {
    await requireRole(req, STAFF_ROLES);
    const id = context?.params?.id;
    if (!isUuid(id)) throw new ApiError(400, 'Invalid restaurant id');
    const { data: changes, errors } = validate(await readJson(req), fields(true), { partial: true });
    if (errors) throw new ApiError(400, 'Please check the restaurant details', errors);
    if (Object.keys(changes).length === 0) throw new ApiError(400, 'Nothing to update');
    const { data, error } = await adminClient().from('restaurants').update(changes).eq('id', id).select().single();
    if (error) dbFail(error, { PGRST116: [404, 'Restaurant not found'] });
    return json(200, { restaurant: data });
  },
});
