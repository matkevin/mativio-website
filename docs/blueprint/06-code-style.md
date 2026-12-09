# 6. Code style

## 6.1 Both sites

- **Refine, don't redesign.** For a content-only task, touch only content.
- **Use the tokens.** Never hard-code a colour or font size that has a token (Mativio: `--bg`, `--card`, `--ink`, `--mute`, `--accent`, `--btn`, `--btnInk`, `--fs-*`, `--hdr`, `--side`; Manek: `bg-background`, `text-foreground`, `text-muted-foreground`, `text-brand`, `bg-primary`, `border`, …).
- **Fonts:** Cormorant Garamond for headings, DM Sans for everything else, always with a fallback (`"DM Sans",system-ui,sans-serif`).
- **Asset paths** start at the site root (`/assets/...`). No `<base>` tag.
- **Facts only from the owner.** Unknowns show `TBC`, `To be confirmed` or `Price on request`. No invented distances.
- **Writing:**
  - British/Indian English (neighbourhood, colour, centre);
  - ₹ in Indian grouping (₹1,85,000);
  - curly apostrophes in visible text (`We’ll`);
  - "Request a viewing", never "Book".
- **Accessibility is part of the code**, not an extra:
  - labels;
  - `aria-invalid` + `aria-describedby` for errors;
  - `role="status"` for results;
  - 44 px targets;
  - one H1;
  - reduced motion.
- **Comments** explain *why* or *where something came from* (e.g. the 21st.dev source and what was changed), not what the next line does.

## 6.2 Mativio (`index.html`, vanilla)

- Keep everything in `index.html` unless there's a strong reason. Match the **compact existing style**:
  - short helpers (`$`, `$$`, `esc`, `ic`, `mi`, `ph`, `A`, `inr`, `tbc`);
  - arrow functions;
  - template literals for markup.
- **Always escape** values placed into HTML with `esc()`.
- CSS lives in the single `<style>` block. Responsive overrides go in the matching breakpoint block; the final "Responsive refinement" block wins.
- **New status:** add it to `ST`, the badge CSS, `CTA` and `tools/build-home-pages.mjs`.
- **New icon:** add a `<symbol>` (24×24 viewBox, stroke only; the sprite sets `stroke-width 1.6`) and use it via `ic()` / `mi()`.
- **After changing `P` or `LOC`:** run `node tools/build-home-pages.mjs` and commit `homes/`, `localities/`, `available/`, `sitemap.xml`, `robots.txt` and `qr/targets.json`. Run `tools/make-qr.py` only when `SITE` or the set of homes changes.

## 6.3 Manek (Next.js / TypeScript)

| Topic | Rule |
|---|---|
| Next.js 16 | Read `AGENTS.md` first: APIs differ from older versions (async `params`, `PageProps<"/route">` types from `npx next typegen`). The local docs are in `node_modules/next/dist/docs/` |
| TypeScript | `strict: true`. No `any`. Types for data live in `lib/data.ts` |
| Files | One component per file in `components/`, kebab-case names (`notify-form.tsx`), named exports (`export function NotifyForm`). Pages in `app/**/page.tsx` |
| Server vs client | Server components by default. Add `"use client"` only for state, effects or browser APIs. Anything that depends on today's date or the URL query renders on the client inside `Suspense` |
| Styling | Tailwind utilities with our tokens. Use `cn()` for conditional classes. Shared helpers in `app/globals.css` (`.btn-gold`, `.eyebrow`, `.section-title`). No inline colour values except brand gradients already defined |
| shadcn / Base UI | `components/ui/*` is vendored: change it with `npx shadcn add`, not by hand. Base UI uses the `render` prop, not `asChild`. `cn` comes from the `cn` package |
| 21st.dev | Fetch only the best match (free tier: 2 a day). Keep the structure and behaviour, restyle with our tokens, and add a header comment with the 21st.dev URL, id and "Manek changes: …" |
| Data | Content in `lib/data.ts`, formatting in `lib/format.ts`, form logic in `lib/enquiry.ts`. Components don't hard-code facts |
| Forms | Native inputs with visible labels and the shared `TextField` / `PhoneField`; validation in the component; submission via `sendEnquiry()`; honeypot field; focus the first error; move focus to the heading or status after a step |
| Images | `components/photo.tsx` (`<Photo name=…>`) for listing photos: Supabase WebP/JPEG with local fallback |
| Config | Keep the `@tailwindcss/turbopack` rule in `next.config.ts` (without it Tailwind silently stops working). Keep `output: "export"` |
| Lint | `npm run lint` (eslint-config-next core-web-vitals + TypeScript) must be clean. Don't silence rules with disable comments unless there's no alternative, and say why |

## 6.4 Git and PRs (both repos)

- **Branch names:** `review/<topic>` (e.g. `review/notify-me`). Never commit to `main` directly.
- **Commits:** a short summary line (imperative, ≤ 72 characters), a blank line, then bullet points of *what and why*, ending with the attribution lines the session provides. Commit generated files in the same commit as the change that produced them.
- **PRs:**
  - open them with the REST API (`gh api repos/<owner>/<repo>/pulls …`), because GraphQL is blocked in cloud sessions;
  - the description says **what changed**, **how it was verified**, and **"Review only, do not merge"**;
  - one topic per PR where possible.
- **Merges** are squash merges, only after the owner's explicit approval. Production deploys are batched.
- **Never commit:** secrets, `.env*`, `out/`, `.next/`, `node_modules/`, screenshots or test output.
