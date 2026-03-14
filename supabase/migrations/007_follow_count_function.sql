-- Create function to get follow counts for current user
create or replace function get_my_follow_counts()
returns table (
  followers int,
  following int
)
language sql
security definer
as $$
  select
    (select count(*) from follows where following_id = auth.uid()) as followers,
    (select count(*) from follows where follower_id = auth.uid()) as following;
$$;

-- Grant execute permission to authenticated users
grant execute on function get_my_follow_counts() to authenticated;
