CREATE TABLE IF NOT EXISTS meta_economia (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  usuario_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  mes integer NOT NULL CHECK (mes BETWEEN 1 AND 12),
  ano integer NOT NULL CHECK (ano >= 2020),
  valor_meta numeric NOT NULL CHECK (valor_meta > 0),
  percentual_alerta integer NOT NULL DEFAULT 80 CHECK (percentual_alerta BETWEEN 1 AND 100),
  nome TEXT NOT NULL DEFAULT 'Minha Meta',
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (usuario_id, mes, ano)
);

ALTER TABLE meta_economia ENABLE ROW LEVEL SECURITY;

CREATE POLICY "usuarios_proprios_meta" ON meta_economia
  FOR ALL
  USING (auth.uid() = usuario_id)
  WITH CHECK (auth.uid() = usuario_id);
