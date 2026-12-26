 -- Profiles: username and display name, linked to the login account
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text unique,
  display_name text,
  is_guest boolean not null default false,
  created_at timestamptz not null default now()
);

-- Series (created by creators later; for now we add them by hand)
create table public.series (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  synopsis text,
  is_comic boolean not null default false,
  status text not null check (status in ('ongoing', 'completed')),
  cover_path text,
  created_at timestamptz not null default now()
);

create table public.series_languages (
  series_id uuid not null references public.series(id) on delete cascade,
  language text not null,
  primary key (series_id, language)
);

-- Episodes: one row per series, language and episode number
create table public.episodes (
  id uuid primary key default gen_random_uuid(),
  series_id uuid not null references public.series(id) on delete cascade,
  language text not null,
  number int not null check (number > 0),
  title text,
  free_at timestamptz,
  unique (series_id, language, number)
);

-- Coins: one wallet per user, never below zero
create table public.wallets (
  user_id uuid primary key references auth.users(id) on delete cascade,
  coins int not null default 0 check (coins >= 0)
);

-- Ledger of every coin change
create table public.coin_transactions (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  delta int not null,
  reason text not null,
  created_at timestamptz not null default now()
);

-- Which user unlocked which episode, and how
create table public.episode_unlocks (
  user_id uuid not null references auth.users(id) on delete cascade,
  episode_id uuid not null references public.episodes(id) on delete cascade,
  method text not null check (method in ('free', 'coins', 'ad', 'early_access')),
  unlocked_at timestamptz not null default now(),
  primary key (user_id, episode_id)
);

-- Create a profile and wallet for every new account, including guests
create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id) values (new.id);
  insert into public.wallets (user_id) values (new.id);
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Row Level Security: turn it on for every table
alter table public.profiles enable row level security;
alter table public.series enable row level security;
alter table public.series_languages enable row level security;
alter table public.episodes enable row level security;
alter table public.wallets enable row level security;
alter table public.coin_transactions enable row level security;
alter table public.episode_unlocks enable row level security;

-- Public catalogue: anyone, including guests, can read series and episodes
create policy "read series" on public.series for select to anon, authenticated using (true);
create policy "read series languages" on public.series_languages for select to anon, authenticated using (true);
create policy "read episodes" on public.episodes for select to anon, authenticated using (true);

-- Profiles: users see and edit only their own profile
create policy "read own profile" on public.profiles for select to authenticated using ((select auth.uid()) = id);
create policy "update own profile" on public.profiles for update to authenticated
  using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

-- Wallet, coin history and unlocks: users can read only their own rows.
-- No insert, update or delete policies, so the app can't change them.
create policy "read own wallet" on public.wallets for select to authenticated using ((select auth.uid()) = user_id);
create policy "read own coin history" on public.coin_transactions for select to authenticated using ((select auth.uid()) = user_id);
create policy "read own unlocks" on public.episode_unlocks for select to authenticated using ((select auth.uid()) = user_id);

-- API access: grant only what each role needs
grant select on public.series, public.series_languages, public.episodes to anon, authenticated;
grant select, update on public.profiles to authenticated;
grant select on public.wallets, public.coin_transactions, public.episode_unlocks to authenticated;
