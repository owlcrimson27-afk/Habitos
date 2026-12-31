create extension if not exists pgcrypto;

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  timezone text not null default 'UTC',
  total_xp integer not null default 0 check (total_xp >= 0),
  created_at timestamptz not null default now()
);

create table public.habits (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null check (char_length(trim(title)) between 1 and 80),
  description text not null default '' check (char_length(description) <= 500),
  category text not null check (category in ('physical', 'intellectual', 'mental', 'emotional', 'personal', 'spiritual')),
  habit_type text not null default 'build' check (habit_type in ('build', 'reduce')),
  frequency text not null default 'daily' check (frequency in ('daily', 'weekly')),
  target_value numeric(10, 2) not null default 1 check (target_value > 0),
  target_unit text not null default 'veces' check (char_length(target_unit) between 1 and 24),
  is_paused boolean not null default false,
  created_at timestamptz not null default now(),
  unique (id, user_id)
);

create table public.habit_schedules (
  id uuid primary key default gen_random_uuid(),
  habit_id uuid not null unique,
  user_id uuid not null references auth.users(id) on delete cascade,
  days_of_week smallint[] not null default array[1,2,3,4,5,6,7],
  reminder_time time,
  created_at timestamptz not null default now(),
  check (cardinality(days_of_week) between 1 and 7),
  check (days_of_week <@ array[1,2,3,4,5,6,7]::smallint[]),
  foreign key (habit_id, user_id) references public.habits(id, user_id) on delete cascade
);

create table public.habit_completions (
  id uuid primary key default gen_random_uuid(),
  habit_id uuid not null,
  user_id uuid not null references auth.users(id) on delete cascade,
  completed_on date not null,
  amount numeric(10, 2) not null check (amount >= 0),
  note text check (char_length(note) <= 500),
  rewarded boolean not null default false,
  completed_at timestamptz not null default now(),
  foreign key (habit_id, user_id) references public.habits(id, user_id) on delete cascade,
  unique (habit_id, completed_on)
);

create table public.pets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references auth.users(id) on delete cascade,
  name text not null default 'Lumi' check (char_length(trim(name)) between 1 and 24),
  species text not null default 'forest_sprite',
  evolution_stage smallint not null default 0 check (evolution_stage between 0 and 4),
  experience integer not null default 0 check (experience >= 0),
  accessories jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now()
);

create table public.pet_interactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  pet_id uuid not null references public.pets(id) on delete cascade,
  interaction text not null check (interaction in ('feed', 'rest', 'play')),
  created_at timestamptz not null default now()
);

create table public.trees (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  tree_key text not null check (tree_key in ('vitality', 'wisdom', 'serenity', 'discipline', 'faith')),
  growth_xp integer not null default 0 check (growth_xp >= 0),
  stage smallint not null default 0 check (stage between 0 and 4),
  updated_at timestamptz not null default now(),
  unique (user_id, tree_key)
);

create table public.world_items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete cascade,
  item_key text not null,
  name text not null,
  item_type text not null check (item_type in ('seed', 'plant', 'decoration', 'zone', 'accessory')),
  cost_xp integer not null default 0 check (cost_xp >= 0),
  created_at timestamptz not null default now(),
  unique (user_id, item_key)
);

create table public.user_inventory (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  item_id uuid not null references public.world_items(id) on delete cascade,
  quantity integer not null default 1 check (quantity > 0),
  unlocked_at timestamptz not null default now(),
  unique (user_id, item_id)
);

create table public.achievements (
  id uuid primary key default gen_random_uuid(),
  achievement_key text not null unique,
  title text not null,
  description text not null,
  threshold integer not null check (threshold > 0)
);

create table public.user_achievements (
  user_id uuid not null references auth.users(id) on delete cascade,
  achievement_id uuid not null references public.achievements(id) on delete cascade,
  unlocked_at timestamptz not null default now(),
  primary key (user_id, achievement_id)
);

create table public.missions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete cascade,
  mission_key text not null,
  title text not null,
  description text not null default '',
  cadence text not null check (cadence in ('daily', 'weekly')),
  target integer not null default 1 check (target > 0),
  starts_on date not null default current_date,
  ends_on date,
  completed_at timestamptz,
  check (ends_on is null or ends_on >= starts_on),
  unique (user_id, mission_key, starts_on)
);

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  habit_id uuid references public.habits(id) on delete cascade,
  category text not null check (category in ('habit', 'mission', 'achievement', 'world', 'summary')),
  enabled boolean not null default true,
  local_time time,
  created_at timestamptz not null default now()
);

create table public.user_preferences (
  user_id uuid primary key references auth.users(id) on delete cascade,
  lumi_enabled boolean not null default true,
  tutorial_step smallint not null default 0 check (tutorial_step between 0 and 5),
  push_enabled boolean not null default false,
  quiet_hours_start time,
  quiet_hours_end time,
  updated_at timestamptz not null default now()
);

create index habits_user_active_idx on public.habits(user_id, is_paused);
create index habit_completions_user_date_idx on public.habit_completions(user_id, completed_on desc);
create index habit_completions_habit_date_idx on public.habit_completions(habit_id, completed_on desc);
create index pet_interactions_user_created_idx on public.pet_interactions(user_id, created_at desc);
create index user_inventory_user_idx on public.user_inventory(user_id);
create index notifications_user_enabled_idx on public.notifications(user_id, enabled);
create index missions_user_period_idx on public.missions(user_id, starts_on, ends_on);

alter table public.profiles enable row level security;
alter table public.habits enable row level security;
alter table public.habit_schedules enable row level security;
alter table public.habit_completions enable row level security;
alter table public.pets enable row level security;
alter table public.pet_interactions enable row level security;
alter table public.trees enable row level security;
alter table public.world_items enable row level security;
alter table public.user_inventory enable row level security;
alter table public.achievements enable row level security;
alter table public.user_achievements enable row level security;
alter table public.missions enable row level security;
alter table public.notifications enable row level security;
alter table public.user_preferences enable row level security;

create policy "profiles are private to their owner" on public.profiles
  for all to authenticated using (id = (select auth.uid())) with check (id = (select auth.uid()));
create policy "habits are private to their owner" on public.habits
  for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "schedules are private to their owner" on public.habit_schedules
  for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "completions are private to their owner" on public.habit_completions
  for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "pets are private to their owner" on public.pets
  for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "pet interactions are private to their owner" on public.pet_interactions
  for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "trees are private to their owner" on public.trees
  for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "catalog items are readable and owned items are private" on public.world_items
  for select to authenticated using (user_id is null or user_id = (select auth.uid()));
create policy "users manage only their own world items" on public.world_items
  for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "inventory is private to its owner" on public.user_inventory
  for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "achievements are readable by signed-in users" on public.achievements
  for select to authenticated using (true);
create policy "user achievements are private to their owner" on public.user_achievements
  for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "missions are readable and writable by their owner" on public.missions
  for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "notifications are private to their owner" on public.notifications
  for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "preferences are private to their owner" on public.user_preferences
  for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

revoke all on public.profiles, public.habit_completions, public.pets,
  public.pet_interactions, public.trees, public.world_items, public.user_inventory,
  public.achievements, public.user_achievements, public.missions
from anon, authenticated;
revoke all on public.habits, public.habit_schedules, public.notifications, public.user_preferences
from anon, authenticated;

grant select on public.profiles, public.habit_completions, public.pets,
  public.pet_interactions, public.trees, public.world_items, public.user_inventory,
  public.achievements, public.user_achievements, public.missions to authenticated;
grant update (display_name) on public.profiles to authenticated;
grant select, delete on public.habits to authenticated;
grant update (is_paused) on public.habits to authenticated;
grant select on public.habit_schedules to authenticated;
grant update (name) on public.pets to authenticated;
grant select, insert, update, delete on public.notifications, public.user_preferences to authenticated;

insert into public.achievements (achievement_key, title, description, threshold) values
  ('first_seed', 'Primera semilla', 'Completa tu primer hábito.', 1),
  ('steady_week', 'Siete pasos', 'Completa siete hábitos.', 7),
  ('growing_garden', 'Jardín en crecimiento', 'Completa treinta hábitos.', 30)
on conflict (achievement_key) do nothing;

create or replace function public.save_habit(
  p_habit_id uuid,
  p_title text,
  p_description text,
  p_category text,
  p_habit_type text,
  p_frequency text,
  p_target_value numeric,
  p_target_unit text,
  p_days_of_week smallint[],
  p_reminder_time time
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_habit_id uuid;
begin
  if v_user_id is null then raise exception 'Authentication required'; end if;
  if p_frequency not in ('daily', 'weekly') then raise exception 'Invalid frequency'; end if;
  if p_days_of_week is null or cardinality(p_days_of_week) not between 1 and 7 then
    raise exception 'Select at least one scheduled day';
  end if;
  if p_frequency = 'daily' and cardinality(p_days_of_week) <> 7 then
    raise exception 'Daily habits must include all days';
  end if;

  if p_habit_id is null then
    insert into public.habits (
      user_id, title, description, category, habit_type, frequency, target_value, target_unit
    ) values (
      v_user_id, p_title, coalesce(p_description, ''), p_category, p_habit_type,
      p_frequency, p_target_value, p_target_unit
    ) returning id into v_habit_id;
  else
    update public.habits set
      title = p_title,
      description = coalesce(p_description, ''),
      category = p_category,
      habit_type = p_habit_type,
      frequency = p_frequency,
      target_value = p_target_value,
      target_unit = p_target_unit
    where id = p_habit_id and user_id = v_user_id
    returning id into v_habit_id;
    if v_habit_id is null then raise exception 'Habit not found'; end if;
  end if;

  insert into public.habit_schedules (habit_id, user_id, days_of_week, reminder_time)
  values (v_habit_id, v_user_id, p_days_of_week, p_reminder_time)
  on conflict (habit_id) do update set
    days_of_week = excluded.days_of_week,
    reminder_time = excluded.reminder_time;

  return v_habit_id;
end;
$$;

revoke all on function public.save_habit(uuid, text, text, text, text, text, numeric, text, smallint[], time) from public;
grant execute on function public.save_habit(uuid, text, text, text, text, text, numeric, text, smallint[], time) to authenticated;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'display_name', split_part(new.email, '@', 1), 'AUREN'));
  insert into public.pets (user_id) values (new.id);
  insert into public.user_preferences (user_id) values (new.id);
  insert into public.trees (user_id, tree_key)
  values (new.id, 'vitality'), (new.id, 'wisdom'), (new.id, 'serenity'), (new.id, 'discipline'), (new.id, 'faith');
  return new;
end;
$$;

revoke all on function public.handle_new_user() from public, anon, authenticated;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

create or replace function public.complete_habit(p_habit_id uuid, p_amount numeric, p_note text default null)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_habit public.habits%rowtype;
  v_day date;
  v_was_rewarded boolean;
  v_reward integer;
  v_tree text;
  v_count integer;
  v_days smallint[];
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if p_amount is null or p_amount <= 0 or p_amount > 100000 then raise exception 'Invalid amount'; end if;
  if p_note is not null and char_length(p_note) > 500 then raise exception 'Note is too long'; end if;

  select * into v_habit from public.habits
  where id = p_habit_id and user_id = auth.uid() and not is_paused
  for update;
  if not found then raise exception 'Habit not found or paused'; end if;
  if p_amount < v_habit.target_value then raise exception 'Progress has not reached the habit target'; end if;

  select (now() at time zone p.timezone)::date into v_day
  from public.profiles p where p.id = auth.uid();
  v_day := coalesce(v_day, current_date);
  if v_habit.frequency = 'weekly' then
    select days_of_week into v_days
    from public.habit_schedules
    where habit_id = p_habit_id and user_id = auth.uid();
    if v_days is not null and extract(isodow from v_day)::smallint <> all(v_days) then
      raise exception 'Habit is not scheduled for today';
    end if;
  end if;

  select rewarded into v_was_rewarded from public.habit_completions
  where habit_id = p_habit_id and completed_on = v_day;
  if coalesce(v_was_rewarded, false) then return 0; end if;

  insert into public.habit_completions (habit_id, user_id, completed_on, amount, note, rewarded)
  values (p_habit_id, auth.uid(), v_day, p_amount, p_note, true)
  on conflict (habit_id, completed_on) do update
    set amount = excluded.amount, note = excluded.note, rewarded = true, completed_at = now();

  v_reward := case when v_habit.habit_type = 'reduce' then 10 else 15 end;
  v_tree := case
    when v_habit.category = 'physical' then 'vitality'
    when v_habit.category = 'intellectual' then 'wisdom'
    when v_habit.category in ('mental', 'emotional') then 'serenity'
    when v_habit.category = 'spiritual' then 'faith'
    else 'discipline'
  end;

  update public.profiles set total_xp = total_xp + v_reward where id = auth.uid();
  update public.trees set
    growth_xp = growth_xp + v_reward,
    stage = least(4, floor((growth_xp + v_reward)::numeric / 100)::smallint),
    updated_at = now()
  where user_id = auth.uid() and tree_key = v_tree;
  update public.pets set
    experience = experience + v_reward,
    evolution_stage = least(4, floor((experience + v_reward)::numeric / 200)::smallint)
  where user_id = auth.uid();

  select count(*) into v_count from public.habit_completions
  where user_id = auth.uid() and rewarded;
  insert into public.user_achievements (user_id, achievement_id)
  select auth.uid(), a.id from public.achievements a
  where a.threshold <= v_count
  on conflict do nothing;

  return v_reward;
end;
$$;

revoke all on function public.complete_habit(uuid, numeric, text) from public;
grant execute on function public.complete_habit(uuid, numeric, text) to authenticated;

create or replace function public.interact_with_pet(p_interaction text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_pet_id uuid;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if p_interaction not in ('feed', 'rest', 'play') then raise exception 'Invalid interaction'; end if;
  select id into v_pet_id from public.pets where user_id = auth.uid();
  if v_pet_id is null then raise exception 'Pet not found'; end if;
  insert into public.pet_interactions (user_id, pet_id, interaction)
  values (auth.uid(), v_pet_id, p_interaction);
end;
$$;

revoke all on function public.interact_with_pet(text) from public;
grant execute on function public.interact_with_pet(text) to authenticated;
