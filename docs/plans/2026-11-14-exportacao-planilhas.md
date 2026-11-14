# Plan: Exportação de relatórios em planilha

> **Spec:** [`docs/specs/2026-11-14-exportacao-planilhas.md`](../specs/2026-11-14-exportacao-planilhas.md)
> **Branch:** `feat/exportacao-planilhas` (a partir de `teste-fases-1`)
> **Status:** Planejado
> **Design:** Stitch, telas `3dea1908b62b43f583a8fd2b1c6fbaaa` (catálogo) e `53d60ec6fdde47aeb406d97149133029` (filtros)

---

## Regras de execução

1. **Só o que a spec pede.** Se aparecer algo fora dela, eu anoto e pergunto; não implemento.
2. **Reaproveitar antes de criar:** `TotaisPlantoes`, `ResultadoMensal`, `StatusServicoExtension.label`, `TipoPlantaoLabel`, `OrigemPlantaoLabel`, `mensagemAmigavel`, `showAppBottomSheet`, `ClinicalAppBar(actions:)`, `ClinicalButton`, `tiposServicoProvider`, `categoriasDespesaProvider`, repositórios atuais.
3. **Teste primeiro** em cada passo. Cada fase termina com `dart analyze` 0 issues, os testes da pasta passando (`flutter test -j 1`) e um commit.
4. **Sem banco:** nenhuma migration, RLS ou consulta nova no Supabase.
5. **Entrega em 3 fatias** (spec, risco 4). A fatia 1 já é usável sozinha; ⏸ = paro para você validar.

---

## Fatia 1 — Catálogo + relatório Plantões

### Fase 1: Domínio comum
- `domain/entities/exportacao.dart`: `TipoRelatorio`, `FormatoArquivo`, `FiltroStatusPlantao`, `FiltroExportacao` (com `meses` = lista de competências do intervalo; valida "até" ≥ "de"), `TabelaExportacao`, `CelulaExportacao` (`Texto`, `Moeda`, `Numero`, `Data`, `Competencia`, `Vazia`).
- `nomeArquivo(filtro)` (RF-09) e `descricaoRecorte(filtro, servicos)` para o rodapé (RF-10).
- **Testes:** meses do intervalo (inclui virada de ano), validação de período, nome do arquivo.
- **Commit:** `feat(relatorios): entidades de exportação`

### Fase 2: Montador de Plantões
- `MontarTabelaPlantoes` (puro): filtra por `pertenceAoMes` no intervalo (RN-01), serviços, status pelos getters `aReceber`/`foiRecebido`/divergente (RN-03), cancelado só em "Todos" (RN-06); colunas da seção 8 com `Tipo de plantão` e `Origem`; linha Total via função de domínio.
- `MontarExportacaoUseCase`: busca com `Future.wait` (plantões, despesas e `listarPorCompetencia` de cada mês em paralelo), falha em qualquer uma = erro; despacha pelo `TipoRelatorio` (nesta fatia, só Plantões).
- **Testes:** cenários da spec (serviço + A receber, competência ≠ data, cancelado, vazio, intervalo de meses), tipos de célula de cada coluna, paralelismo com `Completer` e falha de um mês.
- **Commit:** `feat(relatorios): montador do relatório de plantões`

### Fase 3: Codificadores e compartilhar
- Pacotes: `excel`, `csv`, `share_plus`, `path_provider` (versões publicadas há mais de 2 semanas).
- Interfaces no domínio: `ICodificadorPlanilha` (`List<TabelaExportacao>` → bytes), `ICompartilhadorArquivo`.
- `CsvCodificador` (RN-08: BOM, `;`, decimal `,` sem milhar, sem `R$`, aspas, escape `'` em texto que começa com `= + - @`); `XlsxCodificador` (cabeçalho na linha 1, células numéricas/data com formato, texto sem escape, Total e rodapé); `CompartilhadorArquivo` (grava no temporário e abre o compartilhar).
- `ExportarRelatorioUseCase` = montar → codificar → compartilhar. Registro no GetIt.
- **Testes:** CSV byte a byte (BOM, separadores, aspas, escape, negativo continua número); XLSX relido com `excel` (abas, linha 1, **tipo de cada célula**, rodapé depois do Total); use case com mocktail (não compartilha se montar falhar).
- **Commit:** `feat(relatorios): codificadores xlsx/csv e compartilhamento`

### Fase 4: Telas
- `exportarRelatorioProvider` (`AsyncNotifier<void>` + `AsyncValue.guard`), único `getIt<ExportarRelatorioUseCase>()`.
- `ExportarRelatoriosPage` (catálogo; `ConsumerWidget`) com `RelatorioExportCard` puro; nesta fatia, os outros 5 cards aparecem desabilitados com "Em breve".
- `ExportarFiltrosSheet` (casca Consumer) + campos puros: período, serviços, status, formato; botão com carregando do provider (Lei 3); sucesso fecha, erro mantém aberta com `mensagemAmigavel`.
- Rota `AppRoutes.exportarRelatorios`; ícone "Exportar" no `ClinicalAppBar` de Relatórios (visível com mês vazio, Lei 4).
- Ajustes sobre o Stitch (spec, seção 10): descrição em 2 linhas, sem "⋮", sem "Selecionar todos", "Recomendado" só no Excel, sem borda no formato selecionado.
- **Testes:** catálogo (6 cards); folha de Plantões (filtros certos, "até" < "de" bloqueado); 4 estados do provider; ícone em Relatórios com mês vazio.
- **Commit:** `feat(relatorios): tela de exportação com relatório de plantões`

### Fase 5: Validação da fatia 1 ⏸
- Auditoria da Lei 5, `dart analyze`, testes por pasta.
- ⏸ **Você testa no emulador:** exportar Plantões em `.xlsx` e `.csv`, abrir no Sheets/Excel do celular, conferir tipos (soma de coluna funciona) e acentos.

---

## Fatia 2 — Pagamentos e glosas, Despesas, Balanço mensal

### Fase 6: Montadores
- `MontarTabelaPagamentos` (competência do lançamento, serviço do plantão, "só com glosa"); `MontarTabelaDespesas` (mês da data, categorias); `MontarTabelaBalanco` (`ResultadoMensal` por mês + Total).
- Funções de Total no domínio.
- **Testes:** cenários da spec + invariantes RN-05 (saldo do Balanço == Relatórios; recebido do mês == Σ Pagamentos).
- **Commit:** `feat(relatorios): relatórios de pagamentos, despesas e balanço`

### Fase 7: Telas ⏸
- Habilitar os 3 cards; filtros específicos na folha (switch "só com glosa", chips de categorias).
- **Testes:** cada folha mostra só os seus filtros.
- **Commit:** `feat(relatorios): habilita pagamentos, despesas e balanço na exportação`
- ⏸ Você valida no emulador.

---

## Fatia 3 — Por serviço e Completo

### Fase 8: Por serviço e Completo
- Função de domínio que agrupa `TotaisPlantoes` por `TipoServico`; `MontarTabelaPorServico`.
- Completo = todas as tabelas como abas (`Balanço`, `Plantões`, `Pagamentos`, `Por serviço`, `Despesas`); só `.xlsx`.
- **Testes:** cenário "Por serviço" da spec, invariante Σ Previsto == Balanço, abas do Completo, formato oculto na folha.
- **Commit:** `feat(relatorios): relatórios por serviço e completo`

### Fase 9: Fechamento ⏸
- Auditoria da Lei 5, `dart analyze`, todos os testes (por pasta), checklist do `RULES.md`.
- ⏸ **Você valida no emulador** (WhatsApp, Drive, "Salvar em arquivos").
- Spec → Implementada; merge em `teste-fases-1`.

---

## Riscos de execução

| Risco | Mitigação |
| :-- | :-- |
| Pacote `excel` não grava formato de data/moeda como esperado | Teste de releitura na fase 3 pega cedo; plano B: data como número serial com formato, ou texto `DD/MM/AAAA` (aviso antes) |
| `share_plus`/`path_provider` exigem ajuste nativo no Android | Conferir na fase 3 com `flutter run` no emulador antes da tela |
| Crash intermitente do `flutter_tester` | Rodar por pasta com `-j 1`; reexecutar arquivo isolado |

## Rollback

Sem banco: reverter os commits da branch (ou não mergear). Nenhum dado é alterado.

## Diário de Execução

| Data | Fase | Nota |
| :-- | :-- | :-- |
| 2026-11-14 | — | Spec aprovada; plano criado |
