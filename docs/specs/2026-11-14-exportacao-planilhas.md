# Spec: Exportação de relatórios em planilha (.xlsx e .csv)

> **Status:** Implementada
> **Autor:** Inácio Antônio
> **Data:** 2026-11-14
> **Feature/Módulo:** `relatorios` (lê de `plantoes`, `despesas`, `financeiro_dashboard`)
> **Branch:** `feat/exportacao-planilhas` (a partir de `teste-fases-1`)
> **Plan relacionado:** `docs/plans/2026-11-14-exportacao-planilhas.md`
> **ADRs relacionados:** ADR-0005 (saldo por competência); ADR-0006 (recebido vem dos lançamentos)
> **Design:** Stitch, projeto "Doctor Shift Dashboard": telas "Exportar Relatórios" e "Filtros de Exportação"
> **Série:** exportação primeiro; a importação (spec seguinte) usa o relatório **Plantões** como modelo.

---

## 1. Contexto e Problema

O médico plantonista fecha o mês com o contador, com a cooperativa ou numa planilha própria. Hoje o Fin-Control não tira nenhum dado do app: para levar os números a outro lugar, ele copia à mão, tela por tela.

E cada pessoa quer um recorte diferente: só os plantões de um local para cobrar o hospital, só as despesas para o imposto, só o balanço do semestre. Um arquivo único com tudo obriga a pessoa a limpar a planilha depois, e o CSV nem suporta abas.

A importação (prioridade da orientadora) também precisa de um formato definido. Definir esse formato pela exportação deixa o caminho de ida e volta coerente.

## 2. Objetivos

- [ ] O médico escolhe, numa tela de **catálogo**, qual relatório quer: Plantões, Pagamentos e glosas, Por serviço, Despesas, Balanço mensal ou Completo.
- [ ] Cada relatório é **uma tabela** e sai em `.xlsx` ou `.csv`. Só o **Completo** é `.xlsx` com uma aba por relatório.
- [ ] Cada relatório mostra só os filtros que fazem sentido para ele (período sempre; serviço, status ou categoria quando cabem).
- [ ] Os números do arquivo batem com os do app (mesmas funções de domínio, R2/R3).
- [ ] O arquivo sai pelo "compartilhar" do celular (WhatsApp, e-mail, Drive, salvar em arquivos).

### Fora de Escopo

- Importação de planilhas (próxima spec).
- PDF / relatório fechado para contador.
- Exportar a partir de outras telas além de Relatórios.
- Planilha modelo vazia para baixar (vem com a importação).
- Agendamento ou envio automático por e-mail.
- Mudança no banco: nada de migration, RLS ou consulta nova no Supabase.

## 3. Histórias de Usuário

| ID | Como... | Quero... | Para... |
| :-- | :-- | :-- | :-- |
| US-01 | médico plantonista | exportar só os plantões de um serviço que ainda falta receber | cobrar o hospital com a lista |
| US-02 | médico plantonista | ver quanto cada serviço (local) me rendeu no período | decidir onde vale a pena dar plantão |
| US-03 | médico plantonista | exportar só as despesas do ano | levar ao contador para o imposto |
| US-04 | médico plantonista | exportar o balanço mês a mês de um semestre | acompanhar meu saldo fora do app |
| US-05 | médico plantonista | exportar tudo de uma vez num `.xlsx` | ter um backup ou mandar o fechamento completo |
| US-06 | médico plantonista | exportar qualquer relatório em `.csv` | jogar no Google Sheets ou na planilha que já uso |

## 4. Requisitos Funcionais

| ID | Descrição | Prioridade | História |
| :-- | :-- | :-- | :-- |
| RF-01 | Ícone "Exportar" no topo de Relatórios abre a página **Exportar relatórios** (catálogo) | Must | todas |
| RF-02 | O catálogo lista os 6 relatórios da seção 6 em cards, cada um com título, descrição curta e as colunas principais | Must | todas |
| RF-03 | Tocar num card abre a folha de filtros **daquele** relatório: só os filtros da coluna "Filtros" da seção 6, mais o formato | Must | todas |
| RF-04 | Período: mês inicial e final; padrão = mês selecionado em Relatórios; "até" não pode ser antes de "de" | Must | todas |
| RF-05 | Formato: `.xlsx` (padrão) ou `.csv`. No Completo, só `.xlsx` (o seletor não aparece) | Must | US-05, US-06 |
| RF-06 | Ao terminar, abre o compartilhar do sistema com o arquivo; a folha fecha | Must | todas |
| RF-07 | Filtro sem nenhum dado gera o arquivo com cabeçalhos (e totais zerados quando houver), sem erro | Must | — |
| RF-08 | Enquanto gera, o botão mostra carregando e não aceita segundo toque. Se falhar, mostra mensagem amigável (`mensagemAmigavel`) e a folha continua aberta | Must | — |
| RF-09 | Nome do arquivo: `fincontrol_<relatorio>_<aaaa-mm>[_a_<aaaa-mm>].<ext>` (ex.: `fincontrol_plantoes_2026-10.csv`, `fincontrol_completo_2026-01_a_2026-06.xlsx`) | Should | — |
| RF-10 | **O cabeçalho das colunas é sempre a linha 1**, no `.xlsx` e no `.csv`; os dados começam na linha 2. Assim os dois formatos têm a mesma estrutura de tabela (e o Excel filtra/ordena sem ajuste). No `.xlsx`, os dados de geração (`Fin-Control · <relatório> · <período> · <filtros>` e `Gerado em DD/MM/AAAA HH:mm`) ficam num **rodapé**, uma linha em branco depois da linha Total. No `.csv` eles não entram | Should | — |

## 5. Requisitos Não Funcionais

- **Desempenho:** 12 meses com ~300 plantões gera em < 3 s no emulador. A montagem das linhas é pura (domínio) e pode ir para `Isolate.run` se passar disso.
- **Segurança:** só dados do usuário logado, pelas consultas que já existem (RLS já cobre as tabelas). O arquivo fica na pasta temporária do app.
- **LGPD:** a coluna Observações sai como está gravada; ela já passa pelo `ValidarObservacaoLgpdUseCase` no cadastro. O arquivo é do próprio médico; o app não envia nada a terceiros sozinho.
- **Erros de rede:** sem internet, a consulta falha e o RF-08 mostra a mensagem. Nada de arquivo pela metade.
- **Localização:** pt-BR. Datas `DD/MM/AAAA`, competência `MM/AAAA`, moeda com vírgula decimal.

## 6. Catálogo de relatórios

| Relatório | 1 linha por... | Filtros | Formatos |
| :-- | :-- | :-- | :-- |
| **Plantões** | plantão | período · serviços · status (Todos / A receber / Recebidos / Divergentes) | .xlsx · .csv |
| **Pagamentos e glosas** | lançamento de pagamento | período · serviços · só com glosa (sim/não) | .xlsx · .csv |
| **Por serviço** | serviço (local) | período | .xlsx · .csv |
| **Despesas** | despesa | período · categorias | .xlsx · .csv |
| **Balanço mensal** | mês | período | .xlsx · .csv |
| **Completo** | — (uma aba por relatório acima, sem filtro além do período) | período | .xlsx |

## 7. Regras de Negócio

| ID | Regra | Exemplo |
| :-- | :-- | :-- |
| RN-01 | **Período é por competência** (R5). Plantões e Por serviço usam `mesReferencia`; pagamentos usam a `competencia` do lançamento (ADR-0006); despesas usam o mês da `data` | Plantão de 30/09 com competência 10/2026 sai em outubro |
| RN-02 | Filtro de serviço em **Pagamentos** segue o serviço do plantão de cada lançamento | — |
| RN-03 | Filtro de status em **Plantões** usa os getters da entidade (R4): A receber = `aReceber`; Recebidos = `foiRecebido`; Divergentes = `DIVERGENTE`. Nada de lista de status montada na mão | — |
| RN-04 | **Totais vêm do domínio** (R3). Balanço: `ResultadoMensal` por mês. Por serviço: função de domínio nova que agrupa `TotaisPlantoes` por `TipoServico` (com teste). Linhas de total no fim de Plantões, Pagamentos, Despesas, Balanço e Por serviço também vêm de função de domínio | — |
| RN-05 | **Invariantes** (R6): Saldo de cada mês no Balanço == Saldo de Relatórios no mesmo mês; Recebido do mês no Balanço == Σ "Valor recebido" de Pagamentos naquele mês; Σ "Previsto" de Por serviço == Previsto do Balanço no período | Out/2026: Relatórios mostra saldo R$ 2.250,00 → Balanço também |
| RN-06 | Plantões **cancelados** aparecem em Plantões com status CANCELADO (só com filtro Todos), mas não entram em previsto, a receber nem em Por serviço | — |
| RN-07 | Status e rótulos vêm de `StatusServicoExtension.label` (R8). A coluna do local se chama **"Serviço (local)"**; nunca chamar o plantão de "serviço" | — |
| RN-08 | **Tipos certos, nada de tudo como texto.** Cada célula tem tipo (`CelulaExportacao`) e o codificador respeita esse tipo. No `.xlsx`: valores em R$ são **células numéricas** com formato `#.##0,00`; horas e quantidade são **células numéricas**; datas são **células de data** (formato `DD/MM/AAAA`); competência é **célula de data** no dia 1, com formato `MM/AAAA`; só texto livre (serviço, status, categoria, descrição, observações) é célula de texto. Resultado: o Excel soma, ordena e filtra sem converter. No `.csv` (que é texto por natureza), os valores saem num formato que o Excel/Sheets BR **reconhece como número e data ao abrir**: separador `;`, decimal `,`, **sem separador de milhar e sem `R$`**, datas `DD/MM/AAAA`, UTF-8 com BOM (`﻿`), texto com `;`, aspas ou quebra de linha entre aspas. **Escape contra fórmula:** toda `CelulaExportacao.Texto` cujo conteúdo comece com `=`, `+`, `-` ou `@` (ou tab/CR) recebe um apóstrofo `'` na frente ao serializar no `.csv`, para o Excel não interpretar como fórmula nem quebrar a célula. No `.xlsx` a célula de texto já é gravada com tipo texto (o Excel não avalia), então não leva apóstrofo, que apareceria escrito na célula. Células numéricas nunca são escapadas: valor negativo continua número | CSV: `05/10/2026;10/2026;UTI Walfredo 12h;Diurno;Fixo;12;1450,00` · observação `=SOMA(A1:A9)` → CSV `'=SOMA(A1:A9)`; despesa `-180,00` continua número |

## 8. Layout de cada relatório (contrato das colunas)

Sem mudança no banco. As colunas abaixo são o **contrato** do arquivo; **Plantões** vira o modelo da importação.

- **Plantões:** `Data` · `Competência` · `Serviço (local)` · `Tipo de plantão` (Diurno, Noturno, Feriado, Sobreaviso, Fim de semana; `TipoPlantaoLabel`) · `Origem` (Fixo, Extra / Coringa, Cobertura / Troca; `OrigemPlantaoLabel`) · `Horas` · `Valor esperado` · `Recebido` · `Glosa reconhecida` · `Glosa contestada` · `Em aberto` · `Status` · `Nota fiscal` · `Observações`
- **Pagamentos e glosas:** `Data do pagamento` · `Competência` · `Data do plantão` · `Serviço (local)` · `Valor recebido` · `Glosa` · `Situação da glosa` (Reconhecida / Contestada; vazia quando não há glosa) · `Motivo da glosa` · `Nota fiscal` · `Observações`
- **Por serviço:** `Serviço (local)` · `Plantões` (qtd) · `Horas` · `Previsto` · `Recebido` · `Glosa reconhecida` · `Glosa contestada` · `Em aberto`
- **Despesas:** `Data` · `Categoria` · `Descrição` · `Valor`
- **Balanço mensal:** `Mês (competência)` · `Previsto` · `Recebido` · `Despesas` · `Saldo`
- **Completo:** abas `Balanço`, `Plantões`, `Pagamentos`, `Por serviço`, `Despesas`, cada uma com as colunas acima.

Toda tabela: **linha 1 = cabeçalho**, dados a partir da linha 2, linha **Total** no fim quando houver valores (RN-04) e, só no `.xlsx`, o rodapé de geração (RF-10). Tipo de plantão e Origem vazios no cadastro saem como célula vazia.

### Entidades de domínio (puras, sem Flutter)

```dart
enum TipoRelatorio { plantoes, pagamentos, porServico, despesas, balanco, completo }

class FiltroExportacao {
  final TipoRelatorio relatorio;
  final DateTime mesInicial, mesFinal;
  final Set<String> servicos;        // vazio = todos
  final FiltroStatusPlantao status;  // só Plantões
  final bool soComGlosa;             // só Pagamentos
  final Set<String> categorias;      // só Despesas; vazio = todas
  final FormatoArquivo formato;      // xlsx | csv
}

/// Tabela pronta para gravar; o Completo tem várias.
class TabelaExportacao {
  final String nome;                 // 'Plantões'
  final List<String> colunas;
  final List<List<CelulaExportacao>> linhas;
  final List<CelulaExportacao>? total;
}

sealed class CelulaExportacao {} // Texto | Moeda | Data | Competencia | Numero | Vazia
```

## 9. Arquitetura (reaproveitando o que existe)

| Camada | Artefatos | Observação |
| :-- | :-- | :-- |
| Domain | `FiltroExportacao`, `TabelaExportacao`, um montador por relatório (`MontarTabelaPlantoes`, `…Pagamentos`, `…PorServico`, `…Despesas`, `…Balanco`) e `MontarExportacaoUseCase` que escolhe pelo `TipoRelatorio` | Busca pelos repositórios atuais (`IServicoRepository.buscarPorUsuario`, `IRecebimentoRepository.listarPorCompetencia` mês a mês, `IDespesaRepository.buscarPorUsuario`). Enquanto não houver consulta por intervalo, o `MontarExportacaoUseCase` busca os meses **em paralelo**: `Future.wait(meses.map((m) => listarPorCompetencia(usuarioId, m)))`, junto com as buscas de plantões e despesas, também em `Future.wait`. Se qualquer busca falhar, a exportação inteira falha (sem arquivo parcial). Montadores puros e testáveis |
| Domain | `ExportarRelatorioUseCase` = montar → codificar → compartilhar; interfaces `ICodificadorPlanilha` e `ICompartilhadorArquivo` | — |
| Data | `XlsxCodificador`, `CsvCodificador`, `CompartilhadorArquivo` (temp + compartilhar) | Pacotes novos: `excel`, `csv`, `share_plus`, `path_provider`. Registrados no GetIt |
| Presentation | `exportarRelatorioProvider` (`AsyncNotifier<void>`, `AsyncValue.guard`) | Único ponto com `getIt<ExportarRelatorioUseCase>()` (Lei 2) |
| Presentation | `ExportarRelatoriosPage` (catálogo, `ConsumerWidget`), `RelatorioExportCard` (puro), `ExportarFiltrosSheet` (casca `ConsumerStatefulWidget`, exceção da Lei 1) + campos puros | Sem `_isLoading`: carregando vem do provider (Lei 3) |

## 10. UI / UX

Design de referência no Stitch, projeto "Doctor Shift Dashboard": tela `3dea1908b62b43f583a8fd2b1c6fbaaa` (Exportar Relatórios) e `53d60ec6fdde47aeb406d97149133029` (Filtros de Exportação, exemplo com Plantões).

Ajustes em relação ao Stitch na implementação:
- Descrição dos cards em até 2 linhas (no Stitch está cortada com "…").
- Sem o menu "⋮" na app bar e sem o link "Selecionar todos" (o chip "Todos" já faz isso).
- Selo "Recomendado" só no formato Excel, não no card Completo.
- Card de formato selecionado sem borda de 1px (regra "No-Line"): usar fundo tonal + check.

Em resumo:

- **Relatórios:** ícone "Exportar" no `ClinicalAppBar`, sempre visível, inclusive com o mês vazio (Lei 4).
- **Página Exportar relatórios:** título, subtítulo "Escolha o que você quer levar para a planilha", lista de 6 cards (ícone, título, uma linha de descrição, chips com os formatos aceitos). O Completo fica por último e diz "Tudo do período num arquivo, em 5 abas", com o chip "Só XLSX".
- **Folha de filtros** (`showAppBottomSheet`), título = nome do relatório:
  1. **Período:** "De `out/2026`" "Até `out/2026`". Tocar num campo abre um calendário de mês e ano (ano no topo, 12 meses em grade); meses que deixariam o "até" antes do "de" ficam bloqueados. No Completo, um aviso abaixo do período diz que o arquivo abre na aba Balanço e que as outras abas ficam embaixo da planilha.
  2. Filtros específicos do relatório (serviços em chips; status em segmentado; categorias em chips; "só com glosa" em switch).
  3. **Formato:** segmentado `Excel (.xlsx)` | `CSV` (some no Completo).
  4. Botão **Exportar** (carregando enquanto gera) → compartilhar.

## 11. Critérios de Aceite

Dados de exemplo (out/2026): plantão A, 05/10, UTI Walfredo, esperado 1.450, pago 1.450 · plantão B, 12/10, PS Clóvis, esperado 2.400, pago 2.000 + glosa 400 reconhecida · plantão C, 19/10, UTI Walfredo, esperado 1.450, pendente · despesas 1.200 (Combustível 400, Aluguel consultório 800).

```gherkin
Cenário: Plantões a receber de um serviço
  Quando exporto "Plantões" de out/2026, serviço "UTI Walfredo", status "A receber", em CSV
  Então o arquivo tem só a linha do plantão C e a linha Total com Em aberto 1450,00

Cenário: Por serviço
  Quando exporto "Por serviço" de out/2026
  Então há a linha "UTI Walfredo" com 2 plantões, Previsto 2.900,00, Recebido 1.450,00, Em aberto 1.450,00
  E a linha "PS Clóvis" com 1 plantão, Previsto 2.400,00, Recebido 2.000,00, Glosa reconhecida 400,00
  E o Total de Previsto (5.300,00) é igual ao Previsto do Balanço de out/2026

Cenário: Balanço igual ao app
  Quando exporto "Balanço mensal" de out/2026
  Então a linha 10/2026 mostra Recebido 3.450,00, Despesas 1.200,00 e Saldo 2.250,00
  E o Saldo é igual ao de Relatórios em out/2026

Cenário: Competência diferente da data
  Dado um plantão de 30/09/2026 com competência 10/2026
  Quando exporto "Plantões" de out/2026
  Então ele aparece com Data 30/09/2026 e Competência 10/2026

Cenário: Completo
  Quando exporto "Completo" de out/2026
  Então o .xlsx tem as abas Balanço, Plantões, Pagamentos, Por serviço e Despesas
  E o seletor de formato não aparece na folha

Cenário: CSV abre certo no Excel BR
  Quando exporto "Plantões" de out/2026 em CSV
  Então o arquivo começa com BOM UTF-8, a primeira linha é o cabeçalho, usa ";" e a linha de A contém "05/10/2026;10/2026;UTI Walfredo 12h;Diurno;Fixo;12;1450,00"

Cenário: Tipos certos no .xlsx
  Quando exporto "Plantões" de out/2026 em .xlsx
  Então a linha 1 é o cabeçalho e a linha 2 é o plantão A
  E "Valor esperado" e "Horas" são células numéricas, "Data" e "Competência" são células de data
  E só "Serviço (local)", "Tipo de plantão", "Origem", "Status", "Nota fiscal" e "Observações" são texto
  E o rodapé "Gerado em ..." fica abaixo da linha Total

Cenário: Texto que parece fórmula
  Dado um plantão com observação "=SOMA(A1:A9)"
  Quando exporto "Plantões" em CSV
  Então a célula sai como "'=SOMA(A1:A9)"
  E no .xlsx a mesma célula é texto "=SOMA(A1:A9)", sem apóstrofo

Cenário: Período vazio
  Dado nov/2026 sem dados
  Quando exporto "Despesas" de nov/2026
  Então o arquivo é gerado com o cabeçalho e o Total 0,00

Cenário: Falha de rede
  Dado que a consulta falha
  Quando toco em Exportar
  Então vejo a mensagem amigável, a folha continua aberta e nenhum compartilhar abre
```

## 12. Estratégia de Testes

- [ ] **Domínio:** cada montador com os cenários acima (filtros, competência, cancelado, vazio, intervalo de meses); invariantes RN-05 contra `ResultadoMensal`/`TotaisPlantoes`.
- [ ] **Codificadores:** `.csv` (BOM, `;`, decimal `,` sem milhar, aspas, escape `'` da RN-08); `.xlsx` relido com o pacote `excel`: abas, cabeçalho na linha 1, **tipo de cada célula** (`DoubleCellValue`/`IntCellValue` para valores e horas, `DateCellValue` para datas e competência, `TextCellValue` só nas colunas de texto), rodapé depois do Total.
- [ ] **Paralelismo:** com 3 meses, `listarPorCompetencia` é chamado 3 vezes antes de qualquer resposta (mock com `Completer`); falha em um mês → erro, sem arquivo.
- [ ] **UseCase de exportar:** mocktail; o compartilhar não é chamado se a montagem falhar.
- [ ] **Catálogo + folha:** 6 cards; cada folha mostra só os filtros do seu relatório; formato some no Completo; "até" antes de "de" bloqueado; 4 estados do provider (ocioso, carregando com botão bloqueado, sucesso fecha, erro mantém aberta).
- [ ] **Relatórios:** ícone visível com o mês vazio (Lei 4).
- [ ] **Emulador:** abrir `.xlsx` e `.csv` exportados no Google Sheets/Excel do celular.

## 13. Riscos

| # | Risco | Mitigação |
| :-- | :-- | :-- |
| 1 | `listarPorCompetencia` é mensal; intervalo grande gera N consultas | Aceitável até 12–24 meses. Se pesar, criar `listarPorPeriodo` (sem mudar o banco) |
| 2 | Pacote `excel` com bug em células de data/formato | Testar relendo o arquivo; se falhar, data como texto `DD/MM/AAAA` |
| 3 | O compartilhar se comporta diferente por app/aparelho | Testar WhatsApp, Drive e "Salvar em arquivos" no emulador |
| 4 | 6 relatórios aumentam o escopo | Entregar em fatias: (1) Plantões + CSV/xlsx + catálogo; (2) Pagamentos, Despesas, Balanço; (3) Por serviço e Completo |
| 5 | Layout muda na importação e quebra a ida e volta | A importação lê pelo nome das colunas desta spec; mudança de coluna exige atualizar as duas |

## 14. Histórico de Alterações

| Data | Autor | Mudança |
| :-- | :-- | :-- |
| 2026-11-14 | Inácio Antônio | Rascunho: financeiro completo; período + filtro por serviço; botão em Relatórios; despesas não filtradas por serviço |
| 2026-11-14 | Inácio Antônio | Troca o arquivo único por um **catálogo de relatórios** (Plantões, Pagamentos e glosas, Por serviço, Despesas, Balanço mensal, Completo); cada um é uma tabela, em .xlsx ou .csv; Completo só .xlsx |
| 2026-11-14 | Inácio Antônio | Plantões ganha `Tipo de plantão` e `Origem`; cabeçalho sempre na linha 1 (metadados no rodapé do .xlsx); busca de meses em paralelo (`Future.wait`); tipos de célula obrigatórios (RN-08); escape contra fórmula no CSV (RN-08) |
| 2026-11-14 | Inácio Antônio | Aprovada; plano em `docs/plans/2026-11-14-exportacao-planilhas.md` |
| 2026-11-14 | Inácio Antônio | Pagamentos: "Situação da glosa" sem glosa sai como célula vazia (em vez de "—"), como as demais colunas opcionais |
| 2026-11-14 | Inácio Antônio | Implementada: 6 relatórios em .xlsx/.csv, catálogo + folha de filtros, compartilhar pelo celular. Testada no emulador com dados reais |
