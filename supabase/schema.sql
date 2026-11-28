create extension if not exists pgcrypto;

create table if not exists public.wallpapers (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  category text not null default 'Other',
  tags text[] not null default '{}',
  media_url text,
  likes integer not null default 0,
  created_at timestamptz not null default now()
);

alter table public.wallpapers enable row level security;

drop policy if exists "Wallpapers are publicly readable" on public.wallpapers;
create policy "Wallpapers are publicly readable"
on public.wallpapers for select
using (true);

insert into storage.buckets (id, name, public)
values ('wallpapers', 'wallpapers', true)
on conflict (id) do nothing;
