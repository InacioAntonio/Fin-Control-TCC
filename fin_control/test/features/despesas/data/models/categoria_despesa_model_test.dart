import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/features/despesas/data/models/categoria_despesa_model.dart';

void main() {
  const tModel = CategoriaDespesaModel(
    id: '123',
    usuarioId: 'user-456',
    nome: 'Alimentação',
  );

  final tJson = {
    'id': '123',
    'usuario_id': 'user-456',
    'nome': 'Alimentação',
  };

  test('deve ser uma subclasse da entidade CategoriaDespesa', () {
    expect(tModel, isA<CategoriaDespesaModel>());
  });

  group('fromJson', () {
    test('deve retornar um modelo válido a partir de um JSON', () {
      final result = CategoriaDespesaModel.fromJson(tJson);
      expect(result.id, tModel.id);
      expect(result.usuarioId, tModel.usuarioId);
      expect(result.nome, tModel.nome);
    });
  });

  group('toJson', () {
    test('deve retornar um map JSON contendo os dados corretos', () {
      final result = tModel.toJson();
      expect(result, tJson);
    });
  });
}
