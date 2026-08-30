create table if not exists public.play_purchase_grants (
  token_hash text primary key,
  profile_id text not null,
  product_id text not null,
  coins integer not null check (coins > 0),
  order_id text,
  verified_at timestamptz not null default now()
);

alter table public.play_purchase_grants enable row level security;

-- Somente a Edge Function com service role acessa esta tabela. O cliente não
-- recebe política de leitura ou escrita e nunca conhece a conta de serviço.
revoke all on public.play_purchase_grants from anon, authenticated;

create table if not exists public.admob_reward_grants (
  event_id text primary key,
  profile_id text not null,
  coins integer not null check (coins > 0),
  verified_at timestamptz not null default now(),
  claimed_at timestamptz
);

alter table public.admob_reward_grants enable row level security;
revoke all on public.admob_reward_grants from anon, authenticated;

-- A confirmação e o consumo precisam ocorrer na mesma operação para impedir
-- que duas requisições concorrentes recebam a mesma recompensa.
create or replace function public.claim_admob_reward(
  p_event_id text,
  p_profile_id text
)
returns table(coins integer)
language sql
security definer
set search_path = public
as $$
  update public.admob_reward_grants
  set claimed_at = now()
  where event_id = p_event_id
    and profile_id = p_profile_id
    and claimed_at is null
  returning admob_reward_grants.coins;
$$;

revoke all on function public.claim_admob_reward(text, text) from public, anon, authenticated;
grant execute on function public.claim_admob_reward(text, text) to service_role;
