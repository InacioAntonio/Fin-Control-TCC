-- Verificação do gatilho recebimento_recalcular contra os casos de ResumoRecebimentos (Dart).
--
-- Como rodar: colar tudo no SQL Editor do Supabase e clicar em Run.
-- Tudo acontece dentro de uma transação desfeita no final (ROLLBACK): os plantões e
-- lançamentos de teste somem e nenhum dado real é alterado.
--
-- Os casos C1 a C10 são os mesmos de test/features/plantoes/domain/entities/
-- resumo_recebimentos_test.dart (valor esperado de R$ 900,00 = 9 h x R$ 100,00, sem
-- retenção). C11 cobre o encerramento de uma contestação pela edição do lançamento.

begin;

create temp table _resultado (
  caso            text,
  descricao       text,
  status_esperado text,
  status_banco    text,
  recebido_esp    numeric,
  recebido_banco  numeric,
  aberto_esp      numeric,
  aberto_banco    numeric
) on commit drop;

-- Cria um plantão de teste copiando o dono e o vínculo de um plantão existente.
create function pg_temp.novo_plantao(p_valor_hora numeric, p_horas numeric, p_status text)
returns uuid language plpgsql as $$
declare v_id uuid;
begin
  insert into public.servico (usuario_id, tipo_servico_id, data, valor_hora, quantidade,
                              percentual_desconto, retencao_total, status)
  select usuario_id, tipo_servico_id, current_date, p_valor_hora, p_horas, 0, 0,
         p_status::public.status_enum
    from public.servico
   where tipo_servico_id is not null
   limit 1
  returning id into v_id;
  return v_id;
end $$;

-- Lança um recebimento (dispara o gatilho).
create function pg_temp.lancar(p_servico uuid, p_valor numeric, p_glosa numeric default 0,
                               p_situacao text default null, p_motivo text default null)
returns uuid language plpgsql as $$
declare v_id uuid;
begin
  insert into public.recebimento (servico_id, usuario_id, valor_recebido, valor_glosa,
                                  situacao_glosa, motivo_glosa, data_pagamento, competencia)
  select p_servico, s.usuario_id, p_valor, p_glosa, p_situacao, p_motivo, current_date,
         date_trunc('month', current_date)::date
    from public.servico s where s.id = p_servico
  returning id into v_id;
  return v_id;
end $$;

-- Lê o que o gatilho gravou no plantão e guarda ao lado do esperado.
create function pg_temp.conferir(p_caso text, p_desc text, p_servico uuid,
                                 p_status text, p_recebido numeric, p_aberto numeric)
returns void language plpgsql as $$
begin
  insert into _resultado
  select p_caso, p_desc, p_status, s.status::text,
         p_recebido, s.valor_recebido_real,
         p_aberto,
         greatest(0, s.valor_bruto_previsto * (1 - coalesce(s.percentual_desconto, 0) / 100.0)
                     - coalesce(s.valor_recebido_real, 0) - coalesce(s.glosa, 0))
    from public.servico s where s.id = p_servico;
end $$;

do $$
declare s uuid; r uuid;
begin
  -- C1: o único lançamento é excluído -> volta a PENDENTE (caminho DELETE do gatilho)
  s := pg_temp.novo_plantao(100, 9, 'PENDENTE');
  r := pg_temp.lancar(s, 900);
  delete from public.recebimento where id = r;
  perform pg_temp.conferir('C1', 'Sem lançamentos (após excluir o único)', s, 'PENDENTE', 0, 900);

  -- C2: pagamento integral
  s := pg_temp.novo_plantao(100, 9, 'PENDENTE');
  perform pg_temp.lancar(s, 900);
  perform pg_temp.conferir('C2', 'Pagamento integral', s, 'PAGO', 900, 0);

  -- C3: pagamento parcial
  s := pg_temp.novo_plantao(100, 9, 'PENDENTE');
  perform pg_temp.lancar(s, 500);
  perform pg_temp.conferir('C3', 'Pagamento parcial', s, 'PAGO_PARCIAL', 500, 400);

  -- C4: duas partes que somam o esperado
  s := pg_temp.novo_plantao(100, 9, 'PENDENTE');
  perform pg_temp.lancar(s, 500);
  perform pg_temp.lancar(s, 400);
  perform pg_temp.conferir('C4', 'Duas partes somam o esperado', s, 'PAGO', 900, 0);

  -- C5: glosa reconhecida fecha a conta
  s := pg_temp.novo_plantao(100, 9, 'PENDENTE');
  perform pg_temp.lancar(s, 800, 100, 'RECONHECIDA');
  perform pg_temp.conferir('C5', 'Glosa reconhecida fecha a conta', s, 'PAGO', 800, 0);

  -- C6: glosa contestada continua devida
  s := pg_temp.novo_plantao(100, 9, 'PENDENTE');
  perform pg_temp.lancar(s, 800, 100, 'CONTESTADA', 'hora extra');
  perform pg_temp.conferir('C6', 'Glosa contestada continua devida', s, 'DIVERGENTE', 800, 100);

  -- C7: contestação resolvida: glosa zerada (UPDATE) + novo pagamento
  s := pg_temp.novo_plantao(100, 9, 'PENDENTE');
  r := pg_temp.lancar(s, 800, 100, 'CONTESTADA', 'hora extra');
  update public.recebimento
     set valor_glosa = 0, situacao_glosa = null, motivo_glosa = null
   where id = r;
  perform pg_temp.lancar(s, 100);
  perform pg_temp.conferir('C7', 'Contestação paga pelo hospital', s, 'PAGO', 900, 0);

  -- C8: recebido acima do esperado (saldo nunca negativo)
  s := pg_temp.novo_plantao(100, 9, 'PENDENTE');
  perform pg_temp.lancar(s, 950);
  perform pg_temp.conferir('C8', 'Recebido acima do esperado', s, 'PAGO', 950, 0);

  -- C9: plantão cancelado continua cancelado
  s := pg_temp.novo_plantao(100, 9, 'CANCELADO');
  perform pg_temp.lancar(s, 900);
  perform pg_temp.conferir('C9', 'Plantão cancelado', s, 'CANCELADO', 900, 0);

  -- C10: tolerância de R$ 0,01 (esperado 399,96; recebido 399,95)
  s := pg_temp.novo_plantao(399.96, 1, 'PENDENTE');
  perform pg_temp.lancar(s, 399.95);
  perform pg_temp.conferir('C10', 'Tolerância de R$ 0,01', s, 'PAGO', 399.95, 0.01);

  -- C11: contestação encerrada aceitando o desconto (glosa passa a reconhecida)
  s := pg_temp.novo_plantao(100, 9, 'PENDENTE');
  r := pg_temp.lancar(s, 800, 100, 'CONTESTADA', 'hora extra');
  update public.recebimento
     set situacao_glosa = 'RECONHECIDA', motivo_glosa = null
   where id = r;
  perform pg_temp.conferir('C11', 'Contestação aceita (vira reconhecida)', s, 'PAGO', 800, 0);
end $$;

select caso,
       descricao,
       status_esperado,
       status_banco,
       recebido_banco,
       round(aberto_banco, 2) as aberto_banco,
       case when status_esperado = status_banco
             and recebido_esp = recebido_banco
             and abs(aberto_esp - aberto_banco) < 0.005
            then 'OK' else 'FALHOU' end as resultado
  from _resultado
 order by length(caso), caso;

rollback;
