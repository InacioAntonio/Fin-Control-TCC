-- Migração: histórico de recebimentos e glosas (reconhecida × contestada)
-- Data: 2026-11-12
-- Spec: docs/specs/2026-11-11-historico-recebimentos-e-glosas.md
--
-- O que faz:
--   1. Cria public.recebimento (1 plantão -> N lançamentos de pagamento).
--   2. Cria o gatilho que recalcula, na mesma transação, o agregado do plantão
--      (valor_recebido_real, glosa, glosa_contestada, data_pagamento, status).
--      O app NÃO escreve mais esses campos em servico (RN-01).
--   3. Migra os recebimentos atuais para a nova tabela (RN-08).
--
-- Regra do status (RN-04, nesta ordem): CANCELADO é preservado; sem lançamento
-- = PENDENTE; glosa contestada > 0 = DIVERGENTE; saldo em aberto <= 0,01 = PAGO;
-- senão PAGO_PARCIAL. Saldo em aberto = max(0, esperado - recebido - glosa
-- reconhecida). A mesma regra existe em Dart (ResumoRecebimentos).
--
-- Observações:
--   * servico.mes_competencia é text no banco; aqui é lido com left(...,7).
--   * servico.motivo_contestacao / contestado_em ficam sem uso (o conteúdo vai
--     para recebimento.motivo_glosa); remover numa migração futura.
--   * Idempotente.

-- 1. Agregado novo em servico ------------------------------------------------
ALTER TABLE public.servico
  ADD COLUMN IF NOT EXISTS glosa_contestada numeric DEFAULT 0;

-- 2. Tabela de lançamentos ---------------------------------------------------
CREATE TABLE IF NOT EXISTS public.recebimento (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  servico_id     uuid NOT NULL REFERENCES public.servico(id) ON DELETE CASCADE,
  usuario_id     uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id),
  valor_recebido numeric(12,2) NOT NULL DEFAULT 0,
  valor_glosa    numeric(12,2) NOT NULL DEFAULT 0,
  situacao_glosa text,
  motivo_glosa   text,
  data_pagamento date,
  competencia    date NOT NULL,
  nota_fiscal    text,
  observacoes    text,
  created_at     timestamptz NOT NULL DEFAULT now(),
  updated_at     timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT recebimento_valores_nao_negativos
    CHECK (valor_recebido >= 0 AND valor_glosa >= 0),
  CONSTRAINT recebimento_algum_valor
    CHECK (valor_recebido > 0 OR valor_glosa > 0),
  CONSTRAINT recebimento_situacao_valida
    CHECK (situacao_glosa IS NULL OR situacao_glosa IN ('RECONHECIDA', 'CONTESTADA')),
  CONSTRAINT recebimento_glosa_exige_situacao
    CHECK (valor_glosa = 0 OR situacao_glosa IS NOT NULL),
  CONSTRAINT recebimento_contestada_exige_motivo
    CHECK (situacao_glosa IS DISTINCT FROM 'CONTESTADA'
           OR length(btrim(coalesce(motivo_glosa, ''))) > 0)
);

CREATE INDEX IF NOT EXISTS idx_recebimento_servico
  ON public.recebimento (servico_id);
CREATE INDEX IF NOT EXISTS idx_recebimento_usuario_competencia
  ON public.recebimento (usuario_id, competencia);

-- 3. RLS ---------------------------------------------------------------------
ALTER TABLE public.recebimento ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "recebimento_select_proprio" ON public.recebimento;
CREATE POLICY "recebimento_select_proprio" ON public.recebimento
  FOR SELECT TO authenticated
  USING (usuario_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS "recebimento_insert_proprio" ON public.recebimento;
CREATE POLICY "recebimento_insert_proprio" ON public.recebimento
  FOR INSERT TO authenticated
  WITH CHECK (
    usuario_id = (SELECT auth.uid())
    AND EXISTS (
      SELECT 1 FROM public.servico s
      WHERE s.id = servico_id AND s.usuario_id = (SELECT auth.uid())
    )
  );

DROP POLICY IF EXISTS "recebimento_update_proprio" ON public.recebimento;
CREATE POLICY "recebimento_update_proprio" ON public.recebimento
  FOR UPDATE TO authenticated
  USING (usuario_id = (SELECT auth.uid()))
  WITH CHECK (
    usuario_id = (SELECT auth.uid())
    AND EXISTS (
      SELECT 1 FROM public.servico s
      WHERE s.id = servico_id AND s.usuario_id = (SELECT auth.uid())
    )
  );

DROP POLICY IF EXISTS "recebimento_delete_proprio" ON public.recebimento;
CREATE POLICY "recebimento_delete_proprio" ON public.recebimento
  FOR DELETE TO authenticated
  USING (usuario_id = (SELECT auth.uid()));

GRANT SELECT, INSERT, UPDATE, DELETE ON public.recebimento TO authenticated;

-- 4. Função e gatilho --------------------------------------------------------
-- SECURITY INVOKER: roda com os direitos de quem grava o lançamento; a policy de
-- servico (dono gerencia os próprios plantões) permite o UPDATE.
CREATE OR REPLACE FUNCTION public.recalcular_recebimentos_servico(p_servico_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  v_serv        public.servico%ROWTYPE;
  v_esperado    numeric;
  v_qtd         integer;
  v_recebido    numeric;
  v_reconhecida numeric;
  v_contestada  numeric;
  v_data_pag    date;
  v_aberto      numeric;
  v_status      public.status_enum;
BEGIN
  SELECT * INTO v_serv FROM public.servico WHERE id = p_servico_id;
  IF NOT FOUND THEN
    RETURN;
  END IF;

  -- Mesma fórmula de Servico.valorEsperado (Dart).
  v_esperado := CASE
    WHEN coalesce(v_serv.retencao_total, 0) > 0
      THEN v_serv.valor_bruto_previsto - v_serv.retencao_total
    ELSE v_serv.valor_bruto_previsto
         * (1 - coalesce(v_serv.percentual_desconto, 0) / 100.0)
  END;

  SELECT count(*),
         coalesce(sum(valor_recebido), 0),
         coalesce(sum(valor_glosa) FILTER (WHERE situacao_glosa = 'RECONHECIDA'), 0),
         coalesce(sum(valor_glosa) FILTER (WHERE situacao_glosa = 'CONTESTADA'), 0),
         max(data_pagamento)
    INTO v_qtd, v_recebido, v_reconhecida, v_contestada, v_data_pag
    FROM public.recebimento
   WHERE servico_id = p_servico_id;

  v_aberto := greatest(0, v_esperado - v_recebido - v_reconhecida);

  IF v_serv.status = 'CANCELADO' THEN
    v_status := 'CANCELADO';
  ELSIF v_qtd = 0 THEN
    v_status := 'PENDENTE';
  ELSIF v_contestada > 0 THEN
    v_status := 'DIVERGENTE';
  ELSIF v_aberto <= 0.01 THEN
    v_status := 'PAGO';
  ELSE
    v_status := 'PAGO_PARCIAL';
  END IF;

  UPDATE public.servico
     SET valor_recebido_real = v_recebido,
         glosa               = v_reconhecida,
         glosa_contestada    = v_contestada,
         data_pagamento      = v_data_pag,
         status              = v_status
   WHERE id = p_servico_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.trg_recebimento_recalcular()
RETURNS trigger
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
BEGIN
  IF TG_OP IN ('INSERT', 'UPDATE') THEN
    PERFORM public.recalcular_recebimentos_servico(NEW.servico_id);
  END IF;
  IF TG_OP = 'DELETE'
     OR (TG_OP = 'UPDATE' AND OLD.servico_id IS DISTINCT FROM NEW.servico_id) THEN
    PERFORM public.recalcular_recebimentos_servico(OLD.servico_id);
  END IF;
  RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS recebimento_recalcular ON public.recebimento;
CREATE TRIGGER recebimento_recalcular
  AFTER INSERT OR UPDATE OR DELETE ON public.recebimento
  FOR EACH ROW EXECUTE FUNCTION public.trg_recebimento_recalcular();

-- 5. Migração dos dados atuais (RN-08) ---------------------------------------
-- 1 lançamento por plantão que já tinha valor recebido ou glosa. Só roda se o
-- plantão ainda não tem lançamentos (idempotente). O gatilho recalcula o plantão.
INSERT INTO public.recebimento (
  servico_id, usuario_id, valor_recebido, valor_glosa, situacao_glosa,
  motivo_glosa, data_pagamento, competencia, nota_fiscal, observacoes
)
SELECT s.id,
       s.usuario_id,
       coalesce(s.valor_recebido_real, 0),
       coalesce(s.glosa, 0),
       CASE
         WHEN coalesce(s.glosa, 0) <= 0 THEN NULL
         WHEN btrim(coalesce(s.motivo_contestacao, '')) <> '' THEN 'CONTESTADA'
         ELSE 'RECONHECIDA'
       END,
       CASE
         WHEN coalesce(s.glosa, 0) > 0 AND btrim(coalesce(s.motivo_contestacao, '')) <> ''
           THEN s.motivo_contestacao
       END,
       s.data_pagamento,
       coalesce(
         (nullif(left(s.mes_competencia, 7), '') || '-01')::date,
         date_trunc('month', s.data)::date
       ),
       s.nota_fiscal,
       coalesce(s.observacao_recebimento, s.observacoes)
  FROM public.servico s
 WHERE (coalesce(s.valor_recebido_real, 0) > 0 OR coalesce(s.glosa, 0) > 0)
   AND NOT EXISTS (SELECT 1 FROM public.recebimento r WHERE r.servico_id = s.id);

NOTIFY pgrst, 'reload schema';
