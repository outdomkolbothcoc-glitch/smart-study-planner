import 'dart:async';
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smart_study_planner/services/app_preference_service.dart';
import 'package:smart_study_planner/services/notification_service.dart';
import 'package:vibration/vibration.dart';

class FocusTimerScreen extends StatefulWidget {
  final Future<void> Function(int) onSessionCompleted;

  const FocusTimerScreen({super.key, required this.onSessionCompleted});

  @override
  State<FocusTimerScreen> createState() => _FocusTimerScreenState();
}

class _FocusTimerStore extends ChangeNotifier {
  _FocusTimerStore._();

  static final _FocusTimerStore instance = _FocusTimerStore._();

  int selectedFocusMinutes = 0;
  int selectedFocusSeconds = 0;
  int totalSeconds = 0;
  bool isRunning = false;
  bool isSaving = false;
  bool hasCompletedSession = false;

  Timer? _timer;

  void changeDuration(Duration duration) {
    if (isRunning || isSaving) return;

    final seconds = math.max(1, duration.inSeconds);
    selectedFocusSeconds = seconds;
    selectedFocusMinutes = math.max(1, (seconds / 60).ceil());
    totalSeconds = seconds;
    hasCompletedSession = false;
    notifyListeners();
  }

  void start(Future<void> Function(int completedSeconds) onCompleted) {
    if (isRunning || isSaving || selectedFocusSeconds == 0) return;

    if (totalSeconds == 0) {
      totalSeconds = selectedFocusSeconds;
    }

    isRunning = true;
    hasCompletedSession = false;
    notifyListeners();

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (totalSeconds > 1) {
        totalSeconds--;
        notifyListeners();
        return;
      }

      timer.cancel();
      _timer = null;
      totalSeconds = 0;
      isRunning = false;
      hasCompletedSession = true;
      notifyListeners();

      isSaving = true;
      await onCompleted(selectedFocusSeconds);

      isSaving = false;
      notifyListeners();
    });
  }

  void pause() {
    _timer?.cancel();
    _timer = null;
    isRunning = false;
    notifyListeners();
  }

  void reset() {
    _timer?.cancel();
    _timer = null;
    totalSeconds = selectedFocusSeconds;
    isRunning = false;
    hasCompletedSession = false;
    notifyListeners();
  }
}

class _FocusTimerScreenState extends State<FocusTimerScreen>
    with TickerProviderStateMixin {
  int selectedFocusMinutes = 0;
  int selectedFocusSeconds = 0;
  int totalSeconds = 0;

  bool isRunning = false;
  bool isSaving = false;
  bool hasCompletedSession = false;

  final List<int> focusOptions = [15, 30, 60];

  late final AnimationController _pulseController;
  late final AnimationController _cardController;
  late final Animation<double> _pulseAnimation;
  late final Animation<double> _cardAnimation;

  late final AudioPlayer _audioPlayer;
  final _timerStore = _FocusTimerStore.instance;

  @override
  void initState() {
    super.initState();

    _audioPlayer = AudioPlayer();
    unawaited(_configureCompletionAudio());

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _cardController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.035).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _cardAnimation = CurvedAnimation(
      parent: _cardController,
      curve: Curves.easeOutCubic,
    );

    _cardController.forward();
    _timerStore.addListener(_syncTimerState);
    _syncTimerState();
  }

  void _syncTimerState() {
    if (!mounted) return;

    setState(() {
      selectedFocusMinutes = _timerStore.selectedFocusMinutes;
      selectedFocusSeconds = _timerStore.selectedFocusSeconds;
      totalSeconds = _timerStore.totalSeconds;
      isRunning = _timerStore.isRunning;
      isSaving = _timerStore.isSaving;
      hasCompletedSession = _timerStore.hasCompletedSession;
    });

    if (_timerStore.isRunning && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!_timerStore.isRunning && _pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.reset();
    }
  }

  Future<void> _configureCompletionAudio() async {
    final audioContext = AudioContext(
      iOS: AudioContextIOS(
        category: AVAudioSessionCategory.playback,
        options: const {AVAudioSessionOptions.mixWithOthers},
      ),
    );

    try {
      await AudioPlayer.global.setAudioContext(audioContext);
      await _audioPlayer.setAudioContext(audioContext);
      await _audioPlayer.setPlayerMode(PlayerMode.mediaPlayer);
      await _audioPlayer.setReleaseMode(ReleaseMode.stop);
      await _audioPlayer.setVolume(1);
    } catch (e) {
      debugPrint('Audio setup error: $e');
    }
  }

  Future<bool> _playCompletionSound() async {
    try {
      await _configureCompletionAudio();
      await _audioPlayer.stop();
      await _audioPlayer.play(
        AssetSource('sounds/timer_done.mp3'),
        volume: 1.0,
        ctx: AudioContext(
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
            options: const {AVAudioSessionOptions.mixWithOthers},
          ),
        ),
        mode: PlayerMode.mediaPlayer,
      );
      return true;
    } catch (e, stackTrace) {
      debugPrint('Sound error: $e');
      debugPrintStack(stackTrace: stackTrace);

      try {
        await SystemSound.play(SystemSoundType.alert);
        return true;
      } catch (fallbackError) {
        debugPrint('System sound fallback error: $fallbackError');
        return false;
      }
    }
  }

  Future<bool> _triggerCompletionVibration() async {
    try {
      final hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator) {
        await Vibration.vibrate(pattern: [0, 180, 80, 220, 80, 300]);
        return true;
      } else {
        await HapticFeedback.heavyImpact();
        return false;
      }
    } catch (e) {
      debugPrint('Vibration error: $e');
      try {
        await HapticFeedback.heavyImpact();
      } catch (fallbackError) {
        debugPrint('Haptic fallback error: $fallbackError');
      }
      return false;
    }
  }

  Future<void> _playCompletionFeedback() async {
    final preferences = AppPreferenceService.instance;
    final feedbackTasks = <Future<bool>>[];

    if (preferences.soundEnabled) {
      feedbackTasks.add(_playCompletionSound());
    }
    if (preferences.vibrationEnabled) {
      feedbackTasks.add(_triggerCompletionVibration());
    }

    if (feedbackTasks.isEmpty) return;

    await Future.wait<bool>(feedbackTasks);
  }

  Future<void> _testSound() async {
    final played = await _playCompletionSound();

    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          played
              ? 'Sound triggered. Check your Mac volume if you do not hear it.'
              : 'Sound could not play here, but the timer completion still works.',
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _testVibration() async {
    final vibrated = await _triggerCompletionVibration();

    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          vibrated
              ? 'Vibration triggered.'
              : 'Simulator has no real vibration motor. Haptic fallback was sent.',
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _testNotification() async {
    if (!AppPreferenceService.instance.notificationsEnabled) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notifications are turned off in Profile.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    try {
      await NotificationService.instance.showFocusCompleteNotification(
        durationLabel: _formatDurationLabel(
          selectedFocusSeconds == 0 ? 60 : selectedFocusSeconds,
        ),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tried notification'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Notification failed: $e'),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _changeFocusMinutes(int minutes) {
    _changeFocusDuration(Duration(minutes: minutes));
  }

  void _changeFocusDuration(Duration duration) {
    _timerStore.changeDuration(duration);
  }

  Future<void> _openCustomDurationPicker() async {
    if (isRunning || isSaving) return;

    Duration draftDuration = Duration(
      seconds: selectedFocusSeconds == 0 ? 1 : selectedFocusSeconds,
    );
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryText = theme.colorScheme.onSurface;
    final mutedText = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF6B7280);
    final borderColor = isDark
        ? const Color(0xFF334155)
        : const Color(0xFFE5E7EB);

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final draftSeconds = draftDuration.inSeconds
                .clamp(1, 23 * 60 * 60 + 59 * 60 + 59)
                .toInt();

            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Container(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x22000000),
                        blurRadius: 24,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 44,
                          height: 5,
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF475569)
                                : const Color(0xFFE5E7EB),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Custom Focus Time',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: primaryText,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _formatDurationLabel(draftSeconds),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: _FocusColors.coral,
                          ),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          height: 180,
                          child: CupertinoTimerPicker(
                            mode: CupertinoTimerPickerMode.hms,
                            initialTimerDuration: draftDuration,
                            onTimerDurationChanged: (duration) {
                              final normalizedSeconds = duration.inSeconds
                                  .clamp(1, 23 * 60 * 60 + 59 * 60 + 59)
                                  .toInt();
                              final normalizedDuration = Duration(
                                seconds: normalizedSeconds,
                              );

                              setModalState(() {
                                draftDuration = normalizedDuration;
                              });
                            },
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => Navigator.pop(context),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: mutedText,
                                  side: BorderSide(color: borderColor),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: const Text('Cancel'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () {
                                  _changeFocusDuration(draftDuration);
                                  Navigator.pop(context);
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _FocusColors.coral,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: const Text('Use Time'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void startTimer() {
    _timerStore.start(_handleTimerCompleted);
  }

  void pauseTimer() {
    _timerStore.pause();
  }

  void resetTimer() {
    _timerStore.reset();
  }

  Future<void> _handleTimerCompleted(int completedFocusSeconds) async {
    final completedDurationLabel = _formatDurationLabel(completedFocusSeconds);

    try {
      await _playCompletionFeedback();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$completedDurationLabel focus session saved successfully',
          ),
        ),
      );

      await showDialog<void>(
        context: context,
        builder: (context) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: const Row(
              children: [
                Icon(Icons.celebration_rounded, color: _FocusColors.coral),
                SizedBox(width: 10),
                Text('Session Complete'),
              ],
            ),
            content: Text(
              'Nice work. You completed a $completedDurationLabel focus session.',
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _FocusColors.coral,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text('Great'),
              ),
            ],
          );
        },
      );

      if (AppPreferenceService.instance.notificationsEnabled) {
        await NotificationService.instance.showFocusCompleteNotification(
          durationLabel: completedDurationLabel,
        );
      }
      await widget.onSessionCompleted(completedFocusSeconds);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to save session: $e')));
    }
  }

  String formatTime(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final remainingSeconds = (seconds % 60).toString().padLeft(2, '0');

    if (hours > 0) {
      final remainingMinutes = ((seconds % 3600) ~/ 60).toString().padLeft(
        2,
        '0',
      );
      return '${hours.toString().padLeft(2, '0')}:$remainingMinutes:$remainingSeconds';
    }

    return '$minutes:$remainingSeconds';
  }

  String _formatDurationLabel(int seconds) {
    final hours = seconds ~/ 3600;
    final remainingMinutes = (seconds % 3600) ~/ 60;
    final remainingSeconds = seconds % 60;
    final parts = <String>[];

    if (hours > 0) {
      parts.add(hours == 1 ? '1 hr' : '$hours hr');
    }
    if (remainingMinutes > 0) {
      parts.add(remainingMinutes == 1 ? '1 min' : '$remainingMinutes min');
    }
    if (remainingSeconds > 0 || parts.isEmpty) {
      parts.add(remainingSeconds == 1 ? '1 sec' : '$remainingSeconds sec');
    }

    return parts.join(' ');
  }

  String _formatPresetLabel(int minutes) {
    return '$minutes min';
  }

  @override
  void dispose() {
    _timerStore.removeListener(_syncTimerState);
    _audioPlayer.dispose();
    _pulseController.dispose();
    _cardController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF111827) : Colors.white;
    final secondaryCard = isDark ? const Color(0xFF1E293B) : _FocusColors.soft;
    final borderColor = isDark ? const Color(0xFF334155) : _FocusColors.ink;
    final mutedText = isDark ? const Color(0xFF94A3B8) : _FocusColors.muted;
    final primaryText = theme.colorScheme.onSurface;
    final progress = selectedFocusSeconds == 0
        ? 0.0
        : totalSeconds / selectedFocusSeconds;
    final progressClamped = progress.clamp(0.0, 1.0);
    final hasSelectedDuration = selectedFocusSeconds > 0;
    final isCustomDuration =
        hasSelectedDuration &&
        !focusOptions.any((minutes) => selectedFocusSeconds == minutes * 60);

    return FadeTransition(
      opacity: _cardAnimation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).animate(_cardAnimation),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 132),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 500),
                tween: Tween<double>(begin: 0.96, end: 1),
                curve: Curves.easeOut,
                builder: (context, value, child) {
                  return Transform.scale(scale: value, child: child);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: _FocusColors.ink,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [
                      BoxShadow(
                        color: _FocusColors.coral,
                        blurRadius: 0,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      _FocusMark(),
                      SizedBox(height: 8),
                      Text(
                        'Focus Timer',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Pick a session length and protect your next study block.',
                        style: TextStyle(
                          color: Color(0xFFDADADA),
                          fontSize: 13,
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor, width: 1.4),
                  boxShadow: const [
                    BoxShadow(
                      color: _FocusColors.ink,
                      blurRadius: 0,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Session length',
                        style: TextStyle(
                          color: primaryText,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ...focusOptions.map((minutes) {
                          final isSelected =
                              selectedFocusSeconds == minutes * 60;

                          return GestureDetector(
                            onTap: () => _changeFocusMinutes(minutes),
                            child: AnimatedScale(
                              scale: isSelected ? 1.03 : 1,
                              duration: const Duration(milliseconds: 180),
                              curve: Curves.easeOut,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? _FocusColors.coral
                                      : secondaryCard,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isSelected
                                        ? _FocusColors.ink
                                        : borderColor,
                                    width: 1.3,
                                  ),
                                ),
                                child: AnimatedDefaultTextStyle(
                                  duration: const Duration(milliseconds: 180),
                                  style: TextStyle(
                                    color: isSelected
                                        ? Colors.white
                                        : mutedText,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  child: Text(_formatPresetLabel(minutes)),
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: GestureDetector(
                        onTap: _openCustomDurationPicker,
                        child: AnimatedScale(
                          scale: 1,
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOut,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: isCustomDuration
                                  ? _FocusColors.coral
                                  : secondaryCard,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isCustomDuration
                                    ? _FocusColors.ink
                                    : borderColor,
                                width: 1.3,
                              ),
                            ),
                            child: AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 180),
                              style: TextStyle(
                                color: isCustomDuration
                                    ? Colors.white
                                    : mutedText,
                                fontWeight: FontWeight.bold,
                              ),
                              child: Text(
                                isCustomDuration
                                    ? 'Custom: ${_formatDurationLabel(selectedFocusSeconds)}'
                                    : 'Custom time',
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    AnimatedBuilder(
                      animation: _pulseAnimation,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: isRunning ? _pulseAnimation.value : 1,
                          child: child,
                        );
                      },
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            height: 190,
                            width: 190,
                            child: TweenAnimationBuilder<double>(
                              tween: Tween<double>(
                                begin: 0,
                                end: progressClamped,
                              ),
                              duration: const Duration(milliseconds: 350),
                              curve: Curves.easeOut,
                              builder: (context, value, _) {
                                return CustomPaint(
                                  painter: _TimerRingPainter(progress: value),
                                );
                              },
                            ),
                          ),
                          Container(
                            height: 142,
                            width: 142,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isDark
                                  ? const Color(0xFF0F172A)
                                  : Colors.white,
                              border: Border.all(
                                color: borderColor,
                                width: 1.4,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: isRunning
                                      ? _FocusColors.coral.withAlpha(50)
                                      : const Color(0x12000000),
                                  blurRadius: isRunning ? 18 : 8,
                                  spreadRadius: isRunning ? 1 : 0,
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 180),
                                  transitionBuilder: (child, animation) {
                                    return ScaleTransition(
                                      scale: animation,
                                      child: FadeTransition(
                                        opacity: animation,
                                        child: child,
                                      ),
                                    );
                                  },
                                  child: Icon(
                                    isRunning
                                        ? Icons.hourglass_top_rounded
                                        : Icons.timer_outlined,
                                    key: ValueKey(isRunning),
                                    size: 24,
                                    color: _FocusColors.coral,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  formatTime(totalSeconds),
                                  style: TextStyle(
                                    fontSize: totalSeconds >= 3600 ? 25 : 31,
                                    fontWeight: FontWeight.bold,
                                    color: primaryText,
                                    letterSpacing: 1,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 250),
                                  child: Text(
                                    isRunning
                                        ? 'Focus in progress'
                                        : hasCompletedSession
                                        ? 'Session complete'
                                        : selectedFocusSeconds == 0
                                        ? 'Choose Duration'
                                        : '${_formatDurationLabel(selectedFocusSeconds)} session',
                                    key: ValueKey(
                                      '${isRunning}_${isSaving}_${hasCompletedSession}_$selectedFocusSeconds',
                                    ),
                                    style: TextStyle(
                                      color: mutedText,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: secondaryCard,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: borderColor, width: 1.3),
                      ),
                      child: Row(
                        children: [
                          AnimatedRotation(
                            turns: isRunning ? 0.02 : 0,
                            duration: const Duration(milliseconds: 300),
                            child: const Icon(
                              Icons.lightbulb_outline_rounded,
                              color: _FocusColors.yellow,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              child: Text(
                                isRunning
                                    ? 'Stay locked in. You can pause anytime.'
                                    : hasCompletedSession
                                    ? 'Session complete. Start again or reset the timer.'
                                    : selectedFocusSeconds == 0
                                    ? 'Choose 30 min, 60 min, or set a custom timer.'
                                    : 'You can change the timer only before starting.',
                                key: ValueKey(isRunning),
                                style: TextStyle(
                                  color: isDark
                                      ? const Color(0xFFCBD5E1)
                                      : _FocusColors.muted,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: AnimatedScale(
                            scale: isRunning ? 1.02 : 1,
                            duration: const Duration(milliseconds: 180),
                            child: ElevatedButton.icon(
                              onPressed: isSaving || selectedFocusSeconds == 0
                                  ? null
                                  : startTimer,
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: Text(
                                isRunning
                                    ? 'Running'
                                    : hasCompletedSession
                                    ? 'Start Again'
                                    : 'Start',
                              ),
                              style: ElevatedButton.styleFrom(
                                elevation: isRunning ? 8 : 2,
                                backgroundColor: _FocusColors.coral,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AnimatedScale(
                            scale:
                                !isRunning &&
                                    totalSeconds != selectedFocusSeconds
                                ? 1.02
                                : 1,
                            duration: const Duration(milliseconds: 180),
                            child: OutlinedButton.icon(
                              onPressed: isSaving
                                  ? null
                                  : isRunning
                                  ? pauseTimer
                                  : resetTimer,
                              icon: Icon(
                                isRunning
                                    ? Icons.pause_rounded
                                    : Icons.restart_alt_rounded,
                              ),
                              label: Text(isRunning ? 'Pause' : 'Reset'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: mutedText,
                                side: BorderSide(
                                  color: borderColor,
                                  width: 1.4,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _testSound,
                        icon: const Icon(Icons.volume_up_rounded),
                        label: const Text('Test Sound'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: mutedText,
                          side: BorderSide(color: borderColor),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _testVibration,
                        icon: const Icon(Icons.vibration_rounded),
                        label: const Text('Test Vibration'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: mutedText,
                          side: BorderSide(color: borderColor),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _testNotification,
                        icon: const Icon(Icons.notifications_active_rounded),
                        label: const Text('Test Notification'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: mutedText,
                          side: BorderSide(color: borderColor),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton.icon(
                        onPressed: isSaving ? null : resetTimer,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Reset Timer'),
                        style: TextButton.styleFrom(
                          foregroundColor: mutedText,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimerRingPainter extends CustomPainter {
  final double progress;

  const _TimerRingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final strokeWidth = 16.0;
    final radius = (size.width / 2) - strokeWidth;

    final backgroundPaint = Paint()
      ..color = const Color(0xFFFFE8E4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final glowPaint = Paint()
      ..shader = const LinearGradient(
        colors: [_FocusColors.yellow, _FocusColors.coral, _FocusColors.ink],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 20
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

    final progressPaint = Paint()
      ..shader = const SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: math.pi * 3 / 2,
        colors: [_FocusColors.yellow, _FocusColors.coral, _FocusColors.ink],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, backgroundPaint);

    if (progress > 0) {
      final rect = Rect.fromCircle(center: center, radius: radius);

      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        glowPaint,
      );

      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TimerRingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _FocusMark extends StatelessWidget {
  const _FocusMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: _FocusColors.yellow,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(
        Icons.hourglass_bottom_rounded,
        color: _FocusColors.ink,
        size: 22,
      ),
    );
  }
}

class _FocusColors {
  static const soft = Color(0xFFF1F1F1);
  static const ink = Color(0xFF050505);
  static const muted = Color(0xFF777777);
  static const coral = Color(0xFFFF654F);
  static const yellow = Color(0xFFFFC34B);
}
