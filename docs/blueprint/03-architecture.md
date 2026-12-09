# 3. Architecture

## 3.1 System overview

```
                    Visitors (phone / desktop / QR code / WhatsApp link)
                                      │ HTTPS
        ┌─────────────────────────────┴─────────────────────────────┐
        ▼                                                           ▼
 Netlify CDN: mativio-website                              Netlify CDN: manek-next
 static index.html + generated                             Next.js static export (out/)
 /homes, /localities, /available, QR                       /, /properties, /homes/<id>, /localities/<id>, /request
        │                                                           │
        │  photos (WebP/JPEG, fallback to own /assets copy)         │
        ├──────────────────────────────┬────────────────────────────┤
        │                              ▼                            │
        │          Supabase Storage (Mumbai): bucket site-assets    │
        │                                                           │
        │  POST /rest/v1/enquiries (publishable key, insert-only)   │
        └──────────────────────────────┬────────────────────────────┘
                                       ▼
                    Supabase Postgres (Mativio-Mumbai, ap-south-1)
                    public.enquiries ── after-insert trigger (pg_net) ──▶ Edge Function notify-enquiry ──▶ Resend ──▶ owner's inbox
                                                                                (PR #12, not deployed yet)
```

- **Fallback for Mativio forms:** if Supabase fails, the form posts to Netlify Forms (detection enabled by the owner).
- **Manek** has no Netlify Forms fallback. It offers "Try again" and WhatsApp/email buttons instead.

## 3.2 Mativio (`matkevin/mativio-website`)

| Part | Detail |
|---|---|
| Type | Static single-page site, **no framework, no build step** |
| Code | `index.html` (about 177 KB) holds the CSS, markup, data and vanilla JS |
| Routing | Hash routes handled by `route()`: `#home`, `#properties`, `#p-<id>`, `#visit-<id>`, `#video-<id>`, `#book`, `#enquire-<id>`, `#interest-<id>`, `#thanks`, `#story`, `#contact`, `#localities`, `#loc-<id>`, `#privacy`, `#terms`. Each view is a `<section data-view>`, shown with `.on` |
| Data | JS constants: `P` (homes), `LOC` (localities), `NB` (neighbourhood guide), `VIEWING`, `CONTACT`, `PHOTO_META`, `PHOTO_WHOLE`, `PHOTO_CONFIRMED`, `SUPA`, `ST` (statuses), `CTA` |
| Generated pages | `node tools/build-home-pages.mjs` writes:<br>• `/homes/<id>/` and `/localities/<id>/` (the app opened on that view via `window.MTV_START`, with SEO tags, Open Graph, schema.org JSON-LD and pre-rendered content);<br>• `/available/` and `/available/<locality>/`;<br>• `sitemap.xml`, `robots.txt` and `qr/targets.json`.<br>Run it after any change to `P` or `LOC` |
| QR codes | `tools/make-qr.py` (re-run when `SITE` or the set of homes changes) |
| Icons | Inline SVG `<symbol>` sprite, used with `ic(name)` and `mi(name)`. Never add a `<base>` tag: it breaks `<use href="#…">` |
| Photos | `ph(name)` gives `PHOTO_CDN + name.jpg` (Supabase). A `<head>` script swaps any failed photo for `/assets/photos/<name>.jpg` |
| Forms | `sendForm()` posts to Supabase (`toSupa`) and falls back to Netlify Forms (`toNetlify`) |
| Hosting | Netlify. `main` deploys to production; each PR gets a deploy preview. `_headers` sends `X-Robots-Tag: noindex, nofollow` |

## 3.3 Manek (`matkevin/mativio-next`, Netlify project `manek-next`)

| Part | Detail |
|---|---|
| Stack | **Next.js 16.5** (App Router, React 19.3, TypeScript strict), **Tailwind CSS 4.3** through the Turbopack loader in `next.config.ts`, **shadcn/ui** "base-nova" on **Base UI** (`render` prop, not `asChild`), next-themes, framer-motion, embla-carousel, lucide-react |
| Output | `output: "export"`, `trailingSlash: true`, unoptimised images. A fully static site in `out/`; no server at runtime |
| Routes | `app/page.tsx` (home)<br>`app/properties`<br>`app/homes/[id]` (`generateStaticParams`, `dynamicParams = false`, JSON-LD)<br>`app/localities` and `app/localities/[id]`<br>`app/request` (the form, inside `Suspense` because it reads `?home=`)<br>`app/sitemap.ts` |
| Data | `lib/data.ts`: `HOMES`, `LOCALITIES`, `GUIDE`, `CONTACT`, `VIEWING`, `STATUS`, `PHOTO_*`, `SUPABASE`, `ASSETS`, `SITE`, `PRIVACY_URL`. Ported from Mativio on 8 Dec 2026; keep both in step |
| Helpers | `lib/format.ts` (rent, TBC, photos, status, relevance sort, primary action)<br>`lib/enquiry.ts` (phone rules, `sendEnquiry`, viewing days) |
| Components | `components/*.tsx`: header, footer, wordmark, theme toggle, cards, photo and gallery, carousel, highlight icons, time-slot picker, viewing form, notify form, alert form, phone and text fields. `components/ui/*` is vendored shadcn (refresh with `npx shadcn add`; not linted) |
| Client vs server | Pages are server components rendered at build time. Interactive parts (`"use client"`) are the theme, header fold, gallery, carousel, photo fallback and the forms. Anything that depends on **today's date** or the **URL query** renders in the browser (inside `Suspense`) so static HTML never goes stale |
| Config | `netlify.toml`: `npm run build`, publish `out`, Node 22, noindex header |
| Hosting | Netlify `manek-next`. `main` deploys to production; PRs get `deploy-preview-<n>--manek-next.netlify.app` |

## 3.4 Shared services

| Service | Use | Owner action |
|---|---|---|
| Supabase project `Mativio-Mumbai` (`ctzlfdfshdbhkydmwuss`, ap-south-1, free plan) | `public.enquiries`; Storage bucket `site-assets`; (planned) Edge Function `notify-enquiry` | Connect the Supabase GitHub integration; pause or delete the old Singapore project `Mativio-MK` |
| Resend | Email alerts (PR #12) | Add `RESEND_API_KEY` and `ALERT_TO` as Supabase function secrets, then say "deploy the alerts" |
| Netlify | Hosting, previews, Forms fallback (Mativio) | Build credits; own domain |
| GitHub | Source, PRs, previews | — |
| 21st.dev | Component references (free tier: 2 code downloads a day) | — |

## 3.5 Content and data flow

1. **The owner confirms a fact** (rent, status, photo).
2. **Edit both sites:**
   - **Mativio:** `P`/`LOC` in `index.html`, then run `build-home-pages.mjs` (and `make-qr.py` if homes were added or removed).
   - **Manek:** `lib/data.ts`.
3. **Photos:** upload the JPEG and WebP to Supabase `site-assets/photos/` (needs the secret key; done from a work session, never from site code), **and** add the JPEG to each repo's `/assets/photos/` (Mativio) or `public/assets/photos/` (Manek).
4. **Review:** PR → deploy preview → owner review → batched merge.

From Phase 2, an admin screen in Manek replaces steps 2–3: listings move into Supabase tables and pages rebuild automatically (see `04-database.md` §4.5).

## 3.6 Environments

| Environment | Mativio | Manek |
|---|---|---|
| Local | Open `index.html` through any static server (forms fail locally by design) | `npm run dev`, or `npm run build` and serve `out/` |
| Preview | `deploy-preview-<n>--mativio-website.netlify.app` (previews stalled since about 2 Dec; check the Netlify settings) | `deploy-preview-<n>--manek-next.netlify.app` |
| Production | https://mativio-website.netlify.app (test mode) | https://manek-next.netlify.app (test mode) |
| Database | One shared Supabase project for all environments, so **tests must intercept POSTs** | Same |

## 3.7 Key decisions (ADR log)

| # | Decision | Why |
|---|---|---|
| 1 | Mativio stays one static file with no build | Fast, cheap, easy to review; it was the right shape for Phase 1 |
| 2 | Rebuild as Manek in Next.js (static export) | Phases 2–5 need components, routes, auth and data; real URLs come built in |
| 3 | Supabase in Mumbai (ap-south-1) | Closest region to Bengaluru; Postgres with row-level security; Storage and Edge Functions in one place |
| 4 | Insert-only public access to `enquiries` | The site can submit but can never read, change or delete enquiries |
| 5 | Photos on Supabase Storage with local fallback | Replace photos without a Netlify deploy, off-load bandwidth, survive an outage |
| 6 | Both sites write to one table | One inbox; `MTV-` / `MNK-` references show the source |
| 7 | Hidden from search engines until launch | Test mode with placeholder photos and TBC facts |
