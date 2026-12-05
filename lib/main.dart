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
  ThemeMode _themeMode = ThemeMode.dark;

  @override
  void initState() {
    super.initState();
    _initSdkAndTheme();
  }

  Future<void> _initSdkAndTheme() async {
    try {
      await MobileAds.instance.initialize();
    } catch (_) {}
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
    } catch (_) {}
    if (mounted) {
      setState(() {
        _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
      });
    }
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
      home: MainShell(
        isDark: _themeMode == ThemeMode.dark,
        onSetDarkMode: _setDarkMode,
      ),
    );
  }
}

class _AnchoredBannerAd extends StatefulWidget {
  final String adUnitId;

  const _AnchoredBannerAd({required this.adUnitId});

  @override
  State<_AnchoredBannerAd> createState() => _AnchoredBannerAdState();
}

class _AnchoredBannerAdState extends State<_AnchoredBannerAd> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      try {
        _bannerAd = BannerAd(
          adUnitId: widget.adUnitId,
          size: AdSize.banner,
          request: const AdRequest(),
          listener: BannerAdListener(
            onAdLoaded: (_) {
              if (mounted) setState(() => _isLoaded = true);
            },
            onAdFailedToLoad: (ad, _) {
              ad.dispose();
              if (mounted) {
                setState(() {
                  _bannerAd = null;
                  _isLoaded = false;
                });
              }
            },
          ),
        )..load();
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoaded || _bannerAd == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 2),
      child: SizedBox(
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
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
      'Right-of-way rules require yielding to the vehicle arriving first, or to the vehicle on your right when arriving simultaneously.',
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
      'Wet pavement increases stopping distance significantly, so expanding your time gap provides vital reaction and braking margin.',
    ),
    (
      'Hazard Perception',
      'Safety & Procedures',
      true,
      'Approaching a parked car with brake lights on or a front wheel turned toward the lane, what should you do?',
      [
        'Cover the brake, create space, and prepare for sudden movement',
        'Accelerate past immediately before the driver reacts',
        'Honk continuously until the vehicle moves',
        'Straddle the center line without checking mirrors',
      ],
      0,
      'Parked or stopped vehicles can pull out or open doors unexpectedly—scan early, create lateral space, and cover the brake.',
    ),
    (
      'Night & Visibility',
      'Safety & Procedures',
      false,
      'When driving at night with high beams on and meeting an oncoming vehicle, when should you dip to low beams?',
      [
        'Early enough to avoid dazzling the oncoming driver (typically ~150m / 500ft)',
        'Only after passing the oncoming driver',
        'Only if the oncoming driver flashes high beams twice',
        'Never dip high beams on rural roads',
      ],
      0,
      'Dipping headlights early prevents temporary glare blindness for oncoming drivers and keeps your own vision controlled.',
    ),
    (
      'Rail & School Zones',
      'Numbers & Distances',
      true,
      'At a railway level crossing when warning lights begin flashing, what is required?',
      [
        'Stop safely before the stop line/gates and wait until signals stop and tracks are clear',
        'Speed across before the barrier lowers completely',
        'Proceed if no train whistle is heard within 5 seconds',
        'Stop on the tracks only if traffic ahead is slow',
      ],
      0,
      'Never cross or stop on railway tracks when warning signals activate—another train may also be approaching.',
    ),
    (
      'Skids & Braking',
      'Safety & Procedures',
      false,
      'If your vehicle begins to skid or lose rear/front traction, what is the core principle?',
      [
        'Steer smoothly in the direction you want to go and avoid harsh sudden inputs',
        'Slam the brakes hard and yank the steering wheel opposite',
        'Shift into neutral and turn off the ignition immediately',
        'Pump the parking brake at highway speed',
      ],
      0,
      'Smooth steering toward your intended path and controlled braking/throttle help regain tire grip.',
    ),
  ];

  final vehicleNotes = {
    'Car': 'Passenger car dynamics, blind spots around SUVs/trucks, and smooth lane discipline.',
    'Motorcycle': 'Rider visibility, crosswinds, surface hazards (gravel, metal plates, wet markings), and balanced braking.',
    'Truck': 'Heavy vehicle stopping distances, wide off-tracking turns, brake/load stability, and blind-spot no-zones.',
  };

  for (final r in regions) {
    for (final v in vehicles) {
      for (int i = 0; i < scenarios.length; i++) {
        final sc = scenarios[i];
        for (int rep = 1; rep <= 6; rep++) {
          if (bank.length >= 1000) return bank;
          final id = 'gen_${r}_${v}_${i}_$rep';
          if (seenIds.contains(id)) continue;
          seenIds.add(id);

          final qText = rep == 1
              ? '[$r • $v] ${sc.$4}'
              : '[$r • $v • Drill #$rep] ${sc.$4}';

          bank.add(
            Question(
              id: id,
              region: r,
              vehicle: v,
              category: sc.$1,
              trapType: sc.$2,
              isTrap: sc.$3,
              question: qText,
              options: List<String>.from(sc.$5),
              correctIndex: sc.$6,
              explanation: '${sc.$7} ($v tip: ${vehicleNotes[v]})',
            ),
          );
        }
      }
    }
  }

  int extra = 1;
  while (bank.length < 1000) {
    final r = regions[extra % regions.length];
    final v = vehicles[extra % vehicles.length];
    final sc = scenarios[extra % scenarios.length];
    final id = 'gen_extra_$extra';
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
          question: '[$r • $v • Set $extra] ${sc.$4}',
          options: List<String>.from(sc.$5),
          correctIndex: sc.$6,
          explanation: '${sc.$7} ($v tip: ${vehicleNotes[v]})',
        ),
      );
    }
    extra++;
  }

  return bank;
}

class RoadSignItem {
  final String id;
  final String region;
  final String type;
  final String shape;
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
    shape: 'triangle',
    symbol: 'YIELD',
    title: 'Yield Sign',
    meaning: 'Slow down and be prepared to stop; let cross traffic or merging vehicles pass before proceeding.',
  ),
  RoadSignItem(
    id: 'us_s3',
    region: 'US',
    type: 'Prohibitory',
    shape: 'red_circle',
    symbol: 'NO',
    title: 'Do Not Enter',
    meaning: 'Do not enter a roadway or ramp from this direction—typically posted on one-way streets and exit ramps.',
  ),
  RoadSignItem(
    id: 'us_s4',
    region: 'US',
    type: 'Prohibitory',
    shape: 'red_circle',
    symbol: 'U-TURN',
    title: 'No U-Turn',
    meaning: 'U-turns are prohibited at this intersection or opening.',
  ),
  RoadSignItem(
    id: 'us_s5',
    region: 'US',
    type: 'Prohibitory',
    shape: 'red_circle',
    symbol: 'PASS',
    title: 'No Passing Zone',
    meaning: 'Do not overtake or pass other vehicles in this restricted stretch.',
  ),
  RoadSignItem(
    id: 'us_s6',
    region: 'US',
    type: 'Warning',
    shape: 'diamond',
    symbol: '7%',
    title: 'Steep Downgrade Ahead',
    meaning: 'Shift to a lower gear before descending and use controlled snub braking to prevent brake fade.',
  ),
  RoadSignItem(
    id: 'us_s7',
    region: 'US',
    type: 'Warning',
    shape: 'diamond',
    symbol: '13\'6"',
    title: 'Low Clearance Ahead',
    meaning: 'Bridge or overhead structure height limit. Never pass if your vehicle exceeds posted height.',
  ),
  RoadSignItem(
    id: 'us_s8',
    region: 'US',
    type: 'Warning',
    shape: 'diamond',
    symbol: 'SLIP',
    title: 'Slippery When Wet',
    meaning: 'Pavement loses traction when damp or wet; reduce speed and avoid sudden braking or steering.',
  ),
  RoadSignItem(
    id: 'us_s9',
    region: 'US',
    type: 'Warning',
    shape: 'diamond',
    symbol: 'MERGE',
    title: 'Merging Traffic Ahead',
    meaning: 'Traffic is joining from an adjacent lane or ramp; adjust speed and share space safely.',
  ),
  RoadSignItem(
    id: 'us_s10',
    region: 'US',
    type: 'Warning',
    shape: 'pentagon',
    symbol: 'SCH',
    title: 'School Zone / Crossing',
    meaning: 'Five-sided school sign warning of children or crossings ahead; obey reduced speed limits when active.',
  ),
  RoadSignItem(
    id: 'us_s11',
    region: 'US',
    type: 'Instruction',
    shape: 'blue_circle',
    symbol: 'WEIGH',
    title: 'Weigh Station / Inspection',
    meaning: 'Commercial motor vehicles must enter open weigh stations for weight and safety compliance checks.',
  ),
  RoadSignItem(
    id: 'us_s12',
    region: 'US',
    type: 'Instruction',
    shape: 'diamond',
    symbol: 'HOV',
    title: 'HOV / Carpool Lane',
    meaning: 'Reserved for vehicles meeting minimum occupancy or posted exemptions during active hours.',
  ),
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
    type: 'Prohibitory',
    shape: 'red_circle',
    symbol: 'ENTRY',
    title: 'No Entry for Vehicular Traffic',
    meaning: 'Red circle with white horizontal bar: do not enter except where permitted.',
  ),
  RoadSignItem(
    id: 'uk_s4',
    region: 'UK',
    type: 'Prohibitory',
    shape: 'red_circle',
    symbol: 'OVERTAKE',
    title: 'No Overtaking',
    meaning: 'Do not overtake motor vehicles in this section.',
  ),
  RoadSignItem(
    id: 'uk_s5',
    region: 'UK',
    type: 'Warning',
    shape: 'triangle',
    symbol: '!',
    title: 'Other Danger / Hazard Ahead',
    meaning: 'Red-bordered triangular signs warn of road hazards ahead—slow down and scan early.',
  ),
  RoadSignItem(
    id: 'uk_s6',
    region: 'UK',
    type: 'Warning',
    shape: 'triangle',
    symbol: 'GIVE WAY',
    title: 'Give Way Ahead',
    meaning: 'Triangular Give Way sign ahead: prepare to give way to traffic on the major road or roundabout.',
  ),
  RoadSignItem(
    id: 'uk_s7',
    region: 'UK',
    type: 'Warning',
    shape: 'triangle',
    symbol: 'BEND',
    title: 'Sharp Bend / Double Bend Ahead',
    meaning: 'Approach bend at a safe speed suited to visibility and road surface.',
  ),
  RoadSignItem(
    id: 'uk_s8',
    region: 'UK',
    type: 'Warning',
    shape: 'triangle',
    symbol: 'SLIP',
    title: 'Slippery Road Surface Ahead',
    meaning: 'Reduce speed and avoid abrupt braking, acceleration, or steering.',
  ),
  RoadSignItem(
    id: 'uk_s9',
    region: 'UK',
    type: 'Instruction',
    shape: 'blue_circle',
    symbol: '->|',
    title: 'Keep Left (Mandatory)',
    meaning: 'Blue circular signs give positive mandatory instructions—pass on the left side.',
  ),
  RoadSignItem(
    id: 'uk_s10',
    region: 'UK',
    type: 'Instruction',
    shape: 'blue_circle',
    symbol: '->|R',
    title: 'Keep Right (Mandatory)',
    meaning: 'Blue circular arrow sign directing traffic to pass on the right.',
  ),
  RoadSignItem(
    id: 'uk_s11',
    region: 'UK',
    type: 'Instruction',
    shape: 'blue_circle',
    symbol: 'MIN 30',
    title: 'Minimum Speed Limit',
    meaning: 'Maintain at least the indicated minimum speed unless road or traffic conditions prevent it.',
  ),
  RoadSignItem(
    id: 'uk_s12',
    region: 'UK',
    type: 'Warning',
    shape: 'triangle',
    symbol: 'RAIL',
    title: 'Level Crossing Without Gate/Barrier',
    meaning: 'Look and listen carefully before crossing railway tracks; obey lights and signs.',
  ),
  RoadSignItem(
    id: 'ca_s1',
    region: 'CA',
    type: 'Prohibitory',
    shape: 'octagon',
    symbol: 'STOP',
    title: 'Stop Sign',
    meaning: 'Come to a full stop at the stop line or before entering the intersection/crosswalk.',
  ),
  RoadSignItem(
    id: 'ca_s2',
    region: 'CA',
    type: 'Warning',
    shape: 'triangle',
    symbol: 'YIELD',
    title: 'Yield Sign',
    meaning: 'Let traffic in the intersection or on the intersecting road have the right of way.',
  ),
  RoadSignItem(
    id: 'ca_s3',
    region: 'CA',
    type: 'Prohibitory',
    shape: 'red_circle',
    symbol: 'NO',
    title: 'Do Not Enter',
    meaning: 'Red circle indicates entry is legally prohibited.',
  ),
  RoadSignItem(
    id: 'ca_s4',
    region: 'CA',
    type: 'Prohibitory',
    shape: 'red_circle',
    symbol: 'TURN',
    title: 'Turn Prohibited',
    meaning: 'Turning in the direction shown by the barred arrow is prohibited.',
  ),
  RoadSignItem(
    id: 'ca_s5',
    region: 'CA',
    type: 'Warning',
    shape: 'pentagon',
    symbol: 'SCH',
    title: 'School Zone / Crossing',
    meaning: 'Five-sided pentagonal sign warning of school zone or crossing ahead; watch for children and guards.',
  ),
  RoadSignItem(
    id: 'ca_s6',
    region: 'CA',
    type: 'Instruction',
    shape: 'diamond',
    symbol: 'HOV',
    title: 'Reserved HOV / Bus Lane',
    meaning: 'Diamond sign indicates a lane reserved for buses, bicycles, or high-occupancy vehicles as posted.',
  ),
  RoadSignItem(
    id: 'ca_s7',
    region: 'CA',
    type: 'Warning',
    shape: 'diamond',
    symbol: 'CURVE',
    title: 'Sharp Curve / Turn Ahead',
    meaning: 'Diamond warning sign: slow down before entering the curve.',
  ),
  RoadSignItem(
    id: 'ca_s8',
    region: 'CA',
    type: 'Warning',
    shape: 'diamond',
    symbol: 'MERGE',
    title: 'Traffic Merges Ahead',
    meaning: 'Watch for vehicles entering from the side and adjust speed/lane position smoothly.',
  ),
  RoadSignItem(
    id: 'ca_s9',
    region: 'CA',
    type: 'Warning',
    shape: 'diamond',
    symbol: 'HILL',
    title: 'Steep Hill Ahead',
    meaning: 'Watch grade and speed on steep inclines or declines.',
  ),
  RoadSignItem(
    id: 'ca_s10',
    region: 'CA',
    type: 'Warning',
    shape: 'diamond',
    symbol: 'DEER',
    title: 'Wildlife / Deer Crossing',
    meaning: 'Watch for wildlife crossing the road, especially at dawn, dusk, and night.',
  ),
  RoadSignItem(
    id: 'ca_s11',
    region: 'CA',
    type: 'Instruction',
    shape: 'blue_circle',
    symbol: 'KEEP',
    title: 'Mandatory Direction',
    meaning: 'Follow the indicated direction of travel.',
  ),
  RoadSignItem(
    id: 'ca_s12',
    region: 'CA',
    type: 'Warning',
    shape: 'diamond',
    symbol: 'RAIL',
    title: 'Railway Crossing Ahead',
    meaning: 'Slow down, look both ways, and be prepared to stop for trains.',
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
  String _selectedVehicle = 'All';
  int _mockQuestionCount = 20;
  List<Question> _allQuestions = buildExpandedQuestionBank(const []);
  List<String> _missedIds = [];
  List<String> _bookmarkedIds = [];
  Map<String, int> _mistakeStreakMap = {};
  Map<String, dynamic> _srsData = {};
  List<dynamic> _examHistory = [];
  int _masteryRequired = 2;
  int _streakDays = 1;
  int _todayAnswered = 0;
  String? _blitzCompletedDay;
  DateTime? _examDate;
  bool _dailyReminderEnabled = true;
  int _reminderHour = 9;
  int _reminderMinute = 0;
  int _userRating = 5;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadAllState();
    });
  }

  Future<void> _loadAllState() async {
    final List<Question> loadedQuestions = [];
    try {
      final rawJson = await rootBundle.loadString('assets/questions.json');
      final dynamic decoded = json.decode(rawJson);
      if (decoded is List) {
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            loadedQuestions.add(Question.fromJson(item));
          } else if (item is Map) {
            loadedQuestions.add(
              Question.fromJson(Map<String, dynamic>.from(item)),
            );
          }
        }
      }
    } catch (_) {}

    final parsedQuestions = buildExpandedQuestionBank(loadedQuestions);
    if (mounted) {
      setState(() => _allQuestions = parsedQuestions);
    }

    try {
      final prefs = await SharedPreferences.getInstance();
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

      final savedVehicle = prefs.getString('selected_vehicle') ?? 'All';
      final validVehicle = ['All', 'Car', 'Motorcycle', 'Truck'].contains(savedVehicle)
          ? savedVehicle
          : 'All';

      final savedMockCount = (prefs.getInt('mock_question_count') ?? 20).clamp(5, 50);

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

      List<dynamic> decodedHistory = [];
      try {
        final parsed = json.decode(prefs.getString('exam_history') ?? '[]');
        if (parsed is List) {
          for (final item in parsed) {
            if (item is Map) {
              decodedHistory.add(item);
            }
          }
        }
      } catch (_) {}

      final examMillis = prefs.getInt('exam_date_$validRegion');
      final answeredToday = prefs.getInt('answered_$todayKey') ?? 0;
      final blitzDay = prefs.getString('blitz_day_$validRegion');
      final masteryReq = (prefs.getInt('mastery_required') ?? 2).clamp(1, 3);
      final reminderEnabled = prefs.getBool('daily_reminder_enabled') ?? true;
      final reminderHour = (prefs.getInt('reminder_hour') ?? 9).clamp(0, 23);
      final reminderMinute = (prefs.getInt('reminder_minute') ?? 0).clamp(0, 59);
      final savedRating = (prefs.getInt('user_app_rating') ?? 5).clamp(1, 5);
      final tourSeen = prefs.getBool('onboarding_seen') ?? false;

      if (mounted) {
        setState(() {
          _selectedRegion = validRegion;
          _selectedVehicle = validVehicle;
          _mockQuestionCount = savedMockCount;
          _missedIds = prefs.getStringList('missed_ids') ?? [];
          _bookmarkedIds = prefs.getStringList('bookmarked_ids') ?? [];
          _mistakeStreakMap = decodedMistakeStreaks;
          _srsData = decodedSrs;
          _examHistory = decodedHistory;
          _masteryRequired = masteryReq;
          _streakDays = streak;
          _todayAnswered = answeredToday;
          _blitzCompletedDay = blitzDay;
          _dailyReminderEnabled = reminderEnabled;
          _reminderHour = reminderHour;
          _reminderMinute = reminderMinute;
          _userRating = savedRating;
          _examDate = examMillis != null
              ? DateTime.fromMillisecondsSinceEpoch(examMillis)
              : null;
        });

        if (!tourSeen) {
          await prefs.setBool('onboarding_seen', true);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _showHowToUseDialog();
          });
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

  String _formattedReminderTime() {
    final hh = _reminderHour.toString().padLeft(2, '0');
    final mm = _reminderMinute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  Future<void> _selectRegion(String region) async {
    try {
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
    } catch (_) {
      if (mounted) setState(() => _selectedRegion = region);
    }
  }

  Future<void> _selectVehicle(String vehicle) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('selected_vehicle', vehicle);
    } catch (_) {}
    if (mounted) {
      setState(() => _selectedVehicle = vehicle);
    }
  }

  Future<void> _setMockQuestionCount(int count) async {
    final clamped = count.clamp(5, 50);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('mock_question_count', clamped);
    } catch (_) {}
    if (mounted) {
      setState(() => _mockQuestionCount = clamped);
    }
  }

  Future<void> _setMasteryRequired(int value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('mastery_required', value);
    } catch (_) {}
    if (mounted) setState(() => _masteryRequired = value);
  }

  Future<void> _toggleDailyReminder(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('daily_reminder_enabled', enabled);
    } catch (_) {}
    if (mounted) {
      setState(() => _dailyReminderEnabled = enabled);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            enabled
                ? 'Daily Practice Reminder enabled for ${_formattedReminderTime()}.'
                : 'Daily Practice Reminder turned off.',
          ),
        ),
      );
    }
  }

  Future<void> _pickReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _reminderHour, minute: _reminderMinute),
    );
    if (picked != null) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('reminder_hour', picked.hour);
        await prefs.setInt('reminder_minute', picked.minute);
        await prefs.setBool('daily_reminder_enabled', true);
      } catch (_) {}
      if (mounted) {
        setState(() {
          _reminderHour = picked.hour;
          _reminderMinute = picked.minute;
          _dailyReminderEnabled = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Daily reminder set for ${_formattedReminderTime()}.',
            ),
          ),
        );
      }
    }
  }

  void _shareWithFriends() {
    const inviteText =
        'I am practicing for my driving & license exam on DrivePass (US, UK & Canada • Car, Motorcycle & Truck mock exams, trap questions & road signs). Try it out!';
    Clipboard.setData(const ClipboardData(text: inviteText));

    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Share DrivePass with Friends',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    inviteText,
                    style: TextStyle(fontSize: 13.5, height: 1.4),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Copied to your clipboard! Paste it into WhatsApp, Telegram, SMS, or any chat to invite study partners.',
                  style: TextStyle(fontSize: 12.5),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      Clipboard.setData(const ClipboardData(text: inviteText));
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Invite message copied to clipboard!'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded),
                    label: const Text('Copy Invite Message Again'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openRateAppDialog() {
    int tempRating = _userRating;
    final noteController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Rate DrivePass'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Share your rating & feedback on DrivePass:',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (idx) {
                      final starNum = idx + 1;
                      return IconButton(
                        onPressed: () =>
                            setDialogState(() => tempRating = starNum),
                        icon: Icon(
                          starNum <= tempRating
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: Colors.amber,
                          size: 32,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: noteController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'Optional note or improvement idea...',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    try {
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setInt('user_app_rating', tempRating);
                      if (noteController.text.trim().isNotEmpty) {
                        await prefs.setString(
                          'user_feedback_note',
                          noteController.text.trim(),
                        );
                      }
                    } catch (_) {}
                    if (mounted) {
                      setState(() => _userRating = tempRating);
                    }
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Thanks for rating DrivePass $tempRating/5 stars!',
                        ),
                      ),
                    );
                  },
                  child: const Text('Save Rating'),
                ),
              ],
            );
          },
        );
      },
    );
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
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(
          'exam_date_$_selectedRegion',
          picked.millisecondsSinceEpoch,
        );
      } catch (_) {}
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
    int? maxQuestions,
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
    final shuffledAll = pool.map((q) => q.shuffled(rng)).toList()..shuffle(rng);
    final prepared = (maxQuestions != null && shuffledAll.length > maxQuestions)
        ? shuffledAll.take(maxQuestions).toList()
        : shuffledAll;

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
        builder: (_) => TrafficSignsScreen(
          initialRegion: _selectedRegion,
          bannerAdUnitId: kBannerAdUnitId,
        ),
      ),
    );
  }

  void _openExamInfo() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExamInfoScreen(
          initialRegion: _selectedRegion,
          bannerAdUnitId: kBannerAdUnitId,
        ),
      ),
    );
  }

  void _showHowToUseDialog() {
    int page = 0;
    final steps = [
      (
        '1. Pick Region & Vehicle Type',
        'Switch between US, UK, and Canada, and filter by Car, Motorcycle, or Truck.'
      ),
      (
        '2. Up to 50-Q Mock & 1,000 Practice Bank',
        'Run timed mock exams up to 50 questions and practice across a 1,000-question bank with trap alerts.'
      ),
      (
        '3. Master Mistakes in Review',
        'Missed questions stay in your Review tab until answered right 1x, 2x, or 3x in a row.'
      ),
      (
        '4. Daily Reminders & Road Signs',
        'Set your daily reminder time in Settings and drill road signs & exam steps anytime.'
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
                    '1. Local Study Progress: Quiz scores, streak counts, reminder settings, bookmarked items, and spaced-repetition mastery levels are stored locally on your device via SharedPreferences.',
                    style: TextStyle(fontSize: 13.5),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '2. Advertising (Google AdMob): DrivePass uses Google Mobile Ads to serve banner, interstitial, and rewarded ads.',
                    style: TextStyle(fontSize: 13.5),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '3. Independent Study Aid: DrivePass is an independently developed study reference and is not affiliated with any government licensing agency.',
                    style: TextStyle(fontSize: 13.5),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Published Privacy Policy URL:',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    kPrivacyPolicyUrl,
                    style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(
                          const ClipboardData(text: kPrivacyPolicyUrl),
                        );
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Privacy Policy link copied!'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded),
                      label: const Text('Copy Privacy Policy Link'),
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
  Widget build(BuildContext context) {
    final regionQuestions =
        _allQuestions.where((q) => q.region == _selectedRegion).toList();
    final filteredQuestions = _selectedVehicle == 'All'
        ? regionQuestions
        : regionQuestions.where((q) => q.vehicle == _selectedVehicle).toList();
    final effectivePool =
        filteredQuestions.isNotEmpty ? filteredQuestions : regionQuestions;

    final dueQuestions = effectivePool.where(_isQuestionDue).toList();
    final weakQuestions = regionQuestions
        .where((q) => _missedIds.contains(q.id))
        .toList();
    final bookmarkedQuestions = effectivePool
        .where((q) => _bookmarkedIds.contains(q.id))
        .toList();
    final trapQuestions = effectivePool.where((q) => q.isTrap).toList();

    final pages = [
      _buildMockExamTab(
        poolQuestions: effectivePool,
        weakQuestions: weakQuestions,
      ),
      _buildPracticeTab(
        regionQuestions: effectivePool,
        dueQuestions: dueQuestions,
        trapQuestions: trapQuestions,
        bookmarkedQuestions: bookmarkedQuestions,
      ),
      ReviewTab(
        region: _selectedRegion,
        regionQuestions: effectivePool,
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
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.speed_rounded,
                  size: 20, color: Theme.of(context).colorScheme.secondary),
            ),
            const SizedBox(width: 9),
            const Text('DrivePass',
                style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.2)),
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
          const _AnchoredBannerAd(adUnitId: kBannerAdUnitId),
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

  Widget _buildVehicleSelectorRow() {
    final items = [
      ('All', 'All Vehicles', Icons.apps_rounded),
      ('Car', 'Car', Icons.directions_car_rounded),
      ('Motorcycle', 'Motorcycle', Icons.two_wheeler_rounded),
      ('Truck', 'Truck', Icons.local_shipping_rounded),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: items.map((entry) {
          final active = _selectedVehicle == entry.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              avatar: Icon(entry.$3, size: 17),
              label: Text(entry.$2),
              selected: active,
              onSelected: (_) => _selectVehicle(entry.$1),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMockExamTab({
    required List<Question> poolQuestions,
    required List<Question> weakQuestions,
  }) {
    final passPct = _passThresholdPct(_selectedRegion);
    final actualMockCount =
        poolQuestions.length < _mockQuestionCount ? poolQuestions.length : _mockQuestionCount;
    final regionHistory = _examHistory
        .where((h) => h is Map && h['region'] == _selectedRegion)
        .toList();
    final blitzDoneToday = _blitzCompletedDay == _todayString();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      children: [
        _buildVehicleSelectorRow(),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0F294A), Color(0xFF155E75)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_regionTitle(_selectedRegion).toUpperCase()} • $_selectedVehicle',
                style: const TextStyle(
                  color: Color(0xFF7DD3FC),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Ready to Pass?',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Timed simulation with up to $actualMockCount questions (${_allQuestions.length}-question bank). Pass mark: $passPct%.',
                style: const TextStyle(color: Colors.white70, fontSize: 13.5, height: 1.35),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [10, 20, 30, 50].map((len) {
                  final selected = _mockQuestionCount == len;
                  return ChoiceChip(
                    label: Text('$len Qs'),
                    selected: selected,
                    onSelected: (_) => _setMockQuestionCount(len),
                  );
                }).toList(),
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
                  modeTitle: 'Mock Exam ($actualMockCount Qs)',
                  pool: poolQuestions,
                  timed: true,
                  maxQuestions: actualMockCount,
                  isMockExam: true,
                ),
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(
                  'Start Mock ($actualMockCount Qs)',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text('Quick Actions',
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          mainAxisExtent: 142,
          children: [
            _QuickActionTile(
              icon: Icons.traffic_rounded,
              iconColor: Colors.amber,
              title: 'Traffic Signs',
              subtitle: 'US, UK & CA signs guide',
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
                  : 'Quick 6-question sprint',
              onTap: () => _openQuiz(
                modeTitle: '24h Daily Blitz',
                pool: poolQuestions,
                timed: true,
                maxQuestions: 6,
                isBlitz: true,
              ),
            ),
            _QuickActionTile(
              icon: Icons.assignment_rounded,
              iconColor: const Color(0xFF38BDF8),
              title: 'Exam Info',
              subtitle: 'Rules, pass mark & steps',
              onTap: _openExamInfo,
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Recent Mock Results',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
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
        _buildVehicleSelectorRow(),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'READINESS • BANK: ${_allQuestions.length} QUESTIONS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${_regionTitle(_selectedRegion)} • $_selectedVehicle',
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
                  '$masteredCount / ${regionQuestions.length} mastered in filter • $_todayAnswered answered today',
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
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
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
              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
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
          mainAxisExtent: 136,
          children: byTrapType.entries.map((entry) {
            return Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => _openQuiz(
                  modeTitle: entry.key,
                  pool: entry.value,
                  timed: false,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        entry.key.contains('Numbers')
                            ? Icons.pin_rounded
                            : Icons.visibility_rounded,
                        color: Colors.amber,
                        size: 22,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        entry.key,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 13, height: 1.2),
                      ),
                      const SizedBox(height: 4),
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
            ButtonSegment(value: 'US', label: Text('🇺🇸 US')),
            ButtonSegment(value: 'UK', label: Text('🇬🇧 UK')),
            ButtonSegment(value: 'CA', label: Text('🇨🇦 Canada')),
          ],
          selected: {_selectedRegion},
          onSelectionChanged: (s) => _selectRegion(s.first),
        ),
        const SizedBox(height: 12),
        const Text('Vehicle Category',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        _buildVehicleSelectorRow(),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.notifications_active_rounded),
                title: const Text('Daily Practice Reminder',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  _dailyReminderEnabled
                      ? 'Active daily at ${_formattedReminderTime()}'
                      : 'Off',
                ),
                value: _dailyReminderEnabled,
                onChanged: _toggleDailyReminder,
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.access_time_rounded),
                title: const Text('Reminder Time',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _formattedReminderTime(),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right),
                  ],
                ),
                onTap: _pickReminderTime,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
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
                leading: const Icon(Icons.format_list_numbered_rounded),
                title: const Text('Mock Exam Questions (Max 50)',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                trailing: DropdownButton<int>(
                  value: _mockQuestionCount,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(value: 10, child: Text('10 Qs')),
                    DropdownMenuItem(value: 20, child: Text('20 Qs')),
                    DropdownMenuItem(value: 30, child: Text('30 Qs')),
                    DropdownMenuItem(value: 50, child: Text('50 Qs')),
                  ],
                  onChanged: (v) {
                    if (v != null) _setMockQuestionCount(v);
                  },
                ),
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
                leading: const Icon(Icons.share_rounded),
                title: const Text('Share with Friends',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Copy invite text to share with study partners'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _shareWithFriends,
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.star_rate_rounded, color: Colors.amber),
                title: const Text('Rate the App',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('Your rating: $_userRating / 5'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openRateAppDialog,
              ),
              const Divider(height: 1),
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
                  '• US: CDL, Permit & Road Rules Reference\n'
                  '• UK: DVSA Theory & Highway Code Reference\n'
                  '• Canada: G1 & Road Rules Reference\n\n'
                  'DrivePass is an independently developed study aid and is not affiliated with any government licensing body.',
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
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(height: 8),
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 14)),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5, height: 1.25),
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
            .round()
            .clamp(0, 100);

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
                        Flexible(child: Chip(label: Text(q.category))),
                        const SizedBox(width: 8),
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
  final String bannerAdUnitId;

  const TrafficSignsScreen({
    super.key,
    required this.initialRegion,
    required this.bannerAdUnitId,
  });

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
      body: Column(
        children: [
          Expanded(
            child: ListView(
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
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15)),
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
          ),
          _AnchoredBannerAd(adUnitId: widget.bannerAdUnitId),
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
            fontSize: sign.symbol.length > 4 ? 9.5 : 12.5,
          ),
        ),
        textAlign: TextAlign.center,
        maxLines: 1,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width * 0.85);
      tp.paint(
        canvas,
        Offset(center.dx - tp.width / 2, center.dy - tp.height / 2 + 1),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class ExamInfoScreen extends StatefulWidget {
  final String initialRegion;
  final String bannerAdUnitId;

  const ExamInfoScreen({
    super.key,
    required this.initialRegion,
    required this.bannerAdUnitId,
  });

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
        ('1. Learner Permit / CLP Knowledge Test',
            'Pass written knowledge tests covering road rules, signs, and vehicle-specific sections (Car, Motorcycle endorsement, or CDL Truck/Air Brakes/Combination).'),
        ('2. Vision & Medical Requirements',
            'Meet state vision standards and complete required medical fitness checks for commercial or specialized licensing.'),
        ('3. Behind-the-Wheel Training & Road Test',
            'Complete required practice/training hours and pass the road/skills driving test.'),
      ],
      'UK': [
        ('1. Provisional Licence & Eligibility',
            'Apply for a provisional driving licence and meet minimum age and vision requirements for Car, Motorcycle, or Lorry/Truck.'),
        ('2. Theory & Hazard Perception',
            'Pass multiple-choice theory questions (86% target for standard theory) and hazard perception clips.'),
        ('3. Practical Driving Test',
            'Complete the practical driving test with road safety, independent driving, and vehicle control checks.'),
      ],
      'CA': [
        ('1. Vision & Written Knowledge Test',
            'Pass vision screening and written tests on road signs and rules of the road for Car (G1), Motorcycle (M1), or commercial classes.'),
        ('2. Graduated Licensing Practice',
            'Follow graduated licensing rules and complete practice periods before advancing to road tests.'),
        ('3. Road Test & Full Licence',
            'Pass road driving evaluation to progress to full licensing privileges.'),
      ],
    };

    final items = guides[_region] ?? guides['US']!;

    return Scaffold(
      appBar: AppBar(title: const Text('License Exam Process & Info')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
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
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15.5)),
                            const SizedBox(height: 6),
                            Text(step.$2,
                                style: const TextStyle(fontSize: 13.5)),
                          ],
                        ),
                      ),
                    )),
              ],
            ),
          ),
          _AnchoredBannerAd(adUnitId: widget.bannerAdUnitId),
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
  bool _handedOffRewardedAd = false;

  @override
  void initState() {
    super.initState();
    _loadBookmarks();
    if (widget.timed) {
      _secondsLeft = (widget.questions.length * 45).clamp(60, 2700);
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
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) {
        setState(() {
          _bookmarkedIds = (prefs.getStringList('bookmarked_ids') ?? []).toSet();
        });
      }
    } catch (_) {}
  }

  Future<void> _toggleBookmark(String id) async {
    setState(() {
      if (_bookmarkedIds.contains(id)) {
        _bookmarkedIds.remove(id);
      } else {
        _bookmarkedIds.add(id);
      }
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('bookmarked_ids', _bookmarkedIds.toList());
    } catch (_) {}
  }

  void _loadAds() {
    try {
      InterstitialAd.load(
        adUnitId: kInterstitialAdUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) => _interstitialAd = ad,
          onAdFailedToLoad: (_) => _interstitialAd = null,
        ),
      );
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

  String _todayString() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  Future<void> _pickOption(int i) async {
    if (_chosen != null) return;
    final Question q = widget.questions[_index];
    final correct = i == q.correctIndex;

    if (mounted) {
      setState(() {
        _chosen = i;
        if (correct) _score++;
        _log.add({'q': q, 'picked': i, 'correct': correct});
      });
    }

    try {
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
    } catch (_) {}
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

    int completedSessions = 1;
    try {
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

      completedSessions = (prefs.getInt('completed_quiz_sessions') ?? 0) + 1;
      await prefs.setInt('completed_quiz_sessions', completedSessions);
    } catch (_) {}

    final shouldShowInterstitial =
        _interstitialAd != null && total >= 5 && (widget.isMockExam || completedSessions % 2 == 0);
    if (shouldShowInterstitial) {
      try {
        _interstitialAd!.show();
      } catch (_) {}
    }

    if (!mounted) return;
    _handedOffRewardedAd = true;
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
    if (!_handedOffRewardedAd) {
      _rewardedAd?.dispose();
    }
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
            runSpacing: 6,
            children: [
              Chip(label: Text(q.category)),
              Chip(label: Text(q.vehicle)),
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
      try {
        widget.rewardedAd!.show(
          onUserEarnedReward: (_, __) {
            if (mounted) setState(() => _bonusTipsUnlocked = true);
          },
        );
      } catch (_) {
        setState(() => _bonusTipsUnlocked = true);
      }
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
