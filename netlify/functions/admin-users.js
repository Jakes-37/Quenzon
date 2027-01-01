import { adminClient } from '../lib/config.js';
import { ApiError, dbFail, json, readJson, route } from '../lib/http.js';
import { requireRole } from '../lib/auth.js';
import { ALL_ROLES, TEAM_ROLES, isUuid, validate } from '../lib/validate.js';

export const config = { path: ['/api/admin/users', '/api/admin/users/:id'] };

// Only a super admin (the CTO) can manage accounts and permissions.
const SUPER = ['super_admin'];

const db = () => adminClient();

async function emailsById() {
  const { data, error } = await db().auth.admin.listUsers({ page: 1, perPage: 1000 });
  if (error) throw error;
  return new Map(data.users.map((u) => [u.id, u.email]));
}

export default route({
  GET: async (req) => {
    await requireRole(req, SUPER);
    const url = new URL(req.url);
    const limit = Math.min(Math.max(parseInt(url.searchParams.get('limit') || '50', 10) || 50, 1), 100);
    const offset = Math.max(parseInt(url.searchParams.get('offset') || '0', 10) || 0, 0);
    const role = url.searchParams.get('role');
    if (role && !ALL_ROLES.includes(role)) throw new ApiError(400, `role must be one of: ${ALL_ROLES.join(', ')}`);

    let query = db().from('profiles').select('*', { count: 'exact' })
      .order('created_at', { ascending: false }).range(offset, offset + limit - 1);
    if (role) query = query.eq('role', role);
    const { data, error, count } = await query;
    if (error) throw error;

    const emails = await emailsById();
    return json(200, { total: count, users: data.map((p) => ({ ...p, email: emails.get(p.id) ?? null })) });
  },

  // Create a team account: restaurant, rider, marketing manager, product manager or super admin.
  POST: async (req) => {
    await requireRole(req, SUPER);
    const { data: input, errors } = validate(await readJson(req), {
      email: { type: 'email', required: true },
      password: { type: 'password', required: true },
      full_name: { type: 'string', required: true, min: 2, max: 100 },
      phone: { type: 'phone' },
      role: { type: 'enum', values: TEAM_ROLES, required: true },
      restaurant_id: { type: 'uuid' },
    });
    if (errors) throw new ApiError(400, 'Please check the details', errors);
    if (input.role === 'restaurant' && !input.restaurant_id) {
      throw new ApiError(400, 'Please check the details', { restaurant_id: 'A restaurant account must be linked to a restaurant' });
    }

    const { data: created, error } = await db().auth.admin.createUser({
      email: input.email,
      password: input.password,
      email_confirm: true,
      user_metadata: { full_name: input.full_name },
    });
    if (error) {
      if (error.code === 'email_exists' || error.code === 'user_already_exists') throw new ApiError(409, 'An account with this email already exists');
      if (error.status && error.status < 500) throw new ApiError(400, error.message);
      throw error;
    }

    const { data: profile, error: profileError } = await db().from('profiles')
      .update({ role: input.role, phone: input.phone ?? null, restaurant_id: input.role === 'restaurant' ? input.restaurant_id : null })
      .eq('id', created.user.id).select().single();
    if (profileError) {
      // Do not leave a half-created account behind.
      await db().auth.admin.deleteUser(created.user.id);
      dbFail(profileError, { 23503: [400, 'That restaurant does not exist'] });
    }
    return json(201, { user: { ...profile, email: created.user.email } });
  },

  // Change someone's role, restaurant, company or name.
  PATCH: async (req, context) => {
    const actor = await requireRole(req, SUPER);
    const id = context?.params?.id;
    if (!isUuid(id)) throw new ApiError(400, 'Invalid user id');

    const { data: changes, errors } = validate(await readJson(req), {
      role: { type: 'enum', values: ALL_ROLES },
      restaurant_id: { type: 'uuid', nullable: true },
      company_id: { type: 'uuid', nullable: true },
      full_name: { type: 'string', min: 2, max: 100 },
      phone: { type: 'phone' },
    }, { partial: true });
    if (errors) throw new ApiError(400, 'Please check the details', errors);
    if (Object.keys(changes).length === 0) throw new ApiError(400, 'Nothing to update');

    const { data: target, error: findError } = await db().from('profiles').select('*').eq('id', id).maybeSingle();
    if (findError) throw findError;
    if (!target) throw new ApiError(404, 'User not found');

    const newRole = changes.role ?? target.role;
    if (id === actor.profile.id && newRole !== 'super_admin') {
      throw new ApiError(400, 'You cannot remove your own super admin role. Ask another super admin to do it.');
    }
    const restaurantId = 'restaurant_id' in changes ? changes.restaurant_id : target.restaurant_id;
    if (newRole === 'restaurant' && !restaurantId) {
      throw new ApiError(400, 'Please check the details', { restaurant_id: 'A restaurant account must be linked to a restaurant' });
    }
    if (newRole !== 'restaurant') changes.restaurant_id = null;

    const { data, error } = await db().from('profiles').update(changes).eq('id', id).select().single();
    if (error) {
      dbFail(error, {
        23503: [400, 'That restaurant or company does not exist'],
        23505: [409, 'That company already has a login'],
      });
    }
    const { data: authUser } = await db().auth.admin.getUserById(id);
    return json(200, { user: { ...data, email: authUser?.user?.email ?? null } });
  },
});
