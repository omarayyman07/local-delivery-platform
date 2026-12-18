<div align="center">

# Local Business Delivery & Fulfillment Platform

**A zone-based delivery marketplace connecting Cairo's local restaurants and pharmacies with customers and riders, built database-first on SQL Server with a full Node.js web application on top.**

![SQL Server](https://img.shields.io/badge/SQL%20Server-CC2927?logo=microsoftsqlserver&logoColor=white)
![T-SQL](https://img.shields.io/badge/T--SQL-stored%20procedures-informational)
![Node.js](https://img.shields.io/badge/Node.js-339933?logo=nodedotjs&logoColor=white)
![Express](https://img.shields.io/badge/Express-000000?logo=express&logoColor=white)
![EJS](https://img.shields.io/badge/EJS-B4CA65?logo=ejs&logoColor=black)
![GSAP](https://img.shields.io/badge/GSAP-88CE02?logo=greensock&logoColor=black)

[Overview](#overview) •
[Architecture](#architecture) •
[Features](#features-by-role) •
[Engineering](#engineering-highlights) •
[Screenshots](#screenshots) •
[Team](#team)

</div>

> [!TIP]
> Every diagram in this README is a live Mermaid diagram. On GitHub, hover over a diagram and use the controls in its corner to **zoom, pan, or open it full screen**. Sections marked with ▸ expand when you click them.

---

## Overview

Developed by **Team 59** for **Databases I** at the German University in Cairo (Winter 2026), this platform models a real-world, multi-sided delivery marketplace. The city is organized into **delivery zones**, and the system serves four distinct user groups, each with its own workflows and permissions:

| Role | What they do |
| --- | --- |
| **Customers** | Discover local businesses, order, pay, and track deliveries |
| **Business partners** | Run their storefront: products, promotions, sales, and feedback |
| **Riders** | Pick up and deliver orders, and track their earnings |
| **Admins** | Govern the marketplace: approvals, moderation, fees, zones, and analytics |

### By the numbers

| | |
| :---: | --- |
| **25** | relational tables |
| **~70** | stored procedures, functions, and views |
| **4** | user roles, plus two admin scopes |
| **3** | milestones, from conceptual design to a production-style web app |

---

## Project roadmap

The project was delivered in three milestones, each building directly on the last.

```mermaid
flowchart LR
    m1["<b>Milestone 1</b><br/>EERD and<br/>relational schema"]
    m2["<b>Milestone 2</b><br/>SQL Server database<br/>25 tables, ~70 objects"]
    m3["<b>Milestone 3</b><br/>Web application<br/>Node.js, Express, EJS"]
    m1 --> m2 --> m3
```

| Milestone | Deliverable | Folder |
| :---: | --- | --- |
| 1 | EERD and relational schema | [`design/milestone1`](design/milestone1) |
| 2 | The database in SQL Server: 25 tables and about 70 stored procedures, functions, and views | [`database/milestone2`](database/milestone2) |
| 3 | A full website on top of the database (Node.js, Express, EJS) | [`website`](website) |

---

## Architecture

The application follows a **database-first architecture**: all business rules live in SQL Server as stored procedures, functions, and views. The web layer is deliberately thin. It authenticates the user, verifies ownership, calls the matching database object with typed parameters, and turns the result into a clear message.

```mermaid
flowchart TB
    subgraph users["Users"]
        direction LR
        cu(["Customer"])
        pa(["Partner"])
        ri(["Rider"])
        ad(["Admin"])
    end

    subgraph web["Web layer (Node.js + Express + EJS)"]
        direction TB
        auth["Role-based sessions"]
        own["Ownership checks"]
        dbcall["Typed, parameterized calls"]
        msg["Return code to<br/>actionable message"]
        auth --> own --> dbcall
    end

    subgraph db["SQL Server"]
        direction LR
        sp["Stored procedures"]
        fn["Functions"]
        vw["Views"]
        tb[("25 tables")]
        sp --> tb
        fn --> tb
        vw --> tb
    end

    users -- "HTTP" --> auth
    dbcall --> sp
    dbcall --> fn
    dbcall --> vw
    sp -- "return code" --> msg
    msg -- "rendered page" --> users
```

### Request lifecycle

Every form submission follows the **Post/Redirect/Get** pattern, so refreshing a page never re-submits an action, and every error tells the user exactly how to fix it.

```mermaid
sequenceDiagram
    autonumber
    actor U as User
    participant W as Express app
    participant D as SQL Server

    U->>W: POST form
    W->>W: Check session role
    W->>W: Check the user owns the resource
    W->>D: EXEC stored procedure (typed params)
    D-->>W: Return code
    W->>W: Map code to a helpful message
    W-->>U: Redirect
    U->>W: GET page
    W-->>U: Page with success or error message
```

---

## Features by role

```mermaid
flowchart LR
    P(("Platform"))

    P --> C["Customers"]
    C --> C1["Search businesses in zone"]
    C --> C2["Personalized recommendations"]
    C --> C3["Cart with exact live total"]
    C --> C4["Cash, card, or wallet"]
    C --> C5["Per-part tracking with ETA"]

    P --> B["Partners"]
    B --> B1["Register a business"]
    B --> B2["Products and promotions"]
    B --> B3["Sales and feedback"]

    P --> R["Riders"]
    R --> R1["Availability"]
    R --> R2["Pickup and delivery"]
    R --> R3["Earnings, ratings, history"]

    P --> A["Admins"]
    A --> A1["Business governance"]
    A --> A2["Vouchers, zones, fees"]
    A --> A3["Health dashboard and insights"]
```

<details>
<summary><b>▸ Customers</b></summary>

<br/>

- Search businesses in their zone and browse menus, with **"recommended for you"** products.
- A cart that shows the **exact total**: one delivery fee per business, plus the live voucher discount.
- Pay by **cash, card, or wallet**.
- **Track each part of an order** separately, with an estimated arrival time.
- Cancel with an automatic **wallet refund**, reorder in one step, rate the rider, and keep favorites.

```mermaid
flowchart LR
    s["Search zone"] --> b["Browse menu"] --> c["Cart<br/>fees + voucher"] --> p["Pay<br/>cash, card, wallet"] --> t["Track each part<br/>with ETA"]
    t --> r["Rate rider"]
    t --> ro["Reorder"]
    p -.-> x["Cancel"] -.-> w["Wallet refund"]
```

</details>

<details>
<summary><b>▸ Business partners</b></summary>

<br/>

- Register a business, which is then held for **admin approval**.
- Manage products and promotions.
- Review sales and customer feedback.

```mermaid
stateDiagram-v2
    direction LR
    [*] --> PendingApproval: partner registers
    PendingApproval --> Active: admin approves
    Active --> Suspended: admin suspends
    Suspended --> Active: admin reinstates
```

</details>

<details>
<summary><b>▸ Riders</b></summary>

<br/>

- Set their availability.
- Pick up and deliver orders.
- Review their earnings, ratings, and delivery history.

</details>

<details>
<summary><b>▸ Admins</b></summary>

<br/>

- Approve, suspend, and reinstate businesses, and blacklist customers.
- Issue vouchers and manage zones and delivery fees.
- A **platform health dashboard**, an **audit of order totals**, and zone, revenue, rider, and best-seller insights.
- **Scoped access:** Super Admins see the entire platform; Zone Admins see only their own zone.

```mermaid
flowchart TB
    sa["Super Admin"] --> all["All zones"]
    za["Zone Admin"] --> one["Own zone only"]
    all --> data[("Businesses, orders,<br/>riders, insights")]
    one --> data
```

</details>

---

## Engineering highlights

| Principle | Implementation |
| --- | --- |
| **Business logic in the database** | Every action calls a matching stored procedure, function, or view, so the rules are enforced in one place no matter which page triggers them. |
| **Actionable error handling** | Each database return code is mapped to a message that tells the user how to resolve the problem. |
| **SQL injection protection** | Every SQL parameter is explicitly typed and passed as a parameter, never concatenated into a query. |
| **Authorization** | Role-based sessions, plus a check on every page that the user actually owns the order, business, or record they are requesting. |
| **Safe form handling** | Post/Redirect/Get on every form, so reloading a page never repeats an action. |
| **Data integrity auditing** | An admin-facing audit of order totals to catch inconsistencies. |

---

## Design

The interface uses a dark **"Cairo by night"** theme, with animated gradients from **ShaderGradient**, smooth scrolling from **Lenis**, and motion from **GSAP**.

## Screenshots

<img width="1914" height="979" alt="Platform screenshot" src="https://github.com/user-attachments/assets/9b893733-bb27-45f6-a78f-9b06aab35cd6" />
<img width="1910" height="971" alt="Platform screenshot" src="https://github.com/user-attachments/assets/74c97583-d56e-44de-a2e4-1b79d898eb56" />

---

## Getting started

Setup instructions, demo accounts, and a full map of which page calls which database object are in [`website/README.md`](website/README.md).

> [!NOTE]
> The website runs on the database script provided by the course (its official Milestone 2 solution) and its seed data. These are not included in this repository. Our own helper objects are in [`website/sql/Team_59.sql`](website/sql/Team_59.sql).

<details>
<summary><b>▸ Milestone 2 files</b></summary>

<br/>

| File | Contents |
| --- | --- |
| `Team_59.sql` | The full submitted script. It creates the `LocalDeliveryMarketplace_Team_59` database. |
| `Student1_…` to `Student5_…` | The same objects, split by author. |

</details>

---

## Technology stack

| Layer | Technology |
| --- | --- |
| Database | Microsoft SQL Server, T-SQL (stored procedures, functions, views) |
| Backend | Node.js, Express |
| Views | EJS (server-side rendering) |
| Front-end motion | ShaderGradient, Lenis, GSAP |
| Design | EERD and relational schema |

---

## Team

| Member | Ownership |
| --- | --- |
| **Lina Yehia** | Accounts, admin, and governance |
| **Mohamed Wessam** | Partners and catalog |
| **Omar Ayman** | Shopping and ordering |
| **Ibrahim Elsaid** | Database, zones, and moderation |
| **Abdullah Hesham** | Riders, ratings, and monitoring |
