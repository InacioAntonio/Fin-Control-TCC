-- A migration 20260522 usa CREATE TABLE IF NOT EXISTS: em bancos onde a tabela
-- ja existia sem a coluna `nome`, ela nao foi aplicada e o upsert da meta falha
-- com PGRST204 ("Could not find the 'nome' column of 'meta_economia'").
ALTER TABLE meta_economia
  ADD COLUMN IF NOT EXISTS nome TEXT NOT NULL DEFAULT 'Minha Meta';

-- Recarrega o schema cache do PostgREST para a coluna ser reconhecida de imediato.
NOTIFY pgrst, 'reload schema';
