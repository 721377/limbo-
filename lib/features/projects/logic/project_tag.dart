final _invalidCharacters = RegExp(r'[^\p{L}\p{N}_-]+', unicode: true);
final _repeatedDashes = RegExp('-{2,}');
final _outerDashes = RegExp(r'^-+|-+$');

/// Turns any text into a tag: `#Cash Desk` becomes `cash-desk`. The result is
/// empty if nothing usable is left.
String normalizeTag(String text) => text
    .trim()
    .toLowerCase()
    .replaceFirst(RegExp('^#+'), '')
    .replaceAll(_invalidCharacters, '-')
    .replaceAll(_repeatedDashes, '-')
    .replaceAll(_outerDashes, '');
