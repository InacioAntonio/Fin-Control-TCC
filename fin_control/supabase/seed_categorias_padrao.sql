-- Seed: Categorias Padrão do Sistema FinControl
-- Execute este script no SQL Editor do Supabase para criar as categorias padrão

-- ============================================
-- OPÇÃO 1: Categorias do Sistema (recomendado)
-- Categorias globais disponíveis para todos os usuários
-- ============================================

-- Remove constraint NOT NULL de usuario_id para permitir categorias do sistema
ALTER TABLE categoria_despesa ALTER COLUMN usuario_id DROP NOT NULL;

-- Verifica se a coluna is_sistema existe, se não, adiciona
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'categoria_despesa' 
        AND column_name = 'is_sistema'
    ) THEN
        ALTER TABLE categoria_despesa ADD COLUMN is_sistema BOOLEAN DEFAULT FALSE;
    END IF;
END $$;

-- Insere categorias do sistema (is_sistema = TRUE)
-- Se a tabela já tem dados, evita duplicatas
INSERT INTO categoria_despesa (nome, usuario_id, is_sistema, created_at)
VALUES 
    ('Transporte', NULL, TRUE, NOW()),
    ('Alimentação', NULL, TRUE, NOW()),
    ('Saúde', NULL, TRUE, NOW()),
    ('Lazer', NULL, TRUE, NOW()),
    ('Moradia', NULL, TRUE, NOW()),
    ('Educação', NULL, TRUE, NOW()),
    ('Vestuário', NULL, TRUE, NOW()),
    ('Outros', NULL, TRUE, NOW())
ON CONFLICT DO NOTHING;

-- ============================================
-- OPÇÃO 2: Categorias por Usuário (alternativa)
-- Use apenas se cada usuário precisar de suas próprias categorias
-- ============================================

-- Para criar categorias para um usuário específico, 
-- substitua 'USER_ID_AQUI' pelo UUID do usuário:

/*
INSERT INTO categoria_despesa (nome, usuario_id, is_sistema, created_at)
VALUES 
    ('Transporte', 'USER_ID_AQUI', FALSE, NOW()),
    ('Alimentação', 'USER_ID_AQUI', FALSE, NOW()),
    ('Saúde', 'USER_ID_AQUI', FALSE, NOW()),
    ('Lazer', 'USER_ID_AQUI', FALSE, NOW()),
    ('Moradia', 'USER_ID_AQUI', FALSE, NOW()),
    ('Outros', 'USER_ID_AQUI', FALSE, NOW())
ON CONFLICT DO NOTHING;
*/

-- ============================================
-- VERIFICAÇÃO
-- ============================================

-- Consulta para verificar as categorias criadas:
-- SELECT * FROM categoria_despesa WHERE is_sistema = TRUE ORDER BY nome;
