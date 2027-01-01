export const CUSTOMER_STATUSES = ['student', 'employee', 'small_team', 'company'];
export const DIETS = ['vegetarian', 'non_vegetarian'];
export const LANGUAGES = ['en', 'fr'];
export const STAFF_ROLES = ['marketing_manager', 'product_manager', 'super_admin'];
export const TEAM_ROLES = ['restaurant', 'rider', ...STAFF_ROLES];
export const ALL_ROLES = ['customer', ...TEAM_ROLES];

const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const PHONE = /^\+?[0-9][0-9 ]{7,15}$/;

export const isUuid = (v) => typeof v === 'string' && UUID.test(v);

function check(v, r) {
  switch (r.type) {
    case 'string': {
      if (typeof v !== 'string') return { error: 'Must be text' };
      const s = v.trim();
      if (r.min && s.length < r.min) return { error: `Must be at least ${r.min} characters` };
      if (r.max && s.length > r.max) return { error: `Must be at most ${r.max} characters` };
      return { value: s };
    }
    case 'password': {
      if (typeof v !== 'string') return { error: 'Must be text' };
      if (v.length < 8) return { error: 'Must be at least 8 characters' };
      if (v.length > 72) return { error: 'Must be at most 72 characters' };
      return { value: v };
    }
    case 'email': {
      const s = typeof v === 'string' ? v.trim().toLowerCase() : '';
      return s.length <= 254 && EMAIL.test(s) ? { value: s } : { error: 'Enter a valid email address' };
    }
    case 'phone': {
      const s = typeof v === 'string' ? v.trim() : '';
      return PHONE.test(s) ? { value: s.replace(/ /g, '') } : { error: 'Enter a valid phone number, for example +250 788 123 456' };
    }
    case 'enum':
      return r.values.includes(v) ? { value: v } : { error: `Must be one of: ${r.values.join(', ')}` };
    case 'int':
      if (!Number.isInteger(v)) return { error: 'Must be a whole number' };
      if (r.min !== undefined && v < r.min) return { error: `Must be at least ${r.min}` };
      if (r.max !== undefined && v > r.max) return { error: `Must be at most ${r.max}` };
      return { value: v };
    case 'bool':
      return typeof v === 'boolean' ? { value: v } : { error: 'Must be true or false' };
    case 'uuid':
      return isUuid(v) ? { value: v } : { error: 'Must be a valid id' };
    case 'url': {
      try {
        const u = new URL(v);
        if (u.protocol !== 'https:' || v.length > 500) throw new Error();
        return { value: v };
      } catch {
        return { error: 'Must be a valid https link' };
      }
    }
    case 'stringArray': {
      if (!Array.isArray(v) || v.length > (r.maxItems ?? 40)) return { error: `Must be a list of up to ${r.maxItems ?? 40} items` };
      const items = [];
      for (const x of v) {
        if (typeof x !== 'string' || !x.trim() || x.trim().length > (r.itemMax ?? 80)) return { error: 'Each item must be short text' };
        items.push(x.trim());
      }
      return { value: items };
    }
    default:
      return { error: 'Unsupported rule' };
  }
}

// rules: { field: { type, required, nullable, default, ... } }
// partial = true is for updates: only the fields that were sent are checked.
export function validate(input, rules, { partial = false } = {}) {
  if (typeof input !== 'object' || input === null || Array.isArray(input)) {
    return { data: {}, errors: { _: 'Send a JSON object' } };
  }
  const data = {};
  const errors = {};
  for (const [field, rule] of Object.entries(rules)) {
    const v = input[field];
    if (v === null && rule.nullable && field in input) {
      data[field] = null;
      continue;
    }
    if (v === undefined || v === null || v === '') {
      if (rule.default !== undefined && !partial) data[field] = rule.default;
      else if (rule.required && !partial) errors[field] = 'This field is required';
      continue;
    }
    const res = check(v, rule);
    if (res.error) errors[field] = res.error;
    else data[field] = res.value;
  }
  return { data, errors: Object.keys(errors).length ? errors : null };
}
