# 7. Testing

**Golden rule:** tests must **never send a real enquiry**. Both sites post to the one live Supabase table, so every browser test intercepts `POST` requests (Playwright `page.route`) and answers them itself. Don't submit forms on the live site or a preview unless the owner asks.

## 7.1 What to check before asking for review (every PR)

| Check | Mativio | Manek |
|---|---|---|
| Build | `node tools/build-home-pages.mjs` (if `P`/`LOC` changed); open the site through a static server | `npm run build`: the static export must succeed |
| Static checks | — (no build step) | `npm run lint` and `npx tsc --noEmit`, both clean |
| Widths and themes | **1440, 1024, 834, 390, 320** in **light and dark** | Same |
| Layout | No sideways scroll (`scrollWidth ≤ innerWidth`); button labels don't wrap on phones | Same |
| Structure | Exactly one visible H1 per view | Same, per page and per form step |
| Console | No errors (`console` and `pageerror` listeners) | Same |
| Photos | All visible images load; with Supabase **blocked** (`route.abort()`), all still load from the local copies | Same |
| Forms (POSTs intercepted) | See §7.2 | See §7.2 |
| Contrast | `tools/audit/measure.py` (reads CSS colours; re-check gradients by eye or with pixel sampling) | Spot-check new colours with a contrast checker; tokens are pre-checked |
| Screenshots | Attach or describe 1440-light and 390-dark for changed views | Same |
| Preview | Open the PR deploy preview once it's built | Same |

## 7.2 Form test cases (both sites)

| # | Case | Expected |
|---|---|---|
| 1 | Open "Request a viewing" from a home | Home preselected; sub-line "Title · BHK · rent" |
| 2 | Submit empty | Errors for time, name and phone; each field `aria-invalid` with `aria-describedby` pointing at its message; focus on the first error |
| 3 | Day strip ← →, time grid ← → ↑ ↓ | Focus moves; taken times skipped; choosing a time clears its error |
| 4 | Bad email `bad@` | Email error only |
| 5 | Foreign number typed as `+44 7700 900123` with +91 selected | Saved as `+44 7700900123` |
| 6 | Valid → review | "Check your details" lists the home, request, viewing type, preferred time, name, mobile and email; focus on the heading |
| 7 | Confirm (intercepted 201) | One POST to `/rest/v1/enquiries` with `Prefer: return=minimal` and the expected fields only; confirmation with the reference (`MTV-`/`MNK-`) |
| 8 | Confirm (intercepted 500) | "Almost there, <name>"; details kept; Try again returns to the review |
| 9 | "Ask a question" with a short message | Message error (10+ characters) |
| 10 | Notify me on a `let` home | Status heading; success locks the fields and announces the thank-you; failure keeps them open |
| 11 | "Get alerts for <locality>" | Alert form opens with that locality preselected; POST has `form: requirement` |
| 12 | Honeypot filled | Shows success, sends nothing |

## 7.3 Tools

| Tool | Where | Use |
|---|---|---|
| `tools/audit/measure.py` | Mativio | Responsive and contrast measurements across 12 widths × 12 views × 2 themes |
| `tools/audit/functional.py` | Mativio | Keyboard, filters, sheet, gallery, forms (POSTs intercepted) |
| `tools/audit/phone_test.py`, `drawer_reveal_test.py` | Mativio | Phone-specific journeys; filter sheet and scroll reveals |
| Playwright (Node) scripts | Manek | Same checks against `out/` served locally. Chromium is pre-installed in cloud sessions; don't reinstall Playwright. Launch with the proxy and bypass `localhost` |
| Lighthouse + axe-core | Both, **not yet run** | Run on a deploy preview before launch: performance, accessibility, best practices, SEO (expect SEO to flag `noindex` in test mode) |
| Real devices | Both, **not yet done** | iPhone Safari and an Android Chrome phone: forms, keyboard, sticky bar, gallery swipe |
| Screen reader | Both, **not yet done** | VoiceOver (iOS/macOS) or NVDA: headings, forms, errors, dialogs, time picker |
| 200% zoom | Both, **not yet done** | No loss of content or function |

## 7.4 Database tests

- **New migrations** are tested on a local Postgres (or a Supabase branch) before review:
  - RLS on;
  - the public can insert allowed columns only;
  - the public **can't** select, update or delete;
  - constraints reject bad values;
  - the throttle triggers on the sixth row.
- **After applying a migration** to the live project, verify with the REST API: an insert with a throwaway reachable value is only done if the owner agrees. Otherwise check the policies and grants through SQL.
- **Storage:** an upload with the publishable key must be refused, and the public URL must return `200` with the right content type.

## 7.5 Recommended next steps

1. Move the Manek browser checks into a committed `tests/` folder with `@playwright/test` (POST interception built in) and an `npm run test:e2e` script, run with `--trace off`.
2. Add a GitHub Action on PRs (Manek): `npm ci`, `lint`, `tsc`, `build`, then the Playwright suite against `out/`. It costs no Netlify credits.
3. Add a small unit test file for `lib/enquiry.ts` (`phoneOf`, `viewingDays`) and `lib/format.ts` (`rentText`, `byRelevance`).
4. Run Lighthouse and axe on the next deploy previews of both sites, and record the scores in `docs/project-status.md`.
5. Before launch: real-device, screen-reader and 200% zoom passes, and one agreed end-to-end enquiry that reaches the owner's email.
