/// Reads the root dictionary of an XML property list (Info.plist or an
/// entitlements file): `String`, `bool`, `num`, `List` and `Map` values.
/// Returns null if the text is not an XML property list with a dictionary.
Map<String, Object?>? parsePlist(String text) {
  // CDATA sections become escaped text, so that the tags they may contain
  // are not read as tags.
  final xml = text
      .replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '')
      .replaceAllMapped(
        RegExp(r'<!\[CDATA\[(.*?)\]\]>', dotAll: true),
        (m) => m
            .group(1)!
            .replaceAll('&', '&amp;')
            .replaceAll('<', '&lt;')
            .replaceAll('>', '&gt;'),
      );
  final tokens = _tokens(xml);
  final start = tokens.indexWhere((t) => t.name == 'dict');
  if (start < 0) return null;
  final reader = _Reader(tokens, start);
  try {
    final value = reader.value();
    return value is Map<String, Object?> ? value : null;
  } on FormatException {
    return null;
  }
}

/// Whether [value] is set: true, or a non-empty string, array or dictionary.
bool isSet(Object? value) => switch (value) {
  null || false => false,
  String s => s.trim().isNotEmpty,
  List<Object?> l => l.isNotEmpty,
  Map<String, Object?> m => m.isNotEmpty,
  _ => true,
};

final class _Token {
  const _Token(
    this.name, {
    this.closing = false,
    this.empty = false,
    this.text = '',
  });

  final String name;
  final bool closing;
  final bool empty;

  /// The text up to the next tag, for an opening tag.
  final String text;
}

List<_Token> _tokens(String xml) {
  final tags = RegExp(r'<(/?)([A-Za-z]+)[^>]*?(/?)>').allMatches(xml).toList();
  return [
    for (final (i, m) in tags.indexed)
      _Token(
        m.group(2)!,
        closing: m.group(1) == '/',
        empty: m.group(3) == '/',
        text: m.group(1) == '/' || m.group(3) == '/'
            ? ''
            : xml.substring(
                m.end,
                i + 1 < tags.length ? tags[i + 1].start : xml.length,
              ),
      ),
  ];
}

final class _Reader {
  _Reader(this.tokens, this.index);

  final List<_Token> tokens;
  int index;
  int _depth = 0;

  _Token _next() {
    if (index >= tokens.length) throw const FormatException('end of plist');
    return tokens[index++];
  }

  void _close(String name) {
    final t = _next();
    if (!t.closing || t.name != name) {
      throw FormatException('expected </$name>');
    }
  }

  Object? value() {
    // Real plists nest a few levels; far deeper would overflow the stack.
    if (++_depth > 100) throw const FormatException('nested too deeply');
    try {
      return _value();
    } finally {
      _depth--;
    }
  }

  Object? _value() {
    final t = _next();
    if (t.closing) throw FormatException('unexpected </${t.name}>');
    switch (t.name) {
      case 'true' || 'false':
        if (!t.empty) _close(t.name);
        return t.name == 'true';
      case 'dict':
        final map = <String, Object?>{};
        if (t.empty) return map;
        while (index < tokens.length &&
            !(tokens[index].closing && tokens[index].name == 'dict')) {
          final key = _next();
          if (key.name != 'key' || key.closing) {
            throw const FormatException('expected <key>');
          }
          final name = key.empty ? '' : _unescape(key.text.trim());
          if (!key.empty) _close('key');
          map[name] = value();
        }
        _close('dict');
        return map;
      case 'array':
        final list = <Object?>[];
        if (t.empty) return list;
        while (index < tokens.length &&
            !(tokens[index].closing && tokens[index].name == 'array')) {
          list.add(value());
        }
        _close('array');
        return list;
      case 'integer' || 'real':
        if (t.empty) return 0;
        _close(t.name);
        return num.tryParse(t.text.trim()) ?? 0;
      default:
        // string, date, data and anything else: the text.
        if (t.empty) return '';
        _close(t.name);
        return _unescape(t.text);
    }
  }
}

String _unescape(String text) => text
    .replaceAllMapped(RegExp(r'&#(x[0-9A-Fa-f]+|[0-9]+);'), (m) {
      final code = m.group(1)!.startsWith('x')
          ? int.tryParse(m.group(1)!.substring(1), radix: 16)
          : int.tryParse(m.group(1)!);
      // Not a character: keep the text as written.
      return code == null || code > 0x10FFFF
          ? m.group(0)!
          : String.fromCharCode(code);
    })
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&apos;', "'")
    .replaceAll('&amp;', '&');
