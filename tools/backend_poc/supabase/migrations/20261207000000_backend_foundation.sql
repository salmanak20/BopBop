-- Local evaluation foundation only. Do not apply to a hosted project without
-- provider, privacy, retention, and security approval.
create extension if not exists pgcrypto with schema extensions;

create table if not exists public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  alias text not null check (char_length(alias) between 1 and 24),
  created_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table if not exists public.rooms (
  id uuid primary key default gen_random_uuid(),
  host_user_id uuid not null references auth.users(id),
  game_id text check (game_id in ('judgeALot', 'wrongos', 'slangClash', 'roastAThing')),
  status text not null default 'lobby' check (status in ('lobby', 'playing', 'closed')),
  phase text not null default 'lobby',
  version bigint not null default 0 check (version >= 0),
  expires_at timestamptz not null default now() + interval '2 hours',
  created_at timestamptz not null default now(),
  closed_at timestamptz
);

-- Room join capabilities are separate so room members cannot read their hash.
create table if not exists public.room_join_codes (
  room_id uuid primary key references public.rooms(id) on delete cascade,
  code_hash bytea not null unique
);

create table if not exists public.room_members (
  room_id uuid not null references public.rooms(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  alias_snapshot text not null check (char_length(alias_snapshot) between 1 and 24),
  role text not null check (role in ('host', 'player')),
  ready boolean not null default false,
  connected_at timestamptz,
  left_at timestamptz,
  joined_at timestamptz not null default now(),
  primary key (room_id, user_id)
);
create unique index if not exists room_one_active_host
  on public.room_members(room_id) where role = 'host' and left_at is null;
create index if not exists room_members_by_user on public.room_members(user_id, room_id);

create table if not exists public.command_receipts (
  user_id uuid not null references auth.users(id) on delete cascade,
  idempotency_key uuid not null,
  room_id uuid not null references public.rooms(id) on delete cascade,
  request_hash bytea not null,
  response jsonb not null,
  created_at timestamptz not null default now(),
  primary key (user_id, idempotency_key)
);
create table if not exists public.room_create_receipts (
  user_id uuid not null references auth.users(id) on delete cascade,
  idempotency_key uuid not null,
  request_hash bytea not null,
  response jsonb not null,
  created_at timestamptz not null default now(),
  primary key (user_id, idempotency_key)
);

create table if not exists public.rounds (
  id uuid primary key default gen_random_uuid(),
  room_id uuid not null references public.rooms(id) on delete cascade,
  round_number integer not null check (round_number > 0),
  prompt_id text,
  phase text not null default 'lobby',
  version bigint not null default 0 check (version >= 0),
  created_at timestamptz not null default now(),
  closed_at timestamptz,
  unique (room_id, round_number)
);
create table if not exists public.submissions (
  id uuid primary key default gen_random_uuid(),
  round_id uuid not null references public.rounds(id) on delete cascade,
  author_user_id uuid not null references auth.users(id),
  body text not null check (char_length(body) between 1 and 1000),
  state text not null default 'pending' check (state in ('pending', 'visible', 'hidden', 'removed')),
  created_at timestamptz not null default now(),
  unique (round_id, author_user_id)
);
create table if not exists public.votes (
  id uuid primary key default gen_random_uuid(),
  round_id uuid not null references public.rounds(id) on delete cascade,
  voter_user_id uuid not null references auth.users(id),
  submission_id uuid not null references public.submissions(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (round_id, voter_user_id)
);
create table if not exists public.blocks (
  blocker_user_id uuid not null references auth.users(id) on delete cascade,
  blocked_user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_user_id, blocked_user_id),
  check (blocker_user_id <> blocked_user_id)
);

create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_user_id uuid not null references auth.users(id),
  room_id uuid references public.rooms(id) on delete set null,
  round_id uuid references public.rounds(id) on delete set null,
  content_id text not null check (char_length(content_id) between 1 and 128),
  reason text not null check (reason in ('harassment', 'hate', 'threat', 'sexual', 'personalInfo', 'other')),
  status text not null default 'open' check (status in ('open', 'triaged', 'actioned', 'dismissed')),
  created_at timestamptz not null default now(),
  reviewed_at timestamptz
);
create table if not exists public.moderation_actions (
  id uuid primary key default gen_random_uuid(),
  report_id uuid not null references public.reports(id),
  moderator_user_id uuid not null references auth.users(id),
  action_code text not null check (action_code in ('remove', 'restore', 'dismiss', 'warn', 'suspend')),
  reason_code text not null,
  created_at timestamptz not null default now()
);
create index if not exists reports_opened_at on public.reports(status, created_at);
create index if not exists reports_by_reporter on public.reports(reporter_user_id, created_at desc);

alter table public.profiles enable row level security;
alter table public.rooms enable row level security;
alter table public.room_join_codes enable row level security;
alter table public.room_members enable row level security;
alter table public.command_receipts enable row level security;
alter table public.room_create_receipts enable row level security;
alter table public.reports enable row level security;
alter table public.rounds enable row level security;
alter table public.submissions enable row level security;
alter table public.votes enable row level security;
alter table public.blocks enable row level security;
alter table public.moderation_actions enable row level security;

drop policy if exists profile_self_read on public.profiles;
create policy profile_self_read on public.profiles for select to authenticated
  using (user_id = (select auth.uid()));
drop policy if exists profile_self_create on public.profiles;
create policy profile_self_create on public.profiles for insert to authenticated
  with check (user_id = (select auth.uid()));
drop policy if exists profile_self_update on public.profiles;
create policy profile_self_update on public.profiles for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create or replace function public.is_active_room_member(p_room_id uuid)
returns boolean language sql stable security definer set search_path = pg_catalog
as $$ select exists (select 1 from public.room_members m
  where m.room_id = p_room_id and m.user_id = auth.uid() and m.left_at is null) $$;
revoke all on function public.is_active_room_member(uuid) from public, anon;
grant execute on function public.is_active_room_member(uuid) to authenticated;

drop policy if exists room_member_read on public.rooms;
create policy room_member_read on public.rooms for select to authenticated
  using (public.is_active_room_member(id));
drop policy if exists room_member_list on public.room_members;
create policy room_member_list on public.room_members for select to authenticated
  using (public.is_active_room_member(room_id));
drop policy if exists own_report_read on public.reports;
create policy own_report_read on public.reports for select to authenticated
  using (reporter_user_id = (select auth.uid()));
drop policy if exists own_block_read on public.blocks;
create policy own_block_read on public.blocks for select to authenticated
  using (blocker_user_id = (select auth.uid()));
drop policy if exists own_block_create on public.blocks;
create policy own_block_create on public.blocks for insert to authenticated
  with check (blocker_user_id = (select auth.uid()));
drop policy if exists own_block_remove on public.blocks;
create policy own_block_remove on public.blocks for delete to authenticated
  using (blocker_user_id = (select auth.uid()));

-- All room membership and room-state writes go through these transaction-scoped
-- SECURITY DEFINER routines. There are deliberately no client write policies.
create or replace function public.create_room(p_alias text, p_idempotency_key uuid)
returns jsonb language plpgsql security definer set search_path = pg_catalog
as $$
declare v_user uuid := auth.uid(); v_room public.rooms; v_alias text := btrim(p_alias);
  v_code text; v_alphabet constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; v_attempt integer := 0;
  v_hash bytea; v_prior public.room_create_receipts; v_response jsonb;
begin
  if v_user is null then raise exception 'not_authenticated' using errcode = '42501'; end if;
  if p_idempotency_key is null then raise exception 'invalid_idempotency_key' using errcode = '22023'; end if;
  if v_alias is null or char_length(v_alias) not between 1 and 24 then raise exception 'invalid_alias' using errcode = '22023'; end if;
  v_hash := extensions.digest(convert_to(v_alias, 'UTF8'), 'sha256');
  perform pg_advisory_xact_lock(hashtextextended(v_user::text || p_idempotency_key::text, 0));
  select * into v_prior from public.room_create_receipts where user_id = v_user and idempotency_key = p_idempotency_key;
  if found then
    if v_prior.request_hash <> v_hash then raise exception 'idempotency_key_reused' using errcode = '23505'; end if;
    return v_prior.response;
  end if;
  loop
    v_attempt := v_attempt + 1;
    v_code := '';
    for i in 1..6 loop
      v_code := v_code || substr(v_alphabet, 1 + (get_byte(extensions.gen_random_bytes(1), 0) % 32), 1);
    end loop;
    insert into public.rooms(host_user_id) values (v_user) returning * into v_room;
    begin
      insert into public.room_join_codes(room_id, code_hash)
        values (v_room.id, extensions.digest(v_code, 'sha256'));
      exit;
    exception when unique_violation then
      delete from public.rooms where id = v_room.id;
      if v_attempt >= 8 then raise exception 'room_code_generation_failed'; end if;
    end;
  end loop;
  insert into public.room_members(room_id, user_id, alias_snapshot, role)
    values (v_room.id, v_user, v_alias, 'host');
  v_response := jsonb_build_object('room_id', v_room.id, 'version', v_room.version, 'code', v_code, 'status', v_room.status);
  insert into public.room_create_receipts(user_id, idempotency_key, request_hash, response)
    values (v_user, p_idempotency_key, v_hash, v_response);
  return v_response;
end;
$$;

create or replace function public.join_room(p_alias text, p_code text)
returns jsonb language plpgsql security definer set search_path = pg_catalog
as $$
declare v_user uuid := auth.uid(); v_alias text := btrim(p_alias); v_room public.rooms;
begin
  if v_user is null then raise exception 'not_authenticated' using errcode = '42501'; end if;
  if v_alias is null or char_length(v_alias) not between 1 and 24 or upper(btrim(p_code)) !~ '^[A-HJ-NP-Z2-9]{6}$' then
    raise exception 'invalid_join_request' using errcode = '22023';
  end if;
  select r.* into v_room from public.rooms r join public.room_join_codes c on c.room_id = r.id
    where c.code_hash = extensions.digest(upper(btrim(p_code)), 'sha256')
      and expires_at > now() and status = 'lobby' for update;
  if not found then raise exception 'room_unavailable' using errcode = 'P0002'; end if;
  if not exists (select 1 from public.room_members where room_id = v_room.id and user_id = v_user and left_at is null) then
    if (select count(*) from public.room_members where room_id = v_room.id and left_at is null) >= 8 then
      raise exception 'room_full' using errcode = '23514';
    end if;
    insert into public.room_members(room_id, user_id, alias_snapshot, role)
      values (v_room.id, v_user, v_alias, 'player');
    update public.rooms set version = version + 1 where id = v_room.id returning * into v_room;
  end if;
  return jsonb_build_object('room_id', v_room.id, 'version', v_room.version, 'status', v_room.status);
end;
$$;

create or replace function public.apply_room_command(
  p_room_id uuid, p_expected_version bigint, p_idempotency_key uuid,
  p_type text, p_payload jsonb default '{}'::jsonb
) returns jsonb language plpgsql security definer set search_path = pg_catalog
as $$
declare
  v_user uuid := auth.uid(); v_room public.rooms; v_member public.room_members;
  v_hash bytea; v_prior public.command_receipts; v_response jsonb;
begin
  if v_user is null then raise exception 'not_authenticated' using errcode = '42501'; end if;
  if p_idempotency_key is null or p_type is null or p_type not in ('setReady', 'selectGame', 'start', 'leave')
     or jsonb_typeof(coalesce(p_payload, '{}'::jsonb)) <> 'object' then
    raise exception 'invalid_command' using errcode = '22023';
  end if;
  if not exists (select 1 from public.room_members where room_id = p_room_id and user_id = v_user and left_at is null) then
    raise exception 'not_member' using errcode = '42501';
  end if;
  v_hash := extensions.digest(convert_to(jsonb_build_object('room_id', p_room_id, 'expected_version', p_expected_version,
      'type', p_type, 'payload', coalesce(p_payload, '{}'::jsonb))::text, 'UTF8'), 'sha256');
  select * into v_prior from public.command_receipts where user_id = v_user and idempotency_key = p_idempotency_key;
  if found then
    if v_prior.request_hash <> v_hash or v_prior.room_id <> p_room_id then
      raise exception 'idempotency_key_reused' using errcode = '23505';
    end if;
    return v_prior.response;
  end if;
  select * into v_room from public.rooms where id = p_room_id for update;
  if not found then raise exception 'room_not_found' using errcode = 'P0002'; end if;
  select * into v_prior from public.command_receipts where user_id = v_user and idempotency_key = p_idempotency_key;
  if found then
    if v_prior.request_hash <> v_hash or v_prior.room_id <> p_room_id then
      raise exception 'idempotency_key_reused' using errcode = '23505';
    end if;
    return v_prior.response;
  end if;
  select * into v_member from public.room_members where room_id = p_room_id and user_id = v_user and left_at is null for update;
  if not found then raise exception 'not_member' using errcode = '42501'; end if;
  if v_room.version <> p_expected_version then raise exception 'version_conflict' using errcode = '40001'; end if;
  if v_room.status = 'closed' then raise exception 'room_closed' using errcode = '23514'; end if;

  if p_type = 'setReady' then
    if jsonb_typeof(p_payload->'ready') <> 'boolean' then raise exception 'invalid_command' using errcode = '22023'; end if;
    update public.room_members set ready = (p_payload->>'ready')::boolean where room_id = p_room_id and user_id = v_user;
  elsif p_type = 'selectGame' then
    if v_member.role <> 'host' then raise exception 'not_host' using errcode = '42501'; end if;
    if p_payload->>'gameId' not in ('judgeALot', 'wrongos', 'slangClash', 'roastAThing') then raise exception 'invalid_game' using errcode = '22023'; end if;
    update public.rooms set game_id = p_payload->>'gameId' where id = p_room_id;
  elsif p_type = 'start' then
    if v_member.role <> 'host' then raise exception 'not_host' using errcode = '42501'; end if;
    if v_room.game_id is null then raise exception 'game_not_selected' using errcode = '23514'; end if;
    update public.rooms set status = 'playing', phase = 'playing' where id = p_room_id;
  elsif p_type = 'leave' then
    update public.room_members set left_at = now() where room_id = p_room_id and user_id = v_user;
  end if;
  update public.rooms set version = version + 1 where id = p_room_id returning * into v_room;
  v_response := jsonb_build_object('room_id', p_room_id, 'version', v_room.version,
      'status', v_room.status, 'game_id', v_room.game_id, 'phase', v_room.phase);
  insert into public.command_receipts(user_id, idempotency_key, room_id, request_hash, response)
    values (v_user, p_idempotency_key, p_room_id, v_hash, v_response);
  return v_response;
end;
$$;

create or replace function public.submit_report(
  p_room_id uuid, p_round_id uuid, p_content_id text, p_reason text
) returns uuid language plpgsql security definer set search_path = pg_catalog
as $$
declare v_user uuid := auth.uid(); v_report uuid;
begin
  if v_user is null then raise exception 'not_authenticated' using errcode = '42501'; end if;
  if p_reason is null or p_reason not in ('harassment', 'hate', 'threat', 'sexual', 'personalInfo', 'other')
     or char_length(coalesce(p_content_id, '')) not between 1 and 128 then
    raise exception 'invalid_report' using errcode = '22023';
  end if;
  if p_room_id is not null and not exists (select 1 from public.room_members
      where room_id = p_room_id and user_id = v_user) then
    raise exception 'not_room_member' using errcode = '42501';
  end if;
  insert into public.reports(reporter_user_id, room_id, round_id, content_id, reason)
    values (v_user, p_room_id, p_round_id, p_content_id, p_reason) returning id into v_report;
  return v_report;
end;
$$;

revoke all on public.profiles, public.rooms, public.room_join_codes, public.room_members, public.command_receipts, public.room_create_receipts,
  public.rounds, public.submissions, public.votes, public.blocks, public.reports, public.moderation_actions from anon, authenticated;
grant select, insert, update on public.profiles to authenticated;
grant select on public.rooms, public.room_members, public.reports to authenticated;
grant select, insert, delete on public.blocks to authenticated;
revoke all on function public.create_room(text, uuid) from public, anon;
revoke all on function public.join_room(text, text) from public, anon;
revoke all on function public.apply_room_command(uuid, bigint, uuid, text, jsonb) from public, anon;
revoke all on function public.submit_report(uuid, uuid, text, text) from public, anon;
grant execute on function public.create_room(text, uuid) to authenticated;
grant execute on function public.join_room(text, text) to authenticated;
grant execute on function public.apply_room_command(uuid, bigint, uuid, text, jsonb) to authenticated;
grant execute on function public.submit_report(uuid, uuid, text, text) to authenticated;

do $$ begin
  alter publication supabase_realtime add table public.rooms;
exception when duplicate_object then null;
end $$;
