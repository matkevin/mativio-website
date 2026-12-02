-- Mativio: website enquiries.
-- Every website form (book a viewing / ask a question, notify me, requirement alerts, contact) adds one row.
-- Visitors (the public "anon" key) can only INSERT, and only the listed columns. Nobody can read, change or
-- delete rows through the public API; the owner reads them in the Supabase dashboard (or, later, the admin panel).

create table if not exists public.enquiries (
  id            uuid primary key default gen_random_uuid(),
  created_at    timestamptz not null default now(),
  form          text not null check (form in ('enquiry', 'notify', 'requirement', 'contact')),
  home          text check (char_length(home) <= 200),
  ref           text check (char_length(ref) <= 20),
  kind          text check (char_length(kind) <= 40),
  viewing_type  text check (char_length(viewing_type) <= 40),
  viewing_date  text check (char_length(viewing_date) <= 20),
  slot          text check (char_length(slot) <= 20),
  name          text not null check (char_length(btrim(name)) between 1 and 120),
  phone         text check (char_length(phone) <= 30),
  email         text check (char_length(email) <= 200),
  message       text check (char_length(message) <= 4000),
  locality      text check (char_length(locality) <= 80),
  size          text check (char_length(size) <= 40),
  budget        text check (char_length(budget) <= 40),
  move_in       text check (char_length(move_in) <= 40),
  page          text check (char_length(page) <= 300),
  status        text not null default 'new' check (status in ('new', 'contacted', 'viewing_booked', 'closed', 'spam')),
  constraint enquiries_reachable check (coalesce(phone, '') <> '' or coalesce(email, '') <> '')
);

comment on table public.enquiries is 'Website enquiries. Public key may insert only; status is managed by the owner.';
create index if not exists enquiries_created_at_idx on public.enquiries (created_at desc);
create index if not exists enquiries_phone_idx on public.enquiries (phone, created_at desc);
create index if not exists enquiries_email_idx on public.enquiries (email, created_at desc);

alter table public.enquiries enable row level security;

-- Column-level privileges: visitors can fill in the form fields only (not id, created_at or status).
revoke all on public.enquiries from anon, authenticated;
grant insert (form, home, ref, kind, viewing_type, viewing_date, slot, name, phone, email, message,
              locality, size, budget, move_in, page)
  on public.enquiries to anon, authenticated;

drop policy if exists "Website visitors can submit enquiries" on public.enquiries;
create policy "Website visitors can submit enquiries" on public.enquiries
  for insert to anon, authenticated
  with check (status = 'new');
-- No SELECT / UPDATE / DELETE policies: with RLS on, those are denied for anon and authenticated.

-- Basic abuse protection: at most 5 submissions from the same phone or email in 10 minutes.
create or replace function public.enquiries_throttle()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if (select count(*) from public.enquiries e
      where e.created_at > now() - interval '10 minutes'
        and ((coalesce(new.phone, '') <> '' and e.phone = new.phone)
          or (coalesce(new.email, '') <> '' and e.email = new.email))) >= 5 then
    raise exception 'Too many submissions, please try again later' using errcode = 'P0001';
  end if;
  return new;
end;
$$;
revoke all on function public.enquiries_throttle() from public, anon, authenticated;

drop trigger if exists enquiries_throttle on public.enquiries;
create trigger enquiries_throttle before insert on public.enquiries
  for each row execute function public.enquiries_throttle();
