# 5. Security

Both sites are static, with no server code of their own and no logins yet. That leaves two things to protect: the **enquiry data** in Supabase, and the **keys** that control the services.

## 5.1 Secrets and keys

| Secret | Where it lives | Never |
|---|---|---|
| Supabase **publishable** key (`sb_publishable_…`) | In site code (`SUPA` in Mativio, `SUPABASE` in Manek). Public by design; it can only do what the row-level security allows | — |
| Supabase **secret / service_role** key | Supabase dashboard only; used for photo uploads from a work session, held in memory, never printed | In a repo, a site, chat, a commit or a screenshot |
| Supabase access token (management API) | The cloud environment's network secrets | In a repo; it expires and must be rotated (current one: 9 Dec) |
| Resend API key, `ALERT_TO`, webhook secret | Supabase Edge Function secrets and Vault | In a repo or in chat |
| Netlify personal access token | Not stored (declined); the owner may add one via the secure form | — |
| 21st.dev API key | MCP configuration only. Rotate it if it was ever pasted in chat | In a repo |

Both `CLAUDE.md` files forbid secrets in the repo. Before every PR, check the diff for `sb_secret`, `service_role`, `re_` (Resend) and `eyJ` (JWTs). There should be none.

## 5.2 Database access (Supabase)

- **Row-level security is on** for `public.enquiries`.
- The public roles (`anon`, `authenticated`) get **column-level INSERT** on the form columns only. They can't set `id`, `created_at` or `status`, and the policy requires `status = 'new'`.
- There are **no SELECT, UPDATE or DELETE** policies, so the public can't read anyone's enquiry, even their own. Requests use `Prefer: return=minimal`.
- **Validation in the database:**
  - length limits on every column;
  - an allowed list of `form` and `status` values;
  - non-empty `name`;
  - phone **or** email present.
- **Throttle:** at most 5 submissions per phone or email per 10 minutes (security-definer trigger, with execution revoked from the public).
- **Storage:** bucket `site-assets` is public-read only. Uploads with the publishable key are refused (checked 9 Dec 2026).
- **Edge Function** `notify-enquiry`:
  - `verify_jwt = false`, but it requires the shared `x-webhook-secret` that only the database trigger knows (read from Vault);
  - it does nothing until its secrets are set.
- Schema changes only go through reviewed migrations.

## 5.3 Abuse and spam

| Layer | Protection |
|---|---|
| Form | Hidden honeypot field: if it's filled in, the site pretends success and sends nothing |
| Client validation | Phone format, email format, required fields, message length |
| Database | Length limits, check constraints, the throttle trigger |
| Owner | `status = 'spam'` to mark junk |
| Later, if needed | Cloudflare Turnstile or hCaptcha on the forms, verified in an Edge Function |

## 5.4 Transport and headers

- HTTPS everywhere (Netlify and Supabase certificates).
- `X-Robots-Tag: noindex, nofollow` on every page in test mode (Mativio `_headers`, Manek `netlify.toml`), plus `robots` meta on Manek.
- **To add before launch** (both sites), and test on a preview first, since the inline scripts and styles need care on Mativio:
  - `Content-Security-Policy`:
    - `default-src 'self'`;
    - `img-src 'self' https://ctzlfdfshdbhkydmwuss.supabase.co data:`;
    - `connect-src 'self' https://ctzlfdfshdbhkydmwuss.supabase.co`;
    - fonts from Google on Mativio;
    - `frame-src` for YouTube when videos exist;
    - `script-src` for the Pannellum CDN.
  - `Referrer-Policy: strict-origin-when-cross-origin`
  - `X-Content-Type-Options: nosniff`
  - `Permissions-Policy: camera=(), microphone=(), geolocation=()`
  - `Strict-Transport-Security` once the own domain is in place.
- External links that open a new tab use `rel="noopener"`.
- User text is never inserted as HTML:
  - **Mativio** passes every value through `esc()`;
  - **Manek** relies on React escaping;
  - the only `dangerouslySetInnerHTML` is JSON-LD built from the site's own data, with `<` escaped.

## 5.5 Privacy (DPDP Act 2023 and Rules 2025)

- **Collect only what's needed to reply:** name, phone, optional email, the request details.
- **Consent:** every form shows a consent line linking to the Privacy Policy. Alerts add "Reply STOP at any time".
- **Purpose limitation:** enquiry data is used only to reply about homes. No marketing lists, no sharing.
- **Rights:** access, correction and erasure on request. Grievance response within 90 days. Breach notice to the Board and affected people.
- **Retention:** set a period before launch (suggested: 12 months after the last contact), then delete.
- **On the device:** only the theme choice and the grid/list choice are stored, and they're never sent anywhere.
- **Privacy Policy rule:** don't name Netlify or any host as the holder of user data (an own domain is coming).
- **Analytics** (when added): privacy-friendly, with no personal data unless the visitor consents.
- **The owner's private financial notes** (valuations, forecasts) never go into either repo or site.

## 5.6 Change control

- Branch protection by convention: only the owner approves merges to `main`. Agents never merge without the owner's explicit OK.
- Every change goes through a PR with a description of what changed and how it was verified, plus a deploy preview.
- Dependencies (Manek):
  - keep Next.js and React on supported versions;
  - review `npm audit` output when upgrading;
  - commit `package-lock.json`.
- Supabase:
  - two-factor authentication on the owner's account;
  - keep the free-plan project active (free projects pause after inactivity);
  - pause or delete the unused Singapore project.

## 5.7 Incident checklist

1. **Leaked key:**
   - rotate it in the provider immediately (Supabase → API keys, Resend, Netlify, 21st.dev);
   - update the stored secret;
   - check the logs.
2. **Spam flood:**
   - tighten the throttle or add Turnstile;
   - mark rows `spam`.
3. **Personal data exposed:**
   - stop the cause;
   - record what, when and who;
   - notify per the DPDP Rules;
   - tell affected people.
4. **Site defaced or broken:** roll back in Netlify to the last good deploy (no credit cost), then fix on a branch.
