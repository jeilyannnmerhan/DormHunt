-- DormHunt Supabase schema.
-- Run this once in: Supabase Dashboard -> SQL Editor -> New query -> Run.
-- Safe to re-run: tables use "if not exists" and policies are dropped first.

-- ============ PROFILES (one row per auth user) ============
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  role text not null check (role in ('student', 'owner')),
  name text not null default '',
  email text not null default '',
  mobile text not null default '',
  created_at timestamptz not null default now()
);

-- Create the profile automatically when someone signs up.
-- The app passes name / mobile / role in the sign-up metadata.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  insert into public.profiles (id, role, name, email, mobile)
  values (
    new.id,
    case when new.raw_user_meta_data->>'role' = 'owner' then 'owner' else 'student' end,
    coalesce(new.raw_user_meta_data->>'name', ''),
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data->>'mobile', '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Accounts that signed up BEFORE this script was run have no profile row,
-- so they could never sign in ("Invalid email, password, or role").
-- Create the missing rows from their sign-up details.
insert into public.profiles (id, role, name, email, mobile)
select
  u.id,
  case when u.raw_user_meta_data->>'role' = 'owner' then 'owner' else 'student' end,
  coalesce(u.raw_user_meta_data->>'name', ''),
  coalesce(u.email, ''),
  coalesce(u.raw_user_meta_data->>'mobile', '')
from auth.users u
on conflict (id) do nothing;

-- Keep profiles.email in step when a user confirms a new email address.
create or replace function public.handle_user_email_change()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  update public.profiles set email = coalesce(new.email, '') where id = new.id;
  return new;
end;
$$;

drop trigger if exists on_auth_user_email_changed on auth.users;
create trigger on_auth_user_email_changed
  after update of email on auth.users
  for each row
  when (old.email is distinct from new.email)
  execute function public.handle_user_email_change();

-- ============ DORMS ============
-- owner_id is nullable so demo/seed dorms can exist without an owner account.
create table if not exists public.dorms (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid references public.profiles(id) on delete cascade,
  name text not null,
  address text not null,
  price integer not null check (price >= 0),
  room_type text not null,
  image text,                       -- asset path or public image URL
  description text not null default '',
  host_name text not null default 'Dorm Owner',
  is_verified_host boolean not null default false,
  inclusions text[] not null default '{}',
  latitude double precision not null default 13.7586,
  longitude double precision not null default 121.0515,
  created_at timestamptz not null default now()
);

-- ============ ROOMS ============
create table if not exists public.rooms (
  id uuid primary key default gen_random_uuid(),
  dorm_id uuid not null references public.dorms(id) on delete cascade,
  name text not null,
  capacity_label text not null,
  price integer not null check (price >= 0),
  total_slots integer not null check (total_slots > 0),
  available_slots integer not null check (available_slots >= 0),
  status text not null default 'available' check (status in ('available', 'limited', 'full')),
  created_at timestamptz not null default now(),
  check (available_slots <= total_slots)
);

-- ============ SAVED DORMS ============
create table if not exists public.saved_dorms (
  user_id uuid not null references public.profiles(id) on delete cascade,
  dorm_id uuid not null references public.dorms(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, dorm_id)
);

-- ============ RESERVATIONS ============
create table if not exists public.reservations (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  dorm_id uuid not null references public.dorms(id) on delete cascade,
  room_id uuid references public.rooms(id) on delete set null,
  status text not null default 'Pending',
  created_at timestamptz not null default now()
);

-- ============ CHAT ============
-- One conversation per (student, dorm). The owner is the dorm's owner.
create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid(),
  dorm_id uuid not null references public.dorms(id) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  owner_id uuid not null references public.profiles(id) on delete cascade,
  student_name text not null default '',   -- copied at creation so the owner can see who wrote
  owner_last_read_at timestamptz,
  created_at timestamptz not null default now(),
  unique (dorm_id, student_id)
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  body text not null check (char_length(trim(body)) > 0 and char_length(body) <= 1000),
  created_at timestamptz not null default now()
);

create index if not exists messages_conversation_idx on public.messages (conversation_id, created_at);
create index if not exists rooms_dorm_idx on public.rooms (dorm_id);
create index if not exists dorms_owner_idx on public.dorms (owner_id);

-- ============ ROW LEVEL SECURITY ============
alter table public.profiles       enable row level security;
alter table public.dorms          enable row level security;
alter table public.rooms          enable row level security;
alter table public.saved_dorms    enable row level security;
alter table public.reservations   enable row level security;
alter table public.conversations  enable row level security;
alter table public.messages       enable row level security;

-- profiles: you can read and edit only your own row.
drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own" on public.profiles
  for select using (auth.uid() = id);
drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own" on public.profiles
  for update using (auth.uid() = id) with check (auth.uid() = id);
-- Lets the app create a missing profile for an old account on sign-in.
drop policy if exists "profiles_insert_own" on public.profiles;
create policy "profiles_insert_own" on public.profiles
  for insert with check (auth.uid() = id);

-- dorms: everyone (even signed out) can browse; owners manage only their own.
drop policy if exists "dorms_select_all" on public.dorms;
create policy "dorms_select_all" on public.dorms for select using (true);
drop policy if exists "dorms_insert_owner" on public.dorms;
create policy "dorms_insert_owner" on public.dorms
  for insert with check (
    auth.uid() = owner_id
    and exists (select 1 from public.profiles p
                where p.id = auth.uid() and p.role = 'owner')
  );
drop policy if exists "dorms_update_owner" on public.dorms;
create policy "dorms_update_owner" on public.dorms
  for update using (auth.uid() = owner_id) with check (auth.uid() = owner_id);
drop policy if exists "dorms_delete_owner" on public.dorms;
create policy "dorms_delete_owner" on public.dorms
  for delete using (auth.uid() = owner_id);

-- rooms: everyone can read; only the dorm's owner can write.
drop policy if exists "rooms_select_all" on public.rooms;
create policy "rooms_select_all" on public.rooms for select using (true);
drop policy if exists "rooms_write_owner" on public.rooms;
create policy "rooms_write_owner" on public.rooms
  for all
  using (exists (select 1 from public.dorms d where d.id = dorm_id and d.owner_id = auth.uid()))
  with check (exists (select 1 from public.dorms d where d.id = dorm_id and d.owner_id = auth.uid()));

-- saved_dorms: private to each user.
drop policy if exists "saved_own" on public.saved_dorms;
create policy "saved_own" on public.saved_dorms
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- reservations: student sees their own; owner sees ones for their dorms.
drop policy if exists "reservations_select" on public.reservations;
create policy "reservations_select" on public.reservations
  for select using (
    auth.uid() = student_id
    or exists (select 1 from public.dorms d where d.id = dorm_id and d.owner_id = auth.uid())
  );
drop policy if exists "reservations_insert_student" on public.reservations;
create policy "reservations_insert_student" on public.reservations
  for insert with check (auth.uid() = student_id);
drop policy if exists "reservations_update_owner" on public.reservations;
create policy "reservations_update_owner" on public.reservations
  for update using (
    exists (select 1 from public.dorms d where d.id = dorm_id and d.owner_id = auth.uid())
  ) with check (
    exists (select 1 from public.dorms d where d.id = dorm_id and d.owner_id = auth.uid())
  );
-- Students can update their own reservations too, but the
-- reservation_before_update trigger below only lets them cancel.
drop policy if exists "reservations_update_student" on public.reservations;
create policy "reservations_update_student" on public.reservations
  for update using (auth.uid() = student_id) with check (auth.uid() = student_id);

-- conversations: only the two participants.
drop policy if exists "conversations_select" on public.conversations;
create policy "conversations_select" on public.conversations
  for select using (auth.uid() = student_id or auth.uid() = owner_id);
drop policy if exists "conversations_insert_student" on public.conversations;
create policy "conversations_insert_student" on public.conversations
  for insert with check (
    auth.uid() = student_id
    and owner_id = (select d.owner_id from public.dorms d where d.id = dorm_id)
  );
drop policy if exists "conversations_update_participant" on public.conversations;
create policy "conversations_update_participant" on public.conversations
  for update using (auth.uid() = student_id or auth.uid() = owner_id)
  with check (auth.uid() = student_id or auth.uid() = owner_id);

-- messages: only participants can read, and you can only send as yourself.
drop policy if exists "messages_select" on public.messages;
create policy "messages_select" on public.messages
  for select using (
    exists (select 1 from public.conversations c
            where c.id = conversation_id
              and (c.student_id = auth.uid() or c.owner_id = auth.uid()))
  );
drop policy if exists "messages_insert" on public.messages;
create policy "messages_insert" on public.messages
  for insert with check (
    sender_id = auth.uid()
    and exists (select 1 from public.conversations c
                where c.id = conversation_id
                  and (c.student_id = auth.uid() or c.owner_id = auth.uid()))
  );

-- ============ RESERVATION WORKFLOW ============
-- Statuses: Pending -> Approved / Declined (owner), Pending/Approved -> Cancelled.
-- Approving takes one slot from the room; cancelling an approved one gives it back.
alter table public.reservations add column if not exists student_name text not null default '';
alter table public.reservations add column if not exists note text not null default '';
alter table public.reservations add column if not exists move_in_date date;
alter table public.reservations add column if not exists updated_at timestamptz not null default now();

alter table public.reservations drop constraint if exists reservations_status_check;
alter table public.reservations add constraint reservations_status_check
  check (status in ('Pending', 'Approved', 'Declined', 'Cancelled'));
alter table public.reservations drop constraint if exists reservations_note_length;
alter table public.reservations add constraint reservations_note_length
  check (char_length(note) <= 500);

-- One open request per student per room.
create unique index if not exists reservations_one_open_per_room
  on public.reservations (student_id, room_id)
  where status in ('Pending', 'Approved');
create index if not exists reservations_dorm_idx
  on public.reservations (dorm_id, created_at desc);
create index if not exists reservations_student_idx
  on public.reservations (student_id, created_at desc);

-- New requests: validate the room and fill server-side fields.
create or replace function public.reservation_before_insert()
returns trigger
language plpgsql
security definer set search_path = public
as $$
declare
  room_dorm uuid;
  room_free integer;
begin
  if new.room_id is null then
    raise exception 'Choose a room to reserve.';
  end if;

  select r.dorm_id, r.available_slots into room_dorm, room_free
  from public.rooms r where r.id = new.room_id;
  if not found or room_dorm <> new.dorm_id then
    raise exception 'That room does not belong to this dorm.';
  end if;
  if room_free <= 0 then
    raise exception 'This room is already full.';
  end if;

  if exists (select 1 from public.dorms d where d.id = new.dorm_id and d.owner_id is null) then
    raise exception 'This listing has no owner account yet, so it cannot take reservations.';
  end if;
  if not exists (select 1 from public.profiles p where p.id = new.student_id and p.role = 'student') then
    raise exception 'Only student accounts can reserve rooms.';
  end if;

  new.status := 'Pending';
  new.student_name := coalesce((select p.name from public.profiles p where p.id = new.student_id), '');
  new.created_at := now();
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists reservations_before_insert on public.reservations;
create trigger reservations_before_insert
  before insert on public.reservations
  for each row execute function public.reservation_before_insert();

-- Status changes: enforce who may move a reservation where, and keep room slots in sync.
create or replace function public.reservation_before_update()
returns trigger
language plpgsql
security definer set search_path = public
as $$
declare
  is_owner boolean;
  is_student boolean;
begin
  if new.status is not distinct from old.status then
    return new;
  end if;

  -- auth.uid() is null in the SQL editor / service role: allow admin fixes.
  if auth.uid() is not null then
    is_student := auth.uid() = old.student_id;
    is_owner := exists (select 1 from public.dorms d
                        where d.id = old.dorm_id and d.owner_id = auth.uid());
    if is_owner and old.status = 'Pending' and new.status in ('Approved', 'Declined') then
      null;
    elsif is_owner and old.status = 'Approved' and new.status = 'Cancelled' then
      null;
    elsif is_student and old.status in ('Pending', 'Approved') and new.status = 'Cancelled' then
      null;
    else
      raise exception 'This reservation cannot change from % to %.', old.status, new.status;
    end if;
  end if;

  if new.status = 'Approved' and old.status <> 'Approved' and new.room_id is not null then
    update public.rooms
       set available_slots = available_slots - 1,
           status = case
             when available_slots - 1 <= 0 then 'full'
             when available_slots - 1 < total_slots then 'limited'
             else 'available' end
     where id = new.room_id and available_slots > 0;
    if not found then
      raise exception 'This room is already full.';
    end if;
  elsif old.status = 'Approved' and new.status <> 'Approved' and new.room_id is not null then
    update public.rooms
       set available_slots = least(available_slots + 1, total_slots),
           status = case
             when least(available_slots + 1, total_slots) < total_slots then 'limited'
             else 'available' end
     where id = new.room_id;
  end if;

  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists reservations_before_update on public.reservations;
create trigger reservations_before_update
  before update on public.reservations
  for each row execute function public.reservation_before_update();

-- Realtime for live chat & reservation notifications.
do $$
begin
  alter publication supabase_realtime add table public.messages;
exception
  when duplicate_object then null;   -- already added
  when undefined_object then         -- publication missing: create it
    create publication supabase_realtime for table public.messages;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.reservations;
exception
  when duplicate_object then null;   -- already added
  when undefined_object then null;
end $$;

-- ============ OPTIONAL SEED: the 3 demo dorms ============
-- Remove these if you want to start with an empty listing.
-- is_demo marks the sample dorms, so re-running this script doesn't add
-- them again after they've been given an owner (see DEMO DORM OWNER below).
alter table public.dorms add column if not exists is_demo boolean not null default false;
-- Older installs: the seeded dorms were the ones with no owner.
update public.dorms set is_demo = true where owner_id is null and not is_demo;

do $$
declare d1 uuid; d2 uuid; d3 uuid;
begin
  if not exists (select 1 from public.dorms where is_demo) then
    insert into public.dorms (name, address, price, room_type, image, description, host_name, is_verified_host, inclusions, is_demo)
    values ('Happy House Dorm', 'Mars Street, Golden Country Homes (GCH)', 3200, 'Bedspace', 'assets/images/dorm1.jpg',
            'A quiet dorm a short walk from BatStateU Alangilan.', 'Edmar Visto', true,
            array['Air conditioned Rooms','24/7 CCTV','A quiet Study Area','WIFI 150 Mbps'], true)
    returning id into d1;
    insert into public.dorms (name, address, price, room_type, image, description, host_name, is_verified_host, inclusions, is_demo)
    values ('Happy House Dorm', 'Mars Street, Golden Country Homes (GCH)', 2800, 'Shared', 'assets/images/dorm2.jpg',
            'Affordable shared rooms with a common kitchen.', 'Maria Santos', true,
            array['Electric Fan','Shared Kitchen','WIFI 100 Mbps','Laundry Area'], true)
    returning id into d2;
    insert into public.dorms (name, address, price, room_type, image, description, host_name, is_verified_host, inclusions, is_demo)
    values ('Happy House Dorm', 'Mars Street, Golden Country Homes (GCH)', 4500, 'Single', 'assets/images/dorm3.jpg',
            'Private single rooms with your own comfort room.', 'Ramon Dela Cruz', false,
            array['Air conditioned Rooms','Private Bathroom','24/7 CCTV','WIFI 200 Mbps'], true)
    returning id into d3;

    insert into public.rooms (dorm_id, name, capacity_label, price, total_slots, available_slots, status) values
      (d1, 'Happy House - Room 101', '4 pax Bedspace', 3200, 4, 1, 'available'),
      (d1, 'Happy House - Room 102', '4 pax Bedspace', 3200, 4, 1, 'limited'),
      (d1, 'Happy House - Room 103', 'Solo Room',      4500, 1, 1, 'available'),
      (d2, 'Happy House - Room 201', '2 pax Shared',   2800, 2, 2, 'available'),
      (d2, 'Happy House - Room 202', '3 pax Shared',   2500, 3, 1, 'limited'),
      (d3, 'Happy House - Room 301', 'Solo Room',      4500, 1, 0, 'full'),
      (d3, 'Happy House - Room 302', 'Solo Room',      4800, 1, 1, 'available');
  end if;
end $$;

-- ============ DEMO DORM OWNER ============
-- The 3 demo dorms need a real owner account, or students can't message or
-- reserve them. They go to the first Dorm Owner account: right now if one
-- exists, otherwise automatically when the first owner signs up. That owner
-- gets the chats and reservation requests and can edit the 3 listings.
-- To give them to a specific owner instead, run (with their email):
--   update public.dorms set owner_id = (select id from public.profiles
--     where email = 'owner@example.com' and role = 'owner') where is_demo;
create or replace function public.adopt_demo_dorms()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  if new.role = 'owner' then
    update public.dorms set owner_id = new.id
     where is_demo and owner_id is null;
  end if;
  return new;
end;
$$;

drop trigger if exists on_owner_profile_created on public.profiles;
create trigger on_owner_profile_created
  after insert on public.profiles
  for each row execute function public.adopt_demo_dorms();

update public.dorms
   set owner_id = (select p.id from public.profiles p
                    where p.role = 'owner'
                    order by p.created_at, p.id
                    limit 1)
 where is_demo and owner_id is null;

-- ============ API PERMISSIONS ============
-- Needed when "Grant API access to new tables automatically" was left off.
-- RLS above still decides which rows each user can actually touch.
grant usage on schema public to anon, authenticated;
grant select on public.dorms, public.rooms to anon;
grant select, insert, update, delete on all tables in schema public to authenticated;

-- Lock updates down to the columns the app actually changes.
-- Reservations: only status (the trigger sets updated_at).
-- Conversations: only the owner's read marker, so participants can't
-- rewrite dorm_id / owner_id / student_name.
revoke update on public.reservations from authenticated;
grant update (status) on public.reservations to authenticated;
revoke update on public.conversations from authenticated;
grant update (owner_last_read_at) on public.conversations to authenticated;
-- Profiles: users may change their name and mobile, but not their role
-- (a student could otherwise make themselves an owner) or id.
revoke update on public.profiles from authenticated;
grant update (name, mobile) on public.profiles to authenticated;
