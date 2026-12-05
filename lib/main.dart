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

  Future<void> _setDarkMode(bool isDark) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('dark_mode', isDark);
      if (mounted) {
        setState(() {
          _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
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
          color: Colors.white,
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
      home: MainShell(
        isDark: _themeMode == ThemeMode.dark,
        onSetDarkMode: _setDarkMode,
      ),
    );
  }
}

class Question {
  final String id;
  final String region;
  final String category;
  final String trapType;
  final bool isTrap;
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  Question({
    required this.id,
    required this.region,
    required this.category,
    required this.trapType,
    required this.isTrap,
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
      trapType: (json['trapType'] ?? 'Safety & Procedures').toString(),
      isTrap: json['isTrap'] == true,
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
      trapType: trapType,
      isTrap: isTrap,
      question: question,
      options: nextOptions,
      correctIndex: nextCorrect < 0 ? 0 : nextCorrect,
      explanation: explanation,
    );
  }
}

class RoadSignItem {
  final String id;
  final String region;
  final String type; // Warning, Prohibitory, Instruction
  final String shape; // triangle, red_circle, blue_circle, octagon, diamond, pentagon
  final String symbol;
  final String title;
  final String meaning;

  const RoadSignItem({
    required this.id,
    required this.region,
    required this.type,
    required this.shape,
    required this.symbol,
    required this.title,
    required this.meaning,
  });
}

const List<RoadSignItem> kRoadSigns = [
  // US Signs
  RoadSignItem(
    id: 'us_s1',
    region: 'US',
    type: 'Prohibitory',
    shape: 'octagon',
    symbol: 'STOP',
    title: 'Stop Sign',
    meaning: 'Come to a complete stop behind the stop line or crosswalk; yield to all cross traffic and pedestrians.',
  ),
  RoadSignItem(
    id: 'us_s2',
    region: 'US',
    type: 'Warning',
    shape: 'diamond',
    symbol: '7%',
    title: 'Steep Downgrade Ahead',
    meaning: 'Shift to a lower gear before descending and use controlled snub braking to prevent brake fade.',
  ),
  RoadSignItem(
    id: 'us_s3',
    region: 'US',
    type: 'Warning',
    shape: 'diamond',
    symbol: '13\'6"',
    title: 'Low Clearance Ahead',
    meaning: 'Bridge or overhead structure height limit. Never attempt to pass if your commercial vehicle exceeds posted height.',
  ),
  RoadSignItem(
    id: 'us_s4',
    region: 'US',
    type: 'Instruction',
    shape: 'blue_circle',
    symbol: 'WEIGH',
    title: 'Weigh Station / Inspection',
    meaning: 'All commercial motor vehicles must enter open weigh stations for weight and safety compliance checks.',
  ),
  // UK Signs
  RoadSignItem(
    id: 'uk_s1',
    region: 'UK',
    type: 'Prohibitory',
    shape: 'red_circle',
    symbol: '',
    title: 'No Vehicles Permitted',
    meaning: 'A blank white circle with a red border prohibits all vehicles from entering.',
  ),
  RoadSignItem(
    id: 'uk_s2',
    region: 'UK',
    type: 'Prohibitory',
    shape: 'red_circle',
    symbol: '60',
    title: 'Maximum Speed Limit (60 mph)',
    meaning: 'Do not exceed 60 mph. Circular signs with red borders give mandatory prohibitory orders.',
  ),
  RoadSignItem(
    id: 'uk_s3',
    region: 'UK',
    type: 'Warning',
    shape: 'triangle',
    symbol: '!',
    title: 'Hazard Warning Ahead',
    meaning: 'Red-bordered triangular signs warn of road hazards ahead—slow down and scan early.',
  ),
  RoadSignItem(
    id: 'uk_s4',
    region: 'UK',
    type: 'Instruction',
    shape: 'blue_circle',
    symbol: '->|',
    title: 'Keep Left (Mandatory)',
    meaning: 'Blue circular signs give positive mandatory instructions—pass on the left side.',
  ),
  // Canada Signs
  RoadSignItem(
    id: 'ca_s1',
    region: 'CA',
    type: 'Warning',
    shape: 'pentagon',
    symbol: 'SCH',
    title: 'School Zone / Crossing',
    meaning: 'Five-sided pentagonal sign warning of school zone or crossing ahead. Watch for children and crossing guards.',
  ),
  RoadSignItem(
    id: 'ca_s2',
    region: 'CA',
    type: 'Prohibitory',
    shape: 'red_circle',
    symbol: 'NO',
    title: 'Do Not Enter / Prohibited',
    meaning: 'Red circle with slash indicates an action or entry that is legally prohibited.',
  ),
  RoadSignItem(
    id: 'ca_s3',
    region: 'CA',
    type: 'Instruction',
    shape: 'diamond',
    symbol: 'HOV',
    title: 'Reserved HOV / Bus Lane',
    meaning: 'White diamond indicates a lane reserved for buses, bicycles, or high-occupancy vehicles as posted.',
  ),
  RoadSignItem(
    id: 'ca_s4',
    region: 'CA',
    type: 'Prohibitory',
    shape: 'octagon',
    symbol: 'STOP',
    title: 'All-Way / Four-Way Stop',
    meaning: 'Come to a full stop. First vehicle to stop goes first; if simultaneous, yield to the vehicle on your right.',
  ),
];

class MainShell extends StatefulWidget {
  final bool isDark;
  final Future<void> Function(bool) onSetDarkMode;

  const MainShell({
    super.key,
    required this.isDark,
    required this.onSetDarkMode,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tabIndex = 0;
  String _selectedRegion = 'US';
  List<Question> _allQuestions = [];
  List<String> _missedIds = [];
  List<String> _bookmarkedIds = [];
  Map<String, int> _mistakeStreakMap = {};
  Map<String, dynamic> _srsData = {};
  List> _examHistory = [];
  int _masteryRequired = 2; // 1, 2, or 3 consecutive correct answers to clear mistake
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
    _loadAllState();
    _loadBannerAd();
  }

  Future<void> _loadAllState() async {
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

      Map<String, dynamic> decodedSrs = {};
      try {
        final parsed = json.decode(prefs.getString('srs_map') ?? '{}');
        if (parsed is Map<String, dynamic>) decodedSrs = parsed;
      } catch (_) {}

      Map<String, int> decodedMistakeStreaks = {};
      try {
        final parsed = json.decode(prefs.getString('mistake_streaks') ?? '{}');
        if (parsed is Map) {
          parsed.forEach((k, v) {
            decodedMistakeStreaks[k.toString()] = (v as num?)?.toInt() ?? 0;
          });
        }
      } catch (_) {}

      List> decodedHistory = [];
      try {
        final parsed = json.decode(prefs.getString('exam_history') ?? '[]');
        if (parsed is List) {
          for (final item in parsed) {
            if (item is Map) {
              decodedHistory.add(Map<String, dynamic>.from(item));
            }
          }
        }
      } catch (_) {}

      final examMillis = prefs.getInt('exam_date_$validRegion');
      final answeredToday = prefs.getInt('answered_$todayKey') ?? 0;
      final blitzDay = prefs.getString('blitz_day_$validRegion');
      final masteryReq = (prefs.getInt('mastery_required') ?? 2).clamp(1, 3);
      final tourSeen = prefs.getBool('onboarding_seen') ?? false;

      if (mounted) {
        setState(() {
          _allQuestions = parsedQuestions;
          _selectedRegion = validRegion;
          _missedIds = prefs.getStringList('missed_ids') ?? [];
          _bookmarkedIds = prefs.getStringList('bookmarked_ids') ?? [];
          _mistakeStreakMap = decodedMistakeStreaks;
          _srsData = decodedSrs;
          _examHistory = decodedHistory;
          _masteryRequired = masteryReq;
          _streakDays = streak;
          _todayAnswered = answeredToday;
          _blitzCompletedDay = blitzDay;
          _examDate = examMillis != null
              ? DateTime.fromMillisecondsSinceEpoch(examMillis)
              : null;
        });

        if (!tourSeen) {
          await prefs.setBool('onboarding_seen', true);
          if (mounted) _showHowToUseDialog();
        }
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
        _blitzCompletedDay = blitzDay;
        _examDate = examMillis != null
            ? DateTime.fromMillisecondsSinceEpoch(examMillis)
            : null;
      });
    }
  }

  Future<void> _setMasteryRequired(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('mastery_required', value);
    if (mounted) setState(() => _masteryRequired = value);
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
      if (mounted) setState(() => _examDate = picked);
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

  int _passThresholdPct(String region) => region == 'UK' ? 86 : 80;

  String _regionFlag(String region) {
    switch (region) {
      case 'UK':
        return '🇬🇧';
      case 'CA':
        return '🇨🇦';
      default:
        return '🇺🇸';
    }
  }

  String _regionTitle(String region) {
    switch (region) {
      case 'UK':
        return 'UK DVSA Theory';
      case 'CA':
        return 'Canada G1 Knowledge';
      default:
        return 'US CDL & Permit';
    }
  }

  Future<void> _openQuiz({
    required String modeTitle,
    required List<Question> pool,
    required bool timed,
    bool isMockExam = false,
    bool isBlitz = false,
  }) async {
    if (pool.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No questions in this filter yet—try another mode!'),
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
          isMockExam: isMockExam,
          isBlitz: isBlitz,
          masteryRequired: _masteryRequired,
        ),
      ),
    );
    _loadAllState();
  }

  void _openTrafficSigns() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TrafficSignsScreen(initialRegion: _selectedRegion),
      ),
    );
  }

  void _openExamInfo() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExamInfoScreen(initialRegion: _selectedRegion),
      ),
    );
  }

  void _showHowToUseDialog() {
    int page = 0;
    final steps = [
      (
        '1. Pick Your Target Exam Region',
        'Switch anytime between US CDL & Permit (80% pass), UK DVSA Theory (86% pass), and Canada G1 Knowledge (80% pass).'
      ),
      (
        '2. Watch Out for Trap Questions',
        'Questions tagged TRAP test numbers, distances, and right-of-way exceptions that cause the most exam failures.'
      ),
      (
        '3. Master Mistakes in Review',
        'Missed questions stay in your Review tab until you answer them right 1x, 2x, or 3x in a row (configurable in Settings).'
      ),
      (
        '4. Simulate Real Test Day',
        'Run Timed Mock Exams, drill Road Signs, and keep your daily streak alive with Due Today smart reviews.'
      ),
    ];

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text('How to Use (${page + 1}/${steps.length})'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    steps[page].$1,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 15.5),
                  ),
                  const SizedBox(height: 8),
                  Text(steps[page].$2, style: const TextStyle(fontSize: 14)),
                ],
              ),
              actions: [
                if (page > 0)
                  TextButton(
                    onPressed: () => setDialogState(() => page--),
                    child: const Text('Back'),
                  ),
                FilledButton(
                  onPressed: () {
                    if (page < steps.length - 1) {
                      setDialogState(() => page++);
                    } else {
                      Navigator.pop(ctx);
                    }
                  },
                  child: Text(
                      page == steps.length - 1 ? 'Get Started' : 'Next'),
                ),
              ],
            );
          },
        );
      },
    );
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
                    'DrivePass Privacy Policy & Disclaimer',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    '1. Local Study Progress: Quiz scores, streak counts, bookmarked items, and spaced-repetition mastery levels are stored locally on your device via SharedPreferences.',
                    style: TextStyle(fontSize: 13.5),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '2. Advertising (Google AdMob): DrivePass uses Google Mobile Ads to serve banner, interstitial, and rewarded ads. Google and its ad partners may process device identifiers, IP address, and ad interaction data under Google policies.',
                    style: TextStyle(fontSize: 13.5),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '3. Official Sources & Non-Affiliation: Content is compiled for exam preparation reference based on FMCSA CDL manuals (US), GOV.UK / DVSA Highway Code (UK), and MTO / DriveTest handbooks (Canada). DrivePass is an independent study aid and is not affiliated with any government agency.',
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
    final weakQuestions = regionQuestions
        .where((q) => _missedIds.contains(q.id))
        .toList();
    final bookmarkedQuestions = regionQuestions
        .where((q) => _bookmarkedIds.contains(q.id))
        .toList();
    final trapQuestions = regionQuestions.where((q) => q.isTrap).toList();

    final pages = [
      _buildMockExamTab(
        regionQuestions: regionQuestions,
        weakQuestions: weakQuestions,
      ),
      _buildPracticeTab(
        regionQuestions: regionQuestions,
        dueQuestions: dueQuestions,
        trapQuestions: trapQuestions,
        bookmarkedQuestions: bookmarkedQuestions,
      ),
      ReviewTab(
        region: _selectedRegion,
        regionQuestions: regionQuestions,
        weakQuestions: weakQuestions,
        mistakeStreakMap: _mistakeStreakMap,
        masteryRequired: _masteryRequired,
        onStartPractice: (subset, title) => _openQuiz(
          modeTitle: title,
          pool: subset,
          timed: false,
        ),
      ),
      _buildSettingsTab(),
    ];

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
          PopupMenuButton<String>(
            tooltip: 'Switch Region',
            initialValue: _selectedRegion,
            onSelected: _selectRegion,
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                children: [
                  Text(_regionFlag(_selectedRegion),
                      style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 4),
                  Text(_selectedRegion,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 12.5)),
                  const Icon(Icons.arrow_drop_down, size: 18),
                ],
              ),
            ),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'US', child: Text('🇺🇸 US CDL & Permit')),
              PopupMenuItem(value: 'UK', child: Text('🇬🇧 UK DVSA Theory')),
              PopupMenuItem(value: 'CA', child: Text('🇨🇦 Canada G1')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(child: pages[_tabIndex]),
          if (_isBannerLoaded && _bannerAd != null)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 2),
              child: SizedBox(
                width: _bannerAd!.size.width.toDouble(),
                height: _bannerAd!.size.height.toDouble(),
                child: AdWidget(ad: _bannerAd!),
              ),
            ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.assignment_turned_in_outlined),
            selectedIcon: Icon(Icons.assignment_turned_in_rounded),
            label: 'Mock Exam',
          ),
          const NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school_rounded),
            label: 'Practice',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: weakQuestions.isNotEmpty,
              label: Text('${weakQuestions.length}'),
              child: const Icon(Icons.fact_check_outlined),
            ),
            selectedIcon: const Icon(Icons.fact_check_rounded),
            label: 'Review',
          ),
          const NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  Widget _buildMockExamTab({
    required List<Question> regionQuestions,
    required List<Question> weakQuestions,
  }) {
    final passPct = _passThresholdPct(_selectedRegion);
    final regionHistory = _examHistory
        .where((h) => h['region'] == _selectedRegion)
        .toList();
    final blitzDoneToday = _blitzCompletedDay == _todayString();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0F294A), Color(0xFF164E63)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'OFFICIAL SIMULATION • ${_regionTitle(_selectedRegion).toUpperCase()}',
                style: const TextStyle(
                  color: Color(0xFF7DD3FC),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Ready to Pass?',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Complete the ${regionQuestions.length}-question timed mock exam. Target pass mark: $passPct%.',
                style: const TextStyle(color: Colors.white70, fontSize: 13.5),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF0F294A),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
                ),
                onPressed: () => _openQuiz(
                  modeTitle: 'Mock Exam',
                  pool: regionQuestions,
                  timed: true,
                  isMockExam: true,
                ),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text(
                  'Start Mock Exam',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text('Quick Actions',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.28,
          children: [
            _QuickActionTile(
              icon: Icons.traffic_rounded,
              iconColor: Colors.amber,
              title: 'Traffic Signs',
              subtitle: 'Road signs, shapes & signals guide',
              onTap: _openTrafficSigns,
            ),
            _QuickActionTile(
              icon: Icons.fact_check_rounded,
              iconColor: Colors.redAccent,
              title: 'Error Review',
              subtitle: weakQuestions.isEmpty
                  ? '0 mistakes—all clear!'
                  : '${weakQuestions.length} wrong answers to fix',
              onTap: () => setState(() => _tabIndex = 2),
            ),
            _QuickActionTile(
              icon: Icons.bolt_rounded,
              iconColor: const Color(0xFF00A86B),
              title: '24h Daily Blitz',
              subtitle: blitzDoneToday
                  ? 'Done today • resets in 24h'
                  : 'Quick 6-question timed sprint',
              onTap: () => _openQuiz(
                modeTitle: '24h Daily Blitz',
                pool: regionQuestions.take(6).toList(),
                timed: true,
                isBlitz: true,
              ),
            ),
            _QuickActionTile(
              icon: Icons.assignment_rounded,
              iconColor: const Color(0xFF38BDF8),
              title: 'Exam Info',
              subtitle: 'Test rules, pass mark & booking steps',
              onTap: _openExamInfo,
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Recent Mock Results',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            InkWell(
              onTap: _pickExamDate,
              child: Text(
                _examDate == null
                    ? 'Set Exam Date'
                    : 'Exam in ${(_examDate!.difference(DateTime.now()).inDays + 1).clamp(1, 365)}d',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (regionHistory.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'No mock exam history yet for this region. Start your first mock exam above!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5),
              ),
            ),
          )
        else
          ...regionHistory.take(5).map((entry) {
            final score = (entry['score'] as num?)?.toInt() ?? 0;
            final total = (entry['total'] as num?)?.toInt() ?? 1;
            final pct = (entry['pct'] as num?)?.toInt() ?? 0;
            final passed = entry['passed'] == true;
            final dateStr = (entry['date'] ?? '').toString();
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: (passed ? Colors.green : Colors.red)
                      .withValues(alpha: 0.16),
                  child: Icon(
                    passed ? Icons.verified_rounded : Icons.close_rounded,
                    color: passed ? Colors.green : Colors.red,
                  ),
                ),
                title: Text(
                  '${passed ? "PASSED" : "FAILED"} • $pct% ($score/$total)',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('Completed on $dateStr'),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildPracticeTab({
    required List<Question> regionQuestions,
    required List<Question> dueQuestions,
    required List<Question> trapQuestions,
    required List<Question> bookmarkedQuestions,
  }) {
    final masteredCount =
        regionQuestions.where((q) => _questionLevel(q) >= 2).length;
    final readinessPct = regionQuestions.isEmpty
        ? 0
        : ((masteredCount / regionQuestions.length) * 100).round();

    final Map<String, List<Question>> byCategory = {};
    final Map<String, List<Question>> byTrapType = {};
    for (final q in regionQuestions) {
      byCategory.putIfAbsent(q.category, () => []).add(q);
      if (q.isTrap) {
        byTrapType.putIfAbsent(q.trapType, () => []).add(q);
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'LEARNING PROGRESS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${_regionTitle(_selectedRegion)} Progress',
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                    ),
                    Text(
                      '$readinessPct%',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                    ),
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
                const SizedBox(height: 8),
                Text(
                  '$masteredCount / ${regionQuestions.length} mastered • $_todayAnswered answered today',
                  style: const TextStyle(fontSize: 12.5),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor:
                  Theme.of(context).colorScheme.secondary.withValues(alpha: 0.16),
              child: Icon(Icons.auto_awesome_rounded,
                  color: Theme.of(context).colorScheme.secondary),
            ),
            title: const Text('Due Today (Smart Review)',
                style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Spaced repetition active-recall queue'),
            trailing: Chip(label: Text('${dueQuestions.length} Due')),
            onTap: () => _openQuiz(
              modeTitle: 'Due Today',
              pool: dueQuestions.isNotEmpty ? dueQuestions : regionQuestions,
              timed: false,
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text('Practice by Category',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        ...byCategory.entries.map((entry) {
          final catName = entry.key;
          final catQs = entry.value;
          final catMastered =
              catQs.where((q) => _questionLevel(q) >= 2).length;
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Icon(Icons.menu_book_rounded,
                  color: Theme.of(context).colorScheme.primary),
              title: Text(catName,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: catQs.isEmpty ? 0 : catMastered / catQs.length,
                    minHeight: 6,
                  ),
                ),
              ),
              trailing: Text('$catMastered/${catQs.length}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              onTap: () => _openQuiz(
                modeTitle: catName,
                pool: catQs,
                timed: false,
              ),
            ),
          );
        }),
        const SizedBox(height: 16),
        Row(
          children: [
            const Icon(Icons.warning_amber_rounded,
                color: Colors.amber, size: 20),
            const SizedBox(width: 6),
            Text(
              'Trap Question Training (${trapQuestions.length} Qs)',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.5,
          children: byTrapType.entries.map((entry) {
            return Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _openQuiz(
                  modeTitle: entry.key,
                  pool: entry.value,
                  timed: false,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        entry.key.contains('Numbers')
                            ? Icons.pin_rounded
                            : Icons.visibility_rounded,
                        color: Colors.amber,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        entry.key,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                      const SizedBox(height: 2),
                      Text('${entry.value.length} trap Qs',
                          style: const TextStyle(fontSize: 11.5)),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.star_rounded, color: Colors.amber),
            title: const Text('Bookmarked Questions',
                style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('${bookmarkedQuestions.length} saved questions'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _openQuiz(
              modeTitle: 'Bookmarked Questions',
              pool: bookmarkedQuestions,
              timed: false,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        const Text('Exam Region',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'US', label: Text('🇺🇸 US CDL')),
            ButtonSegment(value: 'UK', label: Text('🇬🇧 UK DVSA')),
            ButtonSegment(value: 'CA', label: Text('🇨🇦 Canada G1')),
          ],
          selected: {_selectedRegion},
          onSelectionChanged: (s) => _selectRegion(s.first),
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                secondary: Icon(widget.isDark
                    ? Icons.dark_mode_rounded
                    : Icons.light_mode_rounded),
                title: const Text('Dark Mode ("Road-Glow")',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                value: widget.isDark,
                onChanged: widget.onSetDarkMode,
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.repeat_one_rounded),
                title: const Text('Wrong Practice Mastery',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Correct answers needed to clear a mistake'),
                trailing: DropdownButton<int>(
                  value: _masteryRequired,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('1 time')),
                    DropdownMenuItem(value: 2, child: Text('2 times')),
                    DropdownMenuItem(value: 3, child: Text('3 times')),
                  ],
                  onChanged: (v) {
                    if (v != null) _setMasteryRequired(v);
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.help_outline_rounded),
                title: const Text('How to Use DrivePass',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                trailing: const Icon(Icons.chevron_right),
                onTap: _showHowToUseDialog,
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.assignment_outlined),
                title: const Text('License Exam Process & Info',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openExamInfo,
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.privacy_tip_outlined),
                title: const Text('Privacy Policy & Data Sources',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openPrivacySheet,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Data Sources & Disclaimer',
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                SizedBox(height: 6),
                Text(
                  '• US: FMCSA Commercial Driver\'s License Manual\n'
                  '• UK: GOV.UK / DVSA Official Highway Code\n'
                  '• Canada: MTO / DriveTest Driver\'s Handbook\n\n'
                  'DrivePass is an independently developed study aid and is not affiliated with FMCSA, DMV, DVSA, MTO, or any government licensing body.',
                  style: TextStyle(fontSize: 12.5, height: 1.4),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(height: 10),
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 14.5)),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ReviewTab extends StatefulWidget {
  final String region;
  final List<Question> regionQuestions;
  final List<Question> weakQuestions;
  final Map<String, int> mistakeStreakMap;
  final int masteryRequired;
  final void Function(List<Question> subset, String title) onStartPractice;

  const ReviewTab({
    super.key,
    required this.region,
    required this.regionQuestions,
    required this.weakQuestions,
    required this.mistakeStreakMap,
    required this.masteryRequired,
    required this.onStartPractice,
  });

  @override
  State<ReviewTab> createState() => _ReviewTabState();
}

class _ReviewTabState extends State<ReviewTab> {
  String _search = '';
  bool _criticalOnly = false;

  @override
  Widget build(BuildContext context) {
    final filtered = widget.weakQuestions.where((q) {
      if (_criticalOnly && !q.isTrap) return false;
      if (_search.trim().isNotEmpty) {
        final term = _search.toLowerCase();
        return q.question.toLowerCase().contains(term) ||
            q.category.toLowerCase().contains(term) ||
            q.id.toLowerCase().contains(term);
      }
      return true;
    }).toList();

    final masteredPct = widget.regionQuestions.isEmpty
        ? 0
        : (((widget.regionQuestions.length - widget.weakQuestions.length) /
                    widget.regionQuestions.length) *
                100)
            .round();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      children: [
        const Text('Review Mistakes',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Mistakes',
                          style: TextStyle(fontSize: 12.5)),
                      const SizedBox(height: 4),
                      Text(
                        '${widget.weakQuestions.length}',
                        style: const TextStyle(
                            fontSize: 26, fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Accuracy Rate',
                          style: TextStyle(fontSize: 12.5)),
                      const SizedBox(height: 4),
                      Text(
                        '$masteredPct%',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: Theme.of(context).colorScheme.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton.icon(
            onPressed: filtered.isEmpty
                ? null
                : () => widget.onStartPractice(
                    filtered, 'Practice Wrong Questions'),
            icon: const Icon(Icons.replay_rounded),
            label: Text(
              filtered.isEmpty
                  ? 'No Mistakes to Practice'
                  : 'Practice Wrong Questions (${filtered.length})',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            FilterChip(
              label: const Text('Critical / Trap Only'),
              selected: _criticalOnly,
              onSelected: (v) => setState(() => _criticalOnly = v),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          decoration: InputDecoration(
            hintText: 'Filter by keyword or category...',
            prefixIcon: const Icon(Icons.search_rounded),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            isDense: true,
          ),
          onChanged: (v) => setState(() => _search = v),
        ),
        const SizedBox(height: 16),
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Column(
              children: [
                Icon(Icons.celebration_rounded, size: 48, color: Colors.amber),
                SizedBox(height: 10),
                Text(
                  'No mistakes in this view! Keep it up!',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          )
        else
          ...filtered.map((q) {
            final streak = widget.mistakeStreakMap[q.id] ?? 0;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Chip(label: Text(q.category)),
                        Text(
                          'Mastery: $streak/${widget.masteryRequired}',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(q.question,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Text(
                      'Correct: ${q.options[q.correctIndex]}',
                      style: const TextStyle(
                          color: Colors.green, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class TrafficSignsScreen extends StatefulWidget {
  final String initialRegion;

  const TrafficSignsScreen({super.key, required this.initialRegion});

  @override
  State<TrafficSignsScreen> createState() => _TrafficSignsScreenState();
}

class _TrafficSignsScreenState extends State<TrafficSignsScreen> {
  late String _region;
  String _selectedType = 'All';
  String _query = '';

  @override
  void initState() {
    super.initState();
    _region = widget.initialRegion;
  }

  @override
  Widget build(BuildContext context) {
    final signs = kRoadSigns.where((s) {
      if (s.region != _region) return false;
      if (_selectedType != 'All' && s.type != _selectedType) return false;
      if (_query.trim().isNotEmpty) {
        final q = _query.toLowerCase();
        return s.title.toLowerCase().contains(q) ||
            s.meaning.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Traffic Signs & Signals')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'US', label: Text('🇺🇸 US')),
              ButtonSegment(value: 'UK', label: Text('🇬🇧 UK')),
              ButtonSegment(value: 'CA', label: Text('🇨🇦 Canada')),
            ],
            selected: {_region},
            onSelectionChanged: (s) => setState(() => _region = s.first),
          ),
          const SizedBox(height: 12),
          TextField(
            decoration: InputDecoration(
              hintText: 'Search sign name or meaning...',
              prefixIcon: const Icon(Icons.search_rounded),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              isDense: true,
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['All', 'Warning', 'Prohibitory', 'Instruction']
                  .map((type) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(type),
                          selected: _selectedType == type,
                          onSelected: (_) =>
                              setState(() => _selectedType = type),
                        ),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 12),
          ...signs.map((sign) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 64,
                        height: 64,
                        child: CustomPaint(
                          painter: _RoadSignPainter(sign),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(sign.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800, fontSize: 15)),
                            const SizedBox(height: 4),
                            Text(sign.meaning,
                                style: const TextStyle(fontSize: 13)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              )),
        ],
      ),
    );
  }
}

class _RoadSignPainter extends CustomPainter {
  final RoadSignItem sign;
  _RoadSignPainter(this.sign);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.44;
    final fillPaint = Paint()..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;

    if (sign.shape == 'triangle') {
      final path = Path()
        ..moveTo(center.dx, center.dy - r)
        ..lineTo(center.dx + r, center.dy + r * 0.85)
        ..lineTo(center.dx - r, center.dy + r * 0.85)
        ..close();
      fillPaint.color = Colors.white;
      strokePaint.color = Colors.red.shade700;
      canvas.drawPath(path, fillPaint);
      canvas.drawPath(path, strokePaint);
    } else if (sign.shape == 'red_circle') {
      fillPaint.color = Colors.white;
      strokePaint.color = Colors.red.shade700;
      canvas.drawCircle(center, r, fillPaint);
      canvas.drawCircle(center, r, strokePaint);
    } else if (sign.shape == 'blue_circle') {
      fillPaint.color = Colors.blue.shade700;
      canvas.drawCircle(center, r, fillPaint);
    } else if (sign.shape == 'octagon') {
      fillPaint.color = Colors.red.shade700;
      canvas.drawCircle(center, r, fillPaint);
    } else if (sign.shape == 'pentagon') {
      final path = Path()
        ..moveTo(center.dx, center.dy - r)
        ..lineTo(center.dx + r, center.dy - r * 0.2)
        ..lineTo(center.dx + r * 0.7, center.dy + r * 0.9)
        ..lineTo(center.dx - r * 0.7, center.dy + r * 0.9)
        ..lineTo(center.dx - r, center.dy - r * 0.2)
        ..close();
      fillPaint.color = Colors.amber.shade400;
      canvas.drawPath(path, fillPaint);
    } else {
      final path = Path()
        ..moveTo(center.dx, center.dy - r)
        ..lineTo(center.dx + r, center.dy)
        ..lineTo(center.dx, center.dy + r)
        ..lineTo(center.dx - r, center.dy)
        ..close();
      fillPaint.color = sign.symbol == 'HOV'
          ? Colors.blueGrey.shade900
          : Colors.amber.shade500;
      canvas.drawPath(path, fillPaint);
    }

    if (sign.symbol.isNotEmpty) {
      final textColor = (sign.shape == 'blue_circle' ||
              sign.shape == 'octagon' ||
              sign.symbol == 'HOV')
          ? Colors.white
          : Colors.black;
      final tp = TextPainter(
        text: TextSpan(
          text: sign.symbol,
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.w900,
            fontSize: sign.symbol.length > 3 ? 11 : 14,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(center.dx - tp.width / 2, center.dy - tp.height / 2 + 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class ExamInfoScreen extends StatefulWidget {
  final String initialRegion;
  const ExamInfoScreen({super.key, required this.initialRegion});

  @override
  State<ExamInfoScreen> createState() => _ExamInfoScreenState();
}

class _ExamInfoScreenState extends State<ExamInfoScreen> {
  late String _region;

  @override
  void initState() {
    super.initState();
    _region = widget.initialRegion;
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, List<(String, String)>> guides = {
      'US': [
        ('1. Commercial Learner\'s Permit (CLP)',
            'Pass the state knowledge tests (General Knowledge, Air Brakes, Combination Vehicles) with at least 80% accuracy.'),
        ('2. DOT Medical Examiner\'s Certificate',
            'Complete a physical exam with an FMCSA-certified medical examiner before taking skills tests.'),
        ('3. Entry-Level Driver Training (ELDT)',
            'Complete theory and behind-the-wheel training from an FMCSA Training Provider Registry school.'),
        ('4. CDL Skills Test (3 Parts)',
            'Pass Vehicle Inspection, Basic Controls backing maneuvers, and On-Road driving evaluation.'),
      ],
      'UK': [
        ('1. Provisional Driving Licence',
            'Apply via GOV.UK (must be at least 17 to drive a car and meet minimum eyesight standards).'),
        ('2. DVSA Theory Test (Two Parts)',
            'Pass Multiple-Choice (43/50 = 86% in 57 mins) AND Hazard Perception (44/75 across 14 video clips) in the same sitting.'),
        ('3. Practical Driving Test',
            'Book via GOV.UK using your theory pass certificate number (valid for 2 years).'),
      ],
      'CA': [
        ('1. Vision & G1 Knowledge Test',
            'Pass the eye exam and two written sections—Road Signs (16/20) and Rules of the Road (16/20) for an 80% pass mark.'),
        ('2. G1 Novice Restrictions',
            'Zero BAC (0.00%), no driving midnight–5:00 a.m., no 400-series highways without a licensed instructor, and always drive with a 4+ year G-licensed accompanying driver.'),
        ('3. G2 & Full G Road Tests',
            'Hold G1 for 12 months (or 8 months with an MTO-approved course) before taking the G2 road test.'),
      ],
    };

    final items = guides[_region] ?? guides['US']!;

    return Scaffold(
      appBar: AppBar(title: const Text('License Exam Process & Info')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'US', label: Text('🇺🇸 US CDL')),
              ButtonSegment(value: 'UK', label: Text('🇬🇧 UK DVSA')),
              ButtonSegment(value: 'CA', label: Text('🇨🇦 Canada G1')),
            ],
            selected: {_region},
            onSelectionChanged: (s) => setState(() => _region = s.first),
          ),
          const SizedBox(height: 16),
          ...items.map((step) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(step.$1,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 15.5)),
                      const SizedBox(height: 6),
                      Text(step.$2, style: const TextStyle(fontSize: 13.5)),
                    ],
                  ),
                ),
              )),
        ],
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
  final bool isMockExam;
  final bool isBlitz;
  final int masteryRequired;

  const QuizScreen({
    super.key,
    required this.region,
    required this.modeTitle,
    required this.questions,
    required this.timed,
    required this.passThresholdPct,
    this.isMockExam = false,
    this.isBlitz = false,
    this.masteryRequired = 2,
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
  Set<String> _bookmarkedIds = {};

  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;

  static const String _testInterstitialId = 'ca-app-pub-3940256099942544/1033173712';
  static const String _testRewardedId = 'ca-app-pub-3940256099942544/5224354917';

  @override
  void initState() {
    super.initState();
    _loadBookmarks();
    if (widget.timed) {
      _secondsLeft = (widget.questions.length * 45).clamp(60, 1800);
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

  Future<void> _loadBookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _bookmarkedIds = (prefs.getStringList('bookmarked_ids') ?? []).toSet();
      });
    }
  }

  Future<void> _toggleBookmark(String id) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      if (_bookmarkedIds.contains(id)) {
        _bookmarkedIds.remove(id);
      } else {
        _bookmarkedIds.add(id);
      }
    });
    await prefs.setStringList('bookmarked_ids', _bookmarkedIds.toList());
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

    Map<String, int> mistakeStreaks = {};
    try {
      final parsed = json.decode(prefs.getString('mistake_streaks') ?? '{}');
      if (parsed is Map) {
        parsed.forEach((k, v) {
          mistakeStreaks[k.toString()] = (v as num?)?.toInt() ?? 0;
        });
      }
    } catch (_) {}

    if (correct) {
      if (missed.contains(q.id)) {
        final nextStreak = (mistakeStreaks[q.id] ?? 0) + 1;
        if (nextStreak >= widget.masteryRequired) {
          missed.remove(q.id);
          mistakeStreaks.remove(q.id);
        } else {
          mistakeStreaks[q.id] = nextStreak;
        }
      }
    } else {
      if (!missed.contains(q.id)) missed.add(q.id);
      mistakeStreaks[q.id] = 0;
    }

    await prefs.setStringList('missed_ids', missed);
    await prefs.setString('mistake_streaks', json.encode(mistakeStreaks));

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
    final passed = pct >= widget.passThresholdPct;
    final prefs = await SharedPreferences.getInstance();

    if (widget.isBlitz && total > 0) {
      await prefs.setString('blitz_day_${widget.region}', _todayString());
    }

    if (widget.isMockExam && total > 0) {
      List<dynamic> history = [];
      try {
        final parsed = json.decode(prefs.getString('exam_history') ?? '[]');
        if (parsed is List) history = parsed;
      } catch (_) {}
      history.insert(0, {
        'region': widget.region,
        'score': _score,
        'total': total,
        'pct': pct,
        'passed': passed,
        'date': _todayString(),
      });
      if (history.length > 25) history = history.sublist(0, 25);
      await prefs.setString('exam_history', json.encode(history));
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
    final isBookmarked = _bookmarkedIds.contains(q.id);
    final letters = ['A', 'B', 'C', 'D'];

    return Scaffold(
      appBar: AppBar(
        title: Text('Question ${_index + 1} of ${widget.questions.length}'),
        actions: [
          if (widget.timed)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Center(
                child: Text('$mins:$secs left',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14)),
              ),
            ),
          IconButton(
            tooltip: isBookmarked ? 'Remove Bookmark' : 'Bookmark Question',
            icon: Icon(
              isBookmarked ? Icons.star_rounded : Icons.star_border_rounded,
              color: isBookmarked ? Colors.amber : null,
            ),
            onPressed: () => _toggleBookmark(q.id),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_index + 1) / widget.questions.length,
            minHeight: 4,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
        children: [
          Wrap(
            spacing: 8,
            children: [
              Chip(label: Text(q.category)),
              if (q.isTrap)
                Chip(
                  avatar: const Icon(Icons.warning_amber_rounded,
                      size: 16, color: Colors.amber),
                  label: const Text('TRAP QUESTION',
                      style: TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 11.5)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(q.question,
                  style: const TextStyle(
                      fontSize: 17.5, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(height: 16),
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
                leading: CircleAvatar(
                  radius: 15,
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.16),
                  child: Text(
                    i < letters.length ? letters[i] : '${i + 1}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                ),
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
    final pct =
        widget.total == 0 ? 0 : ((widget.score / widget.total) * 100).round();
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
                    style: const TextStyle(
                        fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                      'Score: ${widget.score} / ${widget.total} • Spaced schedule updated'),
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
              color:
                  Theme.of(context).colorScheme.secondary.withValues(alpha: 0.12),
              child: const Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'Test-Day Coach: Missed items are queued in your Review tab until you answer them right consecutively, while mastered items space out over 1–7 days.',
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
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600)),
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
            child: const Text('Back to Dashboard',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ),
      ),
    );
  }
}
