import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../services/storage_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.storage,
    required this.isDark,
    required this.onToggleTheme,
    required this.onReplayTour,
  });

  final StorageService storage;
  final bool isDark;
  final VoidCallback onToggleTheme;
  final VoidCallback onReplayTour;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AppSettings _settings = const AppSettings();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loaded = await widget.storage.loadSettings();
    if (!mounted) return;
    setState(() {
      _settings = loaded;
      _loading = false;
    });
  }

  Future<void> _update(AppSettings next) async {
    setState(() => _settings = next);
    await widget.storage.saveSettings(next);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                Text(
                  'Timer Alarm & Alerts',
                  style: textTheme.titleSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  elevation: 0,
                  color: scheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        secondary: Icon(
                          Icons.alarm_rounded,
                          color: scheme.primary,
                        ),
                        title: const Text('Phone Alarm Sound'),
                        subtitle: const Text(
                          'Ring with your default phone alarm when timer ends',
                        ),
                        value: _settings.alarmSoundEnabled,
                        onChanged: (v) =>
                            _update(_settings.copyWith(alarmSoundEnabled: v)),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        secondary: Icon(
                          Icons.vibration_rounded,
                          color: scheme.primary,
                        ),
                        title: const Text('Vibration'),
                        subtitle: const Text(
                          'Vibrate when timer finishes',
                        ),
                        value: _settings.vibrationEnabled,
                        onChanged: (v) {
                          if (v) HapticFeedback.mediumImpact();
                          _update(_settings.copyWith(vibrationEnabled: v));
                        },
                      ),
                      if (_settings.vibrationEnabled)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Vibration Pattern',
                                style: textTheme.labelLarge,
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                width: double.infinity,
                                child: SegmentedButton<VibrationPattern>(
                                  segments: const [
                                    ButtonSegment(
                                      value: VibrationPattern.gentle,
                                      label: Text('Gentle'),
                                    ),
                                    ButtonSegment(
                                      value: VibrationPattern.strong,
                                      label: Text('Strong'),
                                    ),
                                    ButtonSegment(
                                      value: VibrationPattern.continuous,
                                      label: Text('Continuous'),
                                    ),
                                  ],
                                  selected: {_settings.vibrationPattern},
                                  onSelectionChanged: (sel) {
                                    HapticFeedback.heavyImpact();
                                    _update(
                                      _settings.copyWith(
                                        vibrationPattern: sel.first,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Appearance & Help',
                  style: textTheme.titleSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  elevation: 0,
                  color: scheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        secondary: Icon(
                          widget.isDark
                              ? Icons.dark_mode_rounded
                              : Icons.light_mode_rounded,
                          color: scheme.primary,
                        ),
                        title: const Text('Dark Mode'),
                        subtitle: const Text('Light purple Material 3 theme'),
                        value: widget.isDark,
                        onChanged: (_) => widget.onToggleTheme(),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: Icon(
                          Icons.explore_outlined,
                          color: scheme.primary,
                        ),
                        title: const Text('Replay Interactive Tour'),
                        subtitle: const Text(
                          'Walk through all features step by step',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          Navigator.of(context).pop();
                          widget.onReplayTour();
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
