# Supabase - Categorias Padrão

## 📁 Arquivos

| Arquivo | Descrição |
|---------|-----------|
| `seed_categorias_padrao.sql` | Script principal para criar categorias padrão |
| `migrations/0001_categorias_padrao.sql` | Migration para novos projetos |

## 🚀 Como Usar

### Opção 1: SQL Editor (Recomendado)

1. Acesse o [Supabase Dashboard](https://app.supabase.com)
2. Selecione seu projeto
3. Vá em **SQL Editor**
4. Cole o conteúdo do arquivo `seed_categorias_padrao.sql`
5. Clique em **Run**

### Opção 2: Migrations (Para novos projetos)

Se estiver criando um novo projeto, execute a migration:

```bash
supabase db reset
# ou
supabase migration up
```

## 📋 Categorias Criadas

As seguintes categorias serão inseridas no banco:

| Categoria | Descrição |
|-----------|-----------|
| Transporte | Uber, ônibus, combustível, etc. |
| Alimentação | Mercado, restaurante, delivery |
| Saúde | Farmácia, consultas, exames |
| Lazer | Cinema, viagens, hobbies |
| Moradia | Aluguel, condomínio, contas |
| Educação | Cursos, livros, materiais |
| Vestuário | Roupas, calçados, acessórios |
| Outros | Despesas diversas |

## ⚙️ Estrutura

As categorias são inseridas com:
- `usuario_id = NULL` → Categorias globais do sistema
- `is_sistema = TRUE` → Identifica como categoria padrão

Isso permite que todos os usuários acessem as mesmas categorias padrão.

## 🔄 Comportamento do App

Após executar o SQL:

1. **CategoriasPage**: Mostra apenas categorias cadastradas (sem criar automático)
2. **DespesasPage**: Carrega categorias existentes do banco
3. **Novo usuário**: Já terá acesso às categorias padrão automaticamente

## 🛠️ Manutenção

Para adicionar novas categorias padrão, edite o SQL e execute novamente:

```sql
INSERT INTO categoria_despesa (nome, usuario_id, is_sistema, created_at)
VALUES ('Nova Categoria', NULL, TRUE, NOW())
ON CONFLICT DO NOTHING;
```

## ❌ Remover Categorias Padrão

Se precisar remover todas as categorias padrão:

```sql
DELETE FROM categoria_despesa WHERE is_sistema = TRUE;
```
