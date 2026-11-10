import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/errors/mensagem_erro.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/auth/presentation/providers/auth_providers.dart';
import 'package:fin_control/features/auth/presentation/widgets/profile_form.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/error_view.dart';

/// Smart container: lê o estado do Riverpod e repassa dados/callbacks ao form.
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usuarioAsync = ref.watch(usuarioAtualProvider);
    final salvando = ref.watch(profileSaveProvider).isLoading;

    ref.listen(profileSaveProvider, (prev, next) {
      final messenger = ScaffoldMessenger.of(context);
      if (next is AsyncError) {
        messenger.showSnackBar(
          SnackBar(content: Text(mensagemAmigavel(next.error))),
        );
      } else if (prev is AsyncLoading && next is AsyncData) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Perfil atualizado com sucesso')),
        );
        Navigator.of(context).pop();
      }
    });

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Text(
          'Meu Perfil',
          style: AppTypography.headline.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: AppColors.onSurface),
      ),
      body: switch (usuarioAsync) {
        AsyncData(:final value) => ProfileForm(
            usuario: value,
            isSaving: salvando,
            onSave: (nome, avatarPath) => ref
                .read(profileSaveProvider.notifier)
                .salvar(nome: nome, avatarPath: avatarPath),
          ),
        AsyncError(:final error) => ErrorView(
            message: mensagemAmigavel(error),
            onRetry: () => ref.read(usuarioAtualProvider.notifier).recarregar(),
          ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}
