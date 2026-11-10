import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/auth/domain/entities/usuario.dart';
import 'package:fin_control/features/auth/presentation/widgets/profile_avatar.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';
import 'package:fin_control/shared/widgets/atoms/form_buttons.dart';

/// Formulário de perfil puro: recebe o usuário e delega o salvamento.
class ProfileForm extends StatefulWidget {
  final Usuario? usuario;
  final bool isSaving;
  final void Function(String nome, String? avatarPath) onSave;

  /// Permite injetar a escolha de imagem (testes); padrão: galeria.
  final Future<String?> Function()? onPickImage;

  const ProfileForm({
    super.key,
    required this.usuario,
    required this.onSave,
    this.isSaving = false,
    this.onPickImage,
  });

  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  late final TextEditingController _nomeCtrl;
  late final TextEditingController _emailCtrl;
  String? _erroNome;
  File? _selectedImage;

  @override
  void initState() {
    super.initState();
    _nomeCtrl = TextEditingController(text: widget.usuario?.nome ?? '');
    _emailCtrl = TextEditingController(text: widget.usuario?.email ?? '');
  }

  @override
  void dispose() {
    _nomeCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final String? path;
    if (widget.onPickImage != null) {
      path = await widget.onPickImage!();
    } else {
      final xFile = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      path = xFile?.path;
    }
    if (path != null && mounted) {
      setState(() => _selectedImage = File(path!));
    }
  }

  void _salvar() {
    if (widget.isSaving) return;
    if (_nomeCtrl.text.trim().isEmpty) {
      setState(() => _erroNome = 'O nome é obrigatório');
      return;
    }
    widget.onSave(_nomeCtrl.text.trim(), _selectedImage?.path);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: ProfileAvatar(
              initials: _nomeCtrl.text.isNotEmpty
                  ? _nomeCtrl.text[0].toUpperCase()
                  : '?',
              selectedImage: _selectedImage,
              currentAvatarUrl: widget.usuario?.avatarUrl,
              onPickImage: _pickImage,
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton.icon(
              onPressed: _pickImage,
              icon: const Icon(Icons.camera_alt_outlined, size: 18),
              label: Text(
                _selectedImage != null ? 'Trocar foto' : 'Adicionar foto',
                style: AppTypography.label.copyWith(color: AppColors.primary),
              ),
            ),
          ),
          const SizedBox(height: 24),
          ClinicalTextField(
            controller: _nomeCtrl,
            hintText: 'Seu nome completo',
            labelText: 'Nome do Profissional',
            helperText: 'Nome exibido nos relatórios e no cabeçalho',
            icon: Icons.person_outline,
            errorText: _erroNome,
            onChanged: (_) {
              if (_erroNome != null) setState(() => _erroNome = null);
            },
          ),
          const SizedBox(height: 16),
          ClinicalTextField(
            controller: _emailCtrl,
            hintText: 'Email',
            labelText: 'Email de Acesso',
            icon: Icons.email_outlined,
            enabled: false,
          ),
          const SizedBox(height: 32),
          FormSaveButton(isSaving: widget.isSaving, onPressed: _salvar),
        ],
      ),
    );
  }
}
