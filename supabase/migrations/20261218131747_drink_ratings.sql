create table public.drink_ratings (
 drink_id text not null references public.products(drink_id) on delete cascade,
 user_id uuid references auth.users on delete cascade,
 demo_index smallint,
 stars smallint not null check(stars between 1 and 5),
 check ((user_id is null) <> (demo_index is null)),
 unique(user_id,drink_id), unique(drink_id,demo_index)
);
alter table public.drink_ratings enable row level security;
revoke all on public.drink_ratings from public,anon,authenticated;
grant select,insert,update,delete on public.drink_ratings to authenticated;
create policy own_vote on public.drink_ratings for all to authenticated
 using(user_id=(select auth.uid())) with check(user_id=(select auth.uid()) and demo_index is null);

-- Allocate the catalog score across a varied sample of demo votes.
insert into public.drink_ratings(drink_id,demo_index,stars)
select drink_id,i,5 - (loss/n) - case when i<=loss%n then 1 else 0 end
 - case when i=1 and loss>=4 then 1 when i=loss and loss>=4 then -1 else 0 end
from public.products
cross join lateral (select 15+position%6 as n) sample_size
cross join lateral (select round((5-(data->>'rating')::numeric)*n)::int as loss) score
cross join lateral generate_series(1,n) i;

create function public.drink_scores() returns table(drink_id text,points bigint,votes bigint,mine smallint)
language sql stable security definer set search_path='' as $$
 select r.drink_id, sum(r.stars) filter(where r.user_id is distinct from auth.uid()),
 count(*) filter(where r.user_id is distinct from auth.uid()),
 max(r.stars) filter(where r.user_id=auth.uid())
 from public.drink_ratings r group by r.drink_id
$$;
revoke execute on function public.drink_scores() from public,anon;
grant execute on function public.drink_scores() to authenticated;
create or replace function public.reset_progress() returns void
language sql security invoker set search_path = '' as $$
 insert into public.orders (items) values ('[]'::jsonb);
 delete from public.favorites where user_id = (select auth.uid());
 delete from public.drink_ratings where user_id = (select auth.uid());
$$;