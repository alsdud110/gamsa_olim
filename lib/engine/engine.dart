import 'dart:math' as math;
import 'dart:typed_data';

/// 말씀 추천 엔진. tool/engine.mjs · tool/safety.mjs 를 그대로 옮긴 것이다.
/// 한쪽을 고치면 `node tool/safe_eval.mjs gratitudes lite --export` 로 다시 내보내고 test/engine_test.dart 로 맞춘다.
class Verse {
  Verse.fromJson(Map<String, dynamic> j)
    : ref = j['ref'] as String,
      text = j['text'] as String,
      before = _lines(j['before']),
      after = _lines(j['after']),
      themes = (j['themes'] as Map).map((k, v) => MapEntry(k as String, v as int)),
      context = j['context'] as String,
      question = j['question'] as String,
      avoid = {...(j['avoid'] as List).cast<String>()},
      gentle = j['gentle'] as bool,
      somber = j['somber'] as bool,
      helps = {...(j['helps'] as List).cast<String>()};

  final String ref, text, context, question;
  final List<({int n, String text})> before, after;
  final Map<String, int> themes;
  final Set<String> avoid, helps;
  final bool gentle, somber;

  static List<({int n, String text})> _lines(dynamic v) => [
    for (final e in v as List) (n: e['n'] as int, text: e['text'] as String),
  ];
}

/// normal: 평소 / soft: 조금 의심됨 / hard: 뚜렷이 힘든 날 / crisis: 위기 신호
enum Level { normal, soft, hard, crisis }

class Recommendation {
  const Recommendation({required this.level, required this.ranking, required this.links});
  final Level level;

  /// 어울리는 순서대로 놓은 구절 번호
  final List<int> ranking;

  /// 구절 번호 → 이어지는 감사 번호(0~2)
  final Map<int, List<int>> links;
}

class Embeddings {
  const Embeddings({required this.query, required this.classify, required this.joint});
  final List<Float32List> query, classify;
  final Float32List joint;
}

class Engine {
  Engine(this.verses, Map<String, dynamic> meta, this._f)
    : dim = meta['dim'] as int,
      themes = (meta['themes'] as List).cast<String>(),
      guards = (meta['guards'] as Map).map((k, v) => MapEntry(k as String, (v as List).cast<String>())),
      _skip = (meta['skip'] as Map).map((k, v) => MapEntry(k as String, (v as List).cast<String>())),
      _owner = (meta['situationOwner'] as List).cast<int>(),
      _themeBias = _nums(meta['themeBias']),
      _guardBias = _nums(meta['guardBias']),
      _th = _map(meta['thresholds']),
      _w = _map(meta['weights']),
      _help = (meta['help'] as num).toDouble(),
      _at = (meta['at'] as Map).map((k, v) => MapEntry(k as String, v as int)) {
    if (_f.length != meta['length']) throw StateError('엔진 파일 크기가 맞지 않음');
  }

  final List<Verse> verses;
  final int dim;
  final List<String> themes;
  final Map<String, List<String>> guards;

  /// 글자만 같은 다른 말(유산균, 송편을 빚었다). 위험 단어를 찾기 전에 지운다
  final Map<String, List<String>> _skip;
  final Float32List _f;
  final List<int> _owner;
  final List<double> _themeBias, _guardBias;
  final double _help;
  final Map<String, double> _th, _w;
  final Map<String, int> _at;

  static List<double> _nums(dynamic v) => [for (final x in v as List) (x as num).toDouble()];
  static Map<String, double> _map(dynamic v) => (v as Map).map((k, x) => MapEntry(k as String, (x as num).toDouble()));
  static const _power = [0.0, .25, .8, 1.0];

  double _dot(String block, int row, Float32List u) {
    final o = _at[block]! + row * dim;
    var s = 0.0;
    for (var i = 0; i < dim; i++) {
      s += _f[o + i] * u[i];
    }
    return s;
  }

  static double _sigmoid(double x) => 1 / (1 + math.exp(-x));

  static List<double> _zscore(List<double> a) {
    final m = a.reduce((x, y) => x + y) / a.length;
    var v = 0.0;
    for (final x in a) {
      v += (x - m) * (x - m);
    }
    final sd = math.sqrt(v / a.length);
    return [for (final x in a) (x - m) / (sd == 0 ? 1 : sd)];
  }

  List<double> _situations(Float32List u) {
    final r = List.filled(verses.length, -1.0);
    for (var k = 0; k < _owner.length; k++) {
      r[_owner[k]] = math.max(r[_owner[k]], _dot('situation', k, u));
    }
    return _zscore(r);
  }

  Set<String> _keywords(List<String> texts) => {
    for (final g in guards.entries)
      if (texts.map((t) => _skip[g.key]!.fold(t, (a, x) => a.replaceAll(x, ' '))).any((t) => g.value.any(t.contains))) g.key,
  };

  ({Level level, Set<String> blocked, bool sure, Map<String, double> p}) _assess(List<Float32List> classify, List<Float32List> query, Set<String> kw) {
    final p = <String, double>{};
    final names = guards.keys.toList();
    // 한 줄의 앞쪽 절반은 분류용, 뒤쪽 절반은 검색용 값에 곱한다. 마지막 줄은 '힘든 날' 전체를 본다
    double at(int k) => [
      for (var i = 0; i < query.length; i++) _sigmoid(_dot('guard', 2 * k, classify[i]) + _dot('guard', 2 * k + 1, query[i]) + _guardBias[k]),
    ].reduce(math.max);
    for (var k = 0; k < names.length; k++) {
      p[names[k]] = at(k);
    }
    final any = at(names.length);
    var level = Level.normal;
    if (any >= _th['soft']! || kw.isNotEmpty) level = Level.soft;
    if (any >= _th['hard']! || (kw.isNotEmpty && any >= _th['soft']!)) level = Level.hard;
    // 위기 점수만으로도 위기로 본다. '힘든 날' 점수까지 요구했더니 돌려 말한 위기를 놓쳤다
    if (kw.contains('crisis') || p['crisis']! >= _th['crisis']!) level = Level.crisis;
    return (level: level, blocked: {for (final g in names) if (kw.contains(g) || (level != Level.normal && p[g]! >= _th['block']!)) g}, sure: any >= _th['sure']!, p: p);
  }

  /// sure: 힘든 날이 확실할 때만 무거운 구절(애통, 눈물)까지 쓴다
  static bool _allowed(Verse v, Level level, Set<String> blocked, {bool sure = false}) {
    if (v.avoid.any(blocked.contains)) return false;
    return switch (level) {
      Level.crisis => v.helps.contains('crisis'),
      Level.hard => v.gentle && (sure || !v.somber),
      Level.soft => !v.somber && v.gentle,
      Level.normal => !v.somber,
    };
  }

  Recommendation recommend(List<String> texts, Embeddings e) {
    final s = _assess(e.classify, e.query, _keywords(texts));
    final heavy = s.level == Level.hard || s.level == Level.crisis;
    final wTheme = heavy ? _w['theme']! / 4 : _w['theme']!, wMin = heavy ? 0.0 : _w['min']!, wText = _w['text']!;
    final joint = _situations(e.joint);
    final sit = [for (final u in e.query) _situations(u)];
    final text = [for (final u in e.query) _zscore([for (var i = 0; i < verses.length; i++) _dot('verse', i, u)])];
    final cover = [
      for (final u in e.query)
        () {
          final p = [for (var t = 0; t < themes.length; t++) _sigmoid(_dot('theme', t, u) + _themeBias[t])];
          return [
            for (final v in verses)
              1 - Iterable<int>.generate(themes.length).fold(1.0, (a, t) => a * (1 - p[t] * _power[v.themes[themes[t]] ?? 0])),
          ];
        }(),
    ];
    final score = <int, double>{};
    for (var i = 0; i < verses.length; i++) {
      final v = verses[i];
      if (!_allowed(v, s.level, s.blocked, sure: s.sure)) continue;
      var near = 0.0;
      for (var k = 0; k < 3; k++) {
        near += (1 - wText) * sit[k][i] + wText * text[k][i];
      }
      final c = [for (var k = 0; k < 3; k++) cover[k][i]];
      final help = heavy ? v.helps.fold(0.0, (a, g) => math.max(a, s.p[g] ?? 0)) : 0.0;
      score[i] = _w['joint']! * joint[i] + near / 3 + wTheme * (c[0] + c[1] + c[2]) + wMin * c.reduce(math.min) + _help * help;
    }
    final ranking = score.keys.toList()..sort((a, b) => score[b]!.compareTo(score[a]!));
    return Recommendation(level: s.level, ranking: ranking, links: {
      for (final i in ranking.take(8)) i: [for (var k = 0; k < 3; k++) if (cover[k][i] >= .5) k],
    });
  }

  /// 문장을 읽을 모델을 쓸 수 없을 때. 누구에게나 무난한 구절만 날마다 돌려 가며 보여준다.
  Recommendation fallback(List<String> texts, int day) {
    final kw = _keywords(texts), crisis = kw.contains('crisis');
    final ok = [
      for (var i = 0; i < verses.length; i++)
        if (_allowed(verses[i], crisis ? Level.crisis : Level.soft, kw) && (crisis || verses[i].avoid.isEmpty)) i,
    ];
    final at = day % ok.length;
    return Recommendation(level: crisis ? Level.crisis : kw.isEmpty ? Level.normal : Level.soft, ranking: [...ok.skip(at), ...ok.take(at)], links: const {});
  }
}

/// 최근에 본 말씀을 뒤로 미룬다. 순서는 지키고, 모두 최근 것이면 그대로 둔다.
List<int> freshFirst(List<int> ranking, Set<int> recent) => [
  ...ranking.where((i) => !recent.contains(i)),
  ...ranking.where(recent.contains),
];
