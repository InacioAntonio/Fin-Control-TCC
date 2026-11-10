# Spec: <Nome da Feature>

> **Status:** Rascunho | Em revisão | Aprovada | Implementada | Descartada
> **Autor:** <nome>
> **Data:** AAAA-MM-DD
> **Feature/Módulo:** `plantoes` | `despesas` | `dashboard` | `financeiro_dashboard` | `relatorios` | `auth` | <nova>
> **Branch:** `feature/<nome>`
> **Plan relacionado:** `docs/plans/AAAA-MM-DD-<nome>.md`
> **ADRs relacionados:** ADR-NNNN

---

## 1. Contexto e Problema

<!-- Qual dor do médico plantonista esta feature resolve? O que acontece hoje sem ela?
     Evite descrever solução aqui. -->

## 2. Objetivos

- [ ] <Objetivo mensurável 1>
- [ ] <Objetivo mensurável 2>

### Fora de Escopo

- <O que explicitamente NÃO será feito nesta entrega>

## 3. Personas e Histórias de Usuário

| ID | Como... | Quero... | Para... |
| :-- | :-- | :-- | :-- |
| US-01 | médico plantonista | <ação> | <benefício> |
| US-02 | | | |

## 4. Requisitos Funcionais

| ID | Descrição | Prioridade (MoSCoW) | História |
| :-- | :-- | :-- | :-- |
| RF-01 | | Must | US-01 |
| RF-02 | | Should | |

## 5. Requisitos Não Funcionais

- **Desempenho:** <ex: listagem mensal carrega em < 1s com 200 plantões>
- **LGPD:** <dados pessoais/sensíveis envolvidos? Observações livres passam por `ValidarObservacaoLgpdUseCase`?>
- **Segurança (Supabase RLS):** <policies necessárias; dados isolados por `user_id`>
- **Offline/Erros de rede:** <comportamento esperado>
- **Acessibilidade/Localização:** pt-BR, moeda `R$`, datas `DD/MM/AAAA`

## 6. Regras de Negócio

| ID | Regra | Exemplo |
| :-- | :-- | :-- |
| RN-01 | | |

## 7. Modelo de Dados

### Entidades de Domínio (`domain/entities/`)

```dart
class <Entidade> {
  final String id;
  // ...
}
```

### Alterações no Banco (Supabase)

- **Migration:** `supabase/migrations/AAAAMMDDHHMMSS_<descricao>.sql`
- **Tabelas/colunas novas:**
- **Policies RLS:**
- **Impacto em dados existentes / backfill:**

## 8. Arquitetura da Solução

### Camadas

| Camada | Artefatos | Registro |
| :-- | :-- | :-- |
| Data | `<Nome>Datasource`, `<Nome>RepositoryImpl` | GetIt (`core/di/injection.dart`) |
| Domain | `I<Nome>Repository`, `<Acao>UseCase` | GetIt (LazySingleton) |
| Presentation | `<nome>Provider` (`AsyncNotifier`), `<Nome>Page`, widgets puros | Riverpod |

### Sincronia Reativa

- Mutações desta feature invalidam: <`plantoesPendentesProvider`, `resumoHomeProvider`, ...>
- Usa `notificarMutacaoFinanceira` / `notificarMutacaoFinanceiraRef`? <sim/não>

## 9. UI / UX

- **Telas afetadas:** <Page/Tab>
- **Mockup/Wireframe:** <link ou ASCII>

### Contrato dos 4 Estados (obrigatório)

| Estado | Comportamento esperado |
| :-- | :-- |
| Loading | <skeleton/indicador; header e seletor de mês visíveis> |
| Data | <itens e totais> |
| Empty | `ClinicalEmptyState` **apenas** na região da lista/gráfico; header, seletor de mês, cards de resumo e CTAs permanecem |
| Error | Mensagem + botão "Tentar novamente" (`ref.invalidate`) |

## 10. Critérios de Aceite

```gherkin
Cenário: <nome>
  Dado <contexto>
  Quando <ação>
  Então <resultado>
```

## 11. Estratégia de Testes

- [ ] Unitários dos UseCases (mocktail)
- [ ] Unitários dos Notifiers (`ProviderContainer` com overrides)
- [ ] Widget tests dos 4 estados (loading, data, empty, error)
- [ ] Teste da migration / RLS (manual ou script)

## 12. Riscos e Questões em Aberto

| # | Risco / Pergunta | Mitigação / Responsável |
| :-- | :-- | :-- |
| 1 | | |

## 13. Histórico de Alterações

| Data | Autor | Alteração |
| :-- | :-- | :-- |
| AAAA-MM-DD | | Criação |
