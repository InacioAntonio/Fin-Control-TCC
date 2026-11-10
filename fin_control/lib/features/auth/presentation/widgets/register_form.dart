import 'package:fin_control/core/errors/mensagem_erro.dart';
import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/shadows.dart';
import 'package:fin_control/core/validation/zod.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/features/auth/domain/usecases/sign_up_usecase.dart';
import 'auth_labeled_field.dart';
import 'register_button.dart';

final _registerSchema = z
    .object({
      'nome': z.string().trim().min(2, 'Informe seu nome completo'),
      'email': z
          .string()
          .trim()
          .min(1, 'Informe o seu e-mail')
          .email('Informe um e-mail válido'),
      'senha': z.string().min(6, 'A senha deve ter pelo menos 6 caracteres'),
      'confirma': z.string().min(1, 'Confirme sua senha'),
    })
    .refine(
      (data) => data['senha'] == data['confirma'],
      message: 'As senhas não coincidem.',
      path: 'confirma',
    );

class RegisterForm extends StatefulWidget {
  const RegisterForm({super.key});
  @override
  State<RegisterForm> createState() => _RegisterFormState();
}

class _RegisterFormState extends State<RegisterForm> {
  final _nomeCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _senhaCtrl = TextEditingController();
  final _confirmaCtrl = TextEditingController();
  bool _obscurePassword = true, _obscureConfirmPassword = true, _isLoading = false;
  Map<String, String> _errors = {};

  @override
  void dispose() {
    _nomeCtrl.dispose();
    _emailCtrl.dispose();
    _senhaCtrl.dispose();
    _confirmaCtrl.dispose();
    super.dispose();
  }

  void _clearError(String field) {
    if (_errors.containsKey(field)) {
      setState(() {
        _errors = Map.from(_errors)..remove(field);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppShadows.ambient,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthLabeledField(
            label: 'NOME COMPLETO',
            hint: 'Seu nome',
            icon: Icons.person_outline,
            controller: _nomeCtrl,
            errorText: _errors['nome'],
            onChanged: (_) => _clearError('nome'),
          ),
          const SizedBox(height: 24),
          AuthLabeledField(
            label: 'E-MAIL PROFISSIONAL',
            hint: 'seu@email.com',
            icon: Icons.mail_outline,
            controller: _emailCtrl,
            errorText: _errors['email'],
            onChanged: (_) => _clearError('email'),
          ),
          const SizedBox(height: 24),
          _buildPasswordRow(),
          const SizedBox(height: 32),
          RegisterButton(isLoading: _isLoading, onPressed: _submitForm),
        ],
      ),
    );
  }

  Widget _buildPasswordRow() => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth > 600;
      final field1 = AuthLabeledField(
        label: 'SENHA',
        hint: '••••••••',
        icon: Icons.lock_outline,
        controller: _senhaCtrl,
        obscureText: _obscurePassword,
        errorText: _errors['senha'],
        onChanged: (_) => _clearError('senha'),
        onToggle: _togglePassword,
      );
      final field2 = AuthLabeledField(
        label: 'CONFIRMAR',
        hint: '••••••••',
        icon: Icons.lock_reset,
        controller: _confirmaCtrl,
        obscureText: _obscureConfirmPassword,
        errorText: _errors['confirma'],
        onChanged: (_) => _clearError('confirma'),
        onToggle: _toggleConfirmPassword,
      );
      return wide
          ? Row(children: [Expanded(child: field1), const SizedBox(width: 24), Expanded(child: field2)])
          : Column(children: [field1, const SizedBox(height: 24), field2]);
    },
  );

  void _togglePassword() => setState(() => _obscurePassword = !_obscurePassword);
  void _toggleConfirmPassword() => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword);

  Future<void> _submitForm() async {
    final validation = _registerSchema.safeParse({
      'nome': _nomeCtrl.text,
      'email': _emailCtrl.text,
      'senha': _senhaCtrl.text,
      'confirma': _confirmaCtrl.text,
    });

    if (!validation.isValid) {
      setState(() {
        _errors = validation.errors;
      });
      return;
    }

    setState(() => _isLoading = true);
    try {
      await getIt<SignUpUseCase>()(
        nome: _nomeCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        senha: _senhaCtrl.text,
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) _showError(mensagemAmigavel(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}
