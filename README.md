#  Qofti
<p align="center">
  <img src="docs/screenshots/logo.jpeg" width="200" alt="Qofti logo" />
</p>
A mobile app for delivering **fresh fruits and vegetables** in Jedaida, Tunisia.
Payment is cash on delivery.

🎬 **Demo:** [Watch the trailer on YouTube](https://www.youtube.com/watch?v=1ynRowypDC4)

## Project structure

| Folder | Description | Tech |
|---|---|---|
| `qofti_front` | Customer mobile app | Flutter |
| `qofti_back` | REST API | Node.js, Express, PostgreSQL |
| `qofti_admin` | Web admin panel | React, TypeScript, Vite |

## Features

**Customer app**
- Product catalog, search, categories, product details
- Cart and promo codes
- Phone login  
- Multiple saved addresses (Home, Work, Other), each pinned on a map and restricted to the delivery zone
- Ordering with a delivery time slot (morning, afternoon, evening), order tracking and history
- Ratings and reviews on delivered orders

**Admin panel**
- Order management and status updates, with a map link to the customer's location
- **New-order alerts:** sound, browser notification (click to open the order) and a pending counter in the tab title
- Product and stock management, including image upload from your computer and low-stock alerts
- Promo code management and customer reviews

**Security**
- Prices, stock and promo discounts are always calculated server-side
- Delivery zone is validated server-side
- JWT authentication, with rate limiting on OTP and admin login attempts

## Prerequisites
- Node.js 20+
- Docker (for PostgreSQL)
- Flutter 3.x

## Getting started

### 1. API
```bash
cd qofti_back
cp .env.example .env     # then fill in the values
docker compose up -d
npm install
npm run dev              # http://localhost:3000
```

Set up the database (PowerShell):
```powershell
Get-Content schema.sql | docker exec -i qofti-db psql -U qofti -d qofti
Get-ChildItem migrations\*.sql | Sort-Object Name | ForEach-Object {
  Get-Content -LiteralPath $_.FullName | docker exec -i qofti-db psql -U qofti -d qofti
}
```

Main `.env` variables: `DATABASE_URL`, `JWT_SECRET`, `ADMIN_PASSWORD`, `PORT`.

### 2. Admin panel
```bash
cd qofti_admin
npm install
npm run dev              # http://localhost:5173
```
Log in with the `ADMIN_PASSWORD` from your `.env`. Allow browser notifications and keep the tab open to receive new-order alerts.

### 3. Mobile app
```bash
cd qofti_front
flutter pub get
flutter run -d chrome
```

## Screenshots

### Mobile app
<p align="center">
  <img src="docs/screenshots/home.jpeg" width="190" alt="Home" />
  <img src="docs/screenshots/products.jpeg" width="190" alt="Products" />
  <img src="docs/screenshots/panier.jpeg" width="190" alt="Cart" />
</p>
<p align="center">
  <img src="docs/screenshots/map.jpeg" width="190" alt="Delivery location" />
  <img src="docs/screenshots/orders.jpeg" width="190" alt="Order tracking" />
</p>

### Admin panel
<p align="center">
  <img src="docs/screenshots/dashboard.png" width="420" alt="Dashboard" />
  <img src="docs/screenshots/commands.png" width="420" alt="Orders" />
</p>
<p align="center">
  <img src="docs/screenshots/product.png" width="420" alt="Products and stock" />
  <img src="docs/screenshots/codes.png" width="420" alt="Promo codes" />
</p>

## Roadmap
- Push notifications for customers (Firebase)
- Clients and Drivers pages in the admin panel
- One-tap reorder
- Production deployment (HTTPS, persistent storage for images)

## Author
Built by **Aouini Alee**.