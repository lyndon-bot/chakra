/// Stable snake_case token conversions for canonical enum vocabularies.
library;

/// Converts an enum value to its schema/reference snake_case token.
///
/// The only special case is `MovementPattern.throw_`, whose schema token is
/// `throw` rather than `throw_`.
String enumValueToken(Enum value) {
  final name = value.name;
  if (name == 'throw_') return 'throw';
  return _camelToSnake(name);
}

/// Parses a canonical snake_case [token] into [values], or returns null.
T? parseEnumValueToken<T extends Enum>(List<T> values, String? token) {
  if (token == null) return null;
  for (final value in values) {
    if (enumValueToken(value) == token) return value;
  }
  return null;
}

String _camelToSnake(String value) {
  final buffer = StringBuffer();
  for (var index = 0; index < value.length; index++) {
    final code = value.codeUnitAt(index);
    final isUpper = code >= 65 && code <= 90;
    if (isUpper && index > 0) buffer.write('_');
    buffer.write(value[index].toLowerCase());
  }
  return buffer.toString();
}
