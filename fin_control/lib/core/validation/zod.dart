import 'package:fin_control/core/helpers/moeda_parser.dart';

/// Resultado de uma validação Zod.
class ZodResult<T> {
  final bool isSuccess;
  final T? data;
  final String? error;

  const ZodResult.success(this.data)
      : isSuccess = true,
        error = null;

  const ZodResult.failure(this.error)
      : isSuccess = false,
        data = null;

  bool get hasError => !isSuccess;
}

/// Interface base para qualquer validador do tipo Zod.
abstract class ZodType<T> {
  const ZodType();

  ZodResult<T> safeParse(dynamic value);

  /// Permite usar o validador diretamente onde uma função `String? Function(T?)` é esperada
  /// (como no `validator` de TextFormField do Flutter).
  String? call(dynamic value) {
    final res = safeParse(value);
    return res.isSuccess ? null : res.error;
  }
}

/// Validador de Strings estilo Zod.
class ZodString extends ZodType<String> {
  final String? _requiredMessage;
  final List<String? Function(String value)> _rules = [];
  bool _isOptional = false;
  bool _shouldTrim = false;

  ZodString([this._requiredMessage]);

  ZodString optional() {
    _isOptional = true;
    return this;
  }

  ZodString trim() {
    _shouldTrim = true;
    return this;
  }

  ZodString required([String? message]) {
    _isOptional = false;
    _rules.add((val) {
      if (val.trim().isEmpty) {
        return message ?? _requiredMessage ?? 'Campo obrigatório';
      }
      return null;
    });
    return this;
  }

  ZodString min(int length, [String? message]) {
    _rules.add((val) {
      if (val.trim().length < length) {
        return message ?? 'Deve conter no mínimo $length caracteres';
      }
      return null;
    });
    return this;
  }

  ZodString max(int length, [String? message]) {
    _rules.add((val) {
      if (val.trim().length > length) {
        return message ?? 'Deve conter no máximo $length caracteres';
      }
      return null;
    });
    return this;
  }

  ZodString email([String? message]) {
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9.!#$%&’*+/=?^_`{|}~-]+@[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)+$',
    );
    _rules.add((val) {
      final trimmed = val.trim();
      if (trimmed.isNotEmpty && !emailRegex.hasMatch(trimmed)) {
        return message ?? 'Informe um e-mail válido';
      }
      return null;
    });
    return this;
  }

  ZodString regex(RegExp regExp, [String? message]) {
    _rules.add((val) {
      if (val.isNotEmpty && !regExp.hasMatch(val)) {
        return message ?? 'Formato inválido';
      }
      return null;
    });
    return this;
  }

  ZodString refine(bool Function(String value) predicate, String message) {
    _rules.add((val) {
      if (!predicate(val)) {
        return message;
      }
      return null;
    });
    return this;
  }

  @override
  ZodResult<String> safeParse(dynamic value) {
    if (value == null || (value is String && value.trim().isEmpty)) {
      if (_isOptional) {
        return const ZodResult.success('');
      }
      final minOrRequiredRule = _rules.isNotEmpty ? _rules.first('') : null;
      return ZodResult.failure(minOrRequiredRule ?? _requiredMessage ?? 'Campo obrigatório');
    }

    var str = value.toString();
    if (_shouldTrim) {
      str = str.trim();
    }
    for (final rule in _rules) {
      final err = rule(str);
      if (err != null) {
        return ZodResult.failure(err);
      }
    }
    return ZodResult.success(str);
  }
}

/// Validador de Números (valores financeiros, horas, taxas) estilo Zod.
class ZodNumber extends ZodType<num> {
  final String? _requiredMessage;
  final List<String? Function(num value)> _rules = [];
  bool _isOptional = false;

  ZodNumber([this._requiredMessage]);

  ZodNumber optional() {
    _isOptional = true;
    return this;
  }

  ZodNumber positive([String? message]) {
    _rules.add((val) {
      if (val <= 0) {
        return message ?? 'O valor deve ser maior que zero';
      }
      return null;
    });
    return this;
  }

  ZodNumber nonNegative([String? message]) {
    _rules.add((val) {
      if (val < 0) {
        return message ?? 'O valor não pode ser negativo';
      }
      return null;
    });
    return this;
  }

  ZodNumber min(num minimum, [String? message]) {
    _rules.add((val) {
      if (val < minimum) {
        return message ?? 'O valor mínimo é $minimum';
      }
      return null;
    });
    return this;
  }

  ZodNumber max(num maximum, [String? message]) {
    _rules.add((val) {
      if (val > maximum) {
        return message ?? 'O valor máximo é $maximum';
      }
      return null;
    });
    return this;
  }

  ZodNumber refine(bool Function(num value) predicate, String message) {
    _rules.add((val) {
      if (!predicate(val)) {
        return message;
      }
      return null;
    });
    return this;
  }

  @override
  ZodResult<num> safeParse(dynamic value) {
    if (value == null) {
      if (_isOptional) return const ZodResult.success(0);
      return ZodResult.failure(_requiredMessage ?? 'Valor obrigatório');
    }

    num? parsed;
    if (value is num) {
      parsed = value;
    } else if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) {
        if (_isOptional) return const ZodResult.success(0);
        return ZodResult.failure(_requiredMessage ?? 'Valor obrigatório');
      }
      parsed = parseMoeda(trimmed);
    }

    if (parsed == null) {
      return ZodResult.failure(_requiredMessage ?? 'Valor numérico inválido');
    }

    for (final rule in _rules) {
      final err = rule(parsed);
      if (err != null) {
        return ZodResult.failure(err);
      }
    }
    return ZodResult.success(parsed);
  }
}

/// Validador genérico customizado para objetos ou tipos arbitrários.
class ZodCustom<T> extends ZodType<T> {
  final bool Function(T? value) _predicate;
  final String _message;
  final bool _isOptional;

  const ZodCustom(this._predicate, this._message, {bool optional = false})
      : _isOptional = optional;

  ZodCustom<T> optional() => ZodCustom<T>(_predicate, _message, optional: true);

  @override
  ZodResult<T> safeParse(dynamic value) {
    if (value == null) {
      if (_isOptional) return const ZodResult.success(null);
      return ZodResult.failure(_message);
    }
    if (value is! T && value != null) {
      return ZodResult.failure(_message);
    }
    final typed = value as T?;
    if (!_predicate(typed)) {
      return ZodResult.failure(_message);
    }
    return ZodResult.success(typed);
  }
}

/// Validação de Schema de Objeto (múltiplos campos).
class ZodSchemaValidationResult {
  final bool isValid;
  final Map<String, String> errors;
  final Map<String, dynamic> data;

  const ZodSchemaValidationResult({
    required this.isValid,
    required this.errors,
    required this.data,
  });

  bool get hasErrors => !isValid;

  String? errorFor(String field) => errors[field];

  String? get firstErrorMessage => errors.values.firstOrNull;
}

class _Refinement {
  final bool Function(Map<String, dynamic> data) predicate;
  final String message;
  final String? path;

  _Refinement({
    required this.predicate,
    required this.message,
    this.path,
  });
}

/// Schema de objeto (formulário) inspirado no Zod (`z.object({...})`).
class ZodSchema {
  final Map<String, ZodType<dynamic>> shape;
  final List<_Refinement> _refinements = [];

  ZodSchema(this.shape);

  /// Adiciona uma validação cruzada entre múltiplos campos (ex: confirmaSenha == senha).
  ZodSchema refine(
    bool Function(Map<String, dynamic> data) predicate, {
    required String message,
    String? path,
  }) {
    _refinements.add(
      _Refinement(
        predicate: predicate,
        message: message,
        path: path,
      ),
    );
    return this;
  }

  ZodSchemaValidationResult safeParse(Map<String, dynamic> data) {
    final errors = <String, String>{};
    final parsedData = <String, dynamic>{};

    shape.forEach((field, validator) {
      final value = data[field];
      final result = validator.safeParse(value);
      if (!result.isSuccess && result.error != null) {
        errors[field] = result.error!;
      } else {
        parsedData[field] = result.data;
      }
    });

    for (final ref in _refinements) {
      if (!ref.predicate(data)) {
        final field = ref.path ?? 'form';
        // Não sobrescreve se já houver erro específico de campo vazio
        errors.putIfAbsent(field, () => ref.message);
      }
    }

    return ZodSchemaValidationResult(
      isValid: errors.isEmpty,
      errors: errors,
      data: parsedData,
    );
  }
}

/// Ponto de entrada fluente estilo Zod do React: `z.string()`, `z.number()`, `z.object({...})`.
// ignore: camel_case_types
class z {
  z._();

  /// Cria um validador de string.
  static ZodString string([String? requiredMessage]) =>
      ZodString(requiredMessage);

  /// Cria um validador numérico (aceita num e formatação de moeda R$).
  static ZodNumber number([String? requiredMessage]) =>
      ZodNumber(requiredMessage);

  /// Cria um validador para tipos arbitrários ou seleções obrigatórias (ex: dropdown de objeto).
  static ZodCustom<T> custom<T>(
    bool Function(T? value) predicate,
    String message,
  ) =>
      ZodCustom<T>(predicate, message);

  /// Cria um validador obrigatório para objetos não-nulos.
  static ZodCustom<T> required<T>(String message) =>
      ZodCustom<T>((val) => val != null, message);

  /// Cria um schema de formulário estruturado.
  static ZodSchema object(Map<String, ZodType<dynamic>> shape) =>
      ZodSchema(shape);
}
