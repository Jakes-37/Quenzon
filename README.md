# Quezonlinks' ltd · Rwanda Kitchen

Chef-curated weekly and monthly meal subscriptions, delivered fresh across Kigali.

![Home page](screenshots/home.png)

## About

Quenzon Links is a meal subscription and delivery website for customers in Kigali. People choose a plan, subscribe, and receive portion-controlled lunches at their door with local Rwandan staples, balanced flavours and flexible pause-or-cancel terms.

The front end is live. A back end is **currently in development** to turn the site from a showcase into a full ordering and subscription platform.

![Subscription plans](screenshots/pricing.png)

## Subscription plans

| Plan | Meals | Price |
|---|---|---|
| Weekly Lite | 5 meals / week | 35,000 RWF |
| Executive Monthly | 20 meals / month | 130,000 RWF |
| Family & Office Flex | 40 meals / month | 250,000 RWF |

## Features

**Available now (front end)**
- Responsive marketing site: home, how it works, weekly meals, subscription plans, contact
- Plan comparison and sign-up calls to action
- Mobile Money payment instructions

**In development (back end)**
- Customer accounts and login
- Meals, plans, subscriptions and orders stored in a database
- Payment tracking, receipts and invoices (PDF)
- Subscription renewal reminders
- Role-based dashboards for partner restaurants, super admin, marketing manager and product manager
- Daily cooking lists sent to partner restaurants
- English and French
- Contact form and email notifications

## Tech stack

| Layer | Technology |
|---|---|
| Front end | HTML, CSS, JavaScript, Tailwind CSS |
| Back end (planned) | Node.js (JavaScript) on Netlify Functions |
| Database and auth (planned) | Supabase (PostgreSQL) |
| Scheduled jobs (planned) | GitHub Actions |
| Email (planned) | Brevo or Resend |
| Documents (planned) | PDFKit |
| Languages (planned) | i18next |
| Payments (under review) | Flutterwave, with manual Mobile Money confirmation as a fallback |
| Hosting | Netlify (migrating) |

The stack is chosen to start at near-zero cost, since the client's budget is small.

## Project structure

```
Quenzon/
├── index.html
├── css/
├── js/
├── screenshots/
└── README.md
```

> Update this tree to match the repository once the back end folders are added.

## Getting started

```bash
git clone https://github.com/Jakes-37/Quenzon.git
cd Quenzon
```

Open `index.html` in a browser, or serve the folder with any static server:

```bash
npx serve .
```

Back end setup instructions will be added when it is ready. Secrets such as API keys will live in environment variables and are never committed.

## Roadmap

- [x] Front end website
- [ ] Database design
- [ ] Authentication and roles
- [ ] Subscriptions and orders
- [ ] Payments
- [ ] Admin and restaurant dashboards
- [ ] Email notifications and PDF receipts
- [ ] English and French
- [ ] Move hosting to Netlify

## Live site

The web address is changing as part of the move to Netlify. The final link will be added here.

## Licence and ownership

All rights reserved. This project was built for a client, and ownership of the code will transfer to the client.

## Author

**Mulisa Israel Jakes**
LinkedIn: https://www.linkedin.com/in/mulisa-israel-jakes-6a92683a0/
