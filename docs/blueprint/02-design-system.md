# 2. Design system

The visual direction is **approved**: refine it, don't replace it. Both sites share the same values. Mativio writes them as CSS custom properties in `index.html`; Manek maps them onto shadcn/Tailwind variables in `app/globals.css`. Full detail for Mativio is in `docs/design-system.md` and `docs/brand-guidelines.md`.

## 2.1 Brand

| | Mativio | Manek |
|---|---|---|
| Wordmark | The **MK "M" mark** (`/assets/logo.png`) + "ATIVIO" in Cormorant Garamond | The same mark + "ANEK" |
| Header behaviour | The letters after the M (and the tagline on screens ≥ 1366 px) fold away on scroll (`grid-template-columns 1fr → 0fr`, 0.8 s), so only the M remains. They unfold near the top (fold when scrolled past 80 px, unfold below 16 px) | Same |
| Tagline | **LAND · LIVING · LEGACY**, in the header (wide screens) and footer only | Same |

- **Voice:** plain, warm, first person from the family. Say "Request a viewing", never "Book". Be honest about unknowns. Use British/Indian spelling and Indian rupee grouping (₹1,85,000).
- **Imagery:** warm, leafy, golden-hour Bengaluru. Label representative images "Representative image · real photos coming soon". Light/dark photo pairs are `*_l` / `*_d`.

## 2.2 Colour tokens

| Role | Light | Dark | Mativio token | Manek variable |
|---|---|---|---|---|
| Page background | `#F8F5EF` + L4 Radial Mist | `#142235` + D4 Radial Depth | `--bg`, `--bgArt` | `--background`, `--page-art` |
| Card / surface | `#FFFFFF` | `#1D2D40` | `--card` | `--card` |
| Primary text | `#142235` | `#F2EEE5` | `--ink` | `--foreground` |
| Secondary text | `#525A58` | `#B6BFCA` | `--mute` | `--muted-foreground` |
| Borders | `#E7DAC6` | `#2C3F58` | `--line` | `--border`, `--input` |
| Accent text, links, focus | `#80613C` | `#C5AD83` | `--accent` | `--brand`, `--ring` |
| Primary button | gold gradient `#C9A66C→#AD8A52`, **white** text | `#D8BB88→#C5A46C`, navy text | `--btn`, `--btnInk` | `--primary`, `.btn-gold` |
| Navy button / selected | `#142235` on ivory | ivory on navy | `--navy` | `--secondary` |
| Error | — | — | `#c0473b` | `--destructive` `#A3341F` / `#F08A72` |
| Brand constants | Navy `#142235` · Gold `#C5AD83` · Ivory `#F2EEE5` · Olive `#454C47` | | | `--navy`, `--gold`, `--ivory` |

Status badges (all AA, 5.5–6.9:1):
- **Available now:** olive.
- **Available soon:** gold.
- **Occupied:** grey.
- **Under construction:** amber.
- **Under renovation:** purple.

Exact values are in `docs/design-system.md`. Manek's are in `components/status-badge.tsx`.

**Accepted exception:** white text on the light-mode gold button is 2.3–3.2:1 (owner's choice, 26 Nov 2026). Don't extend the exception to anything else.

## 2.3 Typography

| Role | Face | Size |
|---|---|---|
| Hero H1 | Cormorant Garamond 500, lining numerals, `text-wrap: balance` | `clamp(76px,5.9vw,88px)` desktop · 56–64 tablet · 40–48 mobile (`--fs-hero`) |
| Page H1 | Cormorant Garamond 500 | 56–64 / 44–48 / 36–40 (`--fs-h1`) |
| Section H2 | Cormorant Garamond 500 | 44–48 / 36–40 / 30–34 (`--fs-h2`) |
| Card titles | **DM Sans 600** (small serif titles with numbers read poorly) | 18–20 px |
| Body / UI | DM Sans 400–700, `"DM Sans",system-ui,sans-serif` | 16 px / 1.6; inputs at least 16 px (no iOS zoom) |
| Eyebrow | DM Sans 600, uppercase, letter-spacing .3em | 12–13 px |

- **Mativio** loads the fonts from Google Fonts with `display=swap`.
- **Manek** self-hosts them through `next/font`.

## 2.4 Layout

| Setting | Value |
|---|---|
| Content max-width | 1440 px |
| Side padding | 80 → 48 → 32 → 24 → 20 → 16 px as the screen narrows |
| Header height | 84 / 72 / 64 px |

| Range | Behaviour |
|---|---|
| ≥ 1366 | Tagline beside the wordmark |
| ≥ 1024 | Full navigation + theme switch + "Request a viewing" |
| 834–1023 | Compact navigation |
| ≤ 833 | Hamburger menu (a full-screen dialog), round theme button, cards one per row, filters in a bottom sheet |
| ≤ 599 | Full-width hero button; sticky "Request a viewing" bar on home details, only while the page's own button is off screen (Mativio) |

**Grids:**
- **Properties:** 3 / 2 / 1 columns, with equal-height cards whose buttons line up.
- **Home page "Our properties" and locality "Homes in…":** carousels.

## 2.5 Components (both sites unless marked)

| Component | Spec |
|---|---|
| Buttons | Pill (radius 999), at least 44 px (Mativio 52 px). Gold primary; outlined secondary (accent border); text link with accent underline |
| Property card | Photo (1.6:1) → status pill + furnishing → title → locality → rent → three stats (Bathrooms* · Parking · Owner rental "Direct") → "View property details" → status action |
| Available-now card | Wide card: photo or the honest "Photos of this home are coming soon" frame, plus facts and two actions |
| Mini icons | Round badge tinted with the accent at about 10–12% opacity, line icon in the accent colour, decorative (`aria-hidden`; the text beside it carries the meaning). Sizes: 28/38 px (Mativio), 28/40 px (Manek). Used for home **Highlights**, neighbourhood guide sections and the "What's nearby" rows |
| Gallery + lightbox | Grid or slider → modal lightbox with arrows, swipe, Esc, focus returned. Photo categories. `PHOTO_WHOLE` photos are shown whole (`contain`) |
| Time-slot picker | Strip of 14 days (free-time dot), the chosen day's times as a radio grid, "Times are in India Standard Time (IST)". Roving arrow keys; taken times skipped |
| Forms | Visible labels; errors under the field (`aria-invalid` + `aria-describedby`); country-code select + number; review step; "Sending…" busy state; confirmation with a reference |
| Notify card | Bell badge + status heading ("Currently occupied. Want to know first?"); name, mobile, optional email; locks after success |
| Header / menu / theme switch | Sticky, blurs on scroll; menu is a modal dialog; theme switch is a two-icon toggle (round single button on phones) |
| Status badge | Pill, `--fs-badge` 12 px, colours per §2.2 |

**Where the components come from:**
- **Mativio:** hand-written HTML/CSS/JS, some adapted from 21st.dev.
- **Manek:** React components in `components/`, built on shadcn (Base UI) primitives from `components/ui/`, with 21st.dev structures restyled with these tokens. Every adapted file names its source in a header comment.

## 2.6 Motion (approved; keep exactly)

| Element | Behaviour |
|---|---|
| Wordmark fold | Described in §2.1 |
| View fade | 0.4 s, rising 8 px |
| Button hover | `brightness(1.05)`, lift 1 px |
| Scroll reveal (Mativio) | Fade and rise 16 px, 70 ms stagger |
| Parallax (Mativio) | Framed photos scaled 12%, drifting at most 30 px; leaves drift faster |
| Filter sheet | Half/full snap points |
| Gallery (Manek) | Items animate in with framer-motion (0.25 s, 40 ms stagger) |

**Reduced motion:** with `prefers-reduced-motion: reduce`, all of the above is off.

## 2.7 Backgrounds and botanical theme

- **Page backgrounds:** L4 Radial Mist (light) and D4 Radial Depth (dark), pure CSS radial gradients on a fixed `body::before`.
- **Mativio leaves:** real photographic leaf cut-outs, bled to the screen edge, dimmed in dark mode. Never use drawn or SVG leaves.
- **Manek** doesn't use the leaves yet. Add them only with the owner's go-ahead.

## 2.8 Accessibility checklist (both sites, every change)

- Contrast: text ≥ 4.5:1 and large text ≥ 3:1, both themes, on the actual rendered background.
- Exactly one H1 per view. Headings in order.
- Every field has a visible label. Errors are linked and focus moves to the first one. Status messages use `role="status"`.
- Touch targets ≥ 44 px.
- Visible focus ring: 2 px accent (Mativio), 3 px ring at 40–50% opacity (Manek).
- Dialogs trap focus, close on Esc and return focus.
- No sideways scroll at 320 px.
- Reduced motion respected.
