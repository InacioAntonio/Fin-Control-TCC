# Plano: Importação de plantões por planilha

> **Spec:** `docs/specs/2026-11-14-importacao-planilhas.md` (Aprovada)
> **Branch:** `feat/importacao-planilhas`
> **Status:** Concluído (tarefa 7 conferida no emulador em 15/11)

Cada tarefa termina com `dart analyze` limpo e os testes da pasta verdes.

## Tarefa 1: Domínio puro (sem Flutter, sem rede)

- `domain/entities/importacao.dart`: `CampoImportacao` (rótulos = `colunasPlantoes`), `LinhaImportacao`, `PreviaImportacao`, `ColunaReconhecida`, `ArquivoPlanilha`, `PlanilhaInvalida`.
- `domain/services/mapear_colunas_importacao.dart`: normaliza o cabeçalho, auto-mapeia por sinônimo (igual → contém, sinônimo mais longo vence), localiza o cabeçalho nas 10 primeiras linhas.
- `domain/services/interpretar_linhas_importacao.dart`: RN-01..RN-10 sobre as linhas brutas + serviços e plantões existentes → `PreviaImportacao`.
- Testes: um por regra, mapeamento (sinônimos, ordem, título em cima, coluna faltando), linhas Total/rodapé.

## Tarefa 2: Leitor de planilha (data)

- `domain/services/leitor_planilha.dart` (`ILeitorPlanilha`) e `data/importacao/leitor_planilha_impl.dart`: `.xlsx` (pacote `excel`, aba "Plantões" ou a primeira; datas, números, texto) e `.csv` (BOM, `;`/`,`, aspas, `'` de escape).
- Testes de ida e volta com o `XlsxCodificador` e o `CsvCodificador`, CSV com vírgula, arquivo vazio, extensão errada, mais de 1.000 linhas.

## Tarefa 3: Repositórios em lote

- `IServicoRepository.registrarEmLote` (devolve ids na ordem) / `excluirVarios`; `TipoServicoRepository.criarEmLote` / `excluirVarios`; `IRecebimentoRepository.criarEmLote`. Um `insert(lista)` por chamada.

## Tarefa 4: Casos de uso

- `PrepararImportacaoUseCase` (lê + busca serviços e plantões em paralelo + interpreta).
- `ConfirmarImportacaoUseCase` (serviços novos → plantões → lançamentos; compensação RN-08).
- `CompartilharModeloUseCase` (carrega o asset e compartilha).
- Testes: ordem das chamadas, valores dos lançamentos (RN-06), compensação, N = 0.

## Tarefa 5: Modelo em `assets/templates/`

- Gerar `assets/templates/modelo_plantoes.xlsx` com o `XlsxCodificador`; teste confere o cabeçalho contra `colunasPlantoes` e lê a linha de exemplo sem erro.

## Tarefa 6: Tela

- `importacao_providers.dart` (`AsyncNotifier`, estados ocioso/prévia/concluído; loading e erro do `AsyncValue`), `ImportarPlantoesPage`, widgets puros (resumo, item de linha, colunas reconhecidas), rota e ícone no Histórico.
- `file_picker` 13.3.0. Testes: 4 estados, duplicada marcável, botão desabilitado com 0, celular 1080×2400 sem estouro.

## Tarefa 7: Emulador

- Exportar Plantões, importar o arquivo noutra situação (duplicadas) e com um CSV próprio; conferir Histórico.
