import 'dart:convert';

/// 하루치 감사 기록. 하루에 하나.
class Entry {
  Entry({required this.date, required this.items, required this.verse, this.prayer = ''});
  final String date; // yyyy-MM-dd
  final List<String> items;
  final String verse; // 구절 이름 (예: 시128:3)
  final String prayer;

  DateTime get day => DateTime.parse(date);
  Entry copyWith({String? verse, String? prayer}) => Entry(date: date, items: items, verse: verse ?? this.verse, prayer: prayer ?? this.prayer);

  Map<String, dynamic> toJson() => {'date': date, 'items': items, 'verse': verse, 'prayer': prayer};
  static Entry fromJson(Map<String, dynamic> j) {
    final items = (j['items'] as List).cast<String>(), date = j['date'] as String;
    if (items.length != 3 || dayKey(DateTime.parse(date)) != date) throw const FormatException('잘못된 기록');
    return Entry(date: date, items: items, verse: j['verse'] as String, prayer: j['prayer'] as String? ?? '');
  }
}

String dayKey(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class Journal {
  Journal({Map<String, Entry>? entries, Set<String>? favorites}) : entries = entries ?? {}, favorites = favorites ?? {};
  final Map<String, Entry> entries;
  final Set<String> favorites;

  String encode() => jsonEncode({
    'app': 'gamsa_olim',
    'version': 1,
    'entries': [for (final k in entries.keys.toList()..sort()) entries[k]!.toJson()],
    'favorites': favorites.toList(),
  });

  /// 형식이 틀리면 FormatException. 일부만 읽고 넘어가지 않는다.
  static Journal decode(String s) {
    try {
      final j = jsonDecode(s) as Map<String, dynamic>;
      if (j['app'] != 'gamsa_olim' || j['version'] != 1) throw const FormatException('다른 파일');
      final es = [for (final e in j['entries'] as List) Entry.fromJson(e as Map<String, dynamic>)];
      return Journal(entries: {for (final e in es) e.date: e}, favorites: {...(j['favorites'] as List).cast<String>()});
    } on TypeError {
      throw const FormatException('잘못된 형식');
    }
  }

  /// 백업을 합친다. 같은 날짜가 이미 있으면 지금 기록을 지킨다. 새로 들어온 날의 수를 돌려준다.
  int merge(Journal other) {
    var added = 0;
    for (final e in other.entries.values) {
      if (entries.containsKey(e.date)) continue;
      entries[e.date] = e;
      added++;
    }
    favorites.addAll(other.favorites);
    return added;
  }
}
