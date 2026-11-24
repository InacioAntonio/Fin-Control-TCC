# ADR-0003: Auto-login resolvendo a rota inicial no bootstrap

> **Status:** Aceito
> **Data:** 2026-11-09
> **Decisores:** Inácio Antônio
> **Spec/Plan relacionados:** [`AGENTS.md`](../../AGENTS.md) — Lei 2; [ADR-0001](0001-separar-getit-e-riverpod.md)

---

## Contexto

O `main.dart` sempre abria em `AppRoutes.login`, mesmo com sessão Supabase válida. O usuário
(plantonista) precisava digitar e-mail e senha a cada abertura, e pediu que o app abra direto no
dashboard quando já houver sessão.

O `getUsuarioAtual()` do repositório lê `auth.currentSession`, que o Supabase persiste
localmente: a consulta não depende de rede.

## Drivers da Decisão

- Uso diário rápido (abrir o app e já ver os plantões)
- Aderência à Lei 2: nenhum widget chama `getIt`
- Testabilidade da decisão de rota
- Falha ao consultar a sessão nunca pode impedir a abertura do app

## Opções Consideradas

### Opção A — Tela de splash (`ConsumerWidget`) que lê um provider e redireciona

- ✅ Prós: tudo em Riverpod; permite animação de carregamento.
- ❌ Contras: tela e rota extras; pisca o splash a cada abertura; mais código para algo simples.

### Opção B — Resolver a rota em `main()` antes do `runApp`

- ✅ Prós: nenhum widget novo; sem piscar; a decisão é uma função pura e testável
  (`resolverRotaInicial`).
- ❌ Contras: `main()` chama `getIt<GetUsuarioAtualUseCase>()` (exceção controlada à Lei 2, pois
  `main` não é um widget).

### Opção C — Não fazer nada

- ✅ Prós: nenhuma mudança.
- ❌ Contras: o usuário continua digitando as credenciais a cada abertura.

## Decisão

**Escolhemos a Opção B.**

- `lib/core/router/rota_inicial.dart` expõe `resolverRotaInicial(GetUsuarioAtualUseCase)`:
  retorna `AppRoutes.dashboard` com usuário e `AppRoutes.login` sem usuário ou em qualquer erro.
- `main()` resolve a rota depois de `setupDependencies()` e a passa a
  `FinControlApp(initialRoute: ...)`, cujo padrão é o login.
- **Exceção registrada à Lei 2:** o `getIt` em `main.dart` é bootstrap, fora de qualquer widget.
  É o único `getIt<>` fora de `providers/` e `core/di/`.

## Consequências

- **Positivas:**
  - App abre direto no dashboard com sessão válida; logout (`auth.signOut()`) volta ao login.
  - Decisão coberta por 3 testes (`test/core/router/rota_inicial_test.dart`): com sessão, sem
    sessão e com falha.
- **Negativas / Trade-offs aceitos:**
  - Não há verificação ativa de expiração do token na abertura: o Supabase renova o token, e as
    telas tratam "sessão expirou" via `mensagemAmigavel`. Uma sessão vencida aparece como erro nas
    telas, não como retorno ao login.
  - A biometria (`login_biometric_button.dart`) continua placeholder visual e não participa.
- **Ações decorrentes:**
  - Se o item acima incomodar, escutar `onAuthStateChange` e voltar ao login quando a sessão cair
    (exigiria novo ADR).
  - ✅ Validado manualmente no emulador Android em 2026-11-10 (reabrir o app com sessão válida
    abre direto no dashboard). Os testes automatizados cobrem apenas a decisão de rota.

## Conformidade

- A auditoria de `getIt<` fora de `providers/` e `core/di/` deve listar apenas `lib/main.dart`.
- Novo `getIt` em `main.dart` além da rota inicial exige novo ADR.

## Referências

- Commit `3074959`
- [ADR-0001](0001-separar-getit-e-riverpod.md)
