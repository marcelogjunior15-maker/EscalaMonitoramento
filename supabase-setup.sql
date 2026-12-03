-- =============================================================
--  Escala 5x2 — configuração do banco na nuvem (Supabase)
--  Como usar: Supabase → SQL Editor → New query → cole tudo → Run
--  Pode rodar mais de uma vez sem problema.
--
--  Quem pode o quê:
--    • Qualquer pessoa com o link do site: VÊ a escala e o histórico.
--    • Só quem estiver na tabela escala_gestores: ALTERA a escala.
-- =============================================================

-- Funcionários ------------------------------------------------
create table if not exists public.escala_funcionarios (
  id     serial  primary key,
  nome   text    not null unique,
  ordem  int     not null default 0,
  ativo  boolean not null default true,
  almoco time                              -- almoço padrão (1h a partir deste horário)
);

alter table public.escala_funcionarios add column if not exists almoco time;

insert into public.escala_funcionarios (nome, ordem, almoco) values
  ('Marcelo', 1, '12:00'), ('Jennifer', 2, '11:00'), ('Marcos', 3, '12:00'),
  ('Rayssa', 4, '12:00'), ('Gabriela', 5, '11:00'), ('Monique', 6, '13:00'),
  ('Maria', 7, '16:00'), ('Jonathan', 8, '17:00'), ('Jefferson', 9, '02:00')
on conflict (nome) do nothing;

-- Plantões: uma linha por funcionário por dia -----------------
--   turno: M = manhã (no domingo, Dia 12h), T = tarde, N = noite, F = folga
create table if not exists public.escala_plantoes (
  funcionario_id int         not null references public.escala_funcionarios (id) on delete cascade,
  dia            date        not null,
  turno          text        not null check (turno in ('M', 'T', 'N', 'F')),
  entrada        time,
  saida          time,
  almoco         time,                     -- almoço deste dia (vazio = almoço padrão)
  alterado_em    timestamptz not null default now(),
  primary key (funcionario_id, dia),
  check ((turno = 'F') or (entrada is not null and saida is not null))
);

alter table public.escala_plantoes add column if not exists almoco time;

create index if not exists escala_plantoes_dia on public.escala_plantoes (dia);

-- Gestores: quem pode alterar a escala ------------------------
create table if not exists public.escala_gestores (
  user_id uuid primary key references auth.users (id) on delete cascade
);

create or replace function public.escala_e_gestor()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.escala_gestores g where g.user_id = auth.uid());
$$;

-- Registro de alterações (quem mudou o quê e quando) ----------
create table if not exists public.escala_alteracoes (
  id             bigserial   primary key,
  feito_em       timestamptz not null default now(),
  feito_por      text,
  funcionario_id int,
  dia            date,
  antes          text,
  depois         text
);

create or replace function public.escala_registra_alteracao()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  txt_antes  text;
  txt_depois text;
begin
  if tg_op <> 'INSERT' then
    txt_antes := old.turno
      || coalesce(' ' || to_char(old.entrada, 'HH24:MI') || '-' || to_char(old.saida, 'HH24:MI'), '')
      || coalesce(' almoço ' || to_char(old.almoco, 'HH24:MI'), '');
  end if;
  if tg_op <> 'DELETE' then
    txt_depois := new.turno
      || coalesce(' ' || to_char(new.entrada, 'HH24:MI') || '-' || to_char(new.saida, 'HH24:MI'), '')
      || coalesce(' almoço ' || to_char(new.almoco, 'HH24:MI'), '');
  end if;
  if txt_antes is distinct from txt_depois then
    insert into public.escala_alteracoes (feito_por, funcionario_id, dia, antes, depois)
    values (auth.jwt() ->> 'email',
            coalesce(new.funcionario_id, old.funcionario_id),
            coalesce(new.dia, old.dia),
            txt_antes, txt_depois);
  end if;
  return null;
end;
$$;

create or replace function public.escala_carimba_hora()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.alterado_em := now();
  return new;
end;
$$;

drop trigger if exists escala_plantoes_hora on public.escala_plantoes;
create trigger escala_plantoes_hora
  before update on public.escala_plantoes
  for each row execute function public.escala_carimba_hora();

drop trigger if exists escala_plantoes_log on public.escala_plantoes;
create trigger escala_plantoes_log
  after insert or update or delete on public.escala_plantoes
  for each row execute function public.escala_registra_alteracao();

-- Segurança (RLS) ---------------------------------------------
alter table public.escala_funcionarios enable row level security;
alter table public.escala_plantoes     enable row level security;
alter table public.escala_gestores     enable row level security;
alter table public.escala_alteracoes   enable row level security;

drop policy if exists "funcionarios: todos leem"     on public.escala_funcionarios;
drop policy if exists "funcionarios: gestor altera"  on public.escala_funcionarios;
drop policy if exists "plantoes: todos leem"         on public.escala_plantoes;
drop policy if exists "plantoes: gestor insere"      on public.escala_plantoes;
drop policy if exists "plantoes: gestor altera"      on public.escala_plantoes;
drop policy if exists "plantoes: gestor apaga"       on public.escala_plantoes;
drop policy if exists "gestores: ve a si mesmo"      on public.escala_gestores;
drop policy if exists "alteracoes: gestor le"        on public.escala_alteracoes;

create policy "funcionarios: todos leem"    on public.escala_funcionarios for select using (true);
create policy "funcionarios: gestor altera" on public.escala_funcionarios for all
  using (public.escala_e_gestor()) with check (public.escala_e_gestor());

create policy "plantoes: todos leem"    on public.escala_plantoes for select using (true);
create policy "plantoes: gestor insere" on public.escala_plantoes for insert with check (public.escala_e_gestor());
create policy "plantoes: gestor altera" on public.escala_plantoes for update
  using (public.escala_e_gestor()) with check (public.escala_e_gestor());
create policy "plantoes: gestor apaga"  on public.escala_plantoes for delete using (public.escala_e_gestor());

create policy "gestores: ve a si mesmo" on public.escala_gestores for select using (user_id = auth.uid());

create policy "alteracoes: gestor le"   on public.escala_alteracoes for select using (public.escala_e_gestor());

grant select on public.escala_funcionarios, public.escala_plantoes to anon, authenticated;
grant insert, update, delete on public.escala_funcionarios, public.escala_plantoes to authenticated;
grant select on public.escala_gestores, public.escala_alteracoes to authenticated;
grant usage on sequence public.escala_funcionarios_id_seq to authenticated;
grant execute on function public.escala_e_gestor() to anon, authenticated;

-- Atualização ao vivo: quem está com o site aberto vê as mudanças na hora
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (select 1 from pg_publication_tables
                     where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'escala_plantoes') then
    alter publication supabase_realtime add table public.escala_plantoes;
  end if;
end $$;

-- =============================================================
--  DEFINIR O GESTOR (rode depois de criar o usuário do gestor em
--  Authentication → Users). Troque o e-mail e rode só esta linha:
--
--  insert into public.escala_gestores (user_id)
--  select id from auth.users where email = 'gestor@exemplo.com'
--  on conflict do nothing;
-- =============================================================
