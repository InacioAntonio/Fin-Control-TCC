-- Migração: Adicionar suporte a Origem do Plantão (Fixo vs. Coringa/Troca)
-- Retrocompatível: se a coluna já existir, nada é alterado

ALTER TABLE servico
  ADD COLUMN IF NOT EXISTS origem_plantao text
    CHECK (origem_plantao IN ('FIXO', 'EXTRA', 'TROCA'));
