-- Migração: Módulo Avançado de Gestão de Plantões, Vínculos, Tabela de Valores e Conciliação
-- Inclui Privacy by Design / LGPD com RLS estrito e bucket privado

-- 1. TABELA HOSPITAL
CREATE TABLE IF NOT EXISTS hospital (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  usuario_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  nome text NOT NULL,
  cnpj text,
  contato_faturamento text,
  prazo_pagamento_dias int NOT NULL DEFAULT 30,
  dia_fechamento int NOT NULL DEFAULT 25,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE hospital ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Usuários podem gerenciar seus próprios hospitais"
  ON hospital
  FOR ALL
  USING (auth.uid() = usuario_id)
  WITH CHECK (auth.uid() = usuario_id);

-- 2. TABELA VINCULO (Contratante/Tributação)
CREATE TABLE IF NOT EXISTS vinculo (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  usuario_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  hospital_id uuid NOT NULL REFERENCES hospital(id) ON DELETE CASCADE,
  tipo text NOT NULL CHECK (tipo IN ('PJ', 'CLT', 'COOPERATIVA', 'RPA')),
  regime_tributario text CHECK (regime_tributario IN ('SIMPLES', 'LUCRO_PRESUMIDO', 'MEI', 'AUTONOMO', 'OUTRO')),
  aliquota_iss numeric NOT NULL DEFAULT 0,
  aliquota_ir numeric NOT NULL DEFAULT 0,
  aliquota_inss numeric NOT NULL DEFAULT 0,
  aliquota_outras numeric NOT NULL DEFAULT 0,
  descricao_outras text,
  ativo boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE vinculo ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Usuários podem gerenciar seus próprios vínculos"
  ON vinculo
  FOR ALL
  USING (auth.uid() = usuario_id)
  WITH CHECK (auth.uid() = usuario_id);

-- 3. TABELA TABELA_VALOR (Valores por Turno/Dia/Modalidade com vigência)
CREATE TABLE IF NOT EXISTS tabela_valor (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  usuario_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  hospital_id uuid NOT NULL REFERENCES hospital(id) ON DELETE CASCADE,
  turno text NOT NULL CHECK (turno IN ('DIURNO', 'NOTURNO')),
  dia_tipo text NOT NULL CHECK (dia_tipo IN ('UTIL', 'FIM_DE_SEMANA', 'FERIADO')),
  modalidade text NOT NULL CHECK (modalidade IN ('PRESENCIAL', 'SOBREAVISO', 'TELEMEDICINA')),
  valor_hora numeric NOT NULL,
  vigencia_inicio date NOT NULL DEFAULT CURRENT_DATE,
  vigencia_fim date,
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE tabela_valor ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Usuários podem gerenciar suas próprias tabelas de valor"
  ON tabela_valor
  FOR ALL
  USING (auth.uid() = usuario_id)
  WITH CHECK (auth.uid() = usuario_id);

-- 4. EVOLUÇÃO SEGURA DA TABELA SERVICO (Retrocompatível)
ALTER TABLE servico
  ADD COLUMN IF NOT EXISTS hospital_id uuid REFERENCES hospital(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS vinculo_id uuid REFERENCES vinculo(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS hora_entrada timestamptz,
  ADD COLUMN IF NOT EXISTS hora_saida timestamptz,
  ADD COLUMN IF NOT EXISTS dia_tipo text CHECK (dia_tipo IN ('UTIL', 'FIM_DE_SEMANA', 'FERIADO')),
  ADD COLUMN IF NOT EXISTS modalidade text DEFAULT 'PRESENCIAL' CHECK (modalidade IN ('PRESENCIAL', 'SOBREAVISO', 'TELEMEDICINA')),
  ADD COLUMN IF NOT EXISTS data_emissao_nf date,
  ADD COLUMN IF NOT EXISTS prazo_pagamento date,
  ADD COLUMN IF NOT EXISTS data_pagamento date,
  ADD COLUMN IF NOT EXISTS retencao_iss numeric DEFAULT 0,
  ADD COLUMN IF NOT EXISTS retencao_ir numeric DEFAULT 0,
  ADD COLUMN IF NOT EXISTS retencao_inss numeric DEFAULT 0,
  ADD COLUMN IF NOT EXISTS retencao_outras numeric DEFAULT 0,
  ADD COLUMN IF NOT EXISTS retencao_total numeric DEFAULT 0,
  ADD COLUMN IF NOT EXISTS confirmado boolean DEFAULT true;

-- 5. TABELA CONCILIACAO_MENSAL
CREATE TABLE IF NOT EXISTS conciliacao_mensal (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  usuario_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  hospital_id uuid NOT NULL REFERENCES hospital(id) ON DELETE CASCADE,
  competencia date NOT NULL, -- Primeiro dia do mês da competência (ex: 2024-10-01)
  total_plantoes int NOT NULL DEFAULT 0,
  total_horas numeric NOT NULL DEFAULT 0,
  total_previsto_bruto numeric NOT NULL DEFAULT 0,
  total_retencoes numeric NOT NULL DEFAULT 0,
  total_previsto_liquido numeric NOT NULL DEFAULT 0,
  deposito_recebido numeric,
  diferenca numeric NOT NULL DEFAULT 0,
  status text NOT NULL DEFAULT 'ABERTA' CHECK (status IN ('ABERTA', 'CONFERIDA', 'FATURADA', 'PAGA', 'DIVERGENTE')),
  data_limite_cobranca date,
  espelho_ponto_url text,
  demonstrativo_url text,
  observacoes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (usuario_id, hospital_id, competencia)
);

ALTER TABLE conciliacao_mensal ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Usuários podem gerenciar suas próprias conciliações"
  ON conciliacao_mensal
  FOR ALL
  USING (auth.uid() = usuario_id)
  WITH CHECK (auth.uid() = usuario_id);

-- 6. STORAGE PRIVADO PARA EVIDÊNCIAS DE PLANTÕES (LGPD / Privacy by Design)
-- Inserir bucket privado se não existir
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'evidencias_plantoes',
  'evidencias_plantoes',
  false, -- Bucket PRIVADO: exige token autenticado do dono
  10485760, -- Limite de 10MB
  ARRAY['image/jpeg', 'image/png', 'image/webp', 'application/pdf']
)
ON CONFLICT (id) DO UPDATE SET
  public = false,
  file_size_limit = 10485760;

-- Políticas de RLS do Storage para isolamento por usuário ({userId}/...)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'storage'
    AND tablename = 'objects'
    AND policyname = 'Usuários autenticados acessam apenas suas próprias evidências'
  ) THEN
    CREATE POLICY "Usuários autenticados acessam apenas suas próprias evidências"
      ON storage.objects
      FOR ALL
      TO authenticated
      USING (bucket_id = 'evidencias_plantoes' AND (storage.foldername(name))[1] = auth.uid()::text)
      WITH CHECK (bucket_id = 'evidencias_plantoes' AND (storage.foldername(name))[1] = auth.uid()::text);
  END IF;
END$$;
