-- Permite várias metas de economia no mesmo mês (ver ADR-0004).
--
-- A migration 20260522 criou UNIQUE (usuario_id, mes, ano), que limitava o usuário a
-- uma meta por mês. Em bancos onde a tabela já existia, o nome dessa constraint pode
-- variar; por isso removemos qualquer UNIQUE exatamente sobre (usuario_id, mes, ano).
-- Metas existentes são mantidas: cada uma passa a ser uma das metas do mês.
DO $$
DECLARE
  r record;
BEGIN
  FOR r IN
    SELECT c.conname
    FROM pg_constraint c
    WHERE c.conrelid = 'public.meta_economia'::regclass
      AND c.contype = 'u'
      AND (
        SELECT array_agg(a.attname::text ORDER BY a.attname)
        FROM pg_attribute a
        WHERE a.attrelid = c.conrelid
          AND a.attnum = ANY (c.conkey)
      ) = ARRAY['ano', 'mes', 'usuario_id']
  LOOP
    EXECUTE format('ALTER TABLE public.meta_economia DROP CONSTRAINT %I', r.conname);
  END LOOP;
END $$;

-- Índice para a listagem por período, na ordem de criação.
CREATE INDEX IF NOT EXISTS idx_meta_economia_usuario_periodo
  ON meta_economia (usuario_id, ano, mes, created_at);

NOTIFY pgrst, 'reload schema';
