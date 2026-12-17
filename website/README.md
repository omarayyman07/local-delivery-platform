# Team 59 — Local Delivery (Databases I, Milestone 3)

A website for the *Local Business Delivery and Fulfillment Management System*, built with
**Node.js + Express** (pages rendered on the server with EJS). It connects to the given
Milestone 2 database on SQL Server. Every action calls the matching Milestone 2 procedure,
function or view; the website does not re-implement any business logic.

## Run it

1. **Database** (SQL Server Management Studio), in this order:
   1. the given script `MS3_Database_Solution.sql` (creates `LocalDeliveryMarketplace_Team_00`)
   2. the given `seed_data.sql`
   3. our helpers: `sql/Team_59.sql`
2. **Website** — needs [Node.js](https://nodejs.org) 18 or newer, and an ODBC driver for SQL Server
   (installed with SQL Server / SSMS; otherwise "ODBC Driver 18 for SQL Server"):
   ```
   npm install --omit=dev
   npm start
   ```
   Open <http://localhost:3000>. The browser files in `public/` are already built, so the
   design libraries are not needed to run the site (`--omit=dev` skips them). To change the
   design scripts in `src/`, run `npm install` and then `npm run build`.

By default the website uses `(localdb)\MSSQLLocalDB` with Windows authentication. For another
SQL Server, set environment variables before `npm start`, for example in PowerShell:

```
$env:DB_SERVER = "localhost\SQLEXPRESS"      # or "localhost"
$env:DB_USER = "sa"; $env:DB_PASSWORD = "..."  # only for SQL Server logins
$env:PORT = "3000"
```

## Accounts from the seed data

| Type | Username | Password |
|---|---|---|
| Super Admin | `mona.hassan` | `Pass@001` |
| Zone Admin (Maadi) | `karim.adel` | `Pass@002` |
| Partner | `tarek.fouad` | `Pass@004` |
| Rider | `ali.ibrahim` | `Pass@012` |
| Customer | `ahmed.salem` | `Pass@017` |

## What calls what

| Page | Milestone 2 objects used |
|---|---|
| Start, login, register | `*LoginValidation`, `Customer_Register`, `Partner_Register`, `Rider_Register`, `h_GetUserId` |
| Change password (all users) | `Change_Password` |
| Admin dashboard | `Platform_Health_Snapshot`, `Reconcile_Order_Totals`, `h_AdminProfile` |
| Business approvals | `PendingBusinessApprovals`, `Approve_Business`, `Reject_Business` |
| Businesses | `allBusinessProfiles`, `Suspend_Business`, `Reinstate_Business`, `h_SuspendedBusinesses` |
| Admins (Super Admin) | `Create_Admin`, `Assign_Admin_Zone`, `h_AdminList`, `h_ZoneList` |
| Vouchers | `Issue_Voucher`, `ActiveVouchers`, `h_CustomerList` |
| Customers & blacklist | `Blacklist_Customer`, `Lift_Customer_Blacklist`, `h_BlacklistedCustomers` |
| Zones & fees | `Create_Zone`, `Update_Zone_Fee`, `h_ZoneList`, `BusinessesPerZone` |
| Zone comparison | `BusinessesPerZone`, `ZoneDeliveryPerformance`, `ZoneOrderReport` |
| Revenue of a day | `Daily_Revenue_Report`, `h_OrderDays`* |
| Riders | `TopRiders`, `RiderPerformanceSummary` |
| Market | `TopSellingProducts`, `BusinessRatingsSummary` |
| Partner: my business | `Register_Business`, `Update_Business_Info`, `h_MyBusiness`, `h_BusinessPhones` |
| Partner: my products | `Upsert_Product`, `Toggle_Product_Status`, `Set_Product_Promotion`, `h_MyProducts` |
| Partner: performance | `BusinessSalesReport`, `BusinessFeedbackOverview` |
| Rider: my deliveries | `h_RiderProfile`, `Set_Rider_Availability`, `My_Active_Deliveries`, `Mark_Picked_Up`, `Mark_Delivered` |
| Rider: my performance | `My_Earnings`, `My_Rating_Summary`, `My_Delivery_History`, `ZoneDeliveryPerformance` |
| Customer home | `h_CustomerProfile`, `Recommended_Products`, `My_Order_History`, `h_MyVouchers` |
| Addresses & cards | `Add_Customer_Address`, `Update_Delete_Customer_Address`, `Change_Active_Address`, `Add_Card`, `h_MyAddresses`, `h_MyCards` |
| Browse & business page | `Search_Platform`, `Nearby_Businesses_By_Category`, `BusinessRatingsSummary`, `h_BusinessDetails`, `h_BusinessProducts`, `h_ProductCategories`* |
| Cart & checkout | `Create_Cart`, `Add_To_Cart`, `Remove_From_Cart`, `Calculate_Voucher_Discount`, `Checkout_Cart`, `h_MyActiveCart`, `h_CartItems`, `h_MyCards`, `h_MyVouchers` |
| My orders | `My_Order_History`, `h_OrderSubOrders`, `ZoneDeliveryPerformance`, `Cancel_Order`, `Reorder`, `Submit_Feedback`, `Rate_Rider` |
| Favorites | `Toggle_Favorite`, `My_Favorites`, `Recommended_Products`, `h_MyFavoriteBusinesses`* |

\* our own read-only helpers in `sql/Team_59.sql` (also `h_UserName` for the partner's name).

### Estimated arrival (My orders)
Worked out from data the database already has (`lib/eta.js`):
a part that is picked up arrives after the zone's real average delivery time
(`ZoneDeliveryPerformance.avg_tracking_time`); a part that is not picked up yet arrives at the
later of *order time + the business's `expected_delivery_time`* and *now + the zone's average*.

## Design

"Cairo by night" — a dark, easy-on-the-eyes delivery app with a living night-sky gradient. Full
direction in [`docs/design.md`](docs/design.md).

- **ShaderGradient** (ruucm/shadergradient, MIT): the moving gradient on the start page, login and
  registration, the home-page bands, and a slow ambient layer behind every signed-in page. Without WebGL
  a CSS gradient shows instead.
- **Lenis** (darkroom.engineering, MIT) smooth scrolling; **GSAP** (SplitText, ScrollTrigger) for the
  headline reveals, content rising into view, counters, growing bars, the sliding menu highlight, tilt,
  the scroll-drawn delivery route, the marquee, parallax and the confetti when an order is placed.
- Page-to-page View Transitions, toasts with a timer, field errors on blur, confirmations that name the
  record. Motion is off for people who ask their system for reduced motion.
- Fonts: Bricolage Grotesque and Figtree (OFL), served locally — no internet needed.

## Project layout

```
app.js            Express setup, sessions, error pages
config.js         port and database settings (environment variables)
db.js             typed parameters, procedure calls and queries
lib/messages.js   return code -> message shown to the user (Table 3.1)
lib/http.js       form checks before calling the database, flash messages
lib/auth.js       pages of a user type open only for that user type
lib/eta.js        estimated arrival of orders
routes/           public, admin, partner, rider, customer
views/            EJS pages
public/           stylesheet, fonts and the built browser scripts (app.js, gradient.js)
src/              sources of the browser scripts (built by build.js with esbuild)
docs/design.md    the design direction
sql/Team_59.sql   our helper views and functions
```
