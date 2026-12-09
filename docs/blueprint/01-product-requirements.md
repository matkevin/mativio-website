# 1. Product Requirements Document (PRD)

## 1.1 Summary

A Bengaluru family owns and rents out its own homes in North Bengaluru (Devasandra, Coffee Board Layout and Kempapura, Hebbal). The website lets people find an available home, see honest details, and ask for a viewing or an alert **directly from the family, with no brokers**. Later it becomes the family's property management system: rent, leases, maintenance, tenant requests and CCTV health.

Two sites deliver Phase 1 today:
- **Mativio**: live, in test mode.
- **Manek**: the rebuild that will take over (see §1.8).

## 1.2 Goals and non-goals

| Goals (Phase 1) | Non-goals (Phase 1) |
|---|---|
| Turn visitors into viewing requests and alert sign-ups | Taking bookings, deposits or payments (Terms §3: none on the site) |
| One shareable link and QR code per home | Listing other owners' properties or acting as a broker |
| Honest, owner-confirmed facts; unknowns clearly marked | Showing distances or facts that haven't been measured or confirmed |
| Every enquiry reaches the family reliably | Tenant logins, rent tracking, maintenance (later phases) |
| Accessible (WCAG 2.2 AA) and fast on a phone | Public search-engine indexing until the owner says "launch" |

**Success measures** once live (to be tracked with privacy-friendly analytics, roadmap item 13):
- viewing requests per available home per month;
- share of enquiries that the family contacts within 1 business day (target 100%);
- time from a home becoming available to it being let;
- alert sign-ups converting into viewings.

## 1.3 Users

| Person | Needs | Typical entry point |
|---|---|---|
| **Prospective tenant** (students, medical and IT professionals, families) | What's available, the rent, the area, how to see it | Home page, a shared WhatsApp link, a QR code on a board |
| **Waiting tenant** | To hear first when a let or new home opens | "Notify me" on a home; "Not finding the right home?" |
| **Owner family** (admin) | Enquiries in one place, quickly; later: rent, leases, maintenance | Supabase dashboard (now), owner dashboard (Phase 2) |
| **Current tenant** (later) | Rent history, receipts, raise and track repairs | Tenant portal (Phase 4) |

## 1.4 Scope and functional requirements — Phase 1

Priority: **M** must, **S** should, **C** could.

| ID | Requirement | Pri | Mativio | Manek |
|---|---|---|---|---|
| F1 | Home page: humanised hero, *Available now*, other homes, neighbourhoods with "What's nearby", short family story | M | ✅ | ✅ |
| F2 | Properties: all homes as cards (status, furnishing, rent or "Price on request", bathrooms*, parking, owner rental, status action) | M | ✅ | ✅ |
| F3 | Search, availability chips with counts, filters (locality, type, size, furnishing, budget), 5 sorts, grid/list, "Show more" | S | ✅ | ⬜ next |
| F4 | Home details: title, address, status, key facts, about, **Highlights** with mini icons, gallery and lightbox, Google Maps link, neighbourhood guide | M | ✅ | ✅ (tabs, 360° and video viewers not yet) |
| F5 | Status rules: `now` → Request a viewing; `soon`/`reno`/`build` → Register interest; `let` → Notify me | M | ✅ | ✅ |
| F6 | **Request a viewing / Ask a question**: home, in person or video call, preferred day and time (IST), name, phone with country code, optional email, message; review step; confirmation with reference; failure path with retry or WhatsApp/email | M | ✅ `MTV-####` | ✅ `MNK-####` |
| F7 | **Notify me / Register interest** on a home that isn't available | M | ✅ | ✅ (PR #4) |
| F8 | **Matching-home alerts** ("Not finding the right home?"), with "Get alerts for <locality>" links | S | ✅ | ✅ (PR #4) |
| F9 | Contact page with contact form | S | ✅ | ⬜ |
| F10 | Localities: list and one page per locality with the verified neighbourhood guide and its homes | M | ✅ | ✅ |
| F11 | A real, crawlable page per home and locality, with share preview, schema.org data and sitemap | M | ✅ (generated) | ✅ (built in) |
| F12 | Always-current `/available/` links and print-ready QR codes | S | ✅ | ⬜ |
| F13 | Light and dark themes, remembered on the device | M | ✅ | ✅ |
| F14 | Privacy Policy and Terms (DPDP Act 2023 and Rules 2025), with no host named as the data holder | M | ✅ | links to Mativio's |
| F15 | System states: loading, empty results, offline, 404, "home no longer listed" | S | ✅ | partial (Next 404) |
| F16 | Owner alerted by email for every new enquiry | M | PR #12, waiting on Resend secrets | covered by the same database trigger |

## 1.5 Business rules (summary; detail in `docs/property-data.md`)

- **Statuses:** `now` Available now · `soon` Available soon · `let` Currently occupied · `reno` Under renovation · `build` Under construction.
- **Rent:**
  - shown as "₹32,000 / month" in Indian grouping;
  - `fromPrice` shows "From …";
  - `null` shows **"Price on request"**.
- **Unknown values** show "TBC" / "To be confirmed", and the bathrooms stat carries an asterisk.
- **Viewing times** are **preferences** until the family confirms. Always say "Request a viewing", never "Book". Times are in IST:
  - the next 14 days;
  - 10:00, 11:00, 12:00, 15:00, 16:00, 17:00 and 18:00 until the owner sets hours.
- **Phone numbers** are stored in international format: India is 10 digits starting 6–9; other countries 6–14 digits.
- **Listings:** one listing per unit type in a building. The Kempapura hostel is leased as one whole unit.
- **Photos:** current photos are representative and must be labelled. Artist's impressions are labelled as such.

## 1.6 Non-functional requirements

| Area | Requirement |
|---|---|
| Accessibility | WCAG 2.2 AA:<br>• text contrast ≥ 4.5:1 (the owner-accepted exception is white text on the light-mode gold button);<br>• one H1 per view;<br>• labelled fields with linked errors;<br>• 44 px touch targets;<br>• dialogs trap and restore focus;<br>• reduced motion respected |
| Responsive | No sideways scroll from 320 to 1920 px. Checked at 1440, 1024, 834, 390 and 320 in both themes |
| Performance | Static pages from a CDN. Photos as WebP with JPEG fallback from Supabase Storage. Hero image loaded first. Fonts self-hosted on Manek. Target LCP < 2.5 s on 4G (to be measured with Lighthouse) |
| Reliability | A form never loses a visitor's details: on failure they're kept, with retry and WhatsApp/email fallbacks. Photos fall back to bundled copies if Supabase is down |
| Privacy | Collect only what's needed to reply. Consent line on every form. Theme choice stays on the device |
| SEO | Test mode: `noindex, nofollow` everywhere until launch. At launch: unique titles and descriptions, canonical URLs, sitemap, schema.org `RealEstateListing` |
| Cost | Netlify credits: batch production deploys; previews are free. Supabase free plan (500 MB database, 1 GB storage, about 5 GB egress a month) |

## 1.7 Release criteria for "ready for real tenants"

1. `CONTACT` phone, WhatsApp and email filled in (contact page, footer, privacy contact, fallback buttons).
2. Email alerts deployed and one end-to-end test enquiry received by the owner.
3. Real photos for the homes that are available, or honest "coming soon" frames.
4. Own domain connected. `SITE` updated, pages regenerated, QR codes re-made **before printing**.
5. Lighthouse and axe pass on the production preview, plus a real-phone check (iPhone and Android).
6. The owner says "launch": remove the test-mode `noindex` and follow the README launch checklist.

## 1.8 Mativio → Manek transition

Manek takes over the real domain when it does everything Mativio does. It still needs:
- F3 (search and filters);
- the F4 tabs (360° and video);
- F9 (contact form);
- F12 (`/available/` and QR codes);
- F15 (system states);
- its own Privacy and Terms pages.

Until then, both sites stay up, both write to the same `enquiries` table (references `MTV-` and `MNK-`), and content changes (prices, statuses, photos) are made in **both**. After the switch, Mativio's address redirects to Manek and Mativio is archived.

## 1.9 Later phases (from `docs/product-roadmap.md`)

| Phase | Scope |
|---|---|
| 2 Admin | Owner login; manage listings and photos without code; enquiry inbox (New → Contacted → Viewing booked → Closed); tenant records |
| 3 Rent and leases | Due/paid/overdue per unit; renewal reminders at 60/30/7 days; PDF receipts; optional UPI/Razorpay (update the Terms first) |
| 4 Tenant portal | Tenant login; maintenance requests with photos and SLAs (urgent 4 h, routine 48 h); tracking Open → Assigned → In progress → Resolved; building maintenance calendar |
| 5 Insights | CCTV health per building (needs the NVR/DVR model); owner dashboard; WhatsApp and email notifications |

Phases 2–5 will be built on **Manek** (Next.js), not Mativio.
