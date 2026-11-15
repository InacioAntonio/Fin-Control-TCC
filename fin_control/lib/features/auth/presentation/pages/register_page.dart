import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/errors/mensagem_erro.dart';
import 'package:fin_control/features/auth/presentation/providers/auth_providers.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/auth/presentation/widgets/login_header.dart';
import 'package:fin_control/features/auth/presentation/widgets/register_form.dart';
import 'package:fin_control/shared/widgets/molecules/app_feedback.dart';

class RegisterPage extends ConsumerWidget {
  const RegisterPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signUp = ref.watch(signUpProvider);
    ref.listen(signUpProvider, (prev, next) {
      if (next is AsyncError) {
        ScaffoldMessenger.of(context).mostrarErro(mensagemAmigavel(next.error));
      } else if (prev is AsyncLoading && next is AsyncData) {
        Navigator.of(context).pop();
      }
    });
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: 48.0,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const LoginHeader(),
                  const SizedBox(height: 40),
                  RegisterForm(
                    isLoading: signUp.isLoading,
                    onSubmit: (nome, email, senha) => ref
                        .read(signUpProvider.notifier)
                        .cadastrar(nome: nome, email: email, senha: senha),
                  ),
                  const SizedBox(height: 32),
                  _buildSignInLink(context),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSignInLink(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Já tem uma conta?',
          style: AppTypography.body.copyWith(
            color: AppColors.onSurfaceVariant,
            fontSize: 14,
          ),
        ),
        const SizedBox(width: 4),
        TextButton(
          onPressed: () => _navigateBack(context),
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            'Entrar',
            style: AppTypography.label.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  void _navigateBack(BuildContext context) {
    Navigator.of(context).pop();
  }
}
