/// Política de retry dos providers Riverpod.
///
/// O Riverpod 3 tenta novamente, de forma automática e com backoff exponencial,
/// todo provider que lança erro. No Fin-Control isso é indesejado:
/// - a tela de erro (com botão "Tentar novamente") é o contrato oficial (AGENTS.md, Regra 5);
/// - retries silenciosos em segundo plano geram flicker de estado e chamadas
///   repetidas ao Supabase;
/// - nos testes, os timers pendentes do retry vazam para os testes seguintes.
///
/// Por isso o retry automático é desligado globalmente: a nova tentativa é
/// sempre explícita, via `ref.invalidate` / `recarregar()`.
Duration? semRetryAutomatico(int retryCount, Object error) => null;
