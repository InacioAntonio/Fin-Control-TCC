import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/errors/mensagem_erro.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/presentation/providers/plantoes_providers.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/tipo_servico_form.dart';
import 'package:fin_control/shared/widgets/molecules/app_feedback.dart';

/// Casca Consumer do formulário de tipo de serviço (exceção controlada de
/// `*_sheet.dart`): liga o [TipoServicoForm] puro ao [tipoServicoSaveProvider].
class TipoServicoSheet extends ConsumerWidget {
  final TipoServico? tipoServico;
  final VoidCallback onSave;

  const TipoServicoSheet({super.key, this.tipoServico, required this.onSave});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSaving = ref.watch(tipoServicoSaveProvider).isLoading;
    ref.listen(tipoServicoSaveProvider, (prev, next) {
      if (next is AsyncError) {
        ScaffoldMessenger.of(context).mostrarErro(mensagemAmigavel(next.error));
      } else if (prev is AsyncLoading && next is AsyncData) {
        onSave();
        Navigator.of(context).pop();
      }
    });
    return TipoServicoForm(
      tipoServico: tipoServico,
      isSaving: isSaving,
      onSubmit: (nome, local, valor, desconto) => ref
          .read(tipoServicoSaveProvider.notifier)
          .salvar(
            existente: tipoServico,
            nome: nome,
            local: local,
            valorServico: valor,
            valorDesconto: desconto,
          ),
    );
  }
}
