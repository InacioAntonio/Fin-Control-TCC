import 'package:fin_control/core/helpers/uuid.dart';
import 'package:fin_control/features/plantoes/data/models/servico_model.dart';
import 'package:fin_control/features/plantoes/data/models/tipo_servico_model.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:flutter_test/flutter_test.dart';

/// A importação gera os ids no app e manda junto no insert em lote: é assim
/// que cada pagamento aponta para o plantão certo (spec, RN-08). Se o model
/// parar de enviar o `id`, os lançamentos ficam órfãos.
void main() {
  test('gerarUuid: formato v4 e sem repetição', () {
    final formato = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    final ids = List.generate(1000, (_) => gerarUuid());
    expect(ids.every(formato.hasMatch), isTrue);
    expect(ids.toSet(), hasLength(1000));
  });

  test('o plantão vai para o banco com o id gerado no app', () {
    final id = gerarUuid();
    const tipo = TipoServico(
      id: 'uti',
      usuarioId: 'u1',
      nome: 'UTI',
      valorServico: 125,
    );
    final json = ServicoModel(
      id: id,
      usuarioId: 'u1',
      tipo: tipo,
      data: DateTime(2026, 10, 5),
      valorHora: 125,
      quantidade: 12,
      valorRecebidoReal: 0,
      status: StatusServico.pendente,
    ).toJson();
    expect(json['id'], id);
    expect(json['tipo_servico_id'], 'uti');
  });

  test('o serviço novo vai para o banco com o id gerado no app', () {
    final id = gerarUuid();
    final json = TipoServicoModel.fromEntity(
      TipoServico(id: id, usuarioId: 'u1', nome: 'Clínica', valorServico: 100),
    ).toJson();
    expect(json['id'], id);
  });
}
