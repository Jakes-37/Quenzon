import { adminClient, anonClient } from '../lib/config.js';
import { ApiError, dbFail, json, readJson, route } from '../lib/http.js';
import { requireRole } from '../lib/auth.js';
import { DIETS, STAFF_ROLES, isUuid, validate } from '../lib/validate.js';

export const config = { path: ['/api/meals', '/api/meals/:id'] };

const fields = (partial) => ({
  restaurant_id: { type: 'uuid', required: !partial },
  name_en: { type: 'string', required: !partial, min: 2, max: 120 },
  name_fr: { type: 'string', max: 120 },
  description_en: { type: 'string', max: 1000 },
  description_fr: { type: 'string', max: 1000 },
  ingredients_en: { type: 'stringArray' },
  ingredients_fr: { type: 'stringArray' },
  allergens: { type: 'stringArray', maxItems: 20, itemMax: 40 },
  dietary_type: { type: 'enum', values: DIETS, required: !partial },
  price_rwf: { type: 'int', required: !partial, min: 1, max: 1_000_000 },
  photo_url: { type: 'url' },
  is_available: { type: 'bool' },
});

const mealErrors = {
  23503: [400, 'That restaurant does not exist'],
  PGRST116: [404, 'Meal not found'],
};

// Adds a "name", "description" and "ingredients" in the requested language
// (falling back to English), next to the raw English and French fields.
function shape(m, lang) {
  const fr = lang === 'fr';
  return {
    ...m,
    name: fr && m.name_fr ? m.name_fr : m.name_en,
    description: fr && m.description_fr ? m.description_fr : m.description_en,
    ingredients: fr && m.ingredients_fr?.length ? m.ingredients_fr : m.ingredients_en,
  };
}

function mealId(context) {
  const id = context?.params?.id;
  if (!isUuid(id)) throw new ApiError(400, 'Invalid meal id');
  return id;
}

export default route({
  // Public. Sold-out meals are included, with is_available = false, so the site can show them greyed out.
  GET: async (req, context) => {
    const url = new URL(req.url);
    const lang = url.searchParams.get('lang') === 'fr' ? 'fr' : 'en';
    const db = anonClient();

    if (context?.params?.id) {
      const { data, error } = await db.from('meals').select('*').eq('id', mealId(context)).single();
      if (error) dbFail(error, mealErrors);
      return json(200, { meal: shape(data, lang) });
    }

    let query = db.from('meals').select('*').order('name_en');
    const diet = url.searchParams.get('diet');
    if (diet) {
      if (!DIETS.includes(diet)) throw new ApiError(400, `diet must be one of: ${DIETS.join(', ')}`);
      query = query.eq('dietary_type', diet);
    }
    const { data, error } = await query;
    if (error) throw error;
    return json(200, { meals: data.map((m) => shape(m, lang)) });
  },

  POST: async (req) => {
    await requireRole(req, STAFF_ROLES);
    const { data: meal, errors } = validate(await readJson(req), fields(false));
    if (errors) throw new ApiError(400, 'Please check the meal details', errors);
    const { data, error } = await adminClient().from('meals').insert(meal).select().single();
    if (error) dbFail(error, mealErrors);
    return json(201, { meal: data });
  },

  PATCH: async (req, context) => {
    await requireRole(req, STAFF_ROLES);
    const id = mealId(context);
    const { data: changes, errors } = validate(await readJson(req), fields(true), { partial: true });
    if (errors) throw new ApiError(400, 'Please check the meal details', errors);
    if (Object.keys(changes).length === 0) throw new ApiError(400, 'Nothing to update');
    const { data, error } = await adminClient().from('meals').update(changes).eq('id', id).select().single();
    if (error) dbFail(error, mealErrors);
    return json(200, { meal: data });
  },

  DELETE: async (req, context) => {
    await requireRole(req, STAFF_ROLES);
    const id = mealId(context);
    const { data, error } = await adminClient().from('meals').delete().eq('id', id).select('id');
    if (error) {
      dbFail(error, { 23503: [409, 'This meal is part of existing orders. Mark it as unavailable instead of deleting it.'] });
    }
    if (!data.length) throw new ApiError(404, 'Meal not found');
    return json(200, { deleted: id });
  },
});
