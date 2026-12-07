# Mativio website

Mativio, family-owned homes for rent in North Bengaluru. *Land · Living · Legacy.*

- **Live (production):** https://mativio-website.netlify.app (deploys from `main`)
- **Repository:** https://github.com/matkevin/mativio-website
- **Current development branch:** `review/test-mode-noindex`, PR #10, preview https://deploy-preview-10--mativio-website.netlify.app
- **Status:** test mode, hidden from search engines (see "Launch checklist"); changes are reviewed on deploy previews and shipped to `main` in batches with owner approval. See `docs/project-status.md`.

Working rules for contributors and Claude Code are in **`CLAUDE.md`**.

## What the site does (Phase 1)

- Showcases the family's homes, with status: Available now, Available soon, Under construction, Under renovation, Currently occupied.
- One shareable link per home (`/homes/<id>/`) with a rich WhatsApp/social preview.
- Search, filters, sort, grid/list view and paging for many listings.
- Property details: gallery with lightbox, 360° tour and video tabs (content pending), amenities, location with Google Maps link, neighbourhood guide.
- Request a viewing (in person or video call, preferred day + time in IST; the family calls to confirm), ask a question, notify me / register interest, "not finding the right home?" requirement alerts, contact form.
- Locality pages, Our Story, Privacy Policy, Terms of Use, 404, offline and loading states.
- Light (default) and dark themes, remembered per visitor.

Full journeys are in `docs/user-journeys.md`.

## Architecture

| Layer | Choice |
|---|---|
| Pages | One static `index.html` with inline CSS, markup and vanilla JS; hash routing (`location.hash` → `route()`), views are `<section data-view="…">` toggled with `.on` |
| Data | JS constants in `index.html`: `CONTACT`, `P` (listings), `ST` (statuses), `CTA` (status → action), `LOC` (localities), `NB` (neighbourhood guide), `VIEWING` (bookable days and times) |
| Crawlable pages | `tools/build-home-pages.mjs` (Node, no dependencies) reads `P` and `LOC` from `index.html` and writes `homes/<id>/` and `localities/<id>/`. Each is a copy of the site that opens on that home or locality, with its own title, description, canonical URL, Open Graph preview, schema.org data (`RealEstateListing` with an INR monthly `Offer`, `Apartment`/`Accommodation`, `PostalAddress`, amenities, breadcrumbs) and the content pre-rendered in the HTML. It also writes `available/` links, `sitemap.xml`, `robots.txt` and `qr/targets.json` |
| Forms | **Supabase** table `public.enquiries` (project `ctzlfdfshdbhkydmwuss`, Mumbai; insert-only for the public key), with **Netlify Forms** as the fallback when no key is set or Supabase fails: `enquiry`, `notify`, `requirement`, `contact` (hidden skeleton forms in the HTML for detection; honeypot `bot-field`; JS posts `application/x-www-form-urlencoded` to `/`) |
| Fonts | Google Fonts: Cormorant Garamond 500/600, DM Sans 400–700 (`display=swap`, preconnect to fonts.googleapis.com and fonts.gstatic.com) |
| 360° viewer | Pannellum 2.5.6 from cdnjs, loaded on demand only when a tour exists |
| Maps | Google Maps short links per home (`p.map`); no embedded map API |
| Hosting | Netlify, production branch `main`, deploy previews for PRs |
| Build | None for the site (no bundler). `package.json` holds **tooling only**: the `supabase` CLI (dev) and `@supabase/supabase-js` (for scripts and future server-side code; the page itself calls Supabase with `fetch`). `netlify.toml` sets `NPM_FLAGS=--omit=dev`, so deploys don't download the CLI |

There's no backend or database yet. Phase 2 (admin) proposes Supabase; see `docs/product-roadmap.md`.

## Repository structure

```
/
├── index.html                 # the whole site (styles, markup, data, scripts)
├── 404.html                   # Netlify's page for unknown paths
├── homes/<id>/index.html      # generated: one crawlable page per home (do not hand-edit)
├── localities/<id>/index.html # generated: one crawlable page per locality
├── available/                 # generated: always-current links to the best available home (all, or per locality)
├── qr/                        # generated: QR codes (SVG + PNG) and a printable sheet, qr/index.html
├── sitemap.xml, robots.txt    # generated
├── _headers                   # Netlify headers (test mode: X-Robots-Tag noindex)
├── assets/
│   ├── logo.png               # Mativio "M" monogram (used as the first letter of the wordmark)
│   ├── photos/                # hero, card and gallery photos (*_l light theme, *_d dark theme)
│   └── leaves/                # botanical leaf cut-outs (transparent PNG)
├── tools/
│   ├── build-home-pages.mjs   # builds homes/, localities/, available/, sitemap, robots, qr/targets.json
│   ├── make-qr.py             # QR codes from qr/targets.json (pip install qrcode==8.0 pillow)
│   └── audit/                 # Playwright responsive/a11y/regression scripts (see below)
├── docs/                      # handover documentation
├── supabase/                  # Supabase project: config.jsonc (from `supabase init`) and migrations/ (applied to the live project on merge to main)
├── package.json               # tooling only (supabase CLI, supabase-js); `npm install` to use
├── netlify.toml               # NPM_FLAGS=--omit=dev (the site itself has no build)
├── CLAUDE.md                  # permanent instructions for Claude Code
└── .claude/skills/ui-ux-pro-max/  # Claude skill (on main via PR #7; not yet on review branches)
```

## Run locally

No install is needed. **Serve the folder** (asset paths start at the site root, `/assets/...`, so opening `index.html` as a file won't show images):

```bash
python3 -m http.server 8080   # then open http://localhost:8080/#home
```

Forms only deliver on Netlify; locally the post fails and the site shows its "couldn't send" fallback, which is expected.

### Rebuild the generated pages (after any change to `P` or `LOC`)

```bash
node tools/build-home-pages.mjs
```

Commit `homes/`, `localities/`, `available/`, `sitemap.xml`, `robots.txt` and `qr/targets.json`. Never edit those files by hand. The build replaces the `<!--SEO-->…<!--/SEO-->` block of `index.html` per page and pre-fills the `#detail` / `#locPage` section; `window.MTV_START` tells the router which view to open.

### QR codes (for print, signboards, flyers and ads)

```bash
pip install qrcode==8.0 pillow
python3 tools/make-qr.py      # after the build; writes qr/*.svg, qr/*.png and qr/index.html
```

- **Home codes** (`home-<id>`) go straight to `/homes/<id>/`. Use them on that building's board or flyer.
- **"Best available" codes** go to `/available/` (any locality) or `/available/<locality>/`. The build points these at the best home that isn't occupied: Available now first, then Available soon / Under renovation / Under construction, then featured and newest. If none qualifies, they go to the locality page (or the full list). Use them for social posts and ads. **They never need reprinting**; just rebuild when a status changes.
- Codes add `?utm_source=qr`, so scans can be counted once analytics is added.
- **Don't print for real use while `SITE` is the netlify.app test domain.** Set the own domain first (below), rebuild and re-run `make-qr.py`.

### Audit and regression scripts (Python + Playwright)

```bash
python3 tools/audit/measure.py index.html /tmp/audit-out     # 12 widths × light/dark × 12 views: type sizes, header, overflow, touch targets, contrast; screenshots
python3 tools/audit/functional.py index.html                 # filters, sheet, drawer, gallery, viewing form, sticky CTA (POSTs intercepted)
python3 tools/audit/phone_test.py index.html                 # what phone number the enquiry form would send
python3 tools/audit/drawer_reveal_test.py index.html /tmp/dr  # drag sheet (half/full/close, keyboard) and scroll reveals, both themes
```

The scripts block Google Fonts, so screenshots use fallback fonts; computed sizes are unaffected. Lighthouse and axe haven't been run yet; run them on a deploy preview.

## Supabase (enquiries database)

- **Project:** `Mativio-Mumbai`, ref `ctzlfdfshdbhkydmwuss` (`https://ctzlfdfshdbhkydmwuss.supabase.co`), region **ap-south-1 (Mumbai)**, Postgres 17, free plan (org MK Org). It was created on 2 Dec 2026 so data stays in India; Supabase has no Bengaluru region. The **GitHub integration must be connected to this project** in the Supabase dashboard. The earlier Singapore project `Mativio-MK` (`fbfyatqtpywmahsojhgk`) is empty and unused, so pause or delete it.
- **Preview deploys write to the same live project.** A form submitted on a deploy preview creates a real row, so mark test rows as `spam` or delete them in the dashboard.
- **CLI:** `npm install`, then `npx supabase --version`. Link once with `npx supabase login` and `npx supabase link --project-ref ctzlfdfshdbhkydmwuss`. Then `npx supabase migration new <name>` creates a migration and `npx supabase db diff` / `db lint` check changes. Never commit `supabase/.temp` or `.env` files; both are git-ignored.
- **Schema lives in `supabase/migrations/`.** It's reviewed in PRs like everything else. **When a PR with a migration is merged into `main`, the integration applies it to the live Supabase project**, so treat migrations as production changes.
- **`public.enquiries`:** one row per website form submission (`form` = `enquiry` / `notify` / `requirement` / `contact`), with `status` new → contacted → viewing_booked → closed / spam.
  - RLS is on. The public key may **insert only**, and only the form columns.
  - No public read, update or delete.
  - Field length limits, a phone or email is required, and at most 5 submissions per phone or email in 10 minutes.
- **Read enquiries:** Supabase dashboard → Table Editor → `enquiries` (sort by `created_at`). Update `status` there until the Phase 2 admin panel exists.
- **Website config:** `SUPA` in `index.html` holds the URL and the **publishable (anon) key**, which is public by design. **Never put the secret / `service_role` key in the repo or the page.** While `SUPA.key` is empty, forms go to Netlify Forms only.
- **Email alerts (Resend):** `supabase/functions/notify-enquiry` emails each new enquiry. The trigger `public.enquiries_notify()` (migration `20261207090000_enquiry_alerts.sql`) calls it through `pg_net` after every insert, with a shared secret from **Supabase Vault** (`enquiry_webhook_secret`). The function checks it against its `ENQUIRY_WEBHOOK_SECRET`. The trigger is asynchronous and never blocks or fails an enquiry.
  - **Function secrets** (Supabase → Edge Functions → Secrets): `RESEND_API_KEY`, `ALERT_TO` (your email; comma-separated for several), optional `ALERT_FROM` (needs a verified Resend domain; until then Resend's onboarding sender only delivers to your Resend account's email), and `ENQUIRY_WEBHOOK_SECRET`.
  - **Deploy:** `npx supabase functions deploy notify-enquiry --remote=ctzlfdfshdbhkydmwuss --use-api --no-verify-jwt`. JWT is off because the trigger authenticates with the shared secret.
- **Test the rules locally** without touching the live project: Postgres 16 with `anon` and `authenticated` roles, then run the migration and try inserts and reads as `anon`.

## Netlify configuration

There's no `netlify.toml`; the site is configured in the Netlify UI (confirm there before changing anything):

- Site: `mativio-website`. Production branch: `main`. No build command; publish directory is the repo root.
- **Deploy previews** are built for pull requests: `deploy-preview-<PR>--mativio-website.netlify.app`. They're free; production deploys cost about 15 credits each, so ship in batches.
- **Forms:** enable *Forms → form detection*, then redeploy once. Add email alerts under *Site configuration → Notifications → Form submission notifications* (owner to set the recipient). Not yet confirmed as done.
- The injected Netlify badge is hidden with CSS. Since Dec 2026 Netlify injects it as `iframe#nl-badge-frame` (via `/.netlify/scripts/hud`), so the rule covers `[id^="nl-badge"]` as well as the older `#nl-badge, .nl-badge, #nl-card, .nl-card`. The **Netlify Drawer** toolbar on deploy previews only is switched off in Netlify (Project configuration → Build & deploy → Deploy Previews → Netlify Drawer); tenants never see it.
- **Test mode is hidden from search engines** in three places: `<meta name="robots" content="noindex, nofollow">` in `index.html` and `404.html` (generated pages copy it from `index.html`), and an `X-Robots-Tag: noindex, nofollow` header for every path in `_headers`. The generated `robots.txt` deliberately **allows** crawling: a blocked crawler can't read the noindex, so already-found pages could stay in results. WhatsApp and social link previews still work.
- **Own domain:** planned (e.g. mativio.in). When it's added, replace `https://mativio-website.netlify.app` in `SITE` (`tools/build-home-pages.mjs`) and in the `<!--SEO-->` block of `index.html` (canonical, `og:url`, `og:image`, JSON-LD). Then run the build and `make-qr.py`. If Netlify remains the host, make the own domain primary there so the old netlify.app links redirect.

## Launch checklist (leaving test mode)

Do this only when the owner says the site is ready for real tenants. Batch it into one production deploy.

1. Delete the `X-Robots-Tag` rule in `_headers` (or the whole file if nothing else is in it).
2. Remove the `<meta name="robots" …>` line from `index.html` and `404.html`.
3. If the own domain is ready, switch `SITE` and the `index.html` SEO block to it (see "Own domain").
4. Run `node tools/build-home-pages.mjs` (the generated pages pick up the change from `index.html`; `sitemap.xml` and `robots.txt` are regenerated) and `python3 tools/make-qr.py`. Commit everything.
5. After deploying, check a page's response headers and source for any remaining `noindex`, then submit the sitemap in Google Search Console.

## Editing content (in `index.html` `<script>`)

- **`CONTACT`**: `phone`, `whatsapp` (digits with country code, e.g. `919876543210`), `email`, `address`. While empty, the site says details are "to be added", and a failed send offers "Try again". When `whatsapp` or `email` is set, failures also offer "Send on WhatsApp" / "Send by email".
- **`P`**: listings. Fields: `id`, `title`, `name` (locality key), `area`, `addr`, `near`, `map`, `hint`, `units`, `type`, `bhk`, `sqft`, `baths`, `parking`, `furn`, `rent` (number or `null`), `fromPrice`, `deposit`, `status` (`now`, `soon`, `let`, `reno`, `build`), `from` (YYYY-MM-DD), `added`/`listed`, `featured`, `about`, `seo`, `amen[]`, `card[light,dark]`, `photos[]` (names or `{f,title,cat}`), `floorplan`, `tour[]` (`{title,src}` equirectangular 2:1 JPGs), `video` (MP4) or `youtube` (id). Empty or `null` values show as "TBC".
- **`LOC`**: locality pages (`tagline`, `about`, `hl` highlights, `seo`). Homes match a locality by `name`.
- **`NB`**: neighbourhood guide by locality (owner's verified master list; **no distances** until measured).
- **`VIEWING`**: `days` ahead (14), `closed` weekdays (0 = Sunday), `times` (24 h), `taken` slots (`"YYYY-MM-DD HH:MM"`), `zone` (IST).
- Photos: put JPGs in `assets/photos/` and refer to them without `.jpg`.
- **`PHOTO_CONFIRMED`** (next to `ph()`): names of **real photos of our homes** that the owner has confirmed. Until a home has one, the home page's Available now card shows "Photos of this home are coming soon", and other home-page images are captioned "Representative image". Add photo names here as real photos arrive.
- **`LOC[].fact`:** one verified, practical detail per locality (landmark or transport, no distances), shown on the home page's Neighbourhoods cards. Use only items from the owner's verified list in `docs/property-data.md`.
- **`PHOTO_WHOLE`** (next to `ph()`): photo names that must be shown **whole** instead of cropped to the frame, for architect's renders, elevations, floor-plan-like images, or tall or square shots. Example: `["cof674","cof674_wide"]`. The empty sides continue the photo's own edge colours, so the frame keeps its size and the grid stays even. Normal camera photos look best cropped, so leave them out.

## Routes (hash links)

`#home`, `#properties`, `#p-<id>`, `#visit-<id>` (book a viewing), `#video-<id>` (video-call viewing), `#enquire-<id>` (ask a question), `#interest-<id>` (notify me / register interest), `#book` (viewing for any home), `#localities`, `#loc-<id>`, `#story`, `#contact`, `#privacy`, `#terms`, `#thanks`; anything else shows the in-page 404.

## Documentation

- `CLAUDE.md`: permanent instructions and working rules
- `docs/brand-guidelines.md`: logo, palette, typography, voice
- `docs/design-system.md`: tokens, breakpoints, components, themes, animations
- `docs/user-journeys.md`: every customer journey and behaviour
- `docs/property-data.md`: verified property information and business rules
- `docs/project-status.md`: branches, done, pending, known issues, dependencies
- `docs/product-roadmap.md`: phases 1–5
