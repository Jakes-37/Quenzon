import { anonClient } from '../lib/config.js';
import { ApiError, json, readJson, route } from '../lib/http.js';
import { sessionPayload } from '../lib/auth.js';

export const config = { path: '/api/auth/refresh' };

export default route({
  POST: async (req) => {
    const { refresh_token } = await readJson(req);
    if (typeof refresh_token !== 'string' || !refresh_token) throw new ApiError(400, 'refresh_token is required');
    const { data, error } = await anonClient().auth.refreshSession({ refresh_token });
    if (error || !data.session) throw new ApiError(401, 'Your session has expired. Please log in again.');
    return json(200, { session: sessionPayload(data.session) });
  },
});
