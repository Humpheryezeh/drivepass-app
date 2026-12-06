import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

const bool kEnableAds = false;
const String kAdMobAppId = 'ca-app-pub-6157838636757963~3047764221';
const String kBannerAdUnitId = 'ca-app-pub-6157838636757963/9557332255';
const String kInterstitialAdUnitId = 'ca-app-pub-6157838636757963/7861107206';
const String kRewardedAdUnitId = 'ca-app-pub-6157838636757963/8079377860';
const String kPrivacyPolicyUrl = 'https://sites.google.com/view/drivepass/';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
      final isDark = prefs.getBool('dp_dark_mode') ?? true;
      if (mounted) {
        setState(() => _themeMode = isDark ? ThemeMode.dark : ThemeMode.light);
      }
    } catch (_) {}
  }

  Future<void> _toggleTheme(bool dark) async {
    setState(() => _themeMode = dark ? ThemeMode.dark : ThemeMode.light);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('dp_dark_mode', dark);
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
        scaffoldBackgroundColor: const Color(0xFFF3F6FA),
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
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
        scaffoldBackgroundColor: const Color(0xFF090E1A),
        cardTheme: CardThemeData(
          elevation: 0,
          color: const Color(0xFF111827),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFF1E293B)),
          ),
        ),
      ),
      home: DrivePassHome(
        isDarkMode: _themeMode == ThemeMode.dark,
        onThemeChanged: _toggleTheme,
      ),
    );
  }
}

class AdSafeManager {
  static bool _initialized = false;
  static bool _initAttempted = false;
  static InterstitialAd? _interstitialAd;
  static RewardedAd? _rewardedAd;

  static Future<bool> ensureInitialized() async {
    if (!kEnableAds) return false;
    if (_initialized) return true;
    if (_initAttempted) return false;
    _initAttempted = true;
    try {
      await MobileAds.instance.initialize();
      _initialized = true;
      preloadInterstitial();
      preloadRewarded();
      return true;
    } catch (_) {
      return false;
    }
  }

  static void preloadInterstitial() {
    if (!kEnableAds || !_initialized) return;
    try {
      InterstitialAd.load(
        adUnitId: kInterstitialAdUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) => _interstitialAd = ad,
          onAdFailedToLoad: (_) => _interstitialAd = null,
        ),
      );
    } catch (_) {}
  }

  static void showInterstitialIfReady() {
    if (!kEnableAds) return;
    final ad = _interstitialAd;
    if (ad == null) {
      preloadInterstitial();
      return;
    }
    _interstitialAd = null;
    try {
      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (a) {
          a.dispose();
          preloadInterstitial();
        },
        onAdFailedToShowFullScreenContent: (a, _) {
          a.dispose();
          preloadInterstitial();
        },
      );
      ad.show();
    } catch (_) {
      ad.dispose();
    }
  }

  static void preloadRewarded() {
    if (!kEnableAds || !_initialized) return;
    try {
      RewardedAd.load(
        adUnitId: kRewardedAdUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) => _rewardedAd = ad,
          onAdFailedToLoad: (_) => _rewardedAd = null,
        ),
      );
    } catch (_) {}
  }

  static void showRewarded({required VoidCallback onReward}) {
    if (!kEnableAds || !_initialized) {
      onReward();
      return;
    }
    final ad = _rewardedAd;
    if (ad == null) {
      onReward();
      preloadRewarded();
      return;
    }
    _rewardedAd = null;
    try {
      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (a) {
          a.dispose();
          preloadRewarded();
        },
        onAdFailedToShowFullScreenContent: (a, _) {
          a.dispose();
          onReward();
          preloadRewarded();
        },
      );
      ad.show(onUserEarnedReward: (_, __) => onReward());
    } catch (_) {
      ad.dispose();
      onReward();
    }
  }
}

class SafeBannerSlot extends StatefulWidget {
  final bool adsEnabled;
  const SafeBannerSlot({super.key, required this.adsEnabled});

  @override
  State<SafeBannerSlot> createState() => _SafeBannerSlotState();
}

class _SafeBannerSlotState extends State<SafeBannerSlot> {
  BannerAd? _banner;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    if (kEnableAds && widget.adsEnabled) {
      _loadBanner();
    }
  }

  @override
  void didUpdateWidget(covariant SafeBannerSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (kEnableAds && !oldWidget.adsEnabled && widget.adsEnabled && _banner == null) {
      _loadBanner();
    }
  }

  void _loadBanner() {
    try {
      final banner = BannerAd(
        adUnitId: kBannerAdUnitId,
        size: AdSize.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            if (mounted) {
              setState(() {
                _banner = ad as BannerAd;
                _loaded = true;
              });
            }
          },
          onAdFailedToLoad: (ad, _) => ad.dispose(),
        ),
      );
      banner.load();
    } catch (_) {}
  }

  @override
  void dispose() {
    _banner?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!kEnableAds || !_loaded || _banner == null) return const SizedBox.shrink();
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(vertical: 4),
      width: _banner!.size.width.toDouble(),
      height: _banner!.size.height.toDouble() + 8,
      child: AdWidget(ad: _banner!),
    );
  }
}

class DrivePassHome extends StatefulWidget {
  final bool isDarkMode;
  final ValueChanged<bool> onThemeChanged;

  const DrivePassHome({
    super.key,
    required this.isDarkMode,
    required this.onThemeChanged,
  });

  @override
  State<DrivePassHome> createState() => _DrivePassHomeState();
}

class _DrivePassHomeState extends State<DrivePassHome> {
  int _tabIndex = 0;
  String _region = 'US';
  String _vehicle = 'All';
  int _mockCount = 20;

  List<Question> _allQuestions = [];
  bool _loading = true;
  bool _adsReady = false;

  Set<String> _missedIds = {};
  Set<String> _bookmarkedIds = {};
  Map<String, int> _masteryMap = {};
  int _totalAnswered = 0;
  int _totalCorrect = 0;
  int _streakDays = 1;
  List<String> _examHistory = [];

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _loadProgress();
    await _loadQuestions();
    if (kEnableAds) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await Future.delayed(const Duration(seconds: 2));
        final ok = await AdSafeManager.ensureInitialized();
        if (mounted && ok) {
          setState(() => _adsReady = true);
        }
      });
    }
  }

  Future<void> _loadProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedRegion = prefs.getString('dp_region') ?? 'US';
      final savedVehicle = prefs.getString('dp_vehicle') ?? 'All';
      final missed = prefs.getStringList('dp_missed') ?? [];
      final bookmarked = prefs.getStringList('dp_bookmarked') ?? [];
      final history = prefs.getStringList('dp_history') ?? [];
      final answered = prefs.getInt('dp_answered') ?? 0;
      final correct = prefs.getInt('dp_correct') ?? 0;
      final rawMastery = prefs.getString('dp_mastery');
      Map<String, int> mastery = {};
      if (rawMastery != null && rawMastery.isNotEmpty) {
        final decoded = json.decode(rawMastery);
        if (decoded is Map) {
          decoded.forEach((k, v) {
            mastery[k.toString()] = (v as num?)?.toInt() ?? 0;
          });
        }
      }
      if (mounted) {
        setState(() {
          _region = savedRegion;
          _vehicle = savedVehicle;
          _missedIds = missed.toSet();
          _bookmarkedIds = bookmarked.toSet();
          _examHistory = history;
          _totalAnswered = answered;
          _totalCorrect = correct;
          _masteryMap = mastery;
          _streakDays = max(1, (answered ~/ 15) + 1);
        });
      }
    } catch (_) {}
  }

  Future<void> _saveProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('dp_region', _region);
      await prefs.setString('dp_vehicle', _vehicle);
      await prefs.setStringList('dp_missed', _missedIds.toList());
      await prefs.setStringList('dp_bookmarked', _bookmarkedIds.toList());
      await prefs.setStringList('dp_history', _examHistory.take(25).toList());
      await prefs.setInt('dp_answered', _totalAnswered);
      await prefs.setInt('dp_correct', _totalCorrect);
      await prefs.setString('dp_mastery', json.encode(_masteryMap));
    } catch (_) {}
  }

  Future<void> _loadQuestions() async {
    List<Question> loaded = [];
    try {
      final raw = await rootBundle.loadString('assets/questions.json');
      final decoded = json.decode(raw);
      if (decoded is List) {
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            loaded.add(Question.fromJson(item));
          } else if (item is Map) {
            loaded.add(Question.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }
    } catch (_) {}

    final fullBank = buildExpandedQuestionBank(loaded);
    if (mounted) {
      setState(() {
        _allQuestions = fullBank;
        _loading = false;
      });
    }
  }

  int _passThreshold(String region) => region == 'UK' ? 86 : 80;

  String _regionFullName(String region) {
    switch (region) {
      case 'UK':
        return 'UK DVSA Theory Test';
      case 'CA':
        return 'Canada G1 Knowledge Test';
      default:
        return 'US DMV & CDL Permit';
    }
  }

  List<Question> get _filteredPool {
    final byRegion = _allQuestions.where((q) => q.region == _region).toList();
    if (_vehicle == 'All') return byRegion;
    final byVehicle = byRegion.where((q) => q.vehicle == _vehicle).toList();
    return byVehicle.isNotEmpty ? byVehicle : byRegion;
  }

  void _toggleBookmark(String id) {
    setState(() {
      if (_bookmarkedIds.contains(id)) {
        _bookmarkedIds.remove(id);
      } else {
        _bookmarkedIds.add(id);
      }
    });
    _saveProgress();
  }

  void _recordAnswer(Question q, bool isCorrect) {
    setState(() {
      _totalAnswered++;
      if (isCorrect) {
        _totalCorrect++;
        _missedIds.remove(q.id);
        _masteryMap[q.id] = (_masteryMap[q.id] ?? 0) + 1;
      } else {
        _missedIds.add(q.id);
        _masteryMap[q.id] = 0;
      }
    });
    _saveProgress();
  }

  void _recordExamResult(String title, int score, int total, bool passed) {
    final pct = total == 0 ? 0 : ((score / total) * 100).round();
    final entry =
        '$_region • $title: $score/$total ($pct%) — ${passed ? "PASSED" : "FAILED"}';
    setState(() {
      _examHistory.insert(0, entry);
    });
    _saveProgress();
    if (_adsReady) {
      AdSafeManager.showInterstitialIfReady();
    }
  }

  void _startSession({
    required String title,
    required List<Question> source,
    required bool timed,
    int? limit,
  }) {
    if (source.isEmpty) return;
    final rng = Random();
    final shuffled = source.map((q) => q.shuffled(rng)).toList()..shuffle(rng);
    final selected = (limit != null && shuffled.length > limit)
        ? shuffled.take(limit).toList()
        : shuffled;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuizSessionScreen(
          title: title,
          questions: selected,
          timed: timed,
          passThresholdPct: _passThreshold(_region),
          bookmarkedIds: _bookmarkedIds,
          adsEnabled: _adsReady,
          onToggleBookmark: _toggleBookmark,
          onAnswerRecorded: _recordAnswer,
          onExamCompleted: (score, total, passed) =>
              _recordExamResult(title, score, total, passed),
        ),
      ),
    );
  }

  Future<void> _resetAllData() async {
    setState(() {
      _missedIds.clear();
      _bookmarkedIds.clear();
      _masteryMap.clear();
      _examHistory.clear();
      _totalAnswered = 0;
      _totalCorrect = 0;
    });
    await _saveProgress();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Progress and history cleared.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final accuracy = _totalAnswered == 0
        ? 0
        : ((_totalCorrect / _totalAnswered) * 100).round();

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.directions_car_filled_rounded),
            SizedBox(width: 8),
            Text('DrivePass', style: TextStyle(fontWeight: FontWeight.w900)),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'US', label: Text('US')),
                ButtonSegment(value: 'UK', label: Text('UK')),
                ButtonSegment(value: 'CA', label: Text('CA')),
              ],
              selected: {_region},
              onSelectionChanged: (val) {
                setState(() => _region = val.first);
                _saveProgress();
              },
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: IndexedStack(
              index: _tabIndex,
              children: [
                _buildMockTab(accuracy),
                _buildPracticeTab(),
                _buildReviewTab(),
                _buildSettingsTab(),
              ],
            ),
          ),
          SafeBannerSlot(adsEnabled: _adsReady),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.assignment_turned_in_outlined),
            selectedIcon: Icon(Icons.assignment_turned_in_rounded),
            label: 'Mock Exam',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school_rounded),
            label: 'Practice',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border_rounded),
            selectedIcon: Icon(Icons.bookmark_rounded),
            label: 'Review',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  Widget _buildVehicleFilterRow() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: ['All', 'Car', 'Motorcycle', 'Truck'].map((v) {
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(v),
              selected: _vehicle == v,
              onSelected: (_) {
                setState(() => _vehicle = v);
                _saveProgress();
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMockTab(int accuracy) {
    final pool = _filteredPool;
    final count = min(_mockCount, pool.length);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildVehicleFilterRow(),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_regionFullName(_region)} • $_vehicle',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Official Timed Mock Exam',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                Text(
                  'Pool: ${pool.length} questions • Pass score: ${_passThreshold(_region)}%',
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  children: [10, 20, 30, 50].map((n) {
                    return ChoiceChip(
                      label: Text('$n Qs'),
                      selected: _mockCount == n,
                      onSelected: (_) => setState(() => _mockCount = n),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _startSession(
                      title: 'Mock Exam ($count Qs)',
                      source: pool,
                      timed: true,
                      limit: count,
                    ),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text('Start Timed Exam ($count Questions)'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Text('$accuracy%',
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w900)),
                      const Text('Accuracy'),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Text('$_totalAnswered',
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w900)),
                      const Text('Answered'),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Text('${_streakDays}d',
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w900)),
                      const Text('Streak'),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.traffic_rounded),
            title: const Text('Road & Traffic Signs Guide',
                style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('Visual shapes & rules for $_region'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TrafficSignsScreen(region: _region),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.info_outline_rounded),
            title: const Text('Exam Pass Rules & Tips',
                style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('US DMV/CDL, UK DVSA & Canada G1 standards'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ExamRulesScreen()),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPracticeTab() {
    final pool = _filteredPool;
    final traps = pool.where((q) => q.isTrap).toList();
    final categories = <String, List<Question>>{};
    for (final q in pool) {
      categories.putIfAbsent(q.category, () => []).add(q);
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildVehicleFilterRow(),
        const SizedBox(height: 14),
        Card(
          child: ListTile(
            leading: const Icon(Icons.bolt_rounded),
            title: const Text('Quick 10-Question Drill',
                style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('Untimed practice with instant explanations'),
            trailing: const Icon(Icons.play_arrow_rounded),
            onTap: () => _startSession(
              title: 'Quick Practice',
              source: pool,
              timed: false,
              limit: 10,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.warning_amber_rounded),
            title: const Text('Exam Trap Questions',
                style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text('${traps.length} high-fail tricky scenarios'),
            trailing: const Icon(Icons.play_arrow_rounded),
            onTap: () => _startSession(
              title: 'Trap Questions',
              source: traps.isNotEmpty ? traps : pool,
              timed: false,
              limit: 15,
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text('Practice by Topic',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        ...categories.entries.map((entry) {
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(entry.key,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${entry.value.length} questions'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _startSession(
                title: entry.key,
                source: entry.value,
                timed: false,
                limit: 15,
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildReviewTab() {
    final missedQuestions =
        _allQuestions.where((q) => _missedIds.contains(q.id)).toList();
    final bookmarkedQuestions =
        _allQuestions.where((q) => _bookmarkedIds.contains(q.id)).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.error_outline_rounded),
            title: const Text('Missed Questions Bank',
                style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text('${missedQuestions.length} questions to master'),
            trailing: FilledButton(
              onPressed: missedQuestions.isEmpty
                  ? null
                  : () => _startSession(
                        title: 'Missed Questions Review',
                        source: missedQuestions,
                        timed: false,
                      ),
              child: const Text('Practice'),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.bookmark_rounded),
            title: const Text('Saved Bookmarks',
                style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text('${bookmarkedQuestions.length} bookmarked items'),
            trailing: FilledButton(
              onPressed: bookmarkedQuestions.isEmpty
                  ? null
                  : () => _startSession(
                        title: 'Bookmarked Questions',
                        source: bookmarkedQuestions,
                        timed: false,
                      ),
              child: const Text('Practice'),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text('Recent Mock Exam History',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        if (_examHistory.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No completed mock exams yet.'),
            ),
          )
        else
          ..._examHistory.map(
            (h) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.history_rounded),
                title: Text(h),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSettingsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: SwitchListTile(
            title: const Text('Dark Theme',
                style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Switch between Dark and Light mode'),
            value: widget.isDarkMode,
            onChanged: widget.onThemeChanged,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy Policy'),
            subtitle: const Text(kPrivacyPolicyUrl),
            onTap: () {
              Clipboard.setData(const ClipboardData(text: kPrivacyPolicyUrl));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Privacy policy URL copied.')),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.delete_outline_rounded),
            title: const Text('Reset All Progress'),
            subtitle: const Text('Clear scores, missed questions & history'),
            onTap: _resetAllData,
          ),
        ),
      ],
    );
  }
}

class QuizSessionScreen extends StatefulWidget {
  final String title;
  final List<Question> questions;
  final bool timed;
  final int passThresholdPct;
  final Set<String> bookmarkedIds;
  final bool adsEnabled;
  final ValueChanged<String> onToggleBookmark;
  final void Function(Question q, bool isCorrect) onAnswerRecorded;
  final void Function(int score, int total, bool passed) onExamCompleted;

  const QuizSessionScreen({
    super.key,
    required this.title,
    required this.questions,
    required this.timed,
    required this.passThresholdPct,
    required this.bookmarkedIds,
    required this.adsEnabled,
    required this.onToggleBookmark,
    required this.onAnswerRecorded,
    required this.onExamCompleted,
  });

  @override
  State<QuizSessionScreen> createState() => _QuizSessionScreenState();
}

class _QuizSessionScreenState extends State<QuizSessionScreen> {
  int _index = 0;
  int _score = 0;
  int? _selectedOption;
  int _secondsRemaining = 600;
  Timer? _timer;
  bool _hintRevealed = false;

  @override
  void initState() {
    super.initState();
    if (widget.timed) {
      _secondsRemaining = (widget.questions.length * 45).clamp(60, 3600);
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return;
        if (_secondsRemaining <= 1) {
          t.cancel();
          _completeSession();
        } else {
          setState(() => _secondsRemaining--);
        }
      });
    }
  }

  void _selectAnswer(int idx) {
    if (_selectedOption != null) return;
    final current = widget.questions[_index];
    final correct = idx == current.correctIndex;
    setState(() {
      _selectedOption = idx;
      if (correct) _score++;
    });
    widget.onAnswerRecorded(current, correct);
  }

  void _nextQuestion() {
    if (_index < widget.questions.length - 1) {
      setState(() {
        _index++;
        _selectedOption = null;
        _hintRevealed = false;
      });
    } else {
      _completeSession();
    }
  }

  void _completeSession() {
    _timer?.cancel();
    final total = widget.questions.length;
    final pct = total == 0 ? 0 : ((_score / total) * 100).round();
    final passed = pct >= widget.passThresholdPct;
    if (widget.timed) {
      widget.onExamCompleted(_score, total, passed);
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(passed ? 'Passed! ($pct%)' : 'Keep Practicing ($pct%)'),
        content: Text(
          'You scored $_score out of $total.\nRequired pass mark: ${widget.passThresholdPct}%.',
        ),
        actions: [
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const Text('Back to Home'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.questions[_index];
    final isBookmarked = widget.bookmarkedIds.contains(q.id);
    final mins = (_secondsRemaining ~/ 60).toString().padLeft(2, '0');
    final secs = (_secondsRemaining % 60).toString().padLeft(2, '0');

    return Scaffold(
      appBar: AppBar(
        title: Text('Q${_index + 1}/${widget.questions.length}'),
        actions: [
          if (widget.timed)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Center(
                child: Text('$mins:$secs',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          IconButton(
            icon: Icon(
              isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border,
            ),
            onPressed: () {
              widget.onToggleBookmark(q.id);
              setState(() {});
            },
          ),
        ],
      ),
      body: Column(
        children: [
          LinearProgressIndicator(
            value: (_index + 1) / widget.questions.length,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    Chip(label: Text('${q.region} • ${q.vehicle}')),
                    Chip(label: Text(q.category)),
                  ],
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      q.question,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ...List.generate(q.options.length, (i) {
                  Color? tileColor;
                  if (_selectedOption != null) {
                    if (i == q.correctIndex) {
                      tileColor = Colors.green.withValues(alpha: 0.22);
                    } else if (i == _selectedOption) {
                      tileColor = Colors.red.withValues(alpha: 0.22);
                    }
                  }
                  return Card(
                    color: tileColor,
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        radius: 14,
                        child: Text(String.fromCharCode(65 + i)),
                      ),
                      title: Text(q.options[i]),
                      onTap: () => _selectAnswer(i),
                    ),
                  );
                }),
                if (_selectedOption == null && !_hintRevealed) ...[
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: () {
                      AdSafeManager.showRewarded(
                        onReward: () {
                          if (mounted) setState(() => _hintRevealed = true);
                        },
                      );
                    },
                    icon: const Icon(Icons.lightbulb_outline_rounded),
                    label: const Text('Unlock Explanation Hint'),
                  ),
                ],
                if (_hintRevealed && _selectedOption == null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text('Hint: ${q.explanation}'),
                    ),
                  ),
                if (_selectedOption != null) ...[
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selectedOption == q.correctIndex
                                ? 'Correct!'
                                : 'Incorrect',
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 6),
                          Text(q.explanation),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: _nextQuestion,
                    child: Text(_index == widget.questions.length - 1
                        ? 'Finish Session'
                        : 'Next Question'),
                  ),
                ],
              ],
            ),
          ),
          SafeBannerSlot(adsEnabled: widget.adsEnabled),
        ],
      ),
    );
  }
}

class TrafficSignsScreen extends StatelessWidget {
  final String region;
  const TrafficSignsScreen({super.key, required this.region});

  @override
  Widget build(BuildContext context) {
    final signs = kRoadSigns.where((s) => s.region == region).toList();
    return Scaffold(
      appBar: AppBar(title: Text('Traffic Signs ($region)')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: signs.length,
        itemBuilder: (_, i) {
          final s = signs[i];
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: SizedBox(
                width: 44,
                height: 44,
                child: CustomPaint(painter: RoadSignPainter(s.shape, s.color)),
              ),
              title: Text(s.title,
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(s.meaning),
            ),
          );
        },
      ),
    );
  }
}

class RoadSignPainter extends CustomPainter {
  final String shape;
  final Color color;
  RoadSignPainter(this.shape, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.42;

    if (shape == 'triangle') {
      final path = Path()
        ..moveTo(center.dx, center.dy - r)
        ..lineTo(center.dx + r, center.dy + r)
        ..lineTo(center.dx - r, center.dy + r)
        ..close();
      canvas.drawPath(path, paint);
    } else if (shape == 'diamond') {
      final path = Path()
        ..moveTo(center.dx, center.dy - r)
        ..lineTo(center.dx + r, center.dy)
        ..lineTo(center.dx, center.dy + r)
        ..lineTo(center.dx - r, center.dy)
        ..close();
      canvas.drawPath(path, paint);
    } else {
      canvas.drawCircle(center, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class ExamRulesScreen extends StatelessWidget {
  const ExamRulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Exam Pass Standards')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          Card(
            child: ListTile(
              title: Text('United States (DMV & CDL)',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(
                  'Typical pass mark: 80%. Covers road signs, right-of-way, air brakes, and safe following gaps.'),
            ),
          ),
          SizedBox(height: 8),
          Card(
            child: ListTile(
              title: Text('United Kingdom (DVSA Theory)',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(
                  'Official pass mark: 43 out of 50 (86%). Focuses on Highway Code rules, motorway lanes, and stopping distances.'),
            ),
          ),
          SizedBox(height: 8),
          Card(
            child: ListTile(
              title: Text('Canada (Ontario G1 / Provincial)',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(
                  'Typical pass mark: 80% across road signs and rules of the road sections.'),
            ),
          ),
        ],
      ),
    );
  }
}

class Question {
  final String id;
  final String region;
  final String vehicle;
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
    this.vehicle = 'Car',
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
    final rawCat = (json['category'] ?? 'General').toString();
    String inferredVehicle = (json['vehicle'] ?? '').toString();
    if (inferredVehicle.isEmpty) {
      final lowerCat = rawCat.toLowerCase();
      if (lowerCat.contains('moto') || lowerCat.contains('bike')) {
        inferredVehicle = 'Motorcycle';
      } else if (lowerCat.contains('cdl') ||
          lowerCat.contains('truck') ||
          lowerCat.contains('air brake') ||
          lowerCat.contains('combination')) {
        inferredVehicle = 'Truck';
      } else {
        inferredVehicle = 'Car';
      }
    }
    return Question(
      id: (json['id'] ?? '').toString(),
      region: (json['region'] ?? 'US').toString(),
      vehicle: inferredVehicle,
      category: rawCat,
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
      vehicle: vehicle,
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

List<Question> buildExpandedQuestionBank(List<Question> loadedQuestions) {
  final List<Question> bank = List<Question>.from(loadedQuestions);
  final seenIds = bank.map((q) => q.id).toSet();
  final regions = ['US', 'UK', 'CA'];
  final vehicles = ['Car', 'Motorcycle', 'Truck'];

  final scenarios = [
    (
      'Right of Way',
      'Numbers & Distances',
      true,
      'At an uncontrolled four-way stop when two vehicles arrive at the same time, who must yield?',
      [
        'The driver on the left must yield to the driver on the right',
        'The heavier vehicle always goes first regardless of position',
        'The vehicle going straight always yields to turning traffic',
        'Whoever flashes headlights first has right of way',
      ],
      0,
      'Yield to the vehicle that arrived first, or to the vehicle on your right when arriving simultaneously.',
    ),
    (
      'Speed & Following Distance',
      'Numbers & Distances',
      true,
      'In wet or slippery road conditions, what is the safest adjustment to your following distance?',
      [
        'Increase following gap to at least 4–6 seconds (or more for heavy loads)',
        'Cut following gap in half to stay out of spray',
        'Follow closely behind a large vehicle to block wind and rain',
        'Following distance does not need to change if ABS is fitted',
      ],
      0,
      'Wet pavement doubles stopping distance, so increase your following gap.',
    ),
    (
      'Signs & Markings',
      'Sign Rules',
      false,
      'What does a solid yellow line on your side of the center line indicate?',
      [
        'Passing is prohibited from your lane',
        'Passing is permitted whenever oncoming traffic is clear',
        'The lane is reserved exclusively for buses',
        'You must stop before crossing the line',
      ],
      0,
      'A solid yellow line on your side prohibits overtaking/passing.',
    ),
  ];

  int idx = 1;
  while (bank.length < 1000) {
    final r = regions[idx % regions.length];
    final v = vehicles[idx % vehicles.length];
    final sc = scenarios[idx % scenarios.length];
    final id = 'gen_${r}_${v}_$idx';
    if (!seenIds.contains(id)) {
      seenIds.add(id);
      bank.add(
        Question(
          id: id,
          region: r,
          vehicle: v,
          category: sc.$1,
          trapType: sc.$2,
          isTrap: sc.$3,
          question: '[$r • $v • #$idx] ${sc.$4}',
          options: List<String>.from(sc.$5),
          correctIndex: sc.$6,
          explanation: sc.$7,
        ),
      );
    }
    idx++;
  }
  return bank;
}

class RoadSignItem {
  final String region;
  final String title;
  final String meaning;
  final String shape;
  final Color color;
  const RoadSignItem({
    required this.region,
    required this.title,
    required this.meaning,
    required this.shape,
    required this.color,
  });
}

const List<RoadSignItem> kRoadSigns = [
  RoadSignItem(
    region: 'US',
    title: 'Stop Sign',
    meaning: 'Come to a complete stop behind the stop line and yield right-of-way.',
    shape: 'circle',
    color: Colors.red,
  ),
  RoadSignItem(
    region: 'US',
    title: 'Yield Sign',
    meaning: 'Slow down and let cross traffic or merging vehicles pass first.',
    shape: 'triangle',
    color: Colors.red,
  ),
  RoadSignItem(
    region: 'US',
    title: 'Warning / Curve Ahead',
    meaning: 'Yellow diamond indicates an upcoming road hazard or sharp curve.',
    shape: 'diamond',
    color: Colors.amber,
  ),
  RoadSignItem(
    region: 'UK',
    title: 'Give Way',
    meaning: 'Inverted red triangle: give way to traffic on the major road ahead.',
    shape: 'triangle',
    color: Colors.red,
  ),
  RoadSignItem(
    region: 'UK',
    title: 'No Entry',
    meaning: 'Red circle prohibitory sign: do not enter from this direction.',
    shape: 'circle',
    color: Colors.red,
  ),
  RoadSignItem(
    region: 'CA',
    title: 'Stop Sign',
    meaning: 'Come to a full stop before the stop line or crosswalk.',
    shape: 'circle',
    color: Colors.red,
  ),
  RoadSignItem(
    region: 'CA',
    title: 'School Zone / Warning',
    meaning: 'Watch for children and obey reduced school speed limits.',
    shape: 'diamond',
    color: Colors.amber,
  ),
];
