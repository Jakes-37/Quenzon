# Quenzon Links

**A weekly and monthly meal subscription platform for Kigali.**

Quenzon Links delivers chef-prepared lunches, featuring local Rwandan staples and fusion dishes, to doorsteps across Kigali. It is built for busy professionals, students, companies, small teams and health-conscious people who want ready-to-eat meals without the hassle of cooking.

**Live site:** [quenzon.vercel.app](https://quenzon.vercel.app) *(temporary address, will be updated)*

> **Project status:** The customer-facing front end is live. The back end (accounts, subscriptions, payments and admin portals) is under development. Features marked *planned* below are not built yet.

---

## Screenshots

**Home page**

![Quenzon Links home page](docs/screenshots/home.png)

**Subscription pricing**

![Quenzon Links subscription pricing](docs/screenshots/pricing.png)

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
- [License](#license)
- [Author](#author)

---

## Features

### For customers

- Sign up and log in with email and password *(planned)*
- Choose a customer status (student, employee, small team or company) *(planned)*
- Browse the menu with photos, prices, ingredients and allergens
- Filter meals by vegetarian and non-vegetarian
- Pick the meals for each day of a plan *(planned)*
- Place one-off orders without a subscription *(planned)*
- Pause a subscription, skip a day or a week, or change meals *(planned)*
- Cancel a subscription *(planned)*
- Track order status *(planned)*
- View past orders and manage a profile *(planned)*
- Receive receipts and invoices *(planned)*
- Use the site in English or French *(planned)*
- Contact the team through a contact form *(planned)*

### For staff *(planned)*

- Manage the whole system from an admin dashboard
- Add and edit meals, and mark meals as sold out
- See and update orders
- Manage customers and companies
- View reports: daily orders, sales totals, most popular meals and active subscribers
- Give each partner restaurant a portal showing what to cook the next day

---

## Subscription plans

All plans include **lunch only**.

| Plan | Description |
| --- | --- |
| Daily | 1 lunch |
| 5-day week | 5 lunches, Monday to Friday |
| 7-day week | 7 lunches, every day of the week |
| 30-day month (weekdays only) | 22 weekday lunches |
| 30-day month | 30 lunches, including weekends |

Customers choose their own meals for the plan. Meals are delivered every day across Kigali and Bugesera. Current prices are shown on the live site.

---

## Business rules

- **Changes** (pause, skip, swap meals) must be made at least one day before delivery.
- **Cancellation** is allowed at any time, but the remaining balance is not refunded.
- **Renewals** are not automatic. When a plan ends, the customer is asked to pay again.
- **Paused or skipped days** are not made up; those meals are lost.
- **Delivery area:** all of Kigali and Bugesera. Kigali is split into four zones with fees from 1,200 to 2,500 RWF, and Bugesera into four zones from 500 to 2,500 RWF. For subscriptions, the zone fee is charged for every delivery in the plan and added to the plan price.
- **Cancelling:** one-off orders can be cancelled up to 30 minutes before the chosen delivery time.
- **Company invoices:** companies receive one invoice per month.
- **Delivery time:** subscription meals arrive between 11:40 and 12:30. One-off customers choose a time.
- **Order status:** every stage shows as *pending* until the order is *delivered*.
- **Meals** cannot be customised (no ingredient swaps or portion choices).
- **Payments:** MTN Mobile Money, Airtel Money and cards.

---

## User roles

| Role | Access |
| --- | --- |
| Customer | Own profile, subscriptions, orders, receipts |
| Company account | One login, managed by the employee the company chose, who places the orders |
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
├── docs/
│   └── screenshots/   # Images used in this README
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

Create a `.env` file in the project root. **Never commit it to GitHub.** This repository is public, so keep all keys and secrets out of the code.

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
- [ ] Payments and renewal reminders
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

## License

All rights reserved. This project was built for Quezonlinks' Ltd, who will own the code after handover. Please contact the author before reusing any part of it.

---

## Author

Built by **Mulisa Israel Jakes**

[LinkedIn](https://www.linkedin.com/in/mulisa-israel-jakes-6a92683a0)
