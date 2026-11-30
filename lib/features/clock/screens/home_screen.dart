import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common_widgets/common_widgets.dart';
import '../../../core/constants/constants.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/shift_time.dart';
import '../../settings/bloc/settings_bloc.dart';
import '../../../domain/entities/log_entry.dart';
import '../bloc/clock_bloc.dart';
import '../bloc/night_stats_cubit.dart';
import '../widgets/log_summary.dart';
import '../widgets/scene/caption_pool.dart';
import '../widgets/scene/night_readout.dart';
import '../widgets/scene/night_track_values.dart';
import '../widgets/scene/scene_backdrop.dart';
import '../widgets/scene/scene_swipe.dart';
import '../widgets/scene/scene_timeline.dart';
import '../widgets/scene/shift_clock.dart';
import '../widgets/scene/shift_layer.dart';
import '../widgets/scene/shift_panel.dart';
import '../widgets/scene/swipe_hint.dart';
import '../widgets/scene/ufo_pose.dart';

/// ─────────────────────────────────────────────────────────────
///  HOME SCENE
///  The Figma Day↔Night scene, for BOTH clock states (idle and clocked in).
///  Independent values drive it:
///   * [_progress]  0 = Day, 1 = Night (every backdrop layer, via
///                  SceneTimeline; the swipe moves it)
///   * [_intro]     the 3 s "Start Shift" UFO timeline: forward when a shift
///                  starts, in reverse at the end of the clock-out sequence
///   * [_loop]      the clock-out lap: the UFO circles out of sight and comes
///                  back in over the left edge
///   * [_ring]      endless, decorative turning of the dashed ring
/// ─────────────────────────────────────────────────────────────
class HomeScreen extends StatefulWidget {
  final VoidCallback onSettingsTap;
  final VoidCallback onCalendarTap;

  const HomeScreen({
    super.key,
    required this.onSettingsTap,
    required this.onCalendarTap,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  /// 0 = Day (timeline at t=0), 1 = Night. Linear: the Figma easing lives in
  /// the per-layer tracks, not here.
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: AppConstants.sceneDuration,
  );

  /// 0 = idle (card showing), 1 = UFO parked on the ring with beam and ring.
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: AppConstants.shiftIntroDuration,
  );

  /// 0..1 along the clock-out lap (its duration is set per lap).
  late final AnimationController _loop = AnimationController(vsync: this);

  /// One full turn per 1 / ringTurnsPerSecond seconds; wraps seamlessly.
  late final AnimationController _ring = AnimationController(
    vsync: this,
    duration:
        Duration(microseconds: (1e6 / AppConstants.ringTurnsPerSecond).round()),
  )..repeat();

  /// Ring angle where the current clock-out lap started (null = no lap).
  double? _loopFromAngle;

  /// The last orbit position shown, so a clock-out can continue from it.
  double _lastOrbitFraction = 0;

  /// The selected Night body (shown in the readout, with a ring on it).
  final ValueNotifier<NightBody> _selected =
      ValueNotifier<NightBody>(NightBody.bonus);

  /// Debug only: fast-forward the orbit (see AppConstants.debugTimeScale).
  final ValueNotifier<bool> _fast = ValueNotifier<bool>(false);

  /// The caption curved above the ring ("Feeding cats"): a new one every full
  /// hour of the shift, empty when no shift runs. Calculated from the
  /// persisted clock-in time on every bloc tick (once a second), so it needs
  /// no timer of its own and is the same after a restart.
  final ValueNotifier<String> _caption = ValueNotifier<String>('');

  void _syncCaption(ClockState state) {
    _caption.value = state is ClockActive
        ? CaptionPool.captionAt(state.clockedInAt, DateTime.now())
        : '';
  }

  /// True while an alarm is ringing; the scene returns to Day when one starts,
  /// because the Stop alarm sign lives on the Day side.
  bool _wasRinging = false;

  /// True from the tap on End shift until the shift is over, so a double tap
  /// cannot clock out twice (the second would find no shift to end).
  bool _ending = false;

  bool _isRinging(ClockState state) => state is ClockActive && state.isRinging;

  @override
  void initState() {
    super.initState();
    // Coming back with a shift already running (app restart, tab switch):
    // no intro, go straight to the "shift running" state.
    if (context.read<ClockBloc>().state is ClockActive) _intro.value = 1;
    _syncCaption(context.read<ClockBloc>().state);
    _wasRinging = _isRinging(context.read<ClockBloc>().state);
    // The moon shows the real bank: read it when the screen opens, and again
    // whenever the scene starts moving to Night (a log may have changed since,
    // e.g. edited in the calendar).
    context.read<NightStatsCubit>().refresh();
    _progress.addStatusListener(_onSceneStatus);
    // The year and the week roll over while the app sleeps: calculate again
    // when it comes back.
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<NightStatsCubit>().refresh();
    }
  }

  void _onSceneStatus(AnimationStatus status) {
    if (status == AnimationStatus.forward && mounted) {
      context.read<NightStatsCubit>().refresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _progress.removeStatusListener(_onSceneStatus);
    _selected.dispose();
    _fast.dispose();
    _caption.dispose();
    _ring.dispose();
    _loop.dispose();
    _intro.dispose();
    _progress.dispose();
    super.dispose();
  }

  /// Where the UFO is on its orbit right now, from the persisted clock-in
  /// time (null when no shift is running). Called on every frame.
  double? _orbitFraction() {
    final state = context.read<ClockBloc>().state;
    if (state is! ClockActive) return null;
    final fast = kDebugMode && _fast.value;
    return _lastOrbitFraction = shiftOrbitFraction(
      clockedInAt: state.clockedInAt,
      now: DateTime.now(),
      timeScale: fast ? AppConstants.debugTimeScale : 1,
      startOffset: fast ? AppConstants.shiftIntroDuration : Duration.zero,
    );
  }

  /// The UFO's pose for this frame, or null to follow the intro timeline.
  UfoPose? _ufoPose() {
    final from = _loopFromAngle;
    if (from != null) return UfoOrbit.loopPose(from, _loop.value);
    if (_intro.value < 1) return null; // intro (forward or in reverse)
    final f = _orbitFraction();
    return f == null ? null : UfoOrbit.poseAt(f);
  }

  /// True from the tap on Start Shift until the bloc answers, so a double tap
  /// cannot start twice.
  bool _starting = false;

  /// Start Shift was tapped. The bloc decides: it starts the shift (and the
  /// intro plays as soon as it reports [ClockActive]), or, when today already
  /// has an entry, it asks first (see [_askToReplace]).
  void _startShift() {
    if (_starting ||
        _intro.value != 0 ||
        _intro.isAnimating ||
        _loopFromAngle != null) {
      return;
    }
    _starting = true;
    context.read<ClockBloc>().add(const ClockInRequested());
  }

  /// Today already has an entry: one entry per day, so ask before starting a
  /// shift that will replace it when it is saved.
  Future<void> _askToReplace(LogEntry existing) async {
    final settings = context.read<SettingsBloc>().state;
    final is12Hour = settings is SettingsLoaded ? settings.is12HourFormat : true;
    final bloc = context.read<ClockBloc>();

    final replace = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Replace today's entry?"),
        content: Text(
          'Today already has an entry: '
          '${logSummary(existing, is12Hour: is12Hour)}.\n\n'
          'Starting a new shift will replace it when you clock out.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Replace'),
          ),
        ],
      ),
    );

    if (replace == true) {
      _starting = true;
      bloc.add(const ClockInRequested(confirmedReplace: true));
    } else {
      bloc.add(const ClockInConflictDismissed());
    }
  }

  /// The Day↔Night scene runs to Day when an alarm starts to ring (at the same
  /// constant speed as a swipe).
  void _showDayForAlarm() {
    final from = _progress.value;
    if (from <= 0) return;
    _progress.animateTo(
      0,
      duration: AppConstants.sceneDuration * from,
      curve: Curves.linear,
    );
  }

  /// "Change start time": pick a time of day; the bloc moves the clock-in
  /// there, recalculates the end of the shift and re-schedules the alarms.
  Future<void> _changeStartTime() async {
    final bloc = context.read<ClockBloc>();
    final state = bloc.state;
    if (state is! ClockActive) return;
    final settings = context.read<SettingsBloc>().state;
    final is12Hour = settings is SettingsLoaded ? settings.is12HourFormat : true;

    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(state.clockedInAt),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: !is12Hour),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    bloc.add(ClockInTimeEdited(
      pickedStartTime(picked.hour, picked.minute, DateTime.now()),
    ));
  }

  /// "End shift early" asks first: it clocks out now and saves the shift (or,
  /// inside the grace period, throws it away).
  Future<void> _confirmEndEarly() async {
    final state = context.read<ClockBloc>().state;
    if (state is! ClockActive) return;
    final tooShort =
        DateTime.now().difference(state.clockedInAt) < AppConstants.clockOutGracePeriod;

    final end = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End shift early?'),
        content: Text(
          tooShort
              ? 'This shift is shorter than '
                  '${AppConstants.clockOutGracePeriod.inMinutes} minutes, so it '
                  'will not be saved.'
              : 'Your shift ends now. The time you are short is taken from '
                  'your bonus balance.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('End shift'),
          ),
        ],
      ),
    );
    if (end == true && mounted) _endShift();
  }

  /// Clock out. The UFO's way home starts when the bloc reports the shift over
  /// (see the listener in [build]).
  void _endShift() {
    if (_ending) return;
    _ending = true;
    context.read<ClockBloc>().add(const ClockOutRequested());
  }

  void _stopAlarm() => context.read<ClockBloc>().add(const AlarmStopRequested());

  void _showTooShortToast() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Session too short – not saved')),
      );
  }

  /// Clock-out: the UFO loops around the Earth out of sight, re-enters from
  /// the left edge at the intro's end point, then the intro plays in reverse
  /// (UFO back up, beam and ring fade, card returns).
  Future<void> _playClockOut() async {
    if (_loopFromAngle != null) return; // already running
    // Ended while the intro was still playing: just run it back.
    if (_intro.value < 1) {
      _intro.reverse();
      return;
    }
    final from = UfoOrbit.angleAt(_lastOrbitFraction);
    // Same speed on every lap: shorter laps take proportionally less time.
    final share = UfoOrbit.loopSweep(from) / UfoOrbit.fullLoopSweep;
    _loop.duration = AppConstants.clockOutLoopDuration * share;
    setState(() => _loopFromAngle = from);
    await _loop.forward(from: 0);
    if (!mounted) return;
    setState(() => _loopFromAngle = null);
    // The loop ends exactly on the intro's end pose, so hand over to it. Start
    // the reverse where the timeline has settled (the last part of the
    // timeline is a hold), so the UFO moves on at once.
    await _intro.reverse(from: ShiftTimeline.settledAt);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsBloc>().state;
    final is12Hour =
        settings is SettingsLoaded ? settings.is12HourFormat : true;
    final night = context.watch<NightStatsCubit>().state;
    final stats = NightTrackValues.fromStats(night);

    return BlocListener<ClockBloc, ClockState>(
      listener: (context, state) {
        _starting = false;
        _syncCaption(state);
        if (state is ClockIdle) _ending = false;
        final ringing = _isRinging(state);
        if (ringing && !_wasRinging) _showDayForAlarm();
        _wasRinging = ringing;
        if (state is ClockIdle) {
          final existing = state.conflictingLog;
          if (existing != null) {
            _askToReplace(existing);
            return;
          }
          if (state.sessionTooShort) _showTooShortToast();
        }
        // A shift ended: it wrote (or replaced) a log, so the bank has changed.
        if (state is ClockIdle) context.read<NightStatsCubit>().refresh();
        // Shift ended: play the clock-out sequence.
        if (state is ClockIdle && _intro.value != 0) _playClockOut();
        // Shift started from somewhere else than the card.
        if (state is ClockActive && _intro.value == 0 && !_intro.isAnimating) {
          _intro.forward();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.skyTop,
        body: SceneSwipe(
          controller: _progress,
          child: Stack(
            children: [
              Positioned.fill(
                child: SceneBackdrop(
                  progress: _progress,
                  tracks: stats,
                  selected: _selected,
                  onSelect: (body) => _selected.value = body,
                ),
              ),
              Positioned.fill(
                child: ShiftLayer(
                  scene: _progress,
                  intro: _intro,
                  ringTurns: _ring,
                  ufoPose: _ufoPose,
                  onStartShift: _startShift,
                  caption: _caption,
                  captionHidden: () => _loopFromAngle != null,
                ),
              ),
              Positioned.fill(
                child: BlocBuilder<ClockBloc, ClockState>(
                  builder: (context, state) => ShiftPanel(
                    scene: _progress,
                    intro: _intro,
                    active: state is ClockActive ? state : null,
                    is12Hour: is12Hour,
                    alarmRepeat: Duration(
                      minutes: settings is SettingsLoaded
                          ? settings.alarmDelayMinutes
                          : 30,
                    ),
                    onChangeStart: _changeStartTime,
                    onEndEarly: _confirmEndEarly,
                    onStopAlarm: _stopAlarm,
                    onEndShift: _endShift,
                  ),
                ),
              ),
              // The "swipe up / down" hints: decoration only, the swiping is
              // [SceneSwipe]'s. Always there: the Day one on the Day scene
              // (shift or not), the Night one on the Night scene.
              Positioned.fill(
                child: SwipeHints(
                  scene: _progress,
                  intro: _intro,
                  lap: _loop,
                  ufoLapping: () => _loopFromAngle != null,
                ),
              ),
              Positioned.fill(
                child: NightReadout(
                  scene: _progress,
                  values: stats,
                  selected: _selected,
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    LiveClockTopBar(
                      is12Hour: is12Hour,
                      onSettingsTap: widget.onSettingsTap,
                      onCalendarTap: widget.onCalendarTap,
                    ),
                    const Spacer(),
                    if (kDebugMode) _DebugControls(fast: _fast),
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

/// Debug builds only: the time scale lets the UFO's 8 h orbit be watched in
/// about 30 s. (The timer and the alarms keep real time.)
class _DebugControls extends StatelessWidget {
  final ValueNotifier<bool> fast;
  const _DebugControls({required this.fast});

  @override
  Widget build(BuildContext context) {
    if (context.watch<ClockBloc>().state is! ClockActive) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: fast,
            builder: (_, on, __) => TextButton(
              onPressed: () => fast.value = !on,
              child:
                  Text(on ? '×${AppConstants.debugTimeScale.round()}' : '×1'),
            ),
          ),
        ],
      ),
    );
  }
}

/// The home scene's [GlassTopBar] (Settings, the clock, the Alarm button and
/// the Calendar), with a clock that keeps ticking (the idle bloc state has no
/// ticker of its own). The Alarm button is the alarm toggle: it shows whether
/// the alarm is on and switches it with [AlarmToggled].
class LiveClockTopBar extends StatefulWidget {
  final bool is12Hour;
  final VoidCallback onSettingsTap;
  final VoidCallback onCalendarTap;

  const LiveClockTopBar({
    super.key,
    required this.is12Hour,
    required this.onSettingsTap,
    required this.onCalendarTap,
  });

  @override
  State<LiveClockTopBar> createState() => _LiveClockTopBarState();
}

class _LiveClockTopBarState extends State<LiveClockTopBar> {
  late final Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocSelector<ClockBloc, ClockState, bool>(
      selector: (state) => switch (state) {
        ClockActive(:final alarmEnabled) => alarmEnabled,
        ClockIdle(:final alarmEnabled) => alarmEnabled,
        _ => false,
      },
      builder: (context, alarmOn) => GlassTopBar(
        timeLabel: DateFormatter.clockTime(_now, is12Hour: widget.is12Hour),
        alarmOn: alarmOn,
        onSettingsTap: widget.onSettingsTap,
        onAlarmTap: () =>
            context.read<ClockBloc>().add(AlarmToggled(enabled: !alarmOn)),
        onCalendarTap: widget.onCalendarTap,
      ),
    );
  }
}
