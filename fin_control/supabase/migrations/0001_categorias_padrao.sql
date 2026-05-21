-- Migration: Categorias Padrão para o Sistema FinControl
-- Data: 2025-05-20
-- Descrição: Insere categorias de despesa padrão que serão disponibilizadas
-- para todos os usuários do sistema

-- Remove constraint NOT NULL de usuario_id para permitir categorias do sistema
ALTER TABLE categoria_despesa ALTER COLUMN usuario_id DROP NOT NULL;

-- Adiciona coluna is_sistema se não existir (idempotente)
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

-- Categorias padrão do sistema (globais, não vinculadas a usuário específico)
-- O usuário_id será NULL para indicar que são categorias do sistema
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
