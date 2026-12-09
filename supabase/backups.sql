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
