import { anonClient } from '../lib/config.js';
import { json, route } from '../lib/http.js';

export const config = { path: '/api/catalog' };

// Public: the plans and the delivery zones (with their neighbourhoods and fees).
export default route({
  GET: async () => {
    const db = anonClient();
    const [plans, zones] = await Promise.all([
      db.from('plans')
        .select('code, name_en, name_fr, meals_included, includes_weekends, price_rwf')
        .eq('is_active', true).order('price_rwf'),
      db.from('delivery_zones')
        .select('id, name, city, fee_rwf, delivery_areas(id, name, is_active)')
        .eq('is_active', true).order('city', { ascending: false }).order('fee_rwf'),
    ]);
    if (plans.error) throw plans.error;
    if (zones.error) throw zones.error;

    return json(200, {
      plans: plans.data,
      zones: zones.data.map(({ delivery_areas, ...zone }) => ({
        ...zone,
        areas: delivery_areas
          .filter((a) => a.is_active)
          .map(({ id, name }) => ({ id, name }))
          .sort((a, b) => a.name.localeCompare(b.name)),
      })),
    }, { 'cache-control': 'public, max-age=300' });
  },
});
