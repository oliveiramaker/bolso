-- Open Finance foundation for Bolso.
-- Apply with: supabase db push
-- Bank credentials and provider access tokens must NEVER be stored in these tables.

create table if not exists public.bank_connections (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  provider text not null,
  provider_connection_id text,
  institution_id text,
  institution_name text,
  status text not null default 'pending'
    check (status in ('pending','active','reauthorization_required','disconnected','error')),
  consent_expires_at timestamptz,
  last_synced_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index if not exists bank_connections_provider_ref_uidx
  on public.bank_connections(user_id, provider, provider_connection_id)
  where provider_connection_id is not null;
create index if not exists bank_connections_user_idx
  on public.bank_connections(user_id, created_at desc);

create table if not exists public.bank_accounts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  connection_id uuid not null references public.bank_connections(id) on delete cascade,
  external_account_id text not null,
  display_name text,
  account_type text,
  currency char(3) not null default 'BRL',
  current_balance numeric(18,2),
  available_balance numeric(18,2),
  balance_as_of timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(connection_id, external_account_id),
  unique(id, user_id)
);
create index if not exists bank_accounts_user_idx on public.bank_accounts(user_id);

create table if not exists public.bank_transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  connection_id uuid not null references public.bank_connections(id) on delete cascade,
  account_id uuid not null,
  external_transaction_id text not null,
  description text not null,
  amount numeric(18,2) not null,
  currency char(3) not null default 'BRL',
  direction text not null check (direction in ('credit','debit')),
  category text,
  transaction_date date not null,
  is_pending boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint bank_transactions_account_owner_fk
    foreign key (account_id, user_id)
    references public.bank_accounts(id, user_id) on delete cascade,
  unique(account_id, external_transaction_id)
);
create index if not exists bank_transactions_user_date_idx
  on public.bank_transactions(user_id, transaction_date desc);
create index if not exists bank_transactions_account_date_idx
  on public.bank_transactions(account_id, transaction_date desc);

create or replace function public.set_open_finance_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists bank_connections_updated_at on public.bank_connections;
create trigger bank_connections_updated_at before update on public.bank_connections
for each row execute function public.set_open_finance_updated_at();
drop trigger if exists bank_accounts_updated_at on public.bank_accounts;
create trigger bank_accounts_updated_at before update on public.bank_accounts
for each row execute function public.set_open_finance_updated_at();
drop trigger if exists bank_transactions_updated_at on public.bank_transactions;
create trigger bank_transactions_updated_at before update on public.bank_transactions
for each row execute function public.set_open_finance_updated_at();

alter table public.bank_connections enable row level security;
alter table public.bank_accounts enable row level security;
alter table public.bank_transactions enable row level security;

-- Authenticated users can read only their own records.
-- Writes are intentionally reserved for trusted backend/service-role functions.
drop policy if exists "Users read own bank connections" on public.bank_connections;
create policy "Users read own bank connections" on public.bank_connections
for select to authenticated using (auth.uid() = user_id);

drop policy if exists "Users read own bank accounts" on public.bank_accounts;
create policy "Users read own bank accounts" on public.bank_accounts
for select to authenticated using (auth.uid() = user_id);

drop policy if exists "Users read own bank transactions" on public.bank_transactions;
create policy "Users read own bank transactions" on public.bank_transactions
for select to authenticated using (auth.uid() = user_id);

comment on table public.bank_connections is 'Open Finance consents and provider connection metadata. Never store bank passwords or provider access tokens here.';
comment on table public.bank_accounts is 'Bank account metadata and latest balances imported through an authorized provider.';
comment on table public.bank_transactions is 'Imported bank transactions. Kept separate from manually entered income and expenses.';
