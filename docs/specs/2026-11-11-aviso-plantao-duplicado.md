# Spec: Aviso de plantão possivelmente duplicado

> **Status:** Implementada (falta validar no emulador)
> **Autor:** Inácio Antônio
> **Data:** 2026-11-11
> **Feature/Módulo:** `plantoes`
> **Branch:** `feat/aviso-plantao-duplicado` (a partir de `teste-fases-1`)
> **Plan relacionado:** `docs/plans/2026-11-11-aviso-plantao-duplicado.md`
> **ADRs relacionados:** ADR-0002 (formulário puro + Page/Sheet Consumer)
> **Specs da série:** 1/3. Próximas: data do pagamento (2/3) e histórico de recebimentos (3/3)

---

## 1. Contexto e Problema

Hoje o app aceita cadastrar o mesmo plantão duas vezes sem dizer nada. No banco de teste há um caso real: mesmo usuário, mesmo local ("consultorio"), mesmo dia (22/05/2026), R$ 150,00, os dois pagos, criados com **35 minutos de diferença** (02:15 e 02:50 UTC). Provavelmente o usuário não viu que já tinha lançado e lançou de novo.

O plantão duplicado infla o "Previsto", o "A receber" e, se os dois forem marcados como pagos, o "Recebido" e o saldo do mês.

**Não dá para bloquear**, porque às vezes é legítimo: duas consultas de 1h no mesmo consultório no mesmo dia, ou dois turnos de 6h no mesmo hospital. A decisão fica com o usuário: o app **avisa e pergunta**.

## 2. Objetivos

- [ ] Antes de gravar, o app procura plantão semelhante já cadastrado.
- [ ] Se achar, mostra um modal de confirmação com os dados do plantão existente.
- [ ] "Cadastrar mesmo assim" grava normalmente; "Cancelar" volta ao formulário com tudo preenchido.
- [ ] Sem plantão semelhante, o fluxo continua igual ao de hoje (nenhum clique a mais).

### Fora de Escopo

- Bloquear o cadastro.
- Detectar duplicatas antigas que já estão no banco (listagem ou limpeza).
- Aviso na edição de plantão (hoje não existe edição completa).
- Importação de planilhas (quando existir, reutiliza a mesma regra, RN-01).

## 3. Histórias de Usuário

| ID | Como... | Quero... | Para... |
| :-- | :-- | :-- | :-- |
| US-01 | plantonista | ser avisado quando estou lançando um plantão que parece já existir | não contar o mesmo plantão duas vezes |
| US-02 | plantonista que fez dois turnos no mesmo dia e local | conseguir cadastrar o segundo depois de confirmar | registrar meu trabalho real |

## 4. Requisitos Funcionais

| ID | Descrição | Prioridade | História |
| :-- | :-- | :-- | :-- |
| RF-01 | Ao tocar em "Salvar", antes de gravar, buscar plantões do usuário que atendam à RN-01 | Must | US-01 |
| RF-02 | Se houver um ou mais, abrir o modal de alerta (`context.showWarningConfirmation`, variante âmbar do `ConfirmationModal`) com título, texto e botões da seção 9 | Must | US-01 |
| RF-03 | "Cadastrar mesmo assim" grava o plantão sem repetir a checagem | Must | US-02 |
| RF-04 | "Cancelar" fecha só o modal; o formulário continua aberto e preenchido | Must | US-01 |
| RF-05 | Se a checagem falhar (erro de rede), mostrar o erro normal de salvar e **não gravar**; o usuário tenta de novo | Must | — |
| RF-06 | Sem plantão semelhante, gravar direto, como hoje | Must | — |

## 5. Requisitos Não Funcionais

- **Desempenho:** uma consulta filtrada por usuário, local e data, sem baixar a lista inteira de plantões.
- **Segurança (RLS):** a consulta usa o cliente autenticado; o RLS de `servico` já isola por `usuario_id`.
- **Localização:** data `dd/MM/yyyy`, moeda `R$ 1.234,56` (RULES.md R8).

## 6. Regras de Negócio

| ID | Regra | Exemplo |
| :-- | :-- | :-- |
| RN-01 | **Plantão semelhante** = mesmo usuário + mesmo local (`tipo_servico_id`) + mesma data (`data`, dia), com status **diferente de cancelado** | Consultório em 22/05 já existe → novo plantão no Consultório em 22/05 dispara o aviso |
| RN-02 | Valor, horas e turno **não** entram na regra; eles aparecem no modal para o usuário comparar | Mesmo local e dia com valor diferente também avisa |
| RN-03 | Plantão cancelado não conta como semelhante | — |
| RN-04 | O aviso nunca bloqueia: confirmar sempre grava | — |

## 7. Modelo de Dados

**Sem migration.** Usa colunas existentes de `servico`: `usuario_id`, `tipo_servico_id`, `data`, `status`.

Índice: com o volume atual não precisa. Se crescer, `create index on servico (usuario_id, tipo_servico_id, data)`, em migration separada.

### Domínio

```dart
/// Resultado do cadastro: gravou ou encontrou semelhantes e precisa confirmar.
sealed class ResultadoRegistroPlantao {}
final class PlantaoRegistrado extends ResultadoRegistroPlantao {}
final class PlantaoSemelhanteEncontrado extends ResultadoRegistroPlantao {
  final List<Servico> semelhantes;
}
```

## 8. Arquitetura da Solução

| Camada | Artefato | Mudança |
| :-- | :-- | :-- |
| Data | `ServicoRepositoryImpl.buscarSemelhantes(usuarioId, tipoServicoId, data)` | `select` com `eq usuario_id`, `eq tipo_servico_id`, `eq data`, `neq status CANCELADO` |
| Domain | `IServicoRepository.buscarSemelhantes` | Novo método no contrato |
| Domain | `RegistrarPlantaoUseCase` | Ganha `bool confirmarSemelhante = false`. Se `false` e houver semelhantes, **não grava** e retorna `PlantaoSemelhanteEncontrado`; senão grava e retorna `PlantaoRegistrado` |
| Presentation | `RegistrarPlantaoNotifier` | Vira `AsyncNotifier<ResultadoRegistroPlantao?>`; repassa `confirmarSemelhante`. `notificarMutacaoFinanceiraRef` só roda em `PlantaoRegistrado` |
| Presentation | `RegistrarPlantaoSheet` (casca Consumer, LEI 1) | O `ref.listen` trata os 3 casos: `AsyncError` → snackbar (como hoje); `PlantaoRegistrado` → fecha e avisa sucesso (como hoje); `PlantaoSemelhanteEncontrado` → abre o modal e, se confirmar, chama `registrar(..., confirmarSemelhante: true)` com os mesmos dados |

- **LEI 3:** sem `_isSaving` nem `_duplicado` no `State`. O loading continua vindo de `ref.watch(registrarPlantaoProvider).isLoading`, e o "achou semelhante" vem do estado de dados do Notifier.
- **Por que no UseCase e não só na tela:** a regra vale para qualquer porta de entrada (formulário hoje, importação de planilhas amanhã).

### Sincronia Reativa

- Sem mudança: gravar continua chamando `notificarMutacaoFinanceiraRef`. Encontrar semelhante **não** invalida nada, porque nada foi gravado.

## 9. UI / UX

Modal: **reaproveita o `ConfirmationModal`** (`lib/shared/widgets/molecules/confirmation_modal.dart`), o mesmo do logout e da exclusão, que segue o "Padrão de Modal" do Stitch (*Doctor Shift Dashboard*). Nenhum widget novo: só uma **variante de alerta** do mesmo componente:

- `ConfirmationModal.warning(...)`: factory nova, com ícone `Icons.warning_amber_rounded` e paleta âmbar do tema (`AppColors.tertiary` / `tertiaryContainer`, a mesma cor do status PENDENTE).
- `context.showWarningConfirmation(...)`: extensão nova, irmã de `showConfirmation` e `showDeleteConfirmation`.

| Variante | Uso | Cor |
| :-- | :-- | :-- |
| `delete` | Excluir item | Vermelho (`error`) |
| `confirm` | Logout, confirmações neutras | Azul (`primary`) |
| **`warning`** | **Ação permitida, mas suspeita (este caso)** | **Âmbar (`tertiary`)** |

```
┌──────────────────────────────────────────┐
│  Plantão parecido já cadastrado          │
│                                          │
│  Você já tem um plantão em 22/05/2026    │
│  no Consultório:                         │
│  • 1h · R$ 150,00 · Pago                 │
│                                          │
│  Quer cadastrar outro mesmo assim?       │
│                                          │
│   [ Cancelar ]   [ Cadastrar mesmo assim ]│
└──────────────────────────────────────────┘
```

- Com mais de um semelhante, lista até 3 e termina com "e mais N".
- O texto usa "plantão" (RULES.md R8), nunca "serviço".

### Contrato dos 4 Estados (botão Salvar do formulário)

| Estado | Comportamento esperado |
| :-- | :-- |
| Loading | Botão "Salvar" com indicador, desabilitado (checagem e gravação) |
| Data: registrado | Fecha o formulário e mostra "Plantão registrado com sucesso!" |
| Data: semelhante | Abre o modal; formulário continua aberto e preenchido |
| Error | Snackbar com `mensagemAmigavel`; formulário continua aberto; nada gravado |

## 10. Critérios de Aceite

```gherkin
Cenário: Plantão no mesmo local e dia dispara o aviso
  Dado que já existe um plantão no "Consultório" em 22/05/2026 de R$ 150,00
  Quando cadastro outro plantão no "Consultório" em 22/05/2026
  Então vejo o modal "Plantão parecido já cadastrado"
  E o modal mostra "1h · R$ 150,00 · Pago"
  E nada foi gravado ainda

Cenário: Confirmar grava mesmo assim
  Dado que o modal de plantão parecido está aberto
  Quando toco em "Cadastrar mesmo assim"
  Então o plantão é gravado
  E o formulário fecha com "Plantão registrado com sucesso!"
  E Home e Histórico atualizam

Cenário: Cancelar volta ao formulário
  Dado que o modal de plantão parecido está aberto
  Quando toco em "Cancelar"
  Então o modal fecha
  E o formulário continua aberto com os mesmos dados
  E nada foi gravado

Cenário: Sem semelhante, nada muda
  Dado que não existe plantão no "UTI" em 12/11/2026
  Quando cadastro um plantão no "UTI" em 12/11/2026
  Então o plantão é gravado sem modal

Cenário: Cancelado não conta
  Dado que existe um plantão CANCELADO no "UTI" em 12/11/2026
  Quando cadastro um plantão no "UTI" em 12/11/2026
  Então o plantão é gravado sem modal
```

## 11. Estratégia de Testes

- [ ] `RegistrarPlantaoUseCase` (mocktail): sem semelhante → grava e retorna `PlantaoRegistrado`; com semelhante → **não chama** `registrar` e retorna `PlantaoSemelhanteEncontrado`; com `confirmarSemelhante: true` → grava sem consultar.
- [ ] `RegistrarPlantaoNotifier` (`ProviderContainer`): só invalida providers financeiros em `PlantaoRegistrado`.
- [ ] Widget test do `RegistrarPlantaoSheet`: modal aparece; "Cancelar" mantém o formulário; "Cadastrar mesmo assim" fecha e mostra sucesso; erro mostra snackbar.
- [ ] Teste do filtro do repositório (cancelado fora), se o padrão de testes de repositório permitir; senão, validação manual no banco de teste.

## 12. Riscos e Questões em Aberto

| # | Risco / Pergunta | Mitigação / Responsável |
| :-- | :-- | :-- |
| 1 | A regra "mesmo local + mesmo dia" pode avisar demais para quem faz vários turnos no mesmo hospital | O aviso é um clique só; se incomodar, depois incluímos horário de entrada (`hora_entrada`) na regra |
| 2 | Plantão que vira a noite (19h às 07h) registrado com datas diferentes não é pego | Aceito nesta versão |
| 3 | Duplicatas que já existem no banco continuam lá | Fora de escopo; pode virar spec de "revisar duplicados" |

## 13. Histórico de Alterações

| Data | Autor | Alteração |
| :-- | :-- | :-- |
| 2026-11-11 | Inácio Antônio | Criação a partir do caso real no banco de teste (consultório, 22/05) |
| 2026-11-11 | Inácio Antônio | Aprovada. Modal definido como variante `warning` (âmbar) do `ConfirmationModal` existente |
| 2026-11-11 | Inácio Antônio | Implementada na branch `feat/aviso-plantao-duplicado` (testes e analyze verdes) |
