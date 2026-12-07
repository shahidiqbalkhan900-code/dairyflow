# DairyFlow Pro — installing it as an app (PWA)

## Why the install option was missing

The HTML already had a `<link rel="manifest" href="manifest.json">`, but:

1. `manifest.json` did not exist, so the browser had no app name, colours or icons.
2. There was no service worker, so the browser could not treat the page as an installable app.
3. It was opened as a local **file** (`file:///...`). Browsers only install PWAs from
   `http://localhost` or `https://` — never from a file on disk.
4. There were no 192 px / 512 px app icons.

All four are now fixed.

## What was added

| File / folder | Purpose |
| --- | --- |
| `index.html` | Identical copy of the app, so the folder can be served from its root. |
| `manifest.json` | App name, icon set, start page, standalone display mode. |
| `sw.js` | Service worker that pre-caches the app shell for offline use. |
| `icons/` | 192/512 PNG icons, maskable icons, Apple touch icon and SVG. |
| `serve.ps1` | Tiny dependency-free local web server (PowerShell). |
| `INSTALL DairyFlow App.cmd` | Primary double-click launcher; starts the server and opens Chrome/Edge. |
| `Start DairyFlow PWA.cmd` | The same launcher under its original name. |
| `DairyFlow-Pro-PWA.zip` | Ready-to-upload package for Netlify Drop (for phones). |
| Install button in the app bar | Uses the browser install prompt, or shows manual steps. |

## Install it on this PC (Windows)

1. Double-click **`INSTALL DairyFlow App.cmd`**
   (or `Start DairyFlow PWA.cmd`).
   A small server window opens and Chrome or Edge goes to `http://localhost:8787/`.
2. Click the **install icon** (a monitor with a down arrow) at the right end of the
   address bar, or the **Install** button in the app's top bar.
3. Confirm **Install**.

DairyFlow then opens in its own window, has its own shortcut/Start-menu entry, and
works with no internet and no server running. Keep the folder on disk; Windows points
the shortcut at the installed copy, so do not delete it.

If port 8787 is busy, the server automatically uses the next free port — use the
address printed in the server window.

> **Important:** Do not double-click `index.html` or the versioned HTML file if you
> want to install. Browsers refuse to install apps from a `file://` page. If you do
> open the file directly, the app now shows an orange bar at the top with an
> **Open installable version** button — start the launcher and click it.

### Using Edge instead of Chrome

Same steps: **… menu → Apps → Install this site as an app**, or the install icon in the
address bar.

## Install on Android

1. On a PC, go to **[app.netlify.com/drop](https://app.netlify.com/drop)**.
2. Drag **`DairyFlow-Pro-PWA.zip`** onto the page.
3. It gives you an HTTPS address such as `https://something.netlify.app`.
   Open that address in **Chrome** on the phone.
4. Tap **⋮ → Add to Home screen / Install app**, or tap the in-app Install button.

No account is needed for a Netlify Drop upload. You can also use GitHub Pages,
Cloudflare Pages, or any HTTPS host — upload the `index.html`, `manifest.json`,
`sw.js` and `icons/` items from the zip.

## Install on iPhone / iPad

PWAs on iOS can only be added from **Safari**:

1. Open the site in Safari.
2. Tap **Share → Add to Home Screen → Add**.

The in-app Install button also shows these steps.

## Put it on the internet (needed for phones / sharing)

Upload these items to any static host that gives you HTTPS — GitHub Pages, Netlify,
Cloudflare Pages, Vercel, or your own web server:

```
index.html
manifest.json
sw.js
icons/          (the whole folder)
```

They must stay in the same relative layout. HTTPS is mandatory for installation;
`http://localhost` is the only exception. No server-side code or database is needed.

The versioned file `DairyFlow-Pro V.2.0.0.html` is optional on the host. Keep it if you
want the same file people can download and open offline; the PWA uses `index.html`.

## Updating the app later

1. Edit `DairyFlow-Pro V.2.0.0.html`.
2. Copy it over `index.html`:
   `Copy-Item "DairyFlow-Pro V.2.0.0.html" "index.html" -Force`
3. Open `sw.js` and change `CACHE_VERSION` (for example `...-r1` → `...-r2`).
4. Re-upload / restart. Open the installed app twice (or reload) so the new service
   worker takes over.

If you forget step 3, the browser may keep serving the previously cached copy.

## Your data

- Data is stored by the browser per **origin** (`file://`, `http://localhost:8787`,
  and your hosted domain are all separate storage areas).
- If you used the HTML file directly before and now install from `http://localhost`,
  the installed app starts empty. Export a backup from the old copy
  (**Export** in the top bar) and import it in the installed app
  (**Settings → Import**).
- Installing or updating never deletes data, but clearing the browser's site data /
  cookies for the site will. Keep regular JSON/Excel exports as backups.
- Everything stays on the device; there is no account, cloud or tracking.

## Troubleshooting

| Problem | Fix |
| --- | --- |
| Message: “Browsers cannot install a PWA from a file opened from disk” | You opened the HTML file directly. Close that tab, double-click **`INSTALL DairyFlow App.cmd`**, and install from the `http://localhost` page that opens. |
| Orange “You opened the HTML file directly” bar | Click **Open installable version** after starting the launcher. The bar only appears on `file://`; it never appears in the installed app or on a hosted site. |
| No install option in the browser | Make sure you opened `http://localhost:...` or an HTTPS address, not a `file://` path. Reload once and wait a few seconds. |
| Install button does nothing | Use the browser's own install option; the button falls back to instructions when the browser does not expose its prompt. |
| App opens but is blank offline | Open it once while online so the service worker can cache it, then reload. |
| Changes do not appear after an update | Bump `CACHE_VERSION` in `sw.js`, close all app windows and reopen twice. |
| Port 8787 already in use | The launcher picks the next free port; use the printed address. |
| `INSTALL DairyFlow App.cmd` closes immediately | Run `powershell -NoProfile -ExecutionPolicy Bypass -File serve.ps1` in this folder and read the error. |
| Install on a phone | Use Netlify Drop with `DairyFlow-Pro-PWA.zip` (see above), then open the HTTPS address in the phone browser. |

## Files

```
DairyFlow-Pro V.2.0.0.html   original single-file app (also updated with PWA support)
index.html                   same app, served at the site root
manifest.json                PWA manifest
sw.js                        offline service worker
icons/                       app icons
serve.ps1                    local dev server (localhost is a secure context)
INSTALL DairyFlow App.cmd    double-click launcher (recommended)
Start DairyFlow PWA.cmd      same launcher, original name
DairyFlow-Pro-PWA.zip        upload package for Netlify Drop / static hosts
README-PWA.md                this file
```
