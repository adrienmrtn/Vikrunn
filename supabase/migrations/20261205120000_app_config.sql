-- Settings the app reads at launch, changed from the dashboard or in SQL without a new build.
-- Anyone can read them (the app reads them before any sign-in); nobody can write them from the app.
--
--   paywall_variant  "a": the yearly plan only, at its yearly price.
--                    "b": the yearly and the monthly plans side by side (the yearly still at its
--                         yearly price, never turned into a price per month).
--   gift_variant     "a": the welcome gift with its price per week, under the yearly price.
--                    "b": the welcome gift at its yearly price only.
--
-- Change one:  update public.app_config set value = '"b"' where key = 'paywall_variant';

create table if not exists public.app_config (
    key text primary key,
    value jsonb not null,
    updated_at timestamptz not null default now()
);

alter table public.app_config enable row level security;

drop policy if exists "app_config_read_all" on public.app_config;
create policy "app_config_read_all" on public.app_config for select to anon, authenticated
    using (true);

grant select on public.app_config to anon, authenticated;

insert into public.app_config (key, value) values
    ('paywall_variant', '"a"'),
    ('gift_variant', '"b"')
on conflict (key) do nothing;
