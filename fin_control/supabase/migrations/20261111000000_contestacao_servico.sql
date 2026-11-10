-- Persiste a contestação de divergências diretamente no serviço (plantão).
ALTER TABLE public.servico
  ADD COLUMN IF NOT EXISTS motivo_contestacao text,
  ADD COLUMN IF NOT EXISTS contestado_em timestamptz;

NOTIFY pgrst, 'reload schema';
