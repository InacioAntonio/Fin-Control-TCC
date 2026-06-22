import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/features/auth/domain/usecases/sign_up_usecase.dart';
import 'auth_labeled_field.dart';
import 'register_button.dart';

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

  @override
  void dispose() {
    _nomeCtrl.dispose();
    _emailCtrl.dispose();
    _senhaCtrl.dispose();
    _confirmaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: AppColors.onSurface.withValues(alpha: 0.06), blurRadius: 24, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthLabeledField(label: 'NOME COMPLETO', hint: 'Seu nome', icon: Icons.person_outline, controller: _nomeCtrl),
          const SizedBox(height: 24),
          AuthLabeledField(label: 'E-MAIL PROFISSIONAL', hint: 'seu@email.com', icon: Icons.mail_outline, controller: _emailCtrl),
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
      final field1 = AuthLabeledField(label: 'SENHA', hint: '••••••••', icon: Icons.lock_outline, controller: _senhaCtrl, obscureText: _obscurePassword, onToggle: _togglePassword);
      final field2 = AuthLabeledField(label: 'CONFIRMAR', hint: '••••••••', icon: Icons.lock_reset, controller: _confirmaCtrl, obscureText: _obscureConfirmPassword, onToggle: _toggleConfirmPassword);
      return wide
          ? Row(children: [Expanded(child: field1), const SizedBox(width: 24), Expanded(child: field2)])
          : Column(children: [field1, const SizedBox(height: 24), field2]);
    },
  );

  void _togglePassword() => setState(() => _obscurePassword = !_obscurePassword);
  void _toggleConfirmPassword() => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword);

  Future<void> _submitForm() async {
    if (_senhaCtrl.text != _confirmaCtrl.text) {
      if (mounted) _showError('As senhas não coincidem.');
      return;
    }
    setState(() => _isLoading = true);
    try {
      await getIt<SignUpUseCase>()(nome: _nomeCtrl.text, email: _emailCtrl.text, senha: _senhaCtrl.text);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}
