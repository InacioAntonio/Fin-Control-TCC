# Plan: Exportação de relatórios em planilha

> **Spec:** [`docs/specs/2026-11-14-exportacao-planilhas.md`](../specs/2026-11-14-exportacao-planilhas.md)
> **Branch:** `feat/exportacao-planilhas` (a partir de `teste-fases-1`)
> **Status:** Concluído
> **Design:** Stitch, telas `3dea1908b62b43f583a8fd2b1c6fbaaa` (catálogo) e `53d60ec6fdde47aeb406d97149133029` (filtros)

---

## Regras de execução

1. **Só o que a spec pede.** Se aparecer algo fora dela, eu anoto e pergunto; não implemento.
2. **Reaproveitar antes de criar:** `TotaisPlantoes`, `ResultadoMensal`, `StatusServicoExtension.label`, `TipoPlantaoLabel`, `OrigemPlantaoLabel`, `mensagemAmigavel`, `showAppBottomSheet`, `ClinicalAppBar(actions:)`, `ClinicalButton`, `tiposServicoProvider`, `categoriasDespesaProvider`, repositórios atuais.
3. **Teste primeiro** em cada passo. Cada fase termina com `dart analyze` 0 issues, os testes da pasta passando (`flutter test -j 1`) e um commit.
4. **Sem banco:** nenhuma migration, RLS ou consulta nova no Supabase.
5. **Entrega em 3 fatias** (spec, risco 4). A fatia 1 já é usável sozinha; ⏸ = paro para você validar.
6. **Sobriedade:** nada de abstração "para o futuro", parâmetro sem uso ou tela além do Stitch. O mínimo que cumpre a spec, com nomes do domínio.

## Matriz de testes (vale para todas as fases)

Cada montador e cada codificador é testado nas 4 faixas abaixo. O teste compara **valor e tipo** da célula, nunca só o texto renderizado.

| Faixa | O que cobre | Exemplos concretos |
| :-- | :-- | :-- |
| **Melhor caso** | dados completos, um mês | 3 plantões do exemplo da spec → linhas, Total e rótulos exatos |
| **Bordas** | intervalo com virada de ano; competência ≠ data; mês sem dados; 1 único item | nov/2026–fev/2027 = 4 meses; plantão 30/09 comp. 10/2026; arquivo só com cabeçalho e Total 0 |
| **Dados sujos** | campos opcionais nulos; texto com `;`, `"`, quebra de linha, acento, emoji; texto começando com `= + - @`; valor 0 e negativo; centavos (0,1 + 0,2) | Tipo de plantão nulo → célula vazia; `Clínica "São Lucas"; ala B` íntegro; `-180` continua número; total 0,30, não 0,30000000000000004 |
| **Pior caso** | falha de rede em uma das buscas; período invertido; Completo em CSV; linha com nº de colunas diferente do cabeçalho; valor `NaN`/infinito | erro claro e **nenhum arquivo**; `ArgumentError` em vez de planilha torta |

**Contrato de rótulos:** cabeçalhos de coluna, nomes de aba, status e rótulos de enum são comparados com o texto exato da spec (seção 8). Mudou um rótulo → o teste quebra de propósito.

**Contrato de tipos (Excel):** no `.xlsx` relido, cada coluna de valor/horas é `DoubleCellValue`/`IntCellValue` e cada coluna de data/competência é `DateCellValue`; um teste soma a coluna "Valor esperado" lida do arquivo e compara com o Total do domínio. No `.csv`, número sai `1450,00` (sem milhar, sem `R$`) e data `DD/MM/AAAA`.

---

## Fatia 1 — Catálogo + relatório Plantões

### Fase 1: Domínio comum
- `domain/entities/exportacao.dart`: `TipoRelatorio`, `FormatoArquivo`, `FiltroStatusPlantao`, `FiltroExportacao` (com `meses` = lista de competências do intervalo; valida "até" ≥ "de"), `TabelaExportacao`, `CelulaExportacao` (`Texto`, `Moeda`, `Numero`, `Data`, `Competencia`, `Vazia`).
- `nomeArquivo(filtro)` (RF-09) e `descricaoRecorte(filtro, servicos)` para o rodapé (RF-10).
- **Testes:** meses do intervalo (inclui virada de ano), validação de período, nome do arquivo.
- **Commit:** `feat(relatorios): entidades de exportação`

### Fase 2: Montador de Plantões
- `MontarTabelaPlantoes` (puro): filtra por `pertenceAoMes` no intervalo (RN-01), serviços, status pelos getters `aReceber`/`foiRecebido`/divergente (RN-03), cancelado só em "Todos" (RN-06); colunas da seção 8 com `Tipo de plantão` e `Origem`; linha Total via função de domínio.
- `MontarExportacaoUseCase`: valida o filtro, busca e despacha pelo `TipoRelatorio`. Nesta fatia só Plantões, que precisa de **uma** consulta (`buscarPorUsuario`); a busca paralela por mês entra na fase 6, quando Pagamentos e Balanço passam a usá-la.
- **Testes:** cenários da spec (serviço + A receber, competência ≠ data, cancelado, vazio, intervalo de meses), tipos de célula de cada coluna, falha de busca sem planilha.
- **Commit:** `feat(relatorios): montador do relatório de plantões`

### Fase 3: Codificadores (.xlsx e .csv)
- Pacote: `excel` 4.0.6 (ago/2024). **CSV sem pacote**: poucas regras, escritas e testadas à mão.
- Interface no domínio: `ICodificadorPlanilha` (`PlanilhaExportacao` → bytes).
- `CsvCodificador` (RN-08: BOM, `;`, decimal `,` sem milhar, sem `R$`, aspas, escape `'` em texto que começa com `= + - @`); `XlsxCodificador` (cabeçalho na linha 1, números/datas nativos com formato, texto sem escape, Total, linha em branco e rodapé).
- **Testes:** CSV linha a linha (BOM nos bytes, separadores, aspas, escape, negativo continua número, -0,001 não vira -0,00); XLSX relido com `excel` (abas, linha 1, **tipo de cada célula**, formato de moeda, soma da coluna == Total, rodapé depois do Total).
- **Commit:** `feat(relatorios): codificadores xlsx e csv`
- O compartilhar saiu desta fase e foi para a fase 9 (decisão do usuário, 14/11).

### Fase 4: Telas
- `ExportarRelatorioUseCase` = montar → codificar pelo formato; devolve nome + bytes. Registro no GetIt.
- `exportarRelatorioProvider` (`AsyncNotifier` + `AsyncValue.guard`), único `getIt<ExportarRelatorioUseCase>()`.
- `ExportarRelatoriosPage` (catálogo; `ConsumerWidget`) com `RelatorioExportCard` puro; nesta fatia, os outros 5 cards aparecem desabilitados com "Em breve".
- `ExportarFiltrosSheet` (casca Consumer) + campos puros: período, serviços, status, formato; botão com carregando do provider (Lei 3); sucesso fecha, erro mantém aberta com `mensagemAmigavel`.
- Rota `AppRoutes.exportarRelatorios`; ícone "Exportar" no `ClinicalAppBar` de Relatórios (visível com mês vazio, Lei 4).
- Ajustes sobre o Stitch (spec, seção 10): descrição em 2 linhas, sem "⋮", sem "Selecionar todos", "Recomendado" só no Excel, sem borda no formato selecionado.
- **Testes:** catálogo (6 cards); folha de Plantões (filtros certos, "até" < "de" bloqueado); 4 estados do provider; ícone em Relatórios com mês vazio.
- **Commit:** `feat(relatorios): tela de exportação com relatório de plantões`

### Fase 5: Validação da fatia 1 ⏸
- Auditoria da Lei 5, `dart analyze`, testes por pasta.
- ⏸ **Você testa:** no emulador, o fluxo da tela (catálogo, filtros, carregando, erro); no PC, as amostras .xlsx/.csv geradas pelo mesmo código, abertas no Excel (soma de coluna, datas, acentos). O arquivo pelo app vem com o compartilhar (fase 9).

---

## Fatia 2 — Pagamentos e glosas, Despesas, Balanço mensal

### Fase 6: Montadores
- `MontarExportacaoUseCase` passa a buscar plantões, despesas e `listarPorCompetencia` de cada mês **em paralelo** (`Future.wait`); falha em qualquer uma = erro, sem arquivo. Teste com `Completer`: as N chamadas saem antes de qualquer resposta.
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

### Fase 9: Compartilhar
- Pacotes `share_plus` e `path_provider` (versões com mais de 2 semanas); `ICompartilhadorArquivo` no domínio, `CompartilhadorArquivo` no data (grava no temporário e abre o compartilhar).
- O botão Exportar passa a entregar o arquivo; sucesso fecha a folha.
- **Testes:** use case não compartilha se montar falhar; ajuste nativo no Android conferido com `flutter run`.
- **Commit:** `feat(relatorios): compartilhar o arquivo exportado`

### Fase 10: Fechamento ⏸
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
| 2026-11-14 | 1 | Entidades de exportação (0fcd0f1). 26 testes |
| 2026-11-14 | 2 | Montador de Plantões + use case. Filtro guarda id→nome de serviços/categorias (rodapé sem consulta extra). Rótulo de status (`StatusServicoLabel`) movido para o domínio (`servico.dart`), mesmos textos. Total soma as colunas exibidas (não usa `TotaisPlantoes.recebido`, que ignora divergentes); invariantes de previsto e em aberto testadas. Paralelismo adiado para a fase 6. 50 testes no domínio; plantões/dashboard/relatórios verdes (falhas só do crash intermitente, conferidas com stash) |
| 2026-11-14 | 3 | Codificadores xlsx (pacote excel 4.0.6) e csv (sem pacote). 87 testes em relatórios. Achados: `utf8.decode` descarta o BOM (teste confere nos bytes); o leitor do excel devolve 1500.0 como Int (no .xlsx todo número é número); -0,001 normalizado para 0,00. Amostras geradas para abrir no Excel do PC. Compartilhar movido para a fase 9 |
| 2026-11-14 | 4 | Catálogo + folha de filtros + ícone em Relatórios + ExportarRelatorioUseCase (nome+bytes). Mês com setas < > (padrão do app, sem componente novo). Testes de widget na tela do emulador (1080x2400) pegaram estouro de largura no chip de período (corrigido com Flexible). 104 testes em relatórios. Emulador: fluxo completo com dados reais gerou fincontrol_plantoes_2026-10_a_2026-12.csv. Encontrado fora de escopo: cards Previsto/Despesas de Relatórios estouram 18/28 px (anterior a esta branch) |
| 2026-11-14 | 6 | Montadores de Pagamentos, Despesas e Balanço; `FiltroExportacao.contemMes` (regra única de período). Use case busca só o que o relatório usa, em paralelo (`Future.wait` com `eagerError`: o erro original sobe). Invariantes RN-05 testadas (Balanço == ResultadoMensal; recebido == Σ Pagamentos). 86 testes no domínio |
| 2026-11-14 | 7 | Pagamentos, Despesas e Balanço habilitados; cada folha mostra só os seus filtros (Glosa reaproveita o segmentado; Categorias reaproveita os chips). Emulador: o banco tem cópias de categorias do sistema na conta do usuário (Lazer, Moradia, Outros, Saúde, Transporte em dobro; 5 despesas de Transporte divididas). Exportação passa a mostrar um chip por nome e filtrar pelo nome, para não perder despesas. Os 3 relatórios geraram arquivo com dados reais. 142+ testes em relatórios. Fora de escopo: limpar as categorias duplicadas no banco e nas outras telas |
| 2026-11-14 | 8 | Por serviço (ordenado por previsto) e Completo (5 abas na ordem da spec, só .xlsx). `SomaPlantoes`: soma única das colunas, usada no Total de Plantões e nas linhas de Por serviço (invariante testada, com cancelado e divergente). Estado "Em breve" removido do card (sem uso). 158 testes em relatórios (por subpasta; a pasta inteira de uma vez cai no crash do flutter_tester, sem nenhuma asserção falhando). Emulador: Por serviço e Completo gerados com dados reais |
| 2026-11-14 | 9 | Compartilhar: share_plus 13.3.1 + path_provider 2.1.6. ICompartilhadorArquivo (domínio) e CompartilhadorArquivo (grava no temporário e abre o compartilhar). Fechar o compartilhar sem escolher mantém a folha aberta (use case devolve null). Emulador: compartilhar abriu com fincontrol_plantoes_2026-11.xlsx (Drive, Gmail, Quick Share...); voltar mantém a folha |
| 2026-11-14 | 10 | Fechamento: auditoria Lei 5 limpa, dart analyze 0, suíte inteira verde (por pasta), spec → Implementada, merge em teste-fases-1 |
