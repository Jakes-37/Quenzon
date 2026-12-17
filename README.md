# Quenzon

**A weekly and monthly meal subscription platform for Kigali.**

Quenzon delivers chef-prepared lunches, featuring local Rwandan staples and fusion dishes, to doorsteps across Kigali. It is built for busy professionals, students, companies, small teams and health-conscious people who want ready-to-eat meals without the hassle of cooking.

**Live site:** [quenzon.vercel.app](https://quenzon.vercel.app)

> **Project status:** The customer-facing front end is live. The back end (accounts, subscriptions, payments and admin portals) is under development. Features marked *planned* below are not built yet.

---

## Table of contents

- [Features](#features)
- [Subscription plans](#subscription-plans)
- [Business rules](#business-rules)
- [User roles](#user-roles)
- [Tech stack](#tech-stack)
- [Project structure](#project-structure)
- [Getting started](#getting-started)
- [Environment variables](#environment-variables)
- [Roadmap](#roadmap)
- [Contributing](#contributing)
- [Author](#author)

---

## Features

### For customers

- Sign up and log in with email and password
- Choose a customer status (student, employee, small team or company), which is verified
- Browse the menu with photos, prices, ingredients and allergens
- Filter meals by vegetarian and non-vegetarian
- Pick the meals for each day of a plan
- Place one-off orders without a subscription
- Pause a subscription, skip a day or a week, or change meals
- Cancel a subscription
- Track order status
- View past orders and manage a profile
- Receive receipts and invoices
- Use the site in English or French
- Contact the team through a contact form

### For staff *(planned)*

- Manage the whole system from an admin dashboard
- Add and edit meals, and mark meals as sold out
- See and update orders
- Manage customers and verify their status
- View reports: daily orders, sales totals, most popular meals and active subscribers
- Give each partner restaurant a portal showing what to cook the next day

---

## Subscription plans

All plans include **lunch only**.

| Plan | Description |
| --- | --- |
| Daily | A single day's lunch |
| 5-day week | Monday to Friday |
| 7-day week | Every day of the week |
| 30-day month (weekdays only) | 30 days, excluding weekends |
| 30-day month | 30 days, including weekends |

Customers choose their own meals for the plan. Meals are delivered every day.

---

## Business rules

- **Changes** (pause, skip, swap meals) must be made at least one day before delivery.
- **Cancellation** is allowed at any time, but the remaining balance is not refunded.
- **Renewals** are charged automatically at the end of each billing period.
- **Delivery fees** depend on the delivery area.
- **Order status:** every stage shows as *pending* until the order is *delivered*.
- **Meals** cannot be customised (no ingredient swaps or portion choices).
- **Payments:** MTN Mobile Money, Airtel Money and cards.

---

## User roles

| Role | Access |
| --- | --- |
| Customer | Own profile, subscriptions, orders, receipts |
| Partner restaurant | Portal showing the meals to cook for the next day |
| Marketing manager | Admin access to the areas they manage |
| Product manager | Admin access to the areas they manage |
| Super admin | Full control of the whole system |

---

## Tech stack

**Current (front end)**

- HTML5, CSS3, JavaScript
- Tailwind CSS

**Planned (back end)**

| Area | Tool |
| --- | --- |
| Server | Node.js (JavaScript) |
| Database and authentication | Supabase (PostgreSQL) |
| Hosting | Netlify |
| Payments | Flutterwave (MTN MoMo, Airtel Money, cards) |
| Email and receipts | Brevo or Resend, PDF receipts with PDFKit |
| Scheduled jobs | GitHub Actions |
| Languages (English and French) | i18next |

The stack is chosen to keep running costs low.

---

## Project structure

> This is the planned layout and may change as the back end is built.

```
quenzon/
├── public/            # Static front end (HTML, CSS, JS, images)
├── functions/         # Back end API functions
│   ├── auth/
│   ├── meals/
│   ├── subscriptions/
│   ├── orders/
│   └── payments/
├── admin/             # Admin and restaurant portals
├── database/          # SQL schema and migrations
├── locales/           # English and French translations
├── .env.example       # Example environment variables
└── README.md
```

---

## Getting started

### Prerequisites

- [Node.js](https://nodejs.org/) (LTS version)
- A [Supabase](https://supabase.com/) project
- A [Flutterwave](https://flutterwave.com/) account (for payments)

### Run the project locally

```bash
# 1. Clone the repository
git clone https://github.com/<your-username>/quenzon.git
cd quenzon

# 2. Install dependencies
npm install

# 3. Create your environment file
cp .env.example .env
# then fill in the values (see below)

# 4. Start the development server
npm run dev
```

To view only the current front end, open `public/index.html` in a browser.

---

## Environment variables

Create a `.env` file in the project root. **Never commit it to GitHub.**

```env
SITE_URL=http://localhost:3000

SUPABASE_URL=
SUPABASE_ANON_KEY=
SUPABASE_SERVICE_ROLE_KEY=

FLUTTERWAVE_PUBLIC_KEY=
FLUTTERWAVE_SECRET_KEY=
FLUTTERWAVE_WEBHOOK_HASH=

EMAIL_API_KEY=
```

---

## Roadmap

- [x] Customer-facing website (HTML, CSS, JavaScript)
- [ ] Database design
- [ ] Customer sign-up, login and profiles
- [ ] Menu and meal management
- [ ] Subscriptions (pause, skip, change, cancel)
- [ ] One-off orders and order tracking
- [ ] Payments and automatic renewals
- [ ] Receipts and invoices
- [ ] Admin dashboard and reports
- [ ] Partner restaurant portal
- [ ] Email notifications and contact form
- [ ] English and French support
- [ ] Launch

---

## Contributing

Contributions and suggestions are welcome.

1. Fork the repository
2. Create a branch: `git checkout -b feature/your-feature`
3. Commit your changes: `git commit -m "Add your feature"`
4. Push the branch: `git push origin feature/your-feature`
5. Open a pull request

---

## Author

Built by **Mulisa Israel Jakes** for Quenzo, Kigali, Rwanda.

---

## License

All rights reserved. This project was built for a client; please contact the author before reusing any part of it.
