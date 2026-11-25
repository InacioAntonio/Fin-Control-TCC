# Spec: Importação de plantões por planilha (.xlsx e .csv)

> **Status:** Aprovada (14/11, com as etapas pedidas pelo usuário)
> **Autor:** Inácio Antônio
> **Data:** 2026-11-14
> **Feature/Módulo:** `plantoes` (lê o contrato de colunas de `relatorios`)
> **Branch:** `feat/importacao-planilhas` (a partir de `teste-fases-1`)
> **Plan relacionado:** `docs/plans/2026-11-14-importacao-planilhas.md` (a criar após aprovação)
> **ADRs relacionados:** ADR-0006 (recebido vem dos lançamentos)
> **Substitui:** `docs/backlog_importacao_exportacao_plantoes.md` (desatualizado: status RECEBIDO, recebido gravado direto no plantão)
> **Série:** depois da exportação (`2026-11-14-exportacao-planilhas.md`). O modelo é o **relatório Plantões**: exporta, edita no Excel, importa de volta.

---

## 1. Contexto e Problema

A maioria dos plantonistas chega ao app com meses de plantões numa planilha. Cadastrar um por um é o que mais desanima no começo (e é a prioridade da orientadora). A exportação já definiu o formato da planilha; falta o caminho de volta.

## 2. Objetivos

- [ ] O médico escolhe um `.xlsx` ou `.csv` do celular e vê uma **pré-visualização** antes de gravar qualquer coisa.
- [ ] Cada linha válida vira um plantão; se tiver **Recebido** (ou glosa), vira também o **lançamento de pagamento** (ADR-0006), e o status sai calculado como no app.
- [ ] **Serviços (locais)** que não existem são criados automaticamente, e a pré-visualização avisa quais.
- [ ] **Duplicados** (mesmo serviço e mesma data de um plantão existente) ficam de fora por padrão, com opção de incluir.
- [ ] Importar a mesma planilha duas vezes não duplica nada (por padrão).
- [ ] Planilhas próprias com colunas em outra ordem e com outros nomes ("Hospital", "Honorário") são reconhecidas sozinhas (auto-mapeamento por similaridade do cabeçalho).
- [ ] Ou entra tudo o que foi confirmado, ou nada: se a gravação falhar no meio, o que já foi gravado é desfeito.

### Fora de Escopo

- Importar despesas (decisão do usuário, 14/11).
- Tela de mapear colunas manualmente: as colunas são reconhecidas pelo nome (seção 7).
- Editar a linha dentro da pré-visualização (o médico corrige na planilha e importa de novo).
- Importar do Google Sheets por link; PDF.
- Mudança no banco (sem migration; usa as tabelas `servico`, `recebimento`, `tipo_servico` e o gatilho existente).

## 3. Histórias de Usuário

| ID | Como... | Quero... | Para... |
| :-- | :-- | :-- | :-- |
| US-01 | plantonista novo no app | importar minha planilha de plantões | não cadastrar meses de plantão à mão |
| US-02 | plantonista | ver o que vai entrar, com os erros por linha, antes de confirmar | não sujar meus dados |
| US-03 | plantonista | que os plantões já pagos entrem como pagos | não lançar todos os pagamentos de novo |
| US-04 | plantonista | baixar uma planilha modelo | preencher no formato certo |
| US-05 | plantonista | exportar, editar no Excel e importar de volta | usar a planilha que já conheço |

## 4. Requisitos Funcionais

| ID | Descrição | Prioridade | História |
| :-- | :-- | :-- | :-- |
| RF-01 | Ícone "Importar" no topo do **Histórico de Plantões** abre a página **Importar plantões** | Must | US-01 |
| RF-02 | A página tem "Escolher planilha" (`.xlsx`/`.csv` pelo seletor do celular) e "Baixar planilha modelo" | Must | US-01, US-04 |
| RF-03 | Ao escolher o arquivo, o app lê e mostra a **pré-visualização (dry-run, nada gravado)**: resumo ("38 plantões prontos para importar", com a **soma prevista**; "2 serviços novos serão criados", com os nomes; "2 linhas ficam de fora", duplicadas ou com erro), as **colunas reconhecidas** ("Hospital → Serviço (local)") e a lista de linhas com o motivo de cada erro e o número da linha | Must | US-02 |
| RF-04 | Linhas duplicadas aparecem marcadas e desmarcadas; o médico pode marcar para importar mesmo assim | Must | US-02 |
| RF-05 | Botão **"Importar N plantões"** (N = linhas válidas + duplicadas marcadas); desabilitado com N = 0 | Must | US-01 |
| RF-06 | Ao confirmar: cria os serviços novos → os plantões → os lançamentos de pagamento. Falha em qualquer passo desfaz o que foi gravado e mostra o erro | Must | US-01 |
| RF-07 | Ao terminar: aviso "N plantões importados", volta ao Histórico e as telas se atualizam (Home, Histórico, Financeiro, Relatórios) | Must | — |
| RF-08 | "Baixar planilha modelo" compartilha o arquivo `assets/templates/modelo_plantoes.xlsx` (empacotado no app): cabeçalho do relatório Plantões e uma linha de exemplo. O arquivo é gerado pelo `XlsxCodificador` e um teste garante que o cabeçalho é igual a `colunasPlantoes` | Should | US-04 |
| RF-09 | Arquivo inválido (não é planilha, sem cabeçalho reconhecível, vazio, acima do limite) mostra erro claro e não abre a pré-visualização | Must | — |

## 5. Requisitos Não Funcionais

- **Desempenho:** 500 linhas leem e validam em < 2 s no emulador; a gravação usa inserção em lote: no máximo **3 requisições** (serviços novos, plantões, lançamentos), nunca um `for` com uma requisição por linha.
- **Limite:** até **1.000 linhas** por arquivo (acima disso, RF-09).
- **Segurança:** só grava no usuário logado (RLS existente). O arquivo não sai do aparelho.
- **LGPD:** a coluna Observações passa pelo `ValidarObservacaoLgpdUseCase`; linha reprovada vira erro.
- **Erros de rede:** falha na gravação → nada fica gravado (compensação, RN-08) e a pré-visualização continua aberta para tentar de novo.
- **Localização:** pt-BR. Aceita datas `DD/MM/AAAA` e `AAAA-MM-DD`, valores `1.450,00`, `1450,00`, `1450.00` e `R$ 1.450,00`.

## 6. Regras de Negócio

| ID | Regra | Exemplo |
| :-- | :-- | :-- |
| RN-01 | **Obrigatórias:** Data, Serviço (local) e Valor esperado. Faltando uma, a linha é erro | Linha sem data → "Informe a data do plantão" |
| RN-02 | **Horas:** opcional; vazia = 12. Deve ser > 0. Valor/hora = Valor esperado ÷ Horas, **em centavos** (o banco guarda o valor/hora com 2 casas). Se a divisão não fechar, a linha ganha um **aviso** com o valor que será gravado, e a soma prevista usa esse valor | 1.500,00 em 12 h → 125,00/h. 800,00 em 12 h → 66,67/h e o plantão fica com 800,04 (aviso) |
| RN-03 | **Competência:** opcional (MM/AAAA, AAAA-MM ou data); vazia = mês da data. Ilegível ("outubro") vira **aviso** e vale o mês da data | Data 30/09, Competência 10/2026 → conta em outubro |
| RN-04 | **Serviço novo:** comparado sem diferenciar maiúsculas, acentos e espaços extras. Se não existir, é criado com valor-base = valor/hora da primeira linha dele | "uti walfredo" casa com "UTI Walfredo" |
| RN-05 | **Duplicado:** já existe plantão não cancelado do usuário no mesmo serviço, na mesma data **e no mesmo turno** (Tipo de plantão), **ou** a própria planilha repete essa combinação. Turno vazio em qualquer um dos dois casa com qualquer turno (mesma regra do aviso de plantão parecido). Fica desmarcado por padrão | Importar a mesma planilha 2x: na segunda, todas as linhas são duplicadas. Diurno e Noturno no mesmo dia e local: os dois entram |
| RN-06 | **Pagamento:** Recebido > 0 ou Glosa reconhecida > 0 → um lançamento (valor recebido + glosa reconhecida). Glosa contestada > 0 → outro lançamento só com a glosa contestada, motivo "Contestada na planilha importada". Competência do lançamento = a do plantão; data do pagamento vazia. O status do plantão sai do gatilho (PAGO/PARCIAL/DIVERGENTE) | Esperado 2.400, Recebido 2.000, Glosa reconhecida 400 → 1 lançamento, plantão PAGO |
| RN-07 | **Status:** a coluna Status só é usada para **CANCELADO** (plantão importado cancelado, sem lançamento). Os outros status são recalculados; a coluna Em aberto é ignorada | Status "PAGO" sem Recebido → entra PENDENTE |
| RN-08 | **Tudo ou nada:** cada lote é um único insert (atômico). Se o lote de plantões ou de lançamentos falhar, o app exclui os plantões e serviços criados nesta importação (lançamentos saem junto por `ON DELETE CASCADE`). Os ids de serviços novos e plantões são gerados no app (UUID v4), então os lançamentos sabem a que plantão pertencem sem depender da ordem de retorno. Se a exclusão também falhar, a mensagem diz quantos plantões ficaram gravados | Sem internet no meio → nada fica gravado |
| RN-09 | **Tipo de plantão / Origem:** aceitam os rótulos do app sem diferenciar maiúsculas e acentos ("noturno", "Extra"); valor desconhecido fica vazio e gera **aviso** (não erro) | "Plantão noite" → vazio + aviso |
| RN-10 | **Valores:** número da célula do Excel ou texto em formato BR/EN (`tryParseMoeda`). Negativo é erro | "R$ 1.450,00" → 1450,00 |

## 7. Formato aceito (contrato com a exportação)

- **Cabeçalho:** a primeira linha, entre as 10 primeiras não vazias, que tenha as três colunas obrigatórias (planilhas próprias costumam ter um título em cima). As colunas são reconhecidas **pelo nome**, em qualquer ordem, sem diferenciar maiúsculas/acentos/pontuação, usando os nomes de `colunasPlantoes` (relatório Plantões): `Data`, `Competência`, `Serviço (local)`, `Tipo de plantão`, `Origem`, `Horas`, `Valor esperado`, `Recebido`, `Glosa reconhecida`, `Glosa contestada`, `Em aberto`, `Status`, `Nota fiscal`, `Observações`. Colunas desconhecidas são ignoradas.
- **Auto-mapeamento por similaridade** (planilhas próprias), na ordem: (1) nome igual a um sinônimo; (2) o nome **contém** um sinônimo como palavra inteira ("Valor do plantão (R$)" → Valor esperado); o sinônimo mais longo vence e cada coluna vai para um só campo.
  - Serviço (local): `Serviço`, `Local`, `Hospital`, `Unidade`, `Instituição`, `Clínica`, `Estabelecimento`, `Local do plantão`
  - Valor esperado: `Valor`, `Valor previsto`, `Valor bruto`, `Valor do plantão`, `Honorário(s)`, `Previsto`
  - Data: `Data`, `Dia`, `Data do plantão`
  - Competência: `Competência`, `Mês`, `Mês de referência`, `Referência`
  - Tipo de plantão: `Tipo`, `Turno`, `Período`
  - Horas: `Horas`, `Carga horária`, `Duração`, `CH`
  - Recebido: `Recebido`, `Valor recebido`, `Valor pago`, `Pago`
  - Glosa reconhecida: `Glosa`, `Glosa reconhecida`; Glosa contestada: `Glosa contestada`, `Contestada`
  - Status: `Status`, `Situação`; Nota fiscal: `Nota fiscal`, `NF`; Observações: `Observação`, `Obs`, `Anotações`
- **Linhas ignoradas:** vazias; a linha **Total** e o **rodapé** do arquivo exportado (texto na coluna Data que não é data: "Total…", "Fin-Control · …", "Gerado em …").
- `.xlsx`: lê a **primeira aba** (no Completo exportado, procura a aba "Plantões"). Datas como célula de data ou texto; valores como número ou texto.
- `.csv`: separador `;` ou `,` (detectado pelo cabeçalho), aspas, BOM opcional.

### Entidades de domínio (puras)

```dart
enum SituacaoLinha { nova, duplicada, erro }

class LinhaImportacao {
  final int numero;              // linha na planilha (para o médico achar)
  final DateTime? data;
  final String servico;          // nome como veio
  final double? valorEsperado, horas, recebido, glosaReconhecida, glosaContestada;
  final DateTime? competencia;
  final TipoPlantao? tipoPlantao; final OrigemPlantao? origem;
  final bool cancelado; final String? notaFiscal, observacoes;
  final SituacaoLinha situacao;
  final List<String> erros, avisos;
}

class PreviaImportacao {
  final List<LinhaImportacao> linhas;
  final List<String> servicosNovos;   // nomes a criar
  int get validas; int get duplicadas; int get comErro;
}
```

## 8. Arquitetura (reaproveitando o que existe)

| Camada | Artefatos | Observação |
| :-- | :-- | :-- |
| Domain | `LinhaImportacao`, `PreviaImportacao`; `LerPlanilhaImportacao` (bytes + nome → linhas brutas, `.xlsx`/`.csv`); `ValidarLinhasImportacao` (puro: RN-01..RN-10) | Reaproveita `tryParseMoeda`, `ValidarObservacaoLgpdUseCase`, rótulos de `TipoPlantaoLabel`/`OrigemPlantaoLabel`, `colunasPlantoes` |
| Domain | `PrepararImportacaoUseCase` (lê + busca serviços e plantões do usuário + valida → `PreviaImportacao`); `ConfirmarImportacaoUseCase` (cria serviços, plantões em lote, lançamentos em lote; compensação RN-08) | — |
| Data | `IServicoRepository.registrarEmLote` e `excluirVarios`; `TipoServicoRepository.criarEmLote` e `excluirVarios`; `IRecebimentoRepository.criarEmLote` (um insert por lote, ids gerados no app); leitor `.xlsx` com o pacote `excel` (já instalado; não calcula fórmulas: célula com fórmula vira erro na linha) e `.csv` sem pacote (UTF-8 ou Latin-1); planilha modelo em `assets/templates/` | Pacote novo: `file_picker` 13.3.0 (26/10/2026) |
| Presentation | `importacaoProvider` (`AsyncNotifier` com estados: ocioso, lendo, prévia, importando, concluído, erro) | Único ponto com `getIt` (Lei 2) |
| Presentation | `ImportarPlantoesPage` (`ConsumerWidget`) + widgets puros: resumo, item de linha (badge Nova/Duplicada/Erro), botão de confirmação | Sem `_isLoading` (Lei 3); ícone no Histórico |

Sincronia: ao concluir, `notificarMutacaoFinanceira` (mesmos providers invalidados de quando se registra plantão).

## 9. UI / UX

Sem tela no Stitch (MCP indisponível nesta sessão): segue o padrão da exportação (página + componentes do `shared/widgets`, skill `fin-control-design`).

1. **Escolher:** página com título "Importar plantões", texto curto ("Use a planilha exportada pelo app ou o modelo"), botão principal "Escolher planilha" e botão secundário "Baixar planilha modelo".
2. **Pré-visualizar:** resumo no topo (`12 entram · 3 duplicados · 1 com erro` em linhas de ficha, sem `·`), aviso dos serviços novos ("Serão criados: UTI Walfredo, PS Clóvis"), lista das linhas (data, serviço, valor; badge de situação; erros/avisos embaixo da linha; caixa de seleção só nas duplicadas). Rodapé fixo: "Importar 12 plantões" + "Escolher outra planilha".
3. **Importando:** botão com carregando, lista bloqueada.
4. **Concluído:** volta ao Histórico com aviso de sucesso ("12 plantões importados").
5. **Erro de arquivo/gravação:** mensagem amigável na própria página, com "Tentar de novo".

## 10. Critérios de Aceite

```gherkin
Cenário: Ida e volta com a planilha exportada
  Dado um .xlsx exportado pelo relatório Plantões de out/2026 de outra conta
  Quando importo
  Então a pré-visualização mostra todas as linhas como "Nova" e ignora Total e rodapé
  E ao confirmar, o Histórico mostra os mesmos plantões, valores e status

Cenário: Recebido vira pagamento
  Dada a linha "12/10/2026; PS Clóvis; 24; 2400,00; 2000,00; 400,00 (glosa reconhecida)"
  Quando importo
  Então o plantão tem 1 lançamento de R$ 2.000,00 com glosa reconhecida de R$ 400,00 e status PAGO

Cenário: Importar duas vezes
  Dada uma planilha já importada
  Quando importo de novo
  Então todas as linhas aparecem como "Duplicada", desmarcadas, e o botão diz "Importar 0 plantões" (desabilitado)

Cenário: Serviço novo
  Dada uma linha com "Clínica São Lucas", que não existe no app
  Então a pré-visualização avisa "Serão criados: Clínica São Lucas"
  E ao confirmar, o serviço aparece em Serviços com valor-base = valor/hora da linha

Cenário: Erros por linha
  Dadas linhas sem data, com valor "abc" e com horas 0
  Então cada uma aparece como "Erro" com o motivo embaixo, e as demais seguem importáveis

Cenário: Falha no meio
  Dado que a gravação dos lançamentos falha
  Então os plantões e serviços criados nesta importação são excluídos
  E vejo a mensagem de erro, com a pré-visualização ainda aberta

Cenário: Arquivo inválido
  Dado um .xlsx sem nenhuma coluna reconhecível
  Então vejo "Não encontramos as colunas Data, Serviço (local) e Valor esperado" e nada é gravado
```

## 11. Estratégia de Testes

Mesma matriz da exportação (melhor caso, bordas, dados sujos, pior caso):
- [ ] **Leitor:** `.xlsx` gerado pelo `XlsxCodificador` (ida e volta), `.csv` gerado pelo `CsvCodificador` (BOM, `;`, aspas, escape `'`), CSV com `,`, cabeçalho em outra ordem, sinônimos, linhas Total/rodapé ignoradas, datas como célula e como texto, serial do Excel.
- [ ] **Validação:** RN-01..RN-10, um teste por regra, com números da spec.
- [ ] **Preparar:** serviço existente × novo (acentos/maiúsculas), duplicado no banco e dentro da planilha.
- [ ] **Confirmar:** ordem serviço → plantões → lançamentos; lançamentos com os valores certos (RN-06); compensação quando plantões ou lançamentos falham (RN-08); nada é gravado com N = 0.
- [ ] **Tela:** 4 estados (ocioso, lendo, prévia, erro), duplicada marcável, botão desabilitado com 0, aviso de serviços novos, tela do celular (1080×2400) sem estouro.
- [ ] **Emulador:** importar um arquivo exportado pelo próprio app e conferir o Histórico.

## 12. Riscos

| # | Risco | Mitigação |
| :-- | :-- | :-- |
| 1 | Inserção em lote não devolver ids na ordem | **Resolvido:** ids gerados no app (UUID v4) antes do insert |
| 2 | Compensação falhar (sem rede no meio) | Mensagem diz quantos plantões ficaram gravados; o médico pode excluí-los pelo Histórico. Raro: falha e compensação no mesmo segundo |
| 3 | Planilhas próprias muito diferentes do modelo | Sinônimos + mensagem clara de colunas faltando + planilha modelo |
| 4 | Seletor bloquear planilha válida | **Ajustado** (24/11, falta confirmar em celular real): o filtro por extensão vira filtro por MIME no Android, e o MIME depende da origem do arquivo. O seletor abre sem filtro; o formato é validado pelo leitor (RF-09) |

## 13. Histórico de Alterações

| Data | Autor | Mudança |
| :-- | :-- | :-- |
| 2026-11-14 | Inácio Antônio | Rascunho com as decisões: só plantões; Recebido vira lançamento; serviço novo criado automaticamente; duplicados de fora por padrão, com opção de incluir |
| 2026-11-14 | Inácio Antônio | Aprovada com as etapas: modelo em `assets/templates/`; auto-mapeamento por similaridade (sinônimos ampliados, cabeçalho nas 10 primeiras linhas); revisão com soma prevista e colunas reconhecidas; duplicado considera o turno; gravação em lote (máx. 3 requisições) |
| 2026-11-15 | Inácio Antônio | Revisão pós-implementação: valor/hora em centavos com aviso (RN-02), competência ilegível vira aviso (RN-03), ids no app e mensagem de compensação (RN-08), badges em maiúsculas (RULES R8) |
| 2026-11-24 | Inácio Antônio | Seletor sem filtro de tipo: planilhas válidas ficavam bloqueadas no celular; o leitor recusa outros formatos (RF-09) |
