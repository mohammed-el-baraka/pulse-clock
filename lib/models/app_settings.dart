enum VibrationPattern { gentle, strong, continuous }

class AppSettings {
  const AppSettings({
    this.alarmSoundEnabled = true,
    this.vibrationEnabled = true,
    this.vibrationPattern = VibrationPattern.strong,
  });

  final bool alarmSoundEnabled;
  final bool vibrationEnabled;
  final VibrationPattern vibrationPattern;

  AppSettings copyWith({
    bool? alarmSoundEnabled,
    bool? vibrationEnabled,
    VibrationPattern? vibrationPattern,
  }) {
    return AppSettings(
      alarmSoundEnabled: alarmSoundEnabled ?? this.alarmSoundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      vibrationPattern: vibrationPattern ?? this.vibrationPattern,
    );
  }
}
