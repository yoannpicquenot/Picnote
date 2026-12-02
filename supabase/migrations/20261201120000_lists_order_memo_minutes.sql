-- Lists page order, and Pense-bête reminders to the minute.
--
-- 1. The lists keep the order they are arranged in on the Lists page (a
--    long press moves them). Smallest first; null for lists never
--    arranged, which come first, newest first: a new list arrives on top.
--    Home shows the favorites (pinned) in that same order, so pin_order is
--    no longer used.
--
-- 2. A Pense-bête reminder may ring at any time of the day (minutes by
--    fives), not only on the hour.

alter table public.lists add column position double precision;
alter table public.memo_tasks
  add column remind_minute smallint not null default 0 check (remind_minute between 0 and 59);
create or replace function public.claim_memo_reminders()
returns table (task_id uuid, title text, author_name text, repeat text, remind_on date, devices jsonb)
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_column
declare
  t public.memo_tasks;
  local_now timestamp;
  next_on date;
  n integer;
begin
  for t in
    select * from public.memo_tasks m
    where m.archived_at is null
      and m.remind_on is not null
      and m.remind_hour is not null
      and m.notified_on is distinct from m.remind_on
      -- Phones are at most 14 h ahead of UTC.
      and m.remind_on <= (now() at time zone 'utc')::date + 1
    for update skip locked
  loop
    select (now() at time zone 'utc') + make_interval(mins => coalesce((
      select d.utc_offset_minutes
      from public.household_members hm
      join public.device_tokens d on d.user_id = hm.user_id
      where hm.household_id = t.household_id
      order by d.updated_at desc
      limit 1
    ), 60))
    into local_now;

    continue when t.remind_on + make_interval(hours => t.remind_hour, mins => t.remind_minute) > local_now;

    -- Sent unless a one-off is already done.
    if t.repeat <> 'never' or not t.done then
      task_id := t.id;
      title := t.title;
      repeat := t.repeat;
      remind_on := t.remind_on;
      select p.name into author_name from public.profiles p where p.id = t.author_id;
      select coalesce(jsonb_agg(jsonb_build_object('token', d.token, 'locale', d.locale)), '[]')
      into devices
      from public.household_members hm
      join public.profiles r on r.id = hm.user_id
      join public.device_tokens d on d.user_id = hm.user_id
      where hm.household_id = t.household_id
        and r.notify_enabled
        and (t.for_both or t.for_id is null or t.for_id = hm.user_id);
      return next;
    end if;

    if t.repeat = 'never' then
      update public.memo_tasks set notified_on = t.remind_on where id = t.id;
    else
      -- From the first day each time, so the 31st stays the 31st (or the
      -- month's last day).
      n := 1;
      loop
        next_on := (t.remind_on + case t.repeat
          when 'daily' then make_interval(days => n)
          when 'weekly' then make_interval(weeks => n)
          else make_interval(months => n)
        end)::date;
        exit when next_on + make_interval(hours => t.remind_hour, mins => t.remind_minute) > local_now;
        n := n + 1;
      end loop;
      update public.memo_tasks
      set remind_on = next_on, done = false, done_at = null, notified_on = null
      where id = t.id;
    end if;
  end loop;
end $$;
revoke execute on function public.claim_memo_reminders() from public, anon, authenticated;
grant execute on function public.claim_memo_reminders() to service_role;
