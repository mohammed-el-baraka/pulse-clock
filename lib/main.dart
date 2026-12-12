import 'package:material_ui/material_ui.dart';

import 'screens/habits_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/stopwatch_screen.dart';
import 'screens/timer_screen.dart';
import 'screens/todos_screen.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';
import 'widgets/coach_mark_overlay.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.instance.init();
  runApp(const PulseClockApp());
}

class PulseClockApp extends StatefulWidget {
  const PulseClockApp({super.key, this.storage});

  final StorageService? storage;

  @override
  State<PulseClockApp> createState() => _PulseClockAppState();
}

class _PulseClockAppState extends State<PulseClockApp> {
  static const Color _lightPurpleSeed = Color(0xFFA78BFA);

  late final StorageService _storage = widget.storage ?? StorageService();
  ThemeMode _themeMode = ThemeMode.light;
  bool _showTour = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadInitialState();
  }

  Future<void> _loadInitialState() async {
    final savedDark = await _storage.loadDarkMode();
    final seenOnboarding = await _storage.hasSeenOnboarding();
    if (!mounted) return;
    setState(() {
      if (savedDark != null) {
        _themeMode = savedDark ? ThemeMode.dark : ThemeMode.light;
      }
      _showTour = !seenOnboarding;
      _loaded = true;
    });
  }

  Future<void> _toggleTheme() async {
    final nextIsDark = _themeMode != ThemeMode.dark;
    setState(() {
      _themeMode = nextIsDark ? ThemeMode.dark : ThemeMode.light;
    });
    await _storage.saveDarkMode(nextIsDark);
  }

  Future<void> _finishTour() async {
    await _storage.setOnboardingSeen();
    if (!mounted) return;
    setState(() => _showTour = false);
  }

  void _replayTour() {
    setState(() => _showTour = true);
  }

  ThemeData _buildTheme(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: _lightPurpleSeed,
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: brightness == Brightness.light
          ? const Color(0xFFFBF8FF)
          : scheme.surface,
      navigationBarTheme: NavigationBarThemeData(
        indicatorColor: scheme.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pulse Clock',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      home: !_loaded
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : HomeShell(
              isDark: _themeMode == ThemeMode.dark,
              onToggleTheme: _toggleTheme,
              showTour: _showTour,
              onTourFinished: _finishTour,
              onReplayTour: _replayTour,
              storage: _storage,
            ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.isDark,
    required this.onToggleTheme,
    required this.showTour,
    required this.onTourFinished,
    required this.onReplayTour,
    required this.storage,
  });

  final bool isDark;
  final VoidCallback onToggleTheme;
  final bool showTour;
  final VoidCallback onTourFinished;
  final VoidCallback onReplayTour;
  final StorageService storage;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;
  int _tourStep = 0;

  final GlobalKey _startButtonKey = GlobalKey();
  final GlobalKey _stopwatchTabKey = GlobalKey();
  final GlobalKey _todosTabKey = GlobalKey();
  final GlobalKey _habitsTabKey = GlobalKey();
  final GlobalKey _wrappedButtonKey = GlobalKey();

  static const _titles = ['Timer', 'Stopwatch', 'To-Dos', 'Habits'];

  late final List<Widget> _pages = [
    TimerScreen(
      storage: widget.storage,
      startButtonKey: _startButtonKey,
      onStartTapped: () {
        if (widget.showTour && _tourStep == 0) {
          setState(() => _tourStep = 1);
        }
      },
    ),
    const StopwatchScreen(),
    TodosScreen(storage: widget.storage),
    HabitsScreen(
      storage: widget.storage,
      wrappedButtonKey: _wrappedButtonKey,
      onWrappedTapped: () {
        if (widget.showTour && _tourStep == 4) {
          widget.onTourFinished();
        }
      },
    ),
  ];

  @override
  void didUpdateWidget(covariant HomeShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.showTour && widget.showTour) {
      setState(() {
        _selectedIndex = 0;
        _tourStep = 0;
      });
    }
  }

  List<CoachMarkStep> get _steps => [
        CoachMarkStep(
          targetKey: _startButtonKey,
          title: 'Background Timer',
          description:
              'Start a countdown and leave the app—Pulse Clock schedules a real alarm notification.',
          stepNumber: 1,
          totalSteps: 5,
        ),
        CoachMarkStep(
          targetKey: _stopwatchTabKey,
          title: 'Precision Stopwatch',
          description:
              'Track centiseconds and record laps with Fastest & Slowest split badges.',
          stepNumber: 2,
          totalSteps: 5,
        ),
        CoachMarkStep(
          targetKey: _todosTabKey,
          title: 'Time-Limited To-Dos',
          description:
              'Set 24h, 7d, 30d, or Forever limits so old tasks never pile up.',
          stepNumber: 3,
          totalSteps: 5,
        ),
        CoachMarkStep(
          targetKey: _habitsTabKey,
          title: 'Good & Bad Habit Vaults',
          description:
              'Build good habits and track clean days vs. slips for bad habits.',
          stepNumber: 4,
          totalSteps: 5,
        ),
        CoachMarkStep(
          targetKey: _wrappedButtonKey,
          title: 'Year Wrapped',
          description:
              'Open your Year in Review anytime to see streaks, clean days, and your persona!',
          stepNumber: 5,
          totalSteps: 5,
        ),
      ];

  void _onTabSelected(int index) {
    setState(() {
      _selectedIndex = index;
      if (widget.showTour) {
        if (_tourStep == 1 && index == 1) {
          _tourStep = 2;
        } else if (_tourStep == 2 && index == 2) {
          _tourStep = 3;
        } else if (_tourStep == 3 && index == 3) {
          _tourStep = 4;
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final steps = _steps;
    final activeStep =
        widget.showTour && _tourStep < steps.length ? steps[_tourStep] : null;

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            title: Text(
              _titles[_selectedIndex],
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            centerTitle: false,
            backgroundColor: Colors.transparent,
            actions: [
              IconButton(
                tooltip: 'Settings',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => SettingsScreen(
                        storage: widget.storage,
                        isDark: widget.isDark,
                        onToggleTheme: widget.onToggleTheme,
                        onReplayTour: widget.onReplayTour,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.settings_rounded),
              ),
              IconButton(
                tooltip: widget.isDark
                    ? 'Switch to light mode'
                    : 'Switch to dark mode',
                onPressed: widget.onToggleTheme,
                icon: Icon(
                  widget.isDark
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: IndexedStack(
            index: _selectedIndex,
            children: _pages,
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: _onTabSelected,
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.hourglass_empty_rounded),
                selectedIcon: Icon(Icons.hourglass_bottom_rounded),
                label: 'Timer',
              ),
              NavigationDestination(
                icon: Padding(
                  key: _stopwatchTabKey,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 2,
                  ),
                  child: const Icon(Icons.timer_outlined),
                ),
                selectedIcon: const Icon(Icons.timer_rounded),
                label: 'Stopwatch',
              ),
              NavigationDestination(
                icon: Padding(
                  key: _todosTabKey,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 2,
                  ),
                  child: const Icon(Icons.check_circle_outline_rounded),
                ),
                selectedIcon: const Icon(Icons.check_circle_rounded),
                label: 'To-Dos',
              ),
              NavigationDestination(
                icon: Padding(
                  key: _habitsTabKey,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 2,
                  ),
                  child: const Icon(Icons.auto_awesome_outlined),
                ),
                selectedIcon: const Icon(Icons.auto_awesome_rounded),
                label: 'Habits',
              ),
            ],
          ),
        ),
        if (activeStep != null)
          CoachMarkOverlay(
            step: activeStep,
            onSkip: widget.onTourFinished,
          ),
      ],
    );
  }
}
