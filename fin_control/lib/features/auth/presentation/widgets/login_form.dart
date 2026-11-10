import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/shadows.dart';
import 'package:fin_control/core/validation/zod.dart';
import 'login_label.dart';
import 'login_submit_button.dart';
import 'login_biometric_button.dart';
import 'login_forgot_password.dart';

final _loginSchema = z.object({
  'email': z
      .string()
      .trim()
      .min(1, 'Informe o seu e-mail')
      .email('Informe um e-mail válido'),
  'senha': z.string().min(1, 'Informe a sua senha'),
});

/// Formulario puro: valida localmente e delega o envio via [onSubmit].
class LoginForm extends StatefulWidget {
  final bool isLoading;
  final void Function(String email, String senha) onSubmit;

  const LoginForm({super.key, required this.onSubmit, this.isLoading = false});
  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final _emailCtrl = TextEditingController();
  final _senhaCtrl = TextEditingController();
  bool _obscurePassword = true;
  Map<String, String> _errors = {};

  @override
  void dispose() {
    _emailCtrl.dispose();
    _senhaCtrl.dispose();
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
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(32),
    decoration: BoxDecoration(
      color: AppColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(24),
      boxShadow: AppShadows.ambient,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LoginLabel(
          controller: _emailCtrl,
          label: 'E-MAIL',
          hint: 'ex: profissional@email.com',
          icon: Icons.person_outline,
          errorText: _errors['email'],
          onChanged: (_) => _clearError('email'),
        ),
        const SizedBox(height: 24),
        LoginLabel(
          controller: _senhaCtrl,
          label: 'SENHA',
          hint: '••••••••',
          icon: Icons.lock_outline,
          isPassword: true,
          obscureText: _obscurePassword,
          errorText: _errors['senha'],
          onChanged: (_) => _clearError('senha'),
          onTogglePassword: () =>
              setState(() => _obscurePassword = !_obscurePassword),
          trailing: const ForgotPasswordButton(),
        ),
        const SizedBox(height: 32),
        LoginSubmitButton(isLoading: widget.isLoading, onPressed: _submitForm),
        const SizedBox(height: 16),
        const LoginBiometricButton(),
      ],
    ),
  );

  void _submitForm() {
    if (widget.isLoading) return;
    final validation = _loginSchema.safeParse({
      'email': _emailCtrl.text,
      'senha': _senhaCtrl.text,
    });

    if (!validation.isValid) {
      setState(() => _errors = validation.errors);
      return;
    }
    widget.onSubmit(_emailCtrl.text.trim(), _senhaCtrl.text);
  }
}
