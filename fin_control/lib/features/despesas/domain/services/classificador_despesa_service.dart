class ClassificadorDespesaService {
  final Map<String, List<String>> _regras = {
    'Transporte': [
      'UBER',
      '99',
      '99APP',
      'POSTO',
      'GASOLINA',
      'ONIBUS',
      'METRO',
      'TREM',
      'AVIAO',
      'ESTACIONAMENTO',
    ],
    'Alimentação': [
      'IFOOD',
      'RAPPI',
      'RESTAURANTE',
      'LANCHONETE',
      'PADARIA',
      'MERCADO',
      'SUPERMERCADO',
      'MCDONALDS',
      'BURGERKING',
      'PIZZA',
    ],
    'Saúde': [
      'FARMACIA',
      'REMEDIO',
      'CONSULTA',
      'EXAME',
      'HOSPITAL',
      'DENTISTA',
      'MEDICO',
      'CLINICA',
      'VACINA',
    ],
    'Lazer': [
      'CINEMA',
      'TEATRO',
      'SHOW',
      'BAR',
      'PUB',
      'BALADA',
      'PRAIA',
      'PARQUE',
      'JOGOS',
      'NETFLIX',
      'SPOTIFY',
    ],
    'Moradia': [
      'ALUGUEL',
      'CONDOMINIO',
      'AGUA',
      'LUZ',
      'ENERGIA',
      'GAS',
      'INTERNET',
      'IPTU',
      'MATERIAL',
    ],
  };

  String classificar(String descricao) {
    final descricaoNormalizada = _normalizar(descricao);

    for (final entry in _regras.entries) {
      final categoria = entry.key;
      final palavrasChave = entry.value;

      for (final palavra in palavrasChave) {
        if (descricaoNormalizada.contains(palavra.toLowerCase())) {
          return categoria;
        }
      }
    }

    return 'Outros';
  }

  String _normalizar(String texto) {
    return texto
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('à', 'a')
        .replaceAll('ã', 'a')
        .replaceAll('â', 'a')
        .replaceAll('é', 'e')
        .replaceAll('ê', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('õ', 'o')
        .replaceAll('ô', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ç', 'c')
        .replaceAll('Á', 'a')
        .replaceAll('À', 'a')
        .replaceAll('Ã', 'a')
        .replaceAll('Â', 'a')
        .replaceAll('É', 'e')
        .replaceAll('Ê', 'e')
        .replaceAll('Í', 'i')
        .replaceAll('Ó', 'o')
        .replaceAll('Õ', 'o')
        .replaceAll('Ô', 'o')
        .replaceAll('Ú', 'u')
        .replaceAll('Ç', 'c');
  }
}
