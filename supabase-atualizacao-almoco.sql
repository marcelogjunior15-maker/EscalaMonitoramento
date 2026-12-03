-- =============================================================
--  Escala 5x2 — ATUALIZAÇÃO: horário de almoço
--  Para quem já rodou o supabase-setup.sql antes.
--  Como usar: Supabase → SQL Editor → New query → cole tudo → Run
--  Pode rodar mais de uma vez sem problema.
-- =============================================================

-- Almoço padrão de cada colaborador (1h a partir deste horário)
alter table public.escala_funcionarios add column if not exists almoco time;

-- Almoço de um dia específico (vazio = usa o almoço padrão do colaborador)
alter table public.escala_plantoes add column if not exists almoco time;

-- Almoços iniciais (só preenche quem ainda está sem almoço)
update public.escala_funcionarios f
set almoco = v.h::time
from (values
  ('Monique', '13:00'), ('Rayssa', '12:00'), ('Jennifer', '11:00'),
  ('Gabriela', '11:00'), ('Maria', '16:00'), ('Jonathan', '17:00'),
  ('Marcelo', '12:00'), ('Marcos', '12:00'), ('Jefferson', '02:00')
) as v(n, h)
where f.nome = v.n and f.almoco is null;

-- O registro de alterações passa a mostrar o almoço do dia também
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
