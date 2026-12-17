# Local Business Delivery & Fulfillment Platform

Team 59's project for **Databases I** at the German University in Cairo (Winter 2026).
It is a delivery marketplace for local restaurants and pharmacies in Cairo, organised by zone.
It has four kinds of users: customers, business partners, riders and admins.

| Milestone | What we built | Folder |
|---|---|---|
| 1 | EERD and relational schema | [`design/milestone1`](design/milestone1) |
| 2 | The database in SQL Server: 25 tables and about 70 stored procedures, functions and views | [`database/milestone2`](database/milestone2) |
| 3 | A website on top of the database (Node.js, Express, EJS) | [`website`](website) |

## The website (Milestone 3)

- **Customers:** search businesses in their zone and browse menus, with "recommended for you" products. The cart shows the exact total (one delivery fee per business, plus the live voucher discount). They pay by cash, card or wallet. Each part of an order can be followed with an estimated arrival time. Customers can also cancel with a wallet refund, reorder, rate the rider and keep favorites.
- **Partners:** register a business (it waits for admin approval), manage products and promotions, and see sales and feedback.
- **Riders:** set their availability, pick up and deliver orders, and see earnings, ratings and history.
- **Admins:** approve, suspend and reinstate businesses, blacklist customers, issue vouchers, and manage zones and fees. Admins also get a platform health dashboard, an audit of order totals, and zone, revenue, rider and best-seller insights. Super Admins see everything; Zone Admins see only their zone.

How it works:

- Every action calls the matching stored procedure, function or view, so the business rules live in the database.
- Each return code becomes a message that says how to fix the problem.
- All SQL parameters are typed.
- Sessions are role-based, and every page checks that the user owns what they ask for.
- Pages use Post/Redirect/Get.

The design is a dark "Cairo by night" theme built with ShaderGradient, Lenis and GSAP.
<img width="1914" height="979" alt="image" src="https://github.com/user-attachments/assets/9b893733-bb27-45f6-a78f-9b06aab35cd6" />
<img width="1910" height="971" alt="image" src="https://github.com/user-attachments/assets/74c97583-d56e-44de-a2e4-1b79d898eb56" />

Setup, demo accounts, and a map of which page calls which database object are in [`website/README.md`](website/README.md).

> **Note:** The course gave us the database script the website runs on (its official Milestone 2 solution) and its seed data. They are not included here. Our own helper objects are in [`website/sql/Team_59.sql`](website/sql/Team_59.sql).

## Milestone 2 files

- `Team_59.sql`: the full submitted script. It creates `LocalDeliveryMarketplace_Team_59`.
- `Student1_…` to `Student5_…`: the same objects, split by who wrote them.

## Team

- Lina Yehia: accounts, admin and governance
- Mohamed Wessam: partners and catalog
- Omar Ayman: shopping and ordering
- Ibrahim Elsaid: database, zones and moderation
- Abdullah Hesham: riders, ratings and monitoring
