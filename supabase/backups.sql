create table if not exists pharmacy_backups (
  user_id uuid primary key references auth.users on delete cascade,
  payload jsonb not null,
  updated_at timestamptz not null default now()
);

alter table pharmacy_backups enable row level security;

create policy "own backup" on pharmacy_backups
  for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

grant select, insert, update, delete on pharmacy_backups to authenticated;

do $$
begin
  if exists (
    select 1 from information_schema.columns
    where table_name = 'pharmacy_backups'
      and column_name = 'payload'
      and data_type = 'jsonb'
  ) then
    alter table pharmacy_backups
      alter column payload type text using payload::text;
  end if;
end $$;
