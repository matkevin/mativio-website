# Blueprint — Mativio and Manek websites

One set of documents for **both** websites the family runs, written on 9 Dec 2026. The same files live in both repositories (`docs/blueprint/`). When you change one, change the other in the same batch.

| Site | Repository | Brand | Hosting | Role today |
|---|---|---|---|---|
| **Mativio** | `matkevin/mativio-website` | MATIVIO | Netlify `mativio-website` → https://mativio-website.netlify.app | The live site (test mode, hidden from search engines) |
| **Manek** | `matkevin/mativio-next` | MANEK | Netlify `manek-next` → https://manek-next.netlify.app | The Next.js rebuild that will replace Mativio once it does everything Mativio does |

Both sites show the same homes, use the same Supabase database and follow the same rules. Where they differ, each document has a **Mativio** and a **Manek** note.

| # | Document | Answers |
|---|---|---|
| 1 | [Product requirements](01-product-requirements.md) | Who it's for, what it must do, what "done" means, what's next |
| 2 | [Design system](02-design-system.md) | Brand, tokens, type, layout, components, motion, accessibility |
| 3 | [Architecture](03-architecture.md) | How each site is built, routed, generated, hosted and deployed |
| 4 | [Database](04-database.md) | The `enquiries` table today, alerts, and the planned tables for later phases |
| 5 | [Security](05-security.md) | Keys, access rules, abuse protection, privacy law, headers, incidents |
| 6 | [Code style](06-code-style.md) | How to write code, content and commits in each repo |
| 7 | [Testing](07-testing.md) | What to check before every review, and how, without sending real enquiries |

**Sources.** These documents summarise and replace nothing. The detailed living references stay where they are: `docs/brand-guidelines.md`, `docs/design-system.md`, `docs/user-journeys.md`, `docs/property-data.md`, `docs/project-status.md` and `docs/product-roadmap.md` in `mativio-website`, and `docs/21st-component-map.md` in `mativio-next`. If a detail here disagrees with them, the more specific document wins. Fix this one.

**Rules that apply everywhere** (from both `CLAUDE.md` files):
1. The owner approves every change that goes live; nothing merges to `main` without it.
2. Work happens on `review/*` branches with a PR and a free deploy preview.
3. Production deploys are batched (about 15 Netlify credits each).
4. Property facts come only from the owner. Unknowns show "TBC" or "Price on request".
5. No secrets in either repository.
