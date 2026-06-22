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
  String _email = '';
  String? _currentAvatarUrl;
  File? _selectedImage;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() { super.initState(); _nomeCtrl = TextEditingController(); _carregar(); }

  @override
  void dispose() { _nomeCtrl.dispose(); super.dispose(); }

  Future<void> _carregar() async {
    final user = await _getUsuarioAtual();
    if (mounted) setState(() { _nomeCtrl.text = user?.nome ?? ''; _email = user?.email ?? ''; _currentAvatarUrl = user?.avatarUrl; _isLoading = false; });
  }

  Future<void> _pickImage() async {
    final xFile = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 512, maxHeight: 512, imageQuality: 85);
    if (xFile != null && mounted) setState(() => _selectedImage = File(xFile.path));
  }

  Future<void> _salvar() async {
    if (_nomeCtrl.text.trim().isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('O nome é obrigatório'))); return; }
    setState(() => _isSaving = true);
    try {
      await _updateProfile(nome: _nomeCtrl.text.trim(), avatarPath: _selectedImage?.path);
      if (mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Perfil atualizado com sucesso'))); Navigator.pop(context); }
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erro ao salvar: $e'))); }
    finally { if (mounted) setState(() => _isSaving = false); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Text('Meu Perfil', style: AppTypography.headline.copyWith(fontSize: 20)),
        backgroundColor: Colors.transparent, elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.onSurface),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(child: ProfileAvatar(
                    initials: _nomeCtrl.text.isNotEmpty ? _nomeCtrl.text[0].toUpperCase() : '?',
                    selectedImage: _selectedImage, currentAvatarUrl: _currentAvatarUrl,
                    onPickImage: _pickImage,
                  )),
                  const SizedBox(height: 8),
                  Center(child: TextButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.camera_alt_outlined, size: 18),
                    label: Text(_selectedImage != null ? 'Trocar foto' : 'Adicionar foto',
                        style: AppTypography.label.copyWith(color: AppColors.primary)),
                  )),
                  const SizedBox(height: 24),
                  ClinicalTextField(controller: _nomeCtrl, hintText: 'Seu nome completo', icon: Icons.person_outline),
                  const SizedBox(height: 16),
                  ClinicalTextField(controller: TextEditingController(text: _email), hintText: 'Email', icon: Icons.email_outlined, enabled: false),
                  const SizedBox(height: 32),
                  FormSaveButton(isSaving: _isSaving, onPressed: _salvar),
                ],
              ),
            ),
    );
  }
}
