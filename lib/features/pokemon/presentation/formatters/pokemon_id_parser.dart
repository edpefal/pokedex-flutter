final _digits = RegExp(r'^[0-9]+$');
final _leadingZeros = RegExp('^0+');

/// The id in a URL like `/pokemon/25`, or null if [value] is not valid: only
/// digits, greater than 0 and small enough for an `int`.
int? parsePokemonId(String? value) {
  // int.tryParse alone also accepts signs, spaces and hexadecimal.
  if (value == null || !_digits.hasMatch(value)) return null;

  final id = int.tryParse(value);
  if (id == null || id == 0) return null;

  // On the web a number that is too big does not fail: it is rounded.
  return '$id' == value.replaceFirst(_leadingZeros, '') ? id : null;
}
