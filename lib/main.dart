import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  final ThemeMode _themeMode = ThemeMode.dark;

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
      home: const StartupGuardScreen(),
    );
  }
}

class StartupGuardScreen extends StatefulWidget {
  const StartupGuardScreen({super.key});

  @override
  State<StartupGuardScreen> createState() => _StartupGuardScreenState();
}

class _StartupGuardScreenState extends State<StartupGuardScreen> {
  String _status =
      'DrivePass shell launched without crashing on startup. Run the checks below or open the app.';
  List<Question> _questions = const [];
  bool _adsReady = false;

  @override
  void initState() {
    super.initState();
    _questions = buildExpandedQuestionBank(const []);
  }

  Future<void> _checkSharedPreferences() async {
    setState(() => _status = 'Checking SharedPreferences...');
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('drivepass_check', 'ok');
      final readBack = prefs.getString('drivepass_check');
      if (mounted) {
        setState(() => _status = 'SharedPreferences OK: $readBack');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _status = 'SharedPreferences FAILED: $e');
      }
    }
  }

  Future<void> _checkQuestionsJson() async {
    setState(() => _status = 'Checking assets/questions.json...');
    try {
      final raw = await rootBundle.loadString('assets/questions.json');
      final decoded = json.decode(raw);
      final List<Question> loaded = [];
      if (decoded is List) {
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            loaded.add(Question.fromJson(item));
          } else if (item is Map) {
            loaded.add(Question.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }
      final expanded = buildExpandedQuestionBank(loaded);
      if (mounted) {
        setState(() {
          _questions = expanded;
          _status =
              'questions.json OK: ${loaded.length} raw items (${expanded.length} total bank)';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _status = 'questions.json FAILED: $e');
      }
    }
  }

  Future<void> _checkMobileAds() async {
    setState(() => _status = 'Checking MobileAds.initialize()...');
    try {
      final status = await MobileAds.instance.initialize();
      if (mounted) {
        setState(() {
          _adsReady = true;
          _status =
              'MobileAds OK: ${status.adapterStatuses.length} adapters initialized';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _status = 'MobileAds FAILED: $e');
      }
    }
  }

  void _openMainApp() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MainShell(
          initialQuestions: _questions,
          adsEnabled: _adsReady,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('DrivePass Startup Diagnostic')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                _status,
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _checkSharedPreferences,
            icon: const Icon(Icons.storage_rounded),
            label: const Text('1. Test SharedPreferences'),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _checkQuestionsJson,
            icon: const Icon(Icons.data_object_rounded),
            label: const Text('2. Test assets/questions.json'),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _checkMobileAds,
            icon: const Icon(Icons.ads_click_rounded),
            label: const Text('3. Test MobileAds Initialize'),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: _openMainApp,
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Open DrivePass Home'),
          ),
        ],
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  final List<Question> initialQuestions;
  final bool adsEnabled;

  const MainShell({
    super.key,
    required this.initialQuestions,
    required this.adsEnabled,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  String _selectedRegion = 'US';
  String _selectedVehicle = 'All';
  int _mockQuestionCount = 20;

  int _passThresholdPct(String region) => region == 'UK' ? 86 : 80;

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

  void _openQuiz({
    required String modeTitle,
    required List<Question> pool,
    required bool timed,
    int? maxQuestions,
  }) {
    if (pool.isEmpty) return;
    final rng = Random();
    final shuffled = pool.map((q) => q.shuffled(rng)).toList()..shuffle(rng);
    final prepared = (maxQuestions != null && shuffled.length > maxQuestions)
        ? shuffled.take(maxQuestions).toList()
        : shuffled;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuizScreen(
          modeTitle: modeTitle,
          questions: prepared,
          timed: timed,
          passThresholdPct: _passThresholdPct(_selectedRegion),
          adsEnabled: widget.adsEnabled,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final regionQuestions = widget.initialQuestions
        .where((q) => q.region == _selectedRegion)
        .toList();
    final filtered = _selectedVehicle == 'All'
        ? regionQuestions
        : regionQuestions.where((q) => q.vehicle == _selectedVehicle).toList();
    final pool = filtered.isNotEmpty ? filtered : regionQuestions;
    final mockCount =
        pool.length < _mockQuestionCount ? pool.length : _mockQuestionCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('DrivePass',
            style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          PopupMenuButton<String>(
            initialValue: _selectedRegion,
            onSelected: (r) => setState(() => _selectedRegion = r),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'US', child: Text('US')),
              PopupMenuItem(value: 'UK', child: Text('UK')),
              PopupMenuItem(value: 'CA', child: Text('CA')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['All', 'Car', 'Motorcycle', 'Truck'].map((v) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(v),
                    selected: _selectedVehicle == v,
                    onSelected: (_) => setState(() => _selectedVehicle = v),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_regionTitle(_selectedRegion)} • $_selectedVehicle',
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Mock Exam',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Bank: ${widget.initialQuestions.length} questions • Pass mark: ${_passThresholdPct(_selectedRegion)}%',
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [10, 20, 30, 50].map((len) {
                      return ChoiceChip(
                        label: Text('$len Qs'),
                        selected: _mockQuestionCount == len,
                        onSelected: (_) =>
                            setState(() => _mockQuestionCount = len),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: () => _openQuiz(
                      modeTitle: 'Mock Exam ($mockCount Qs)',
                      pool: pool,
                      timed: true,
                      maxQuestions: mockCount,
                    ),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text('Start Mock ($mockCount Qs)'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.traffic_rounded),
              title: const Text('Traffic Signs Guide'),
              subtitle: const Text('US, UK & CA signs'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      TrafficSignsScreen(initialRegion: _selectedRegion),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class QuizScreen extends StatefulWidget {
  final String modeTitle;
  final List<Question> questions;
  final bool timed;
  final int passThresholdPct;
  final bool adsEnabled;

  const QuizScreen({
    super.key,
    required this.modeTitle,
    required this.questions,
    required this.timed,
    required this.passThresholdPct,
    required this.adsEnabled,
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

  @override
  void initState() {
    super.initState();
    if (widget.timed) {
      _secondsLeft = (widget.questions.length * 45).clamp(60, 2700);
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return;
        if (_secondsLeft <= 1) {
          t.cancel();
          _finish();
        } else {
          setState(() => _secondsLeft--);
        }
      });
    }
  }

  void _pick(int i) {
    if (_chosen != null) return;
    final q = widget.questions[_index];
    setState(() {
      _chosen = i;
      if (i == q.correctIndex) _score++;
    });
  }

  void _next() {
    if (_index < widget.questions.length - 1) {
      setState(() {
        _index++;
        _chosen = null;
      });
    } else {
      _finish();
    }
  }

  void _finish() {
    _timer?.cancel();
    final total = widget.questions.length;
    final pct = total == 0 ? 0 : ((_score / total) * 100).round();
    final passed = pct >= widget.passThresholdPct;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(passed ? 'Passed ($pct%)' : 'Needs Review ($pct%)'),
        content: Text('Score: $_score / $total'),
        actions: [
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const Text('Done'),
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
    final mins = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final secs = (_secondsLeft % 60).toString().padLeft(2, '0');

    return Scaffold(
      appBar: AppBar(
        title: Text('Q${_index + 1}/${widget.questions.length}'),
        actions: [
          if (widget.timed)
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Center(child: Text('$mins:$secs')),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(q.question,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(height: 12),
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
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(q.options[i]),
                onTap: () => _pick(i),
              ),
            );
          }),
          if (_chosen != null) ...[
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(q.explanation),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _next,
              child: Text(_index == widget.questions.length - 1
                  ? 'Finish'
                  : 'Next Question'),
            ),
          ],
        ],
      ),
    );
  }
}

class TrafficSignsScreen extends StatelessWidget {
  final String initialRegion;
  const TrafficSignsScreen({super.key, required this.initialRegion});

  @override
  Widget build(BuildContext context) {
    final signs = kRoadSigns.where((s) => s.region == initialRegion).toList();
    return Scaffold(
      appBar: AppBar(title: Text('Traffic Signs ($initialRegion)')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: signs.length,
        itemBuilder: (_, idx) {
          final s = signs[idx];
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              title: Text(s.title,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(s.meaning),
            ),
          );
        },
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
      'Yield to the vehicle that arrived first, or to the vehicle on your right when arriving at the same time.',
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
      'Wet pavement increases stopping distance, so increase your following gap.',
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
  const RoadSignItem(
      {required this.region, required this.title, required this.meaning});
}

const List<RoadSignItem> kRoadSigns = [
  RoadSignItem(
      region: 'US',
      title: 'Stop Sign',
      meaning:
          'Come to a complete stop and yield to cross traffic and pedestrians.'),
  RoadSignItem(
      region: 'US',
      title: 'Yield Sign',
      meaning: 'Slow down and let cross traffic or merging vehicles pass first.'),
  RoadSignItem(
      region: 'UK',
      title: 'Give Way',
      meaning: 'Give way to traffic on the major road or roundabout ahead.'),
  RoadSignItem(
      region: 'UK',
      title: 'No Entry',
      meaning: 'Do not enter from this direction.'),
  RoadSignItem(
      region: 'CA',
      title: 'Stop Sign',
      meaning: 'Come to a full stop before the stop line or crosswalk.'),
  RoadSignItem(
      region: 'CA',
      title: 'School Zone',
      meaning: 'Watch for children and obey reduced school speed limits.'),
];
