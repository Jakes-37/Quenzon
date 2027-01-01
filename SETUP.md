# Back end setup

The API runs as Netlify Functions (Node.js) and talks to Supabase for the database and logins.

## 1. Environment variables

Add these in Netlify under **Site configuration > Environment variables**, and in a local `.env` file for development (copy `.env.example`). Never commit `.env`.

| Name | Where to find it in Supabase |
| --- | --- |
| `SUPABASE_URL` | Project Settings > API > Project URL |
| `SUPABASE_ANON_KEY` | The public key (`anon`, or `publishable` on newer projects) |
| `SUPABASE_SERVICE_ROLE_KEY` | The secret key (`service_role`, or `secret` on newer projects). **Server only.** |

## 2. Supabase settings

- **Authentication > Providers > Email:** keep email sign-in on. If "Confirm email" is on, new customers must click a link in their inbox before they can log in. Supabase's built-in email sender is limited to a few messages per hour, so before launch connect a real email provider (Authentication > SMTP settings).
- **Authentication > URL Configuration:** set the Site URL to your Netlify address (later, the real domain).

## 3. Create the first super admin (the CTO)

1. Sign up through the site or the API like any customer, using the CTO's email.
2. In the Supabase **SQL Editor**, run (replace the email):

```sql
update profiles set role = 'super_admin'
where id = (select id from auth.users where email = 'cto@example.com');
```

From then on, the super admin creates and manages all other team accounts through the API (restaurants, riders, managers).

## 4. Run locally

```bash
npm install
cp .env.example .env     # then fill in the three Supabase values
npm run dev              # opens http://localhost:8888
```

## 5. API reference

All paths are under your site address. Send and receive JSON. Logged-in requests send `Authorization: Bearer <access_token>`.

| Method and path | Who | What it does |
| --- | --- | --- |
| `POST /api/auth/signup` | Anyone | Create a customer account (email, password, full_name, phone, customer_status, dietary_preference, preferred_language) |
| `POST /api/auth/login` | Anyone | Log in with email and password. Returns a session and the profile |
| `POST /api/auth/refresh` | Anyone | Swap a refresh token for a new session |
| `GET /api/auth/me` | Logged in | The current user and profile |
| `PATCH /api/auth/me` | Logged in | Update name, phone, status, diet, language |
| `GET /api/catalog` | Anyone | Plans, plus delivery zones with their neighbourhoods and fees |
| `GET /api/meals` | Anyone | The menu. Options: `?diet=vegetarian` or `non_vegetarian`, `?lang=fr`. Sold-out meals are included with `is_available: false` |
| `GET /api/meals/:id` | Anyone | One meal |
| `POST /api/meals` | Staff | Add a meal |
| `PATCH /api/meals/:id` | Staff | Edit a meal or mark it sold out (`is_available`) |
| `DELETE /api/meals/:id` | Staff | Delete a meal that has never been ordered |
| `GET /api/restaurants` | Staff | List restaurants |
| `POST /api/restaurants` | Staff | Add a restaurant |
| `PATCH /api/restaurants/:id` | Staff | Edit a restaurant |
| `GET /api/admin/users` | Super admin | List accounts (`?role=`, `?limit=`, `?offset=`) |
| `POST /api/admin/users` | Super admin | Create a restaurant, rider, manager or super admin account |
| `PATCH /api/admin/users/:id` | Super admin | Change a role, restaurant, company or name |

**Staff** means marketing manager, product manager or super admin.

## 6. Quick test after deploying

```bash
curl -X POST https://YOUR-SITE.netlify.app/api/auth/signup \
  -H "content-type: application/json" \
  -d '{"email":"test@example.com","password":"Passw0rd!","full_name":"Test User","phone":"+250 788 123 456","customer_status":"employee","dietary_preference":"vegetarian"}'

curl https://YOUR-SITE.netlify.app/api/catalog
```
