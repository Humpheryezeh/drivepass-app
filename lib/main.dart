import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await MobileAds.instance.initialize();
  } catch (_) {}
  runApp(const DrivePassApp());
}

class DrivePassApp extends StatefulWidget {
  const DrivePassApp({super.key});

  @override
  State<DrivePassApp> createState() => _DrivePassAppState();
}

class _DrivePassAppState extends State<DrivePassApp> {
  ThemeMode _themeMode = ThemeMode.dark;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isDark = prefs.getBool('dark_mode') ?? true;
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

  Question shuffled(Random rng) {
    if (options.isEmpty) return this;
    final safeCorrect = correctIndex.clamp(0, options.length - 1);
    final correctText = options[safeCorrect];
    final nextOptions = List<String>.from(options)..shuffle(rng);
    final nextCorrect = nextOptions.indexOf(correctText);
    return Question(
      id: id,
      region: region,
      category: category,
      question: question,
      options: nextOptions,
      correctIndex: nextCorrect < 0 ? 0 : nextCorrect,
      explanation: explanation,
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
  Map<String, dynamic> _srsData = {};
  int _bestScore = 0;
  int _streakDays = 1;
  int _todayAnswered = 0;
  String? _blitzCompletedDay;
  DateTime? _examDate;
  BannerAd? _bannerAd;
  bool _isBannerLoaded = false;

  static const String _testBannerId = 'ca-app-pub-3940256099942544/6300978111';
  static const String _privacyPolicyUrl = 'https://drivepass.app/privacy';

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

      final rawSrs = prefs.getString('srs_map') ?? '{}';
      Map<String, dynamic> decodedSrs = {};
      try {
        final parsed = json.decode(rawSrs);
        if (parsed is Map<String, dynamic>) {
          decodedSrs = parsed;
        }
      } catch (_) {}

      final examMillis = prefs.getInt('exam_date_$validRegion');
      final answeredToday = prefs.getInt('answered_$todayKey') ?? 0;
      final blitzDay = prefs.getString('blitz_day_$validRegion');

      if (mounted) {
        setState(() {
          _allQuestions = parsedQuestions;
          _selectedRegion = validRegion;
          _bestScore = prefs.getInt('best_score_$validRegion') ?? 0;
          _missedIds = prefs.getStringList('missed_ids') ?? [];
          _streakDays = streak;
          _srsData = decodedSrs;
          _todayAnswered = answeredToday;
          _blitzCompletedDay = blitzDay;
          _examDate = examMillis != null
              ? DateTime.fromMillisecondsSinceEpoch(examMillis)
              : null;
        });
      }
    } catch (_) {}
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
    final examMillis = prefs.getInt('exam_date_$region');
    final blitzDay = prefs.getString('blitz_day_$region');
    if (mounted) {
      setState(() {
        _selectedRegion = region;
        _bestScore = prefs.getInt('best_score_$region') ?? 0;
        _blitzCompletedDay = blitzDay;
        _examDate = examMillis != null
            ? DateTime.fromMillisecondsSinceEpoch(examMillis)
            : null;
      });
    }
  }

  Future<void> _pickExamDate() async {
    final now = DateTime.now();
    final initial = _examDate != null && _examDate!.isAfter(now)
        ? _examDate!
        : now.add(const Duration(days: 14));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        'exam_date_$_selectedRegion',
        picked.millisecondsSinceEpoch,
      );
      if (mounted) {
        setState(() => _examDate = picked);
      }
    }
  }

  bool _isQuestionDue(Question q) {
    final entry = _srsData[q.id];
    if (entry == null || entry is! Map) return true;
    final dueMillis = (entry['due'] as num?)?.toInt() ?? 0;
    return DateTime.now().millisecondsSinceEpoch >= dueMillis;
  }

  int _questionLevel(Question q) {
    final entry = _srsData[q.id];
    if (entry == null || entry is! Map) return 0;
    return (entry['level'] as num?)?.toInt() ?? 0;
  }

  int _passThresholdPct(String region) {
    if (region == 'UK') return 86;
    return 80;
  }

  Future<void> _openQuiz({
    required String modeTitle,
    required List<Question> pool,
    required bool timed,
    bool isBlitz = false,
  }) async {
    if (pool.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All caught up here! Try another mode or topic.'),
        ),
      );
      return;
    }

    final rng = Random();
    final prepared = pool.map((q) => q.shuffled(rng)).toList()..shuffle(rng);

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuizScreen(
          region: _selectedRegion,
          modeTitle: modeTitle,
          questions: prepared,
          timed: timed,
          passThresholdPct: _passThresholdPct(_selectedRegion),
          isBlitz: isBlitz,
        ),
      ),
    );
    _initHome();
  }

  void _openPrivacySheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'DrivePass Privacy Policy',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    '1. Local Study Progress: Quiz scores, streak counts, daily blitz completion, and spaced-repetition mastery levels are stored locally on your device via SharedPreferences.',
                    style: TextStyle(fontSize: 13.5),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '2. Advertising (Google AdMob): DrivePass uses Google Mobile Ads to serve banner, interstitial, and rewarded ads. Google and its ad partners may process device identifiers, IP address, and ad interaction data in accordance with Google policies.',
                    style: TextStyle(fontSize: 13.5),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '3. Independent Study Aid: DrivePass is not affiliated with FMCSA, DMV, DVSA, DriveTest/MTO, or any government licensing agency.',
                    style: TextStyle(fontSize: 13.5),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .primary
                          .withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Hosted Policy URL: $_privacyPolicyUrl',
                            style: TextStyle(
                                fontSize: 12.5, fontWeight: FontWeight.w600),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Copy Policy URL',
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          onPressed: () {
                            Clipboard.setData(
                              const ClipboardData(text: _privacyPolicyUrl),
                            );
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Privacy Policy URL copied.'),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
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
    final dueQuestions = regionQuestions.where(_isQuestionDue).toList();
    final weakQuestions = _allQuestions
        .where((q) => q.region == _selectedRegion && _missedIds.contains(q.id))
        .toList();

    final blitzDoneToday = _blitzCompletedDay == _todayString();
    final blitzQuestions = regionQuestions.take(6).toList();

    final masteredCount =
        regionQuestions.where((q) => _questionLevel(q) >= 2).length;
    final readinessPct = regionQuestions.isEmpty
        ? 0
        : ((masteredCount / regionQuestions.length) * 100).round();

    int daysLeft = 14;
    if (_examDate != null) {
      final diff = _examDate!.difference(DateTime.now()).inDays + 1;
      daysLeft = diff < 1 ? 1 : diff;
    }
    final remainingToMaster = regionQuestions.length - masteredCount;
    final dailyTarget = remainingToMaster <= 0
        ? 6
        : (remainingToMaster / daysLeft).ceil().clamp(6, 25);

    final Map<String, List<Question>> byCategory = {};
    for (final q in regionQuestions) {
      byCategory.putIfAbsent(q.category, () => []).add(q);
    }

    final regionLabel = {
          'US': 'US CDL & Permit (80% Pass)',
          'UK': 'UK DVSA Theory (86% Pass)',
          'CA': 'Canada G1 Knowledge (80% Pass)',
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
            margin: const EdgeInsets.only(right: 4),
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
            tooltip: 'Privacy Policy',
            icon: const Icon(Icons.privacy_tip_outlined),
            onPressed: _openPrivacySheet,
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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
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
                            Expanded(
                              child: Text(regionLabel,
                                  style: const TextStyle(
                                      fontSize: 15.5, fontWeight: FontWeight.bold)),
                            ),
                            Text('$readinessPct% Ready',
                                style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: Theme.of(context).colorScheme.secondary)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: (readinessPct / 100).clamp(0.0, 1.0),
                            minHeight: 10,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Mastered: $masteredCount/${regionQuestions.length} • Best: $_bestScore%',
                              style: const TextStyle(fontSize: 12.5),
                            ),
                            InkWell(
                              onTap: _pickExamDate,
                              child: Row(
                                children: [
                                  Icon(Icons.event_available_rounded,
                                      size: 16,
                                      color: Theme.of(context).colorScheme.primary),
                                  const SizedBox(width: 4),
                                  Text(
                                    _examDate == null
                                        ? 'Set Exam Date'
                                        : '$daysLeft d left',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: Theme.of(context).colorScheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .secondary
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "Today's Goal: $_todayAnswered / $dailyTarget Qs",
                                style: const TextStyle(
                                    fontSize: 12.5, fontWeight: FontWeight.w700),
                              ),
                              Text(
                                _todayAnswered >= dailyTarget
                                    ? 'Goal Hit!'
                                    : 'Keep going',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Theme.of(context).colorScheme.secondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text('Daily Study & Exam Modes',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                _ModeCard(
                  icon: Icons.auto_awesome_rounded,
                  title: 'Due Today (Smart Review)',
                  subtitle: 'Spaced repetition queue scheduled for active recall',
                  badge: '${dueQuestions.length} Due',
                  onTap: () => _openQuiz(
                    modeTitle: 'Due Today',
                    pool: dueQuestions.isNotEmpty
                        ? dueQuestions
                        : regionQuestions,
                    timed: false,
                  ),
                ),
                const SizedBox(height: 10),
                _ModeCard(
                  icon: Icons.bolt_rounded,
                  title: '24h Daily Blitz Challenge',
                  subtitle: blitzDoneToday
                      ? 'Completed for today—resets in 24h (all other modes stay open)'
                      : 'Quick 6-question daily streak booster',
                  badge: blitzDoneToday ? 'Done (24h)' : '6 Qs',
                  onTap: () => _openQuiz(
                    modeTitle: '24h Daily Blitz',
                    pool: blitzQuestions,
                    timed: true,
                    isBlitz: true,
                  ),
                ),
                const SizedBox(height: 10),
                _ModeCard(
                  icon: Icons.timer_rounded,
                  title: 'Timed Mock Exam',
                  subtitle:
                      'Simulate exam conditions (${_passThresholdPct(_selectedRegion)}% target pass mark)',
                  badge: '${regionQuestions.length} Qs',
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
                  subtitle: 'Drill previously missed rules until mastered',
                  badge: '${weakQuestions.length} Left',
                  onTap: () => _openQuiz(
                    modeTitle: 'Weak Spots Review',
                    pool: weakQuestions,
                    timed: false,
                  ),
                ),
                if (byCategory.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  const Text('Topic Mastery (Tap to Drill)',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  ...byCategory.entries.map((entry) {
                    final catName = entry.key;
                    final catQs = entry.value;
                    final catMastered =
                        catQs.where((q) => _questionLevel(q) >= 2).length;
                    final ratio =
                        catQs.isEmpty ? 0.0 : catMastered / catQs.length;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(catName,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w700)),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 7,
                            ),
                          ),
                        ),
                        trailing: Text('$catMastered/${catQs.length}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 12.5)),
                        onTap: () => _openQuiz(
                          modeTitle: catName,
                          pool: catQs,
                          timed: false,
                        ),
                      ),
                    );
                  }),
                ],
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton(
                      onPressed: _openPrivacySheet,
                      child: const Text('Privacy Policy'),
                    ),
                  ],
                ),
                const Text(
                  'Disclaimer: DrivePass is an independent study aid and is not affiliated with FMCSA, DMV, DVSA, DriveTest/MTO, or any government licensing agency.',
                  style: TextStyle(fontSize: 11.5, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          if (_isBannerLoaded && _bannerAd != null)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 4),
                child: SizedBox(
                  width: _bannerAd!.size.width.toDouble(),
                  height: _bannerAd!.size.height.toDouble(),
                  child: AdWidget(ad: _bannerAd!),
                ),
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
  final int passThresholdPct;
  final bool isBlitz;

  const QuizScreen({
    super.key,
    required this.region,
    required this.modeTitle,
    required this.questions,
    required this.timed,
    required this.passThresholdPct,
    this.isBlitz = false,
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
  final List<dynamic> _log = [];

  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;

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

  String _todayString() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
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

    Map<String, dynamic> srsMap = {};
    try {
      final parsed = json.decode(prefs.getString('srs_map') ?? '{}');
      if (parsed is Map<String, dynamic>) srsMap = parsed;
    } catch (_) {}

    final prevEntry = srsMap[q.id];
    final prevLevel =
        (prevEntry is Map) ? ((prevEntry['level'] as num?)?.toInt() ?? 0) : 0;
    final nextLevel = correct ? (prevLevel + 1).clamp(1, 3) : 0;
    final daysUntilNext =
        correct ? (nextLevel == 1 ? 1 : (nextLevel == 2 ? 3 : 7)) : 0;
    final nextDue = DateTime.now()
        .add(Duration(days: daysUntilNext))
        .millisecondsSinceEpoch;

    srsMap[q.id] = {'level': nextLevel, 'due': nextDue};
    await prefs.setString('srs_map', json.encode(srsMap));

    final todayKey = 'answered_${_todayString()}';
    final count = (prefs.getInt(todayKey) ?? 0) + 1;
    await prefs.setInt(todayKey, count);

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
    if (widget.isBlitz && total > 0) {
      await prefs.setString('blitz_day_${widget.region}', _todayString());
    }

    if (_interstitialAd != null && total >= 5) {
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
          passThresholdPct: widget.passThresholdPct,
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
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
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
            IconData? statusIcon;
            Color? statusColor;
            if (_chosen != null) {
              if (i == q.correctIndex) {
                bg = Colors.green.withValues(alpha: 0.22);
                statusIcon = Icons.check_circle_rounded;
                statusColor = Colors.green;
              } else if (i == _chosen) {
                bg = Colors.red.withValues(alpha: 0.22);
                statusIcon = Icons.cancel_rounded;
                statusColor = Colors.red;
              }
            }
            return Card(
              color: bg,
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text(q.options[i]),
                trailing: statusIcon != null
                    ? Icon(statusIcon, color: statusColor)
                    : null,
                onTap: () => _pickOption(i),
              ),
            );
          }),
          if (_chosen != null) ...[
            const SizedBox(height: 10),
            Card(
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Rule Explanation',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 13.5)),
                    const SizedBox(height: 4),
                    Text(q.explanation, style: const TextStyle(fontSize: 13.5)),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: _chosen == null
          ? null
          : Container(
              color: Theme.of(context).scaffoldBackgroundColor,
              padding: EdgeInsets.fromLTRB(
                16,
                10,
                16,
                MediaQuery.of(context).padding.bottom + 24,
              ),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00A86B),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _next,
                  icon: Icon(
                    _index == widget.questions.length - 1
                        ? Icons.flag_rounded
                        : Icons.arrow_forward_rounded,
                    color: Colors.white,
                  ),
                  label: Text(
                    _index == widget.questions.length - 1
                        ? 'Finish & View Score'
                        : 'Next Question',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class ResultsScreen extends StatefulWidget {
  final String modeTitle;
  final int score;
  final int total;
  final int passThresholdPct;
  final List<dynamic> log;
  final RewardedAd? rewardedAd;

  const ResultsScreen({
    super.key,
    required this.modeTitle,
    required this.score,
    required this.total,
    required this.passThresholdPct,
    required this.log,
    this.rewardedAd,
  });

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  bool _bonusTipsUnlocked = false;

  void _unlockBonusTips() {
    if (widget.rewardedAd != null) {
      widget.rewardedAd!.show(
        onUserEarnedReward: (_, __) {
          if (mounted) setState(() => _bonusTipsUnlocked = true);
        },
      );
    } else {
      setState(() => _bonusTipsUnlocked = true);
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
    final passed = pct >= widget.passThresholdPct;

    return Scaffold(
      appBar: AppBar(title: Text('${widget.modeTitle} Results')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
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
                    passed
                        ? 'PASS TARGET MET ($pct% vs ${widget.passThresholdPct}%)'
                        : 'NEEDS REVIEW ($pct% vs ${widget.passThresholdPct}% target)',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text('Score: ${widget.score} / ${widget.total} • Spaced schedule updated'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (!_bonusTipsUnlocked)
            FilledButton.icon(
              onPressed: _unlockBonusTips,
              icon: const Icon(Icons.play_circle_fill_rounded),
              label: const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text('Watch Short Video for Test-Day Memory Coach'),
              ),
            ),
          if (_bonusTipsUnlocked)
            Card(
              color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.12),
              child: const Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'Test-Day Coach: Missed items are queued for immediate review tomorrow, while answered items space out over 1–7 days so you retain rules without cramming.',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                ),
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
                    const SizedBox(height: 6),
                    Text(q.explanation, style: const TextStyle(fontSize: 13)),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
      bottomNavigationBar: Container(
        color: Theme.of(context).scaffoldBackgroundColor,
        padding: EdgeInsets.fromLTRB(
          16,
          10,
          16,
          MediaQuery.of(context).padding.bottom + 24,
        ),
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: OutlinedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Back to Daily Dashboard',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ),
      ),
    );
  }
}
