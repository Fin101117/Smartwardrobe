# SmartWardrobe — Complete System (Frontend + Backend)

A Web-Based Smart Wardrobe System that can be deployed to real users.
Users register, build a digital closet, track each item's live status
(Clean / Worn / In Laundry / Unavailable), and get outfit ideas built
**only from items that are Clean and available**, ranked by occasion,
preferences and how long each item has gone unworn (SDG 12).

**This folder is the whole system**: the website pages (the frontend built
for this project — Home, Dashboard, My Closet, Style This Item, Saved Outfits,
Insights, Preferences, Register, Log in) already wired to the PHP API. The pages call
the server for everything; nothing is stored in the browser any more.
A new account is given the 6 starter items as examples to keep, edit or
delete. (`~/workspace/smartwardrobe/` keeps the earlier front-end-only
version untouched, and `smartwardrobe-website/` is the original backup.)

## How the system matches the architecture diagram

| Architecture layer | In this project |
|---|---|
| Presentation Layer (Frontend) | The project pages at the root of this folder + `js/api.js` (API client) and `js/store.js` (shared helpers) |
| Application Layer (Backend) | `api/` — PHP. Business logic: accounts, closet, recommendation engine, feedback, insights |
| Database Layer | MySQL — `sql/schema.sql` (the Chapter 4 design: user, preference, clothing_item, outfit, outfit_item, feedback) |
| Security Layer | bcrypt password hashing, PDO prepared statements, per-user data isolation, CSRF tokens, HTTP-only session cookies, validated photo uploads, generic login errors |
| Notifications | In-app alerts (underused items, laundry reminders) via `/api/notifications`; optional welcome email via `mail()` |
| Analytics Module | `/api/dashboard`, shown on `dashboard.html` — totals, status/category breakdown, underused count, outfits built, feedback counts, notifications |

## Run it locally (5 minutes, no database server needed)

```bash
php tools/setup.php                        # creates a local SQLite test database
SW_DB_DRIVER=sqlite SW_APP_ENV=dev php -S localhost:8000 -t . tools/router.php
```

Open `http://localhost:8000/` — the full website, working against the API.
(`http://localhost:8000/api/` should answer
`{"ok":true,"service":"SmartWardrobe API","version":"1.0"}`.)
Register an account and the starter wardrobe is created for you.
This SQLite mode is only for testing on your machine. The live site uses MySQL.

**With XAMPP instead:** copy this folder into `htdocs`, start Apache + MySQL,
import `sql/schema.sql` in phpMyAdmin (http://localhost/phpmyadmin), then copy
`api/config.sample.php` to `api/config.local.php` and set your MySQL password if
you have one.

## Deploy to real users (shared PHP + MySQL hosting)

Works on typical student-friendly hosts (e.g. InfinityFree free tier, Hostinger,
or any host with PHP 8+ and MySQL):

1. **Create a database** in the host's control panel and note the database name,
   username, password and host (often `localhost`, sometimes a special host).
2. **Import the schema**: open phpMyAdmin for that database and import
   `sql/schema.sql`.
3. **Upload the files** (everything in this folder) into `public_html` (or your
   domain's root) using the host's file manager or FTP. The pages, `api/`,
   `css/`, `js/` and `uploads/` all go in together, exactly as they are here —
   the pages are already wired to the API.
4. **Configure**: copy `api/config.sample.php` to `api/config.local.php` and fill
   in the database details from step 1. Keep `app_env` as `production`.
5. **Make `uploads/` writable** (permissions 775) so photo uploads work.
6. **Test like a user**: register a real account, add clothes, change a status,
   build an outfit, log out and back in. Then ask a friend to register — their
   closet must contain only their own starter items, never yours.

### Production checklist

- [ ] Site served over **HTTPS** (free Let's Encrypt certificate in most panels)
- [ ] `api/config.local.php` contains the real credentials and is **not** shared
- [ ] `app_env` = `production` (hides error details from visitors)
- [ ] `uploads/` writable, and its `.htaccess` still present (blocks code uploads)

## API summary

All endpoints return JSON. State-changing calls need a login session + CSRF
token (handled automatically by `api.js`).

| Method | Endpoint | Purpose |
|---|---|---|
| GET | `/api/auth/csrf` | Get a CSRF token |
| POST | `/api/auth/register` | Create account (name, email, password 8+, confirm) |
| POST | `/api/auth/login` | Log in (generic error on failure) |
| POST | `/api/auth/logout` | Log out |
| GET | `/api/auth/me` | Current user |
| GET | `/api/items?q=&status=&category=` | My items + status counts |
| POST | `/api/items` | Add item |
| GET / PUT / DELETE | `/api/items/{id}` | View / edit / delete item |
| PUT | `/api/items/{id}/status` | Change status (Worn records today's date) |
| GET / PUT | `/api/preferences` | Preferences + voluntary fit profile |
| POST | `/api/recommend` | Build an outfit (Clean items only, scored) |
| POST | `/api/feedback` | Record like / reject / save for an outfit |
| GET | `/api/outfits?type=` | Saved outfits + feedback history |
| DELETE | `/api/outfits/history` | Clear history |
| GET | `/api/insights` | Underused items, available now, wear history |
| GET | `/api/dashboard` | Analytics summary for the Dashboard page |
| GET | `/api/notifications` | In-app alerts |
| POST | `/api/notifications/read` | Mark alerts read |
| POST | `/api/upload` | Upload a clothing photo (JPG/PNG/WebP, ≤ 5 MB) |
| GET | `/api/config` | Public configuration: categories, occasions + style mapping (administrator-maintained) |
| GET | `/api/admin/reports` | Administrator: system-wide totals + recent accounts (UC14) |
| GET | `/api/admin/users` | Administrator: all accounts with item/outfit counts (UC11) |
| PUT | `/api/admin/users/{id}/status` | Administrator: deactivate / reactivate an account (UC11) |
| DELETE | `/api/admin/users/{id}` | Administrator: delete an account and its data (UC11) |
| GET / PUT | `/api/admin/settings` | Administrator: categories, occasions + mapping, matching rules (UC12 + UC13) |

## Administrator section (Chapter 4, UC11–UC14)

The system has two actors. Normal users register and manage their own
wardrobe. An **administrator** manages the system itself from `admin.html`:

- **UC11 — User accounts:** view every account; deactivate (the account can
  no longer sign in, its wardrobe is kept), reactivate, or delete (account
  and all its data removed). An administrator cannot deactivate or delete
  their own account, and the system always keeps at least one active
  administrator. Administrators never see passwords (stored bcrypt-hashed)
  and cannot open a user's personal wardrobe.
- **UC12 — Categories and occasions:** edit the category list and the
  occasions, including which styles suit each occasion. Pages build their
  category/occasion choices from these values, so changes appear in My
  Closet and Style This Item immediately. Top, Bottom and Shoes are always
  required — outfits are built from them.
- **UC13 — Matching rules:** the recommendation engine reads its points
  (occasion, underused, preference, liked, rejected penalty) and the
  underused threshold in days from these settings instead of fixed code
  values. Defaults are the designed ones: +2 / 30 days / +1 / +1 / +1 / −1.
- **UC14 — System reports:** totals for users, items, outfits, feedback and
  notifications, plus the most recent accounts.

Settings live in the `system_setting` table; until an administrator saves a
value, the built-in defaults apply.

**Creating the first administrator.** There is deliberately no sign-up path
to an admin account — public registration always creates a normal user. The
system owner creates (or promotes) the administrator from the command line:

```bash
# Local (SQLite):  SW_DB_DRIVER=sqlite php tools/create_admin.php "Admin Name" admin@example.com a-strong-password
# Hosted (MySQL):  php tools/create_admin.php "Admin Name" admin@example.com a-strong-password
```

On a shared host without shell access, the equivalent is one SQL update in
phpMyAdmin after registering the account normally:
`UPDATE user SET role = 'admin' WHERE email = 'admin@example.com';`

An administrator signs in on the normal Log in page and is taken straight to
`admin.html`; the Admin link also appears in the menu for admin accounts
only.

## Recommendation rules (Chapter 4 §4.2.1)

1. The starting item must be Clean, otherwise no outfit is built and the reason
   is explained.
2. Only Clean items are candidates; items on the user's avoid list are excluded.
3. Candidates are scored: **+2** style suits the occasion, **+1** not worn for
   30+ days (encourages reuse — SDG 12), **+1** each for preferred style, fit
   and colour. Every piece is returned with its reasons, and every excluded item
   is listed with its reason. These point values and the 30-day threshold are
   the administrator-maintained matching rules (UC13) — the figures shown are
   the defaults.
4. Feedback learning: **+1** when an item's colour or style matches an outfit
   the user has liked, **−1** for an item that appeared in an outfit the user
   rejected. (This is the learning the proposal describes — likes and rejects
   genuinely change later rankings.)
