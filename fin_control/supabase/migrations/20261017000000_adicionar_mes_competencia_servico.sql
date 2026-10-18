-- Migração: Adicionar suporte completo a colunas de conferência e recebimento na tabela servico
-- Erro tratado: PGRST204 (Could not find the 'mes_competencia' column of 'servico' in the schema cache)
-- Idempotente e retrocompatível

ALTER TABLE servico
  ADD COLUMN IF NOT EXISTS mes_competencia timestamptz,
  ADD COLUMN IF NOT EXISTS nota_fiscal text,
  ADD COLUMN IF NOT EXISTS status_relatorio text DEFAULT 'PENDENTE' CHECK (status_relatorio IN ('ASSINADO', 'PENDENTE'));

-- Índices úteis para consultas de conciliação e relatórios por mês de competência
CREATE INDEX IF NOT EXISTS idx_servico_mes_competencia ON servico (usuario_id, mes_competencia);

-- Notifica o PostgREST para recarregar o schema cache imediatamente
NOTIFY pgrst, 'reload schema';
