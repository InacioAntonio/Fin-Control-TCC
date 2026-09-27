import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/auth/domain/usecases/update_profile_usecase.dart';
import 'package:fin_control/features/auth/presentation/widgets/profile_avatar.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';
import 'package:fin_control/shared/widgets/atoms/form_buttons.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _getUsuarioAtual = getIt<GetUsuarioAtualUseCase>();
  final _updateProfile = getIt<UpdateProfileUseCase>();
  final _picker = ImagePicker();

  late final TextEditingController _nomeCtrl;
  late final TextEditingController _emailCtrl;
  String? _currentAvatarUrl;
  File? _selectedImage;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nomeCtrl = TextEditingController();
    _emailCtrl = TextEditingController();
    _carregar();
  }

  @override
  void dispose() {
    _nomeCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    final user = await _getUsuarioAtual();
    if (mounted) {
      setState(() {
        _nomeCtrl.text = user?.nome ?? '';
        _emailCtrl.text = user?.email ?? '';
        _currentAvatarUrl = user?.avatarUrl;
        _isLoading = false;
      });
    }
  }

  Future<void> _pickImage() async {
    final xFile = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    if (xFile != null && mounted) setState(() => _selectedImage = File(xFile.path));
  }

  Future<void> _salvar() async {
    if (_nomeCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('O nome é obrigatório')),
      );
      return;
    }
    setState(() => _isSaving = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await _updateProfile(nome: _nomeCtrl.text.trim(), avatarPath: _selectedImage?.path);
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Perfil atualizado com sucesso')),
        );
        navigator.pop();
      }
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Não foi possível atualizar o perfil. Tente novamente.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: ProfileAvatar(
                      initials: _nomeCtrl.text.isNotEmpty ? _nomeCtrl.text[0].toUpperCase() : '?',
                      selectedImage: _selectedImage,
                      currentAvatarUrl: _currentAvatarUrl,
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
                  FormSaveButton(isSaving: _isSaving, onPressed: _salvar),
                ],
              ),
            ),
    );
  }
}
