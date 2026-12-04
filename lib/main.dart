import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await MobileAds.instance.initialize();
  } catch (_) {
    // Ignore AdMob init errors on startup so the app still launches
  }
  runApp(const DrivePassApp());
}

class DrivePassApp extends StatefulWidget {
  const DrivePassApp({super.key});

  @override
  State<DrivePassApp> createState() => _DrivePassAppState();
}

class _DrivePassAppState extends State<DrivePassApp> {
  ThemeMode _themeMode = ThemeMode.light;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isDark = prefs.getBool('dark_mode') ?? false;
      if (mounted) {
        setState(() {
          _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
        });
      }
    } catch (_) {}
  }

  Future<void> _toggleTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final nextDark = _themeMode != ThemeMode.dark;
      await prefs.setBool('dark_mode', nextDark);
      if (mounted) {
        setState(() {
          _themeMode = nextDark ? ThemeMode.dark : ThemeMode.light;
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    const navyPrimary = Color(0xFF0F294A);
    const emeraldAccent = Color(0xFF00A86B);

    return MaterialApp(
      title: 'DrivePass',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: navyPrimary,
          primary: navyPrimary,
          secondary: emeraldAccent,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F7FA),
        cardTheme: CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: emeraldAccent,
          primary: const Color(0xFF38BDF8),
          secondary: emeraldAccent,
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF0B1120),
        cardTheme: CardThemeData(
          elevation: 0,
          color: const Color(0xFF111827),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFF1E293B)),
          ),
        ),
      ),
      home: HomeScreen(
        isDark: _themeMode == ThemeMode.dark,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}

class Question {
  final String id;
  final String region;
  final String category;
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  Question({
    required this.id,
    required this.region,
    required this.category,
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  factory Question.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['options'] as List? ?? const [];
    return Question(
      id: (json['id'] ?? '').toString(),
      region: (json['region'] ?? 'US').toString(),
      category: (json['category'] ?? 'General').toString(),
      question: (json['question'] ?? '').toString(),
      options: rawOptions.map((e) => e.toString()).toList(),
      correctIndex: (json['correctIndex'] as num?)?.toInt() ?? 0,
      explanation: (json['explanation'] ?? '').toString(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback onToggleTheme;

  const HomeScreen({
    super.key,
    required this.isDark,
    required this.onToggleTheme,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedRegion = 'US';
  List<Question> _allQuestions = [];
  List<String> _missedIds = [];
  int _bestScore = 0;
  int _streakDays = 1;
  BannerAd? _bannerAd;
  bool _isBannerLoaded = false;

  // Official Google AdMob Test Banner Unit ID
  static const String _testBannerId = 'ca-app-pub-3940256099942544/6300978111';

  @override
  void initState() {
    super.initState();
    _initHome();
    _loadBannerAd();
  }

  Future<void> _initHome() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawJson = await rootBundle.loadString('assets/questions.json');
      final dynamic decoded = json.decode(rawJson);

      final List<Question> parsedQuestions = [];
      if (decoded is List) {
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            parsedQuestions.add(Question.fromJson(item));
          } else if (item is Map) {
            parsedQuestions.add(
              Question.fromJson(Map<String, dynamic>.from(item)),
            );
          }
        }
      }

      final todayKey = _todayString();
      final lastOpenDay = prefs.getString('last_open_day');
      int streak = prefs.getInt('streak_days') ?? 1;

      if (lastOpenDay == null) {
        streak = 1;
      } else if (lastOpenDay != todayKey) {
        final yesterdayKey = _yesterdayString();
        streak = (lastOpenDay == yesterdayKey) ? streak + 1 : 1;
      }
      await prefs.setString('last_open_day', todayKey);
      await prefs.setInt('streak_days', streak);

      final savedRegion = prefs.getString('selected_region') ?? 'US';
      final validRegion =
          ['US', 'UK', 'CA'].contains(savedRegion) ? savedRegion : 'US';

      if (mounted) {
        setState(() {
          _allQuestions = parsedQuestions;
          _selectedRegion = validRegion;
          _bestScore = prefs.getInt('best_score_$validRegion') ?? 0;
          _missedIds = prefs.getStringList('missed_ids') ?? [];
          _streakDays = streak;
        });
      }
    } catch (_) {
      // Keep safe defaults if loading fails
    }
  }

  String _todayString() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  String _yesterdayString() {
    final y = DateTime.now().subtract(const Duration(days: 1));
    return '${y.year}-${y.month}-${y.day}';
  }

  void _loadBannerAd() {
    try {
      _bannerAd = BannerAd(
        adUnitId: _testBannerId,
        size: AdSize.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (_) {
            if (mounted) setState(() => _isBannerLoaded = true);
          },
          onAdFailedToLoad: (ad, _) {
            ad.dispose();
            if (mounted) {
              setState(() {
                _bannerAd = null;
                _isBannerLoaded = false;
              });
            }
          },
        ),
      )..load();
    } catch (_) {}
  }

  Future<void> _selectRegion(String region) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selected_region', region);
    if (mounted) {
      setState(() {
        _selectedRegion = region;
        _bestScore = prefs.getInt('best_score_$region') ?? 0;
      });
    }
  }

  Future<void> _openQuiz({
    required String modeTitle,
    required List<Question> pool,
    required bool timed,
  }) async {
    if (pool.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No questions available for this mode yet.')),
      );
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuizScreen(
          region: _selectedRegion,
          modeTitle: modeTitle,
          questions: pool,
          timed: timed,
        ),
      ),
    );
    _initHome();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final regionQuestions =
        _allQuestions.where((q) => q.region == _selectedRegion).toList();
    final weakQuestions = _allQuestions
        .where((q) => q.region == _selectedRegion && _missedIds.contains(q.id))
        .toList();

    final regionLabel = {
          'US': 'US CDL & Permit',
          'UK': 'UK DVSA Theory',
          'CA': 'Canada G1 Knowledge',
        }[_selectedRegion] ??
        'US CDL & Permit';

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(Icons.speed_rounded,
                color: Theme.of(context).colorScheme.secondary),
            const SizedBox(width: 8),
            const Text('DrivePass',
                style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.3)),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Icon(Icons.local_fire_department_rounded,
                    size: 16, color: Theme.of(context).colorScheme.secondary),
                const SizedBox(width: 4),
                Text('${_streakDays}d',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              ],
            ),
          ),
          IconButton(
            tooltip: widget.isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
            icon: Icon(widget.isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
            onPressed: widget.onToggleTheme,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text('Target Exam Region',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'US', label: Text('🇺🇸 US CDL')),
                    ButtonSegment(value: 'UK', label: Text('🇬🇧 UK')),
                    ButtonSegment(value: 'CA', label: Text('🇨🇦 Canada')),
                  ],
                  selected: {_selectedRegion},
                  onSelectionChanged: (s) => _selectRegion(s.first),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(regionLabel,
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold)),
                            Text('$_bestScore% Best',
                                style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: Theme.of(context).colorScheme.secondary)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: (_bestScore / 100).clamp(0.0, 1.0),
                            minHeight: 10,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Passing benchmark: 80% • ${regionQuestions.length} questions ready offline',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text('Study Modes',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                _ModeCard(
                  icon: Icons.bolt_rounded,
                  title: 'Quick Practice',
                  subtitle: 'Instant answer feedback & exam rules',
                  badge: '${regionQuestions.length} Qs',
                  onTap: () => _openQuiz(
                    modeTitle: 'Quick Practice',
                    pool: regionQuestions,
                    timed: false,
                  ),
                ),
                const SizedBox(height: 10),
                _ModeCard(
                  icon: Icons.timer_rounded,
                  title: 'Timed Mock Exam',
                  subtitle: 'Simulate test-day pacing under time pressure',
                  badge: 'Timed',
                  onTap: () => _openQuiz(
                    modeTitle: 'Timed Mock Exam',
                    pool: regionQuestions,
                    timed: true,
                  ),
                ),
                const SizedBox(height: 10),
                _ModeCard(
                  icon: Icons.track_changes_rounded,
                  title: 'Weak Spots Review',
                  subtitle: 'Practice only questions you previously missed',
                  badge: '${weakQuestions.length} Left',
                  onTap: () => _openQuiz(
                    modeTitle: 'Weak Spots Review',
                    pool: weakQuestions,
                    timed: false,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Disclaimer: DrivePass is an independent study aid and is not affiliated with FMCSA, DMV, DVSA, or any government licensing body.',
                  style: TextStyle(fontSize: 11.5, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          if (_isBannerLoaded && _bannerAd != null)
            SafeArea(
              top: false,
              child: SizedBox(
                width: _bannerAd!.size.width.toDouble(),
                height: _bannerAd!.size.height.toDouble(),
                child: AdWidget(ad: _bannerAd!),
              ),
            ),
        ],
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String badge;
  final VoidCallback onTap;

  const _ModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
          child: Icon(icon, color: Theme.of(context).colorScheme.primary),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12.5)),
        trailing: Chip(label: Text(badge, style: const TextStyle(fontSize: 12))),
        onTap: onTap,
      ),
    );
  }
}

class QuizScreen extends StatefulWidget {
  final String region;
  final String modeTitle;
  final List<Question> questions;
  final bool timed;

  const QuizScreen({
    super.key,
    required this.region,
    required this.modeTitle,
    required this.questions,
    required this.timed,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  int _index = 0;
  int _score = 0;
  int? _chosen;
  int _secondsLeft = 180;
  Timer? _timer;
  final List> _log = [];

  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;

  // Official Google AdMob Test Unit IDs
  static const String _testInterstitialId = 'ca-app-pub-3940256099942544/1033173712';
  static const String _testRewardedId = 'ca-app-pub-3940256099942544/5224354917';

  @override
  void initState() {
    super.initState();
    if (widget.timed) {
      _secondsLeft = (widget.questions.length * 45).clamp(60, 900);
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return;
        if (_secondsLeft <= 1) {
          t.cancel();
          _finishQuiz();
        } else {
          setState(() => _secondsLeft--);
        }
      });
    }
    _loadAds();
  }

  void _loadAds() {
    InterstitialAd.load(
      adUnitId: _testInterstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitialAd = ad,
        onAdFailedToLoad: (_) => _interstitialAd = null,
      ),
    );
    RewardedAd.load(
      adUnitId: _testRewardedId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) => _rewardedAd = ad,
        onAdFailedToLoad: (_) => _rewardedAd = null,
      ),
    );
  }

  Future<void> _pickOption(int i) async {
    if (_chosen != null) return;
    final Question q = widget.questions[_index];
    final correct = i == q.correctIndex;

    final prefs = await SharedPreferences.getInstance();
    final missed = prefs.getStringList('missed_ids') ?? [];
    if (correct) {
      missed.remove(q.id);
    } else if (!missed.contains(q.id)) {
      missed.add(q.id);
    }
    await prefs.setStringList('missed_ids', missed);

    if (mounted) {
      setState(() {
        _chosen = i;
        if (correct) _score++;
        _log.add({'q': q, 'picked': i, 'correct': correct});
      });
    }
  }

  Future<void> _next() async {
    if (_index < widget.questions.length - 1) {
      setState(() {
        _index++;
        _chosen = null;
      });
    } else {
      await _finishQuiz();
    }
  }

  Future<void> _finishQuiz() async {
    _timer?.cancel();
    final total = widget.questions.length;
    final pct = total == 0 ? 0 : ((_score / total) * 100).round();
    final prefs = await SharedPreferences.getInstance();
    final prev = prefs.getInt('best_score_${widget.region}') ?? 0;
    if (pct > prev) {
      await prefs.setInt('best_score_${widget.region}', pct);
    }

    if (_interstitialAd != null) {
      _interstitialAd!.show();
    }

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ResultsScreen(
          modeTitle: widget.modeTitle,
          score: _score,
          total: total,
          log: _log,
          rewardedAd: _rewardedAd,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _interstitialAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Question q = widget.questions[_index];
    final mins = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final secs = (_secondsLeft % 60).toString().padLeft(2, '0');

    return Scaffold(
      appBar: AppBar(
        title: Text('${_index + 1}/${widget.questions.length} • ${widget.modeTitle}'),
        actions: [
          if (widget.timed)
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Center(
                child: Text('$mins:$secs',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              ),
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Chip(label: Text(q.category)),
            ),
            const SizedBox(height: 12),
            Text(q.question,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 18),
            ...List.generate(q.options.length, (i) {
              Color? bg;
              if (_chosen != null) {
                if (i == q.correctIndex) {
                  bg = Colors.green.withValues(alpha: 0.22);
                } else if (i == _chosen) {
                  bg = Colors.red.withValues(alpha: 0.22);
                }
              }
              return Card(
                color: bg,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  title: Text(q.options[i]),
                  onTap: () => _pickOption(i),
                ),
              );
            }),
            const Spacer(),
            if (_chosen != null)
              FilledButton(
                onPressed: _next,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(_index == widget.questions.length - 1
                      ? 'Finish & View Score'
                      : 'Next Question'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class ResultsScreen extends StatefulWidget {
  final String modeTitle;
  final int score;
  final int total;
  final List> log;
  final RewardedAd? rewardedAd;

  const ResultsScreen({
    super.key,
    required this.modeTitle,
    required this.score,
    required this.total,
    required this.log,
    this.rewardedAd,
  });

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  bool _unlocked = false;

  void _unlock() {
    if (widget.rewardedAd != null) {
      widget.rewardedAd!.show(
        onUserEarnedReward: (_, __) {
          if (mounted) setState(() => _unlocked = true);
        },
      );
    } else {
      setState(() => _unlocked = true);
    }
  }

  @override
  void dispose() {
    widget.rewardedAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pct = widget.total == 0 ? 0 : ((widget.score / widget.total) * 100).round();
    final passed = pct >= 80;

    return Scaffold(
      appBar: AppBar(title: Text('${widget.modeTitle} Results')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(
                    passed ? Icons.verified_rounded : Icons.trending_up_rounded,
                    size: 52,
                    color: passed
                        ? Colors.green
                        : Theme.of(context).colorScheme.secondary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    passed ? 'EXAM READY ($pct%)' : 'KEEP PRACTICING ($pct%)',
                    style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text('Score: ${widget.score} / ${widget.total}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (!_unlocked)
            FilledButton.icon(
              onPressed: _unlock,
              icon: const Icon(Icons.play_circle_fill_rounded),
              label: const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text('Watch Short Video to Unlock Explanations'),
              ),
            ),
          const SizedBox(height: 14),
          ...widget.log.map((item) {
            final Question q = item['q'] as Question;
            final bool ok = item['correct'] as bool;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(ok ? Icons.check_circle : Icons.cancel,
                            color: ok ? Colors.green : Colors.red, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(q.question,
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('Answer: ${q.options[q.correctIndex]}',
                        style: const TextStyle(
                            color: Colors.green, fontWeight: FontWeight.w600)),
                    if (_unlocked) ...[
                      const SizedBox(height: 6),
                      Text(q.explanation, style: const TextStyle(fontSize: 13)),
                    ],
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
