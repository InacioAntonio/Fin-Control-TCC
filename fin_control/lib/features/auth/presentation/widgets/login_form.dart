import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/features/auth/domain/usecases/sign_in_usecase.dart';
import 'login_label.dart';
import 'login_submit_button.dart';
import 'login_biometric_button.dart';
import 'login_forgot_password.dart';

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

  @override
  void dispose() {
    _emailCtrl.dispose();
    _senhaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(32),
    decoration: BoxDecoration(
      color: AppColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(24),
      boxShadow: [BoxShadow(color: AppColors.onSurface.withValues(alpha: 0.06), blurRadius: 24, offset: const Offset(0, 8))],
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LoginLabel(controller: _emailCtrl, label: 'E-MAIL', hint: 'ex: profissional@email.com', icon: Icons.person_outline),
      const SizedBox(height: 24),
      LoginLabel(controller: _senhaCtrl, label: 'SENHA', hint: '••••••••', icon: Icons.lock_outline, isPassword: true, obscureText: _obscurePassword, onTogglePassword: () => setState(() => _obscurePassword = !_obscurePassword), trailing: const ForgotPasswordButton()),
      const SizedBox(height: 32),
      LoginSubmitButton(isLoading: _isLoading, onPressed: _submitForm),
      const SizedBox(height: 16),
      const LoginBiometricButton(),
    ]),
  );

  Future<void> _submitForm() async {
    setState(() => _isLoading = true);
    try {
      await getIt<SignInUseCase>()(email: _emailCtrl.text, senha: _senhaCtrl.text);
      if (mounted) Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const DashboardPage()));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Falha no login: credenciais inválidas')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}
