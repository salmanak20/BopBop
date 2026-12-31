-- Minimal stand-ins for objects the hosted Supabase platform provides, so the
-- migration can execute on plain PostgreSQL. This is NOT Supabase: there is no
-- GoTrue, PostgREST, Realtime server or Edge runtime behind it.
create role anon nologin;
create role authenticated nologin;
create role service_role nologin bypassrls;
create schema auth;
create schema extensions;
grant usage on schema public, auth, extensions to anon, authenticated, service_role;
create table auth.users (
  id uuid primary key default gen_random_uuid(),
  is_anonymous boolean not null default true,
  created_at timestamptz not null default now()
);
-- Same contract as Supabase: the verified JWT subject arrives as a setting.
create function auth.uid() returns uuid language sql stable as $$
  select nullif(nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'sub', '')::uuid
$$;
grant execute on function auth.uid() to anon, authenticated, service_role;
create publication supabase_realtime;
