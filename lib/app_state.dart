import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/journal.dart';
import 'data/storage.dart';
import 'engine/embedder.dart';
import 'engine/engine.dart';

class Found {
  const Found({required this.level, required this.ranking, required this.links, required this.matched});
  final Level level;
  final List<Verse> ranking;
  final Map<String, List<int>> links;

  /// false 면 모델 없이 고른 말씀
  final bool matched;
}

class AppState extends ChangeNotifier {
  AppState._(this.engine, this._journal, this._prefs, this.recovered) : _byRef = {for (final v in engine.verses) v.ref: v};

  final Engine engine;
  final Journal _journal;
  final SharedPreferences _prefs;
  final Map<String, Verse> _byRef;

  /// 저장된 기록을 읽지 못해 새로 시작했는지
  final bool recovered;
  Future<Embedder>? _embedder;

  static Future<AppState> load() async {
    final verses = jsonDecode(await rootBundle.loadString('assets/verses.json'))['verses'] as List;
    final meta = jsonDecode(await rootBundle.loadString('assets/engine.json')) as Map<String, dynamic>;
    final bin = await rootBundle.load('assets/engine.bin');
    final floats = Uint8List.fromList(bin.buffer.asUint8List(bin.offsetInBytes, bin.lengthInBytes)).buffer.asFloat32List();
    final engine = Engine([for (final v in verses) Verse.fromJson(v as Map<String, dynamic>)], meta, floats);
    final prefs = await SharedPreferences.getInstance();
    var journal = Journal(), recovered = false;
    final raw = await readJournal();
    if (raw != null) {
      try {
        journal = Journal.decode(raw);
      } on FormatException catch (e) {
        debugPrint('기록을 읽지 못함: $e');
        await setAsideJournal();
        recovered = true;
      }
    }
    return AppState._(engine, journal, prefs, recovered);
  }

  // 기록
  Entry? entryOn(DateTime d) => _journal.entries[dayKey(d)];
  Entry? get today => entryOn(DateTime.now());
  List<Entry> entriesIn(int year, int month) => _journal.entries.values.where((e) => e.day.year == year && e.day.month == month).toList()..sort((a, b) => b.date.compareTo(a.date));
  int get entryCount => _journal.entries.length;
  Verse? verse(String ref) => _byRef[ref];

  // 저장은 한 번에 하나씩, 부른 순서대로
  Future<void> _saving = Future.value();
  Future<void> _save() {
    notifyListeners();
    final s = _journal.encode();
    return _saving = _saving.catchError((_) {}).then((_) => writeJournal(s));
  }

  Future<void> put(Entry e) {
    _journal.entries[e.date] = e;
    return _save();
  }

  Future<void> remove(Entry e) {
    _journal.entries.remove(e.date);
    return _save();
  }

  // 즐겨찾기
  List<Verse> get favorites => [for (final r in _journal.favorites.toList().reversed) ?_byRef[r]];
  bool isFavorite(String ref) => _journal.favorites.contains(ref);
  Future<void> toggleFavorite(String ref) {
    if (!_journal.favorites.remove(ref)) _journal.favorites.add(ref);
    return _save();
  }

  // 백업
  String exportJson() => _journal.encode();
  Future<int> importJson(String s) async {
    final n = _journal.merge(Journal.decode(s));
    await _save();
    return n;
  }

  // 말씀 찾기
  /// 처음 한 번은 모델을 여느라 오래 걸린다. 앱을 켤 때 미리 불러 둔다.
  Future<Embedder> warmUp() {
    final f = _embedder ??= createEmbedder();
    f.ignore();
    return f;
  }

  Future<Found> find(List<String> items) async {
    final now = DateTime.now(), today = dayKey(now), since = dayKey(now.subtract(const Duration(days: 14)));
    final recentRefs = {for (final e in _journal.entries.values) if (e.date.compareTo(since) >= 0 && e.date != today) e.verse};
    final recent = {for (var i = 0; i < engine.verses.length; i++) if (recentRefs.contains(engine.verses[i].ref)) i};
    Recommendation r;
    var matched = true;
    try {
      r = engine.recommend(items, await (await warmUp()).embed(items));
    } catch (e) {
      debugPrint('모델을 쓰지 못함: $e');
      _embedder = null; // 다음번에 다시 시도한다
      matched = false;
      r = engine.fallback(items, DateTime.utc(now.year, now.month, now.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay);
    }
    final order = freshFirst(r.ranking.take(8).toList(), recent);
    return Found(level: r.level, ranking: [for (final i in order) engine.verses[i]], links: {for (final e in r.links.entries) engine.verses[e.key].ref: e.value}, matched: matched);
  }

  // 설정
  bool get onboarded => _prefs.getBool('onboarded') ?? false;
  Future<void> finishOnboarding() async {
    await _prefs.setBool('onboarded', true);
    notifyListeners();
  }

  /// 알림 시각(자정부터 분). null 이면 꺼짐
  int? get reminder => _prefs.getInt('reminder');
  Future<void> setReminder(int? minutes) async {
    minutes == null ? await _prefs.remove('reminder') : await _prefs.setInt('reminder', minutes);
    notifyListeners();
  }

  // 쓰던 글은 앱을 닫아도 남는다
  List<String> get draft {
    final d = _prefs.getStringList('draft');
    return _prefs.getString('draftDay') == dayKey(DateTime.now()) && d?.length == 3 ? d! : ['', '', ''];
  }

  Future<void> saveDraft(List<String> d) async {
    await _prefs.setString('draftDay', dayKey(DateTime.now()));
    await _prefs.setStringList('draft', d);
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);
  static AppState of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
  static AppState read(BuildContext c) => c.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
