---
name: fin-control-design
description: Direção visual do Fin-Control (Flutter). Use SEMPRE que for criar ou mexer em tela, widget, card, formulário, modal, gráfico, empty state, mensagem de erro ou qualquer texto visível do app. Junta a skill frontend-design com a flutter-frontend-design, adaptadas ao design system "Clinical Sanctuary" do Stitch e às Leis do AGENTS.md. Neste projeto, ela tem prioridade sobre a frontend-design genérica.
---

# Design do Fin-Control

O Fin-Control é usado por plantonistas da saúde para conferir quanto trabalharam, quanto vão receber e quanto já caiu na conta. A pessoa abre o app cansada, entre um plantão e outro, querendo uma resposta rápida: "quanto falta receber este mês?". O app passa no teste quando dá pra **ler o número e confiar nele**, não quando impressiona.

O que o usuário rejeita é "cara de app feito por IA": paleta sem critério, cada widget num estilo, enfeite que não informa nada. Esta skill existe para evitar isso.

## 1. A fonte da verdade visual

Antes de desenhar qualquer coisa, consulte, nesta ordem:

1. **Tokens no código:** `lib/core/theme/` (`colors.dart`, `typography.dart`, `spacing.dart`, `shadows.dart`, `app_theme.dart`). Use só esses tokens. Não invente cor, fonte, sombra nem espaçamento novo.
2. **Componentes prontos:** `lib/shared/widgets/` (atoms, molecules e organisms: `ClinicalCard`, `ClinicalEmptyState`, `ClinicalTextField`, `StatusBadge`, `ResumoMesCard`/`ResumoMesCardsPar`, `ClinicalPageScaffold`, `ConfirmationModal`, `PrimaryGradientButton`, e a extensão `AppFeedback` no `ScaffoldMessengerState` para avisos...). Reaproveite antes de criar. Se precisar de variação, estenda o componente existente.
3. **Stitch, projeto "Doctor Shift Dashboard"** (`projects/15714918546033328937`): design system "Clinical Sanctuary" e telas de referência. Quando a tela já existe no Stitch, siga o layout dela. Use `mcp__stitch__get_screen` para ver.
4. **Regras de número e rótulo:** `docs/RULES.md` (R1–R9).

Se o código e o Stitch discordarem, **não corrija em silêncio**: aponte a divergência e pergunte qual vale.

## 2. A direção: "Clinical Sanctuary", sem os exageros

O que o Stitch define e deve ser seguido:

- **Paleta:** azul clínico `primary` (#005ab6) para ação e marca; verde `secondary` (#006c48) para dinheiro que entrou e indicadores positivos; `error` para divergência; fundo `surface` (#f8f9fa); texto `onSurface` (#191c1d), nunca preto puro.
- **Tipografia:** Manrope (`AppTypography.display`/`headline*`) para títulos e para o número principal da tela; Inter (`title*`, `body*`, `label*`) para o resto. Só essas duas.
- **Profundidade por camadas de tom, não por linhas:** card `surfaceContainerLowest` (branco) sobre fundo `surface`/`surfaceContainerLow`. Para separar itens de lista, use espaço (12px), não `Divider`.
- **Sombra:** só `AppShadows.ambient`, e só em elemento flutuante (FAB, modal, bottom sheet). Card comum não tem sombra.
- **Badges de status:** formato pílula, com as cores de `AppColors` (`pagoBg/pagoText`, `pendenteBg/pendenteText`, `divergenteBg/divergenteText`). Use o `StatusBadge`.
- **Respiro:** margem de tela `AppSpacing.tela` (24). Se ficou apertado, aumente o espaço; não diminua a fonte.
- **Só tema claro** (`colorMode: LIGHT` no Stitch). Não crie modo escuro sem pedido. Mas sempre use tokens, para que ele seja possível depois.

Partes do Stitch que viram slop se usadas sem freio. Use **no máximo no lugar indicado**:

- **Gradiente** (`primary` → `primaryContainer`): só no botão de ação principal da tela (`PrimaryGradientButton`). Nunca em card, fundo, header ou texto.
- **Glassmorphism / blur:** no máximo na barra de navegação inferior. Nunca em card de conteúdo.
- **Rótulo em CAIXA ALTA espaçada:** só como cabeçalho de seção quando há várias seções na tela. Nunca em cima de cada card, nunca em botão.

## 3. Números de dinheiro (o "herói" do app)

A tela é sobre um número. Trate-o como o elemento principal:

- Valor principal em Manrope (`headline`/`display`), com o rótulo menor em Inter **dizendo o período e o que é** (R1 e glossário do RULES.md: previsto, recebido, a receber). Exemplo: "A receber em nov/2026", e não só "Total".
- Use algarismos de largura fixa em valores que ficam em coluna ou mudam na tela: `style.copyWith(fontFeatures: const [FontFeature.tabularFigures()])`. Valores em lista ficam **alinhados à direita**.
- Formato brasileiro sempre (`R$ 1.234,56`) com `NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$')`, nunca `toStringAsFixed` nem "R$" concatenado à mão. Detalhes na seção 3.1.

### 3.1 Vírgula decimal (padrão pt-BR) — regra obrigatória (R10 do `docs/RULES.md`)

Todo número que o usuário **vê ou digita** usa **vírgula como separador decimal** e **ponto como separador de milhar**: `1.234,56`, `12,5 h`, `33,3%`. Nunca `1234.56`, `12.5` ou `33.3%`.

**Exibir:**
- Dinheiro: `NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$')` → `R$ 1.234,56`.
- Número com casas decimais (horas, quantidade): `NumberFormat.decimalPattern('pt_BR')` → `12,5`.
- Percentual: `NumberFormat.decimalPercentPattern(locale: 'pt_BR', decimalDigits: 1)` → `33,3%` (recebe a fração, 0.333).
- `toStringAsFixed`, `toString()` e interpolação direta (`'$valor'`) de `double` são **proibidos em texto visível**, porque saem com ponto. A única exceção é inteiro garantido com `toStringAsFixed(0)` (ex.: `12h`, `40%`). Se puder ter casa decimal, use `NumberFormat`.

**Preencher campo para edição:**
- Valor inicial de campo vem de `formatarMoedaCampo(valor)` (`lib/core/helpers/moeda_parser.dart`) → `1.234,50`. Nunca `valor.toStringAsFixed(2)`, que preenche `1234.50`.

**Ler o que o usuário digitou:**
- Sempre por `tryParseMoeda` / `parseMoeda` (`lib/core/helpers/moeda_parser.dart`), que entende `1.234,56`, `150,5` e `1.200`. Nunca `double.parse`/`double.tryParse` direto em texto de campo.
- Teclado `TextInputType.numberWithOptions(decimal: true)` e filtro `FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))` (alguns teclados Android só mostram o ponto; o parser resolve).
- Exemplo e mensagem de erro do campo também com vírgula: dica "Ex.: 1.500,00", erro "Informe um valor maior que 0,00".

**Onde a regra não se aplica:** dado interno que nunca aparece na tela (JSON do Supabase, arredondamento no domínio com `double.parse(x.toStringAsFixed(2))`, chaves). Lá o `double` continua com ponto, que é o certo.
- Cor só com significado: verde para recebido ou positivo, `error` para divergência ou negativo. Valor neutro fica em `onSurface`. Não pinte número só para dar vida.
- Nenhum cálculo na presentation (R-rules: sem `fold`). O widget recebe o valor pronto.

## 4. O que NUNCA fazer (as marcas de design de IA)

Específicas deste app:
- Gradiente roxo, azul-arroxeado, ou qualquer cor fora de `AppColors`.
- `Colors.red`, `Colors.green`, `Colors.orange`, `Color(0x...)` fora de `lib/core/theme/`.
- `fontSize:` literal ou `GoogleFonts.*` fora de `typography.dart`. Use `AppTypography.*` e, se faltar um tamanho, adicione o token lá.
- `BorderRadius.circular` com valor fora da escala: **8** (chip, elemento pequeno), **12** (botão, input, card), **24** (container grande / bottom sheet) e pílula (`StadiumBorder` ou 999) para badges. Não crie 9, 14, 16, 20.
- Todo conteúdo picado em cards idênticos, mesmo raio e mesma sombra em tudo. Hierarquia vem de tamanho de tipo e camada de tom, não de mais caixas.
- Emoji como ícone; ícone decorativo ao lado de todo título; ilustração genérica.
- Animação de entrada em cascata (fade + slide em cada item), shimmer em tudo, Lottie decorativo.
- Texto genérico de template: "Bem-vindo de volta!", "Gerencie suas finanças de forma simples", "Oops! Algo deu errado".
- Numeração 01/02/03 em conteúdo que não é sequência.
- Detalhe separado por ponto médio ("Hospital · 12h · Noturno") em todo lugar. Use a hierarquia de tipo para separar.
- Erro cru na tela: `error.toString()`, stacktrace, mensagem do Supabase/Postgres.

## 5. Movimento

- Só anime o que **responde a uma ação** e mostra o que mudou: expandir um item, confirmar um pagamento, trocar de mês, aparecer um erro de campo.
- Troca de estado (loading → dados) pode usar `AnimatedSwitcher` curto (150–250 ms). Nada mais na carga da tela.
- Nunca use animação para "enfeitar". Não existe cota mínima de animações.

## 6. Textos da interface (pt-BR)

- Frase em caixa normal ("Registrar plantão", não "REGISTRAR PLANTÃO" nem "Registrar Plantão").
- Botão diz o que acontece, e a confirmação usa o mesmo verbo: botão "Registrar recebimento" → aviso "Recebimento registrado".
- Use as palavras do plantonista, não do banco: "plantão", "local", "recebido", "glosa"; nunca "registro", "entidade", "servico_id". Ver o glossário em `docs/RULES.md` e lembrar que `TipoServico` = local/valor e `Servico` = plantão executado.
- **Erro:** diga o que aconteceu e o que fazer, sem pedir desculpa. "Não foi possível salvar. Verifique sua conexão e tente de novo." Com botão de tentar de novo.
- **Erro de campo:** embaixo do próprio campo, específico ("Informe um valor maior que zero"), não um aviso geral no topo.
- **Vazio:** um convite para agir, via `ClinicalEmptyState`. "Nenhum plantão em nov/2026" + o botão de registrar. Ocupa só a área da lista (Lei 4).

## 7. Arquitetura (resumo; quem manda é o AGENTS.md)

- Widget visual (card, item, header, gráfico, componente de `shared/widgets`) é `StatelessWidget`/`StatefulWidget` puro: recebe dados e callbacks pelo construtor. Sem Riverpod e sem `getIt` (Lei 1 e 2).
- Só Pages e `*_tab.dart` leem providers e tratam `AsyncValue` com `.when`/`switch` (Lei 3).
- `setState` só para estado visual síncrono (expandir, aba, mostrar senha).
- Ignore as sugestões genéricas de "estrutura de pastas", `ChangeNotifier`, `ValueNotifier`, `screens/` e `controllers/` de outras skills: aqui é `pages/`, `widgets/` e `providers/`.
- Use `withValues(alpha: ...)`; `withOpacity` está deprecado. Prefira construtores `const`.

## 8. Processo: planejar, conferir, construir, criticar

1. **Planejar (antes do código), em poucas linhas:** qual é o número/a pergunta principal da tela; quais componentes de `shared/widgets` serão reaproveitados; quais tokens serão usados; um wireframe ASCII do layout. Se a tela existe no Stitch, compare com ela.
2. **Conferir o plano:** algum item parece o padrão que você faria para qualquer app de finanças? Troque e diga o porquê. Alguma regra da seção 4 está sendo violada?
3. **Construir** seguindo o plano.
4. **Ver de verdade:** com o emulador rodando (`emulator-5554`), tire print sem pedir ao usuário:
   `"$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5554 exec-out screencap -p > <scratchpad>/tela.png` e leia a imagem. Confira também com lista vazia e com erro.
5. **Criticar:** tire um enfeite antes de entregar (o conselho da Chanel). Se algo chama mais atenção que o número principal, reduza.

## 9. Checklist antes de entregar uma tela

- [ ] Nenhuma cor, fonte, `fontSize` ou raio fora dos tokens/escala
- [ ] Componentes de `shared/widgets` reaproveitados; nada duplicado
- [ ] Número principal legível, com rótulo de período (R1), alinhado e em formato R$
- [ ] Todo número visível ou pré-preenchido com vírgula decimal (`1.234,56`); leitura de campo via `tryParseMoeda` (seção 3.1)
- [ ] Gradiente só no CTA principal; sombra só em elemento flutuante; sem `Divider` entre itens
- [ ] Estados loading / dados / vazio / erro desenhados; vazio não esconde header, seletor de mês nem CTA
- [ ] Erros em pt-BR, sem texto cru; erro de campo embaixo do campo
- [ ] Toque mínimo de 48×48, contraste legível, `Semantics` em ícone sem texto
- [ ] Print do emulador conferido
- [ ] `dart analyze` sem issues; testes dos 4 estados passando (Lei 5)

## Dívidas visuais conhecidas (não corrigir sem pedido)

Registradas em 14/11/2026, para não serem copiadas em código novo:
- ~60 `fontSize` literais espalhados nas features, em vez de `AppTypography`.
- 10 valores diferentes de `BorderRadius.circular` (2, 4, 8, 9, 12, 14, 16, 20, 24, 999).
- Gradiente usado em 12 arquivos (o Stitch prevê só no CTA principal).
- `pagoParcial*` e `atrasado*` em `colors.dart` são laranja/vermelho do Material, fora da paleta do Stitch.
- Não há formatador de moeda compartilhado: 17 arquivos criam o próprio `NumberFormat.currency`.- Inputs do `app_theme.dart` têm borda contornada; o Stitch pede fundo `surfaceContainerHigh` sem caixa e linha inferior no foco.

---
*Baseada em `frontend-design` (Anthropic, Apache 2.0) e `flutter-frontend-design` (syeduzaif, MIT), adaptadas ao Fin-Control.*
