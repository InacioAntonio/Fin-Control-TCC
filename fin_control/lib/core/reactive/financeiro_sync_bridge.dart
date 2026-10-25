import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:fin_control/features/despesas/presentation/providers/despesas_providers.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/providers/financeiro_dashboard_providers.dart';
import 'package:fin_control/features/plantoes/presentation/providers/plantoes_providers.dart';
import 'package:fin_control/features/relatorios/presentation/providers/relatorios_providers.dart';

/// Sincronização reativa de mutações financeiras (plantões, despesas, etc.).
///
/// Invalida todos os providers que dependem de dados financeiros para garantir
/// a atualização declarativa das telas conectadas via Riverpod.
void notificarMutacaoFinanceira(WidgetRef ref) {
  ref.invalidate(plantoesPendentesProvider);
  ref.invalidate(divergenciasProvider);
  ref.invalidate(tiposServicoProvider);
  ref.invalidate(resumoHomeProvider);
  ref.invalidate(financeiroDashboardProvider);
  ref.invalidate(relatoriosProvider);
  ref.invalidate(despesasMesProvider);
  ref.invalidate(categoriasDespesaProvider);
}

/// Sobrecarga para uso em Notifiers ou listeners que possuem `Ref` em vez de `WidgetRef`.
void notificarMutacaoFinanceiraRef(Ref ref) {
  ref.invalidate(plantoesPendentesProvider);
  ref.invalidate(divergenciasProvider);
  ref.invalidate(tiposServicoProvider);
  ref.invalidate(resumoHomeProvider);
  ref.invalidate(financeiroDashboardProvider);
  ref.invalidate(relatoriosProvider);
  ref.invalidate(despesasMesProvider);
  ref.invalidate(categoriasDespesaProvider);
}
