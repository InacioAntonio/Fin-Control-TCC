import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/shadows.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:flutter/material.dart';

/// Feedback padrão do app (snackbar). Sucesso, erro e aviso têm cor e ícone
/// próprios, para o médico nunca confundir um "salvo" com um "deu erro".
///
/// Uso: `ScaffoldMessenger.of(context).mostrarSucesso('Plantão registrado');`
/// (ou `messenger.mostrarErro(...)` quando o messenger foi capturado antes de
/// fechar uma folha).
extension AppFeedback on ScaffoldMessengerState {
  void mostrarSucesso(String mensagem) =>
      _mostrar(mensagem, TipoFeedback.sucesso);

  void mostrarErro(String mensagem) => _mostrar(mensagem, TipoFeedback.erro);

  void mostrarAviso(String mensagem) => _mostrar(mensagem, TipoFeedback.aviso);

  void _mostrar(String mensagem, TipoFeedback tipo) {
    hideCurrentSnackBar();
    showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        padding: EdgeInsets.zero,
        elevation: 0,
        backgroundColor: Colors.transparent,
        duration: tipo == TipoFeedback.erro
            ? const Duration(seconds: 5)
            : const Duration(seconds: 3),
        content: FeedbackConteudo(mensagem: mensagem, tipo: tipo),
      ),
    );
  }
}

/// Tipo de feedback: define cor, ícone e quanto tempo fica na tela.
enum TipoFeedback { sucesso, erro, aviso }

/// Corpo visual do feedback (público para teste).
class FeedbackConteudo extends StatelessWidget {
  final String mensagem;
  final TipoFeedback tipo;

  const FeedbackConteudo({
    super.key,
    required this.mensagem,
    required this.tipo,
  });

  @override
  Widget build(BuildContext context) {
    final (fundo, texto, iconeCor, icone) = switch (tipo) {
      TipoFeedback.sucesso => (
        AppColors.secondaryContainer,
        AppColors.onSecondaryContainer,
        AppColors.secondary,
        Icons.check_circle_rounded,
      ),
      TipoFeedback.erro => (
        AppColors.errorContainer,
        AppColors.onErrorContainer,
        AppColors.error,
        Icons.error_rounded,
      ),
      TipoFeedback.aviso => (
        AppColors.surfaceContainerLowest,
        AppColors.onSurface,
        AppColors.primary,
        Icons.info_rounded,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppShadows.ambient,
      ),
      child: Row(
        children: [
          Icon(icone, color: iconeCor, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              mensagem,
              style: AppTypography.bodySm.copyWith(
                color: texto,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
