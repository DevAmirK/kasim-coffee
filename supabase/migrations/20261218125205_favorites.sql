alter table public.products
  add column drink_id text generated always as (data->>'id') stored unique;

create table public.favorites (
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  drink_id text not null references public.products(drink_id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, drink_id)
);

alter table public.favorites enable row level security;
revoke all on public.favorites from public, anon, authenticated;
grant select, insert (user_id, drink_id), delete on public.favorites to authenticated;

create policy favorites_read on public.favorites for select to authenticated
  using (user_id = (select auth.uid()));
create policy favorites_add on public.favorites for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy favorites_remove on public.favorites for delete to authenticated
  using (user_id = (select auth.uid()));

create function public.reset_progress() returns void
language sql security invoker set search_path = '' as $$
  insert into public.orders (items) values ('[]'::jsonb);
  delete from public.favorites where user_id = (select auth.uid());
$$;

revoke execute on function public.reset_progress() from public, anon, authenticated;
grant execute on function public.reset_progress() to authenticated;
