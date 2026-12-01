# How the frontend talks to the API

The pages in this folder are **already wired** — this document explains the
wiring so it can be explained in a viva and safely changed later.

Every page loads two scripts:

```html
<script src="js/api.js"></script>    <!-- SmartWardrobeAPI: all server calls -->
<script src="js/store.js"></script>  <!-- shared constants, header, auth guard -->
```

`js/api.js` handles the login session cookie and the CSRF token automatically
(it refreshes the token and retries once if it goes stale, e.g. after logout).
All methods return promises; failures reject with an `Error` whose message is
safe to show the user.

`js/store.js` holds no wardrobe data any more — only the status list
(`Clean / Worn / In Laundry / Unavailable`), the header/menu rendering, the
"Style This Item" hand-off between pages (sessionStorage, interface state
only), and the starter wardrobe that is added to a new account.

## Page by page

| Page | What it calls |
|---|---|
| Home (`index.html`) | `me()` (optional — page is public), `listItems()`, `recommend({ occasion: "Casual outing" })`, `feedback(ids, occasion, "like" / "reject")` |
| Dashboard | `dashboard()` (analytics), `notifications()` + `markNotificationsRead()`, `listItems()` for the header pill |
| Administrator (`admin.html`) | `adminReports()`, `adminUsers()`, `adminSetUserStatus()`, `adminDeleteUser()`, `adminGetSettings()`, `adminSaveSettings()` — every page also calls `config()` via `store.js` so category/occasion choices follow the administrator's settings; admins are redirected here after login |
| Register | `register(...)` then seeds the 6 starter items with real `last_worn_date`s |
| Log in | `me()` for the "already logged in" box, `login(email, password, remember)` |
| My Closet | `listItems()`, `addItem()`, `updateItem()` (Edit button reuses the add form), `setItemStatus()`, `deleteItem()`, `uploadPhoto()` before saving an item with a photo, "Reset starter wardrobe" = delete all + re-seed |
| Style This Item | `listItems()` for the picker, `recommend({ item_id, occasion, rotation })`, `feedback(...)`, `listOutfits("all")` for the recent list |
| Saved Outfits | `listOutfits("all")` + client-side filter, `clearHistory()` |
| Insights | `insights()` + `listItems()` for the totals row |
| Preferences | `getPreferences()` / `savePreferences()` (snake_case fields, e.g. `preferred_colours`, `avoid_items`), `listItems()` for the colour and avoid options |

Pages that need an account call `swRequireLogin()` on load, which redirects
to `login.html` when there is no session. Home is the exception — it renders
a log-in prompt instead.

## Data shapes

Item (from the API):

```js
{ item_id, user_id, name, category, colour, swatch, fit, style,
  status,            // Clean | Worn | In Laundry | Unavailable
  last_worn_date,    // "2026-11-10" or null
  days_since_worn,   // computed by the server — always real elapsed days
  underused,         // days_since_worn >= 30
  photo,             // "uploads/u1_ab12cd.jpg" or ""
  created_at }
```

Recommendation response:

```js
{ ok: true,
  outfit: { occasion, pieces: [ { item, score, reasons: [...] } ] } | null,
  message,           // present when outfit is null (item not Clean, or no
                     // complete outfit can be built) — show it to the user
  excluded: [ { name, reason } ] }  // reason = status, or "On your avoid list"
```

Feedback types are `like`, `reject`, `save` on the API; the pages display
them as liked / rejected / saved. Feedback is not just stored: the engine
reads it on every recommendation — colours/styles from liked outfits give
+1, items from rejected outfits get −1, each shown in the piece's reasons
("Similar to outfits you liked" / "Ranked lower — it was in an outfit you
rejected").

## Notes for changing things

- "Any occasion" on the Style page is sent to the server as `Casual outing`.
- Reject on Home and "Try another" on Style pass an increasing `rotation`,
  which makes the engine pick a different combination of the same top scorers.
- Photos: `uploadPhoto(file)` returns `{ photo: "uploads/..." }`; save that
  path on the item. Empty photo → the pages show the colour swatch.
- If the API is ever hosted on a different domain from the pages, change the
  `BASE` value at the top of `js/api.js` to the full API URL.
