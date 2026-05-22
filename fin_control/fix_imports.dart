import 'dart:io';

void main() async {
  final dir = Directory(
    'C:/Users/Inaci/.gemini/antigravity/scratch/fin_control',
  );
  final libDir = Directory('${dir.path}/lib');
  final testDir = Directory('${dir.path}/test');

  final files = [
    ...libDir.existsSync()
        ? libDir
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('.dart'))
        : [],
    ...testDir.existsSync()
        ? testDir
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('.dart'))
        : [],
  ];

  for (final file in files) {
    String content = await file.readAsString();
    bool changed = false;

    // Convert all relative imports to absolute package imports first to make replacement easier
    // Actually, maybe it's just easier to replace strings globally.
    // Replace domain/entities/... with features/*/domain/entities/...
    final replacements = {
      'domain/entities/servico.dart':
          'features/plantoes/domain/entities/servico.dart',
      'domain/entities/tipo_servico.dart':
          'features/plantoes/domain/entities/tipo_servico.dart',
      'domain/entities/usuario.dart':
          'features/auth/domain/entities/usuario.dart',
      'domain/entities/despesa.dart':
          'features/despesas/domain/entities/despesa.dart',
      'domain/entities/categoria_despesa.dart':
          'features/despesas/domain/entities/categoria_despesa.dart',

      'domain/repositories/i_servico_repository.dart':
          'features/plantoes/domain/repositories/i_servico_repository.dart',
      'domain/repositories/i_despesa_repository.dart':
          'features/despesas/domain/repositories/i_despesa_repository.dart',

      'domain/usecases/registrar_recebimento_usecase.dart':
          'features/plantoes/domain/usecases/registrar_recebimento_usecase.dart',
      'domain/usecases/buscar_servicos_usecase.dart':
          'features/plantoes/domain/usecases/buscar_servicos_usecase.dart',

      'data/models/servico_model.dart':
          'features/plantoes/data/models/servico_model.dart',
      'data/models/tipo_servico_model.dart':
          'features/plantoes/data/models/tipo_servico_model.dart',
      'data/models/usuario_model.dart':
          'features/auth/data/models/usuario_model.dart',
      'data/models/despesa_model.dart':
          'features/despesas/data/models/despesa_model.dart',
      'data/models/categoria_despesa_model.dart':
          'features/despesas/data/models/categoria_despesa_model.dart',

      'data/repositories/servico_repository_impl.dart':
          'features/plantoes/data/repositories/servico_repository_impl.dart',
      'data/repositories/despesa_repository_impl.dart':
          'features/despesas/data/repositories/despesa_repository_impl.dart',

      'presentation/pages/home_page.dart':
          'features/home/presentation/pages/home_page.dart',
      'presentation/widgets/clinical_card.dart':
          'core/widgets/clinical_card.dart',
      'presentation/widgets/primary_gradient_button.dart':
          'core/widgets/primary_gradient_button.dart',
      'presentation/widgets/status_badge.dart':
          'core/widgets/status_badge.dart',
      'presentation/widgets/shift_list_item.dart':
          'features/plantoes/presentation/widgets/shift_list_item.dart',
    };

    String newContent = content;

    // Quick regex to find all imports and convert them to package imports if they are relative
    // To simplify, let's just do text replace for now, even if it might miss some complex relative ones
    replacements.forEach((key, value) {
      // Replace package imports
      newContent = newContent.replaceAll(
        'package:fin_control/$key',
        'package:fin_control/$value',
      );
    });

    // Also try to fix relative imports by looking at the filename being imported
    replacements.forEach((oldPath, newPath) {
      final fileName = oldPath.split('/').last;
      // if they imported just the filename or ../../domain/...
      // It's safer to just replace if it ends with the old string
      // Let's use regex to replace import '.../domain/entities/servico.dart' to import 'package:fin_control/features/plantoes/domain/entities/servico.dart'
      final regex = RegExp(
        r"import\s+['"
                "]([^'"
                "]*?)" +
            fileName +
            r"['"
                "]",
      );
      newContent = newContent.replaceAllMapped(regex, (match) {
        return "import 'package:fin_control/$newPath'";
      });
    });

    // Fix core theme imports
    newContent = newContent.replaceAllMapped(
      RegExp(
        r"import\s+['"
        "]([^'"
        "]*?)theme/([^'"
        "]*?)['"
        "]",
      ),
      (match) {
        return "import 'package:fin_control/core/theme/${match.group(2)}'";
      },
    );

    if (newContent != content) {
      await file.writeAsString(newContent);
      changed = true;
    }
  }
}
