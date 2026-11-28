-- Breaking Bread: database setup for Supabase.
-- Paste all of this into Supabase → SQL Editor → New query, then press Run.
--
-- Who can do what:
--   Everyone (the public map): can READ the date, shop, loaves, route and stops of each run.
--                               They can NOT read the times of day or the raw GPS points.
--   Signed-in recorders:        can add, change and delete their OWN runs.
--   Only people you add in Supabase → Authentication → Users can sign in
--   (turn off "Allow new users to sign up" so nobody can create their own account).

create table if not exists public.bread_runs (
  id          uuid primary key default gen_random_uuid(),
  client_id   text not null unique,              -- the run's id on the phone
  owner       uuid not null default auth.uid() references auth.users(id) on delete cascade,
  run_date    date not null,
  shop        text not null default '',
  bought      int  not null default 0,
  loaves      int  not null default 0,
  stops_count int  not null default 0,
  distance_m  int  not null default 0,
  minutes     int,
  legs        jsonb not null default '[]',       -- route lines, no timestamps
  stops       jsonb not null default '[]',       -- street, loaves, position; no timestamps
  started_at  timestamptz,                        -- private
  ended_at    timestamptz,                        -- private
  detail      jsonb,                              -- private: full GPS track with times
  created_at  timestamptz not null default now()
);

alter table public.bread_runs enable row level security;

-- The public may read only these columns.
revoke all on public.bread_runs from anon, authenticated;
grant select (id, run_date, shop, bought, loaves, stops_count, distance_m, legs, stops)
  on public.bread_runs to anon;
grant select, insert, update, delete on public.bread_runs to authenticated;

drop policy if exists "anyone can read runs"      on public.bread_runs;
drop policy if exists "recorders add own runs"    on public.bread_runs;
drop policy if exists "recorders change own runs" on public.bread_runs;
drop policy if exists "recorders delete own runs" on public.bread_runs;

create policy "anyone can read runs"      on public.bread_runs for select using (true);
create policy "recorders add own runs"    on public.bread_runs for insert to authenticated with check (owner = auth.uid());
create policy "recorders change own runs" on public.bread_runs for update to authenticated using (owner = auth.uid()) with check (owner = auth.uid());
create policy "recorders delete own runs" on public.bread_runs for delete to authenticated using (owner = auth.uid());
