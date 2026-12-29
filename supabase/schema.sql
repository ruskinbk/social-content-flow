-- Run in Supabase SQL Editor. RLS is enabled; records are owned by the authenticated user.
create extension if not exists pgcrypto;

create table if not exists public.clients (
 id uuid primary key default gen_random_uuid(),
 owner_id uuid not null references auth.users(id) on delete cascade,
 name text not null check (char_length(name) between 1 and 120),
 created_at timestamptz not null default now()
);

create table if not exists public.social_accounts (
 id uuid primary key default gen_random_uuid(),
 owner_id uuid not null references auth.users(id) on delete cascade,
 client_id uuid references public.clients(id) on delete cascade,
 platform text not null check (platform in ('facebook','instagram','tiktok','youtube','x','linkedin')),
 account_name text,
 platform_account_id text,
 token_ciphertext text, -- encrypted server-side; never expose through client queries
 refresh_token_ciphertext text,
 token_expires_at timestamptz,
 status text not null default 'pending' check (status in ('pending','connected','expired','revoked','error')),
 created_at timestamptz not null default now(),
 unique(owner_id,platform,platform_account_id)
);

create table if not exists public.posts (
 id uuid primary key default gen_random_uuid(),
 owner_id uuid not null references auth.users(id) on delete cascade,
 client_id uuid references public.clients(id) on delete set null,
 title text not null,
 brief text not null default '',
 platforms text[] not null default '{}',
 captions jsonb not null default '{}'::jsonb,
 media jsonb not null default '[]'::jsonb,
 status text not null default 'draft' check (status in ('draft','queued','scheduled','publishing','published','failed','partial')),
 scheduled_at timestamptz,
 published_at timestamptz,
 publish_results jsonb not null default '[]'::jsonb,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create index if not exists posts_owner_created_idx on public.posts(owner_id,created_at desc);
create index if not exists posts_due_idx on public.posts(status,scheduled_at) where status='scheduled';

alter table public.clients enable row level security;
alter table public.social_accounts enable row level security;
alter table public.posts enable row level security;

drop policy if exists "Users manage own clients" on public.clients;
create policy "Users manage own clients" on public.clients for all using (auth.uid()=owner_id) with check (auth.uid()=owner_id);
drop policy if exists "Users view own social accounts" on public.social_accounts;
create policy "Users view own social accounts" on public.social_accounts for select using (auth.uid()=owner_id);
drop policy if exists "Users manage own posts" on public.posts;
create policy "Users manage own posts" on public.posts for all using (auth.uid()=owner_id) with check (auth.uid()=owner_id);

-- Private media bucket. Use signed URLs for platform media fetches where required.
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('social-media','social-media',false,524288000,array['image/jpeg','image/png','image/webp','image/gif','video/mp4','video/quicktime','video/webm'])
on conflict (id) do nothing;

create policy "Users upload own media" on storage.objects for insert to authenticated
with check (bucket_id='social-media' and (storage.foldername(name))[1]=auth.uid()::text);
create policy "Users read own media" on storage.objects for select to authenticated
using (bucket_id='social-media' and (storage.foldername(name))[1]=auth.uid()::text);
create policy "Users delete own media" on storage.objects for delete to authenticated
using (bucket_id='social-media' and (storage.foldername(name))[1]=auth.uid()::text);
