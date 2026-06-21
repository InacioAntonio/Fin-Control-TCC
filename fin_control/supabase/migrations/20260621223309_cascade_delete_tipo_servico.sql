-- Permitir deleção em cascata: TipoServico → Servico e CategoriaDespesa → Despesa
-- Ao deletar um TipoServico, todos os plantões/serviços associados são removidos
-- Ao deletar uma Categoria, todas as despesas associadas são removidas

DO $$
DECLARE
  fk_name text;
BEGIN
  -- FK: servico.tipo_servico_id → tipo_servico.id
  SELECT con.conname INTO fk_name
    FROM pg_constraint con
    JOIN pg_class rel ON rel.oid = con.conrelid
    JOIN pg_attribute att ON att.attrelid = rel.oid
     AND att.attnum = ANY(con.conkey)
   WHERE rel.relname = 'servico'
     AND con.contype = 'f'
     AND att.attname = 'tipo_servico_id';

  IF fk_name IS NOT NULL THEN
    EXECUTE 'ALTER TABLE servico DROP CONSTRAINT ' || quote_ident(fk_name);
    EXECUTE 'ALTER TABLE servico ADD CONSTRAINT ' || quote_ident(fk_name) ||
            ' FOREIGN KEY (tipo_servico_id) REFERENCES tipo_servico(id) ON DELETE CASCADE';
  END IF;

  -- FK: despesa.categoria_id → categoria_despesa.id
  SELECT con.conname INTO fk_name
    FROM pg_constraint con
    JOIN pg_class rel ON rel.oid = con.conrelid
    JOIN pg_attribute att ON att.attrelid = rel.oid
     AND att.attnum = ANY(con.conkey)
   WHERE rel.relname = 'despesa'
     AND con.contype = 'f'
     AND att.attname = 'categoria_id';

  IF fk_name IS NOT NULL THEN
    EXECUTE 'ALTER TABLE despesa DROP CONSTRAINT ' || quote_ident(fk_name);
    EXECUTE 'ALTER TABLE despesa ADD CONSTRAINT ' || quote_ident(fk_name) ||
            ' FOREIGN KEY (categoria_id) REFERENCES categoria_despesa(id) ON DELETE CASCADE';
  END IF;

  -- Garantir política RLS para DELETE em tipo_servico (caso não exista)
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'tipo_servico'
      AND policyname = 'usuarios_proprios_tipo_servico'
  ) THEN
    ALTER TABLE tipo_servico ENABLE ROW LEVEL SECURITY;
    CREATE POLICY "usuarios_proprios_tipo_servico" ON tipo_servico
      FOR ALL
      USING (auth.uid() = usuario_id)
      WITH CHECK (auth.uid() = usuario_id);
  END IF;

  -- Garantir política RLS em categoria_despesa (caso não exista)
  -- SELECT/INSERT/UPDATE/DELETE: apenas categorias do próprio usuário
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'categoria_despesa'
      AND policyname = 'proprias_categorias'
  ) THEN
    ALTER TABLE categoria_despesa ENABLE ROW LEVEL SECURITY;
    CREATE POLICY "proprias_categorias" ON categoria_despesa
      FOR ALL
      USING (auth.uid() = usuario_id)
      WITH CHECK (auth.uid() = usuario_id);
  END IF;

  -- Política separada para leitura de categorias do sistema (is_sistema = true)
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'categoria_despesa'
      AND policyname = 'categorias_sistema_leitura'
  ) THEN
    CREATE POLICY "categorias_sistema_leitura" ON categoria_despesa
      FOR SELECT
      USING (is_sistema = true);
  END IF;
END;
$$;
