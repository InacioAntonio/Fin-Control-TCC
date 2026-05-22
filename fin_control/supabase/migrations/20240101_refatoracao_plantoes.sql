-- Refatoração do fluxo de plantões
-- Rodar no Supabase SQL Editor

-- 1. Adicionar campos novos em servico
ALTER TABLE servico
  ADD COLUMN IF NOT EXISTS tipo_plantao text
    CHECK (tipo_plantao IN ('DIURNO','NOTURNO','FERIADO','SOBREAVISO','FIM_DE_SEMANA')),
  ADD COLUMN IF NOT EXISTS glosa numeric DEFAULT 0,
  ADD COLUMN IF NOT EXISTS observacoes text;

-- 2. Adicionar coluna gerada valor_bruto_previsto
-- NOTA: Colunas geradas não podem ser adicionadas com ADD COLUMN IF NOT EXISTS em alguns
-- versões do PostgreSQL. Se já existir, ignore o erro.
ALTER TABLE servico
  ADD COLUMN IF NOT EXISTS valor_bruto_previsto numeric
    GENERATED ALWAYS AS (quantidade * valor_hora) STORED;

-- 3. Atualizar o status_enum para incluir novos valores
-- Execute cada comando separadamente se estiver dentro de uma transação:
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_enum
    WHERE enumtypid = 'status_enum'::regtype
    AND enumlabel = 'PAGO_PARCIAL'
  ) THEN
    ALTER TYPE status_enum ADD VALUE 'PAGO_PARCIAL';
  END IF;
END$$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_enum
    WHERE enumtypid = 'status_enum'::regtype
    AND enumlabel = 'ATRASADO'
  ) THEN
    ALTER TYPE status_enum ADD VALUE 'ATRASADO';
  END IF;
END$$;

-- 4. Atualizar registros existentes com glosa = 0 onde é null
UPDATE servico SET glosa = 0 WHERE glosa IS NULL;

-- Verificar resultado
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_name = 'servico'
ORDER BY ordinal_position;
