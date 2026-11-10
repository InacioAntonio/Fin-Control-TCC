import 'package:fin_control/core/errors/mensagem_erro.dart';
import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/shadows.dart';
import 'package:fin_control/core/validation/zod.dart';
import 'package:fin_control/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/features/auth/domain/usecases/sign_in_usecase.dart';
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

class LoginForm extends StatefulWidget {
  const LoginForm({super.key});
  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final _emailCtrl = TextEditingController();
  final _senhaCtrl = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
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
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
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
        onTogglePassword: () => setState(() => _obscurePassword = !_obscurePassword),
        trailing: const ForgotPasswordButton(),
      ),
      const SizedBox(height: 32),
      LoginSubmitButton(isLoading: _isLoading, onPressed: _submitForm),
      const SizedBox(height: 16),
      const LoginBiometricButton(),
    ]),
  );

  Future<void> _submitForm() async {
    final validation = _loginSchema.safeParse({
      'email': _emailCtrl.text,
      'senha': _senhaCtrl.text,
    });

    if (!validation.isValid) {
      setState(() {
        _errors = validation.errors;
      });
      return;
    }

    setState(() => _isLoading = true);
    try {
      await getIt<SignInUseCase>()(email: _emailCtrl.text.trim(), senha: _senhaCtrl.text);
      if (mounted) Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const DashboardPage()));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensagemAmigavel(e))));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}
