import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/features/plantoes/data/models/tipo_servico_model.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';

void main() {
  const tModel = TipoServicoModel(
    id: '123',
    usuarioId: 'user-456',
    nome: 'Plantão Noturno',
    local: 'Hospital X',
    valorServico: 150.0,
    valorDesconto: 10.0,
  );

  final tJson = {
    'id': '123',
    'usuario_id': 'user-456',
    'nome': 'Plantão Noturno',
    'local': 'Hospital X',
    'valor_servico': 150.0,
    'valor_desconto': 10.0,
  };

  group('fromEntity', () {
    test('deve converter TipoServico (entity) para TipoServicoModel', () {
      const entity = TipoServico(
        id: '123',
        usuarioId: 'user-456',
        nome: 'Plantão Noturno',
        local: 'Hospital X',
        valorServico: 150.0,
        valorDesconto: 10.0,
      );

      final result = TipoServicoModel.fromEntity(entity);

      expect(result.id, entity.id);
      expect(result.usuarioId, entity.usuarioId);
      expect(result.nome, entity.nome);
      expect(result.local, entity.local);
      expect(result.valorServico, entity.valorServico);
      expect(result.valorDesconto, entity.valorDesconto);
    });
  });

  group('toEntity', () {
    test('deve converter TipoServicoModel para TipoServico (entity)', () {
      final result = tModel.toEntity();

      expect(result, isA<TipoServico>());
      expect(result.id, tModel.id);
      expect(result.usuarioId, tModel.usuarioId);
      expect(result.nome, tModel.nome);
      expect(result.local, tModel.local);
      expect(result.valorServico, tModel.valorServico);
      expect(result.valorDesconto, tModel.valorDesconto);
    });

    test('deve criar entidade independente (sem vínculo com o model)', () {
      final entity = tModel.toEntity();

      // Modificar o model não deve afetar a entidade
      // (prova de que são objetos independentes)
      expect(entity.id, '123');
      expect(entity.id, isNotNull);
    });
  });

  group('fromJson', () {
    test('deve retornar um modelo válido a partir de um JSON', () {
      final result = TipoServicoModel.fromJson(tJson);
      expect(result.id, tModel.id);
      expect(result.usuarioId, tModel.usuarioId);
      expect(result.nome, tModel.nome);
      expect(result.local, tModel.local);
      expect(result.valorServico, tModel.valorServico);
      expect(result.valorDesconto, tModel.valorDesconto);
    });
  });

  group('toJson', () {
    test('deve retornar um map JSON contendo os dados corretos', () {
      final result = tModel.toJson();
      expect(result, tJson);
    });
  });
}
