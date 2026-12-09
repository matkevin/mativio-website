# 4. Database

**Supabase project:** `Mativio-Mumbai`, ref `ctzlfdfshdbhkydmwuss`, region **ap-south-1 (Mumbai)**, Postgres 17, free plan. Both sites use it.

**Migrations** live in `mativio-website/supabase/migrations/` and are the only way the schema changes:
- written and reviewed in a PR;
- applied to the live project when merged.

## 4.1 Tables today

### `public.enquiries` (migration `20261202120000_enquiries.sql`, applied)

One row per form submission from either site.

| Column | Type | Rule | Filled by |
|---|---|---|---|
| `id` | uuid PK | `gen_random_uuid()` | database |
| `created_at` | timestamptz | `now()` | database |
| `form` | text, not null | one of `enquiry`, `notify`, `requirement`, `contact` | site |
| `home` | text | ≤ 200 | enquiry, notify |
| `ref` | text | ≤ 20 (`MTV-####` / `MNK-####`) | enquiry |
| `kind` | text | ≤ 40 ("Request a viewing" / "Ask a question") | enquiry |
| `viewing_type` | text | ≤ 40 ("In person" / "Video call") | enquiry |
| `viewing_date` | text | ≤ 20 (`YYYY-MM-DD`) | enquiry |
| `slot` | text | ≤ 20 ("5:00 PM") | enquiry |
| `name` | text, not null | 1–120 after trimming | all |
| `phone` | text | ≤ 30, international format | all but contact |
| `email` | text | ≤ 200 | optional |
| `message` | text | ≤ 4000 | enquiry, contact |
| `locality`, `size`, `budget`, `move_in` | text | ≤ 80 / 40 / 40 / 40 | requirement |
| `page` | text | ≤ 300 (path + query) | site |
| `status` | text, not null | `new` (default), `contacted`, `viewing_booked`, `closed`, `spam` | owner only |
| constraint `enquiries_reachable` | | phone **or** email must be present | |

Indexes: `created_at desc`, `(phone, created_at desc)`, `(email, created_at desc)`.

**Access** (see `05-security.md`):
- RLS on.
- `anon` and `authenticated` may **insert only** the form columns, with `status = 'new'`.
- No select, update or delete for anyone except the owner through the dashboard (service role).

**Throttle:** trigger `enquiries_throttle` rejects a sixth submission from the same phone or email within 10 minutes (`P0001`).

**How the sites write a row:**
```
POST https://ctzlfdfshdbhkydmwuss.supabase.co/rest/v1/enquiries
apikey / Authorization: Bearer <publishable key>
Prefer: return=minimal           ← nothing is read back
{ "form": "enquiry", "home": "...", "ref": "MNK-3772", ... }
```

- Empty values are left out.
- **Mativio:** `toSupa()` in `index.html`.
- **Manek:** `sendEnquiry()` in `lib/enquiry.ts`.

## 4.2 Alerts (PR #12, ready, not deployed)

Migration `20261207090000_enquiry_alerts.sql`:
- an `after insert` trigger on `enquiries` calls `pg_net` to POST the new row to the Edge Function `notify-enquiry`;
- it authenticates with a shared secret read from **Vault** (`ENQUIRY_WEBHOOK_SECRET`);
- it's asynchronous and swallows errors, so an alert problem never blocks an enquiry.

The function checks the `x-webhook-secret`, then emails the owner through Resend. Reply-to is the visitor's email. Function secrets: `RESEND_API_KEY`, `ALERT_TO`, optional `ALERT_FROM`.

## 4.3 Storage

| Bucket | Public | Contents | Limits |
|---|---|---|---|
| `site-assets` | read-only to everyone | `photos/<name>.jpg` and `photos/<name>.webp` (14 photos, uploaded 9 Dec 2026) | 5 MB per file; JPEG, WebP, PNG only; `cache-control: max-age=86400` |

- Uploads need the secret key, so the public can't upload (an upload with the publishable key is refused).
- Each photo also exists in the repositories as a fallback.

## 4.4 Working with the data

- **Reading enquiries:** Supabase dashboard → Table editor → `enquiries`, sorted by `created_at`. Set `status` as you follow up.
- **Telling the sites apart:** `ref` starts `MTV-` (Mativio) or `MNK-` (Manek). `page` shows the exact page.
- **Test rows:** tests intercept POSTs, so none should exist. Any agreed live test is named "Test …" and marked `spam` or deleted afterwards.
- **Retention** (to put in the Privacy Policy before launch): suggested 12 months after the last contact for enquiries that didn't become tenancies, then delete.

## 4.5 Planned schema (Phase 2+, proposed, not built)

These are drafts for review. Each becomes its own migration and PR when its phase starts.

| Table | Purpose | Key columns |
|---|---|---|
| `homes` | Replaces `P` / `HOMES` | `id` (slug), `title`, `locality_id`, `type`, `bhk`, `furnishing`, `rent` (int, null = on request), `from_price`, `deposit`, `status`, `available_from`, `units`, `baths`, `sqft`, `parking`, `about`, `seo`, `featured`, `listed_at` |
| `localities` | Replaces `LOC` / `LOCALITIES` + `NB` / `GUIDE` | `id`, `name`, `area`, `tagline`, `about`, `fact`, `guide` (jsonb) |
| `home_photos` | Photo order and labels | `home_id`, `path`, `title`, `category`, `confirmed`, `whole`, `sort` |
| `profiles` | Login identities | `user_id` (auth.users), `role` (`owner` / `tenant`), `name`, `phone` |
| `tenancies` | Who lives where | `home_id`, `unit`, `tenant_id`, `start`, `end`, `rent`, `deposit`, `status` |
| `rent_dues` | Rent tracker | `tenancy_id`, `month`, `amount`, `paid_at`, `method`, `receipt_no` |
| `maintenance_requests` | Tenant repairs with SLAs | `tenancy_id`, `category`, `urgency`, `description`, `photos`, `status` (open → assigned → in_progress → resolved), `due_by`, `resolved_at` |
| `cctv_devices` | CCTV health | `building`, `name`, `kind`, `last_seen`, `recording`, `storage_free` |

Access model for these:
- **Public:** read `homes`, `localities` and `home_photos` (published only).
- **Owner role:** everything.
- **Tenant role:** only their own `tenancies`, `rent_dues` and `maintenance_requests` (RLS on `auth.uid()`).
- **`enquiries`:** stays insert-only for the public.
