import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/change_queue.dart';
import '../../../core/database/models.dart';
import '../../../core/time/utc_now.dart';
import '../../handoff/data/handoff_repository.dart';
import '../../settings/data/settings_repository.dart';
import '../data/focus_repository.dart';
import 'session_time.dart';

/// The sessions that have not ended, the oldest first.
final openSessionsProvider = StreamProvider<List<ActiveSession>>(
  (ref) => ref.watch(focusRepositoryProvider).watchOpen(),
);

/// A question to the user about focus sessions.
sealed class FocusPrompt {
  const FocusPrompt();
}

/// The app was closed or the PC slept during [sessions]. They are paused now.
class ResumePrompt extends FocusPrompt {
  const ResumePrompt(this.sessions);

  final List<ActiveSession> sessions;
}

/// A session has ended: "What is the next step?"
class NextStepPrompt extends FocusPrompt {
  const NextStepPrompt({
    required this.sessionId,
    required this.task,
    required this.project,
    required this.outcome,
  });

  final String sessionId;
  final Task task;
  final Project project;
  final SessionOutcome outcome;
}

/// Runs the focus sessions. The state is the questions that wait for an
/// answer: at most one [ResumePrompt], which is first, and at most one
/// [NextStepPrompt] for each project.
final focusControllerProvider =
    NotifierProvider<FocusController, List<FocusPrompt>>(FocusController.new);

/// The questions to show now: next steps are asked one after another.
final shownPromptsProvider = Provider<List<FocusPrompt>>((ref) {
  final waiting = ref.watch(focusControllerProvider);
  return [
    ...waiting.whereType<ResumePrompt>(),
    ...waiting.whereType<NextStepPrompt>().take(1),
  ];
});

/// The sessions to list next to the questions. A resume question about one
/// session already names it.
final listedSessionsProvider = Provider<List<ActiveSession>>((ref) {
  final prompts = ref.watch(focusControllerProvider);
  final named = switch (prompts.firstOrNull) {
    ResumePrompt(sessions: [final only]) => only.id,
    _ => null,
  };
  return [
    for (final active in ref.watch(openSessionsProvider).value ?? const [])
      if (active.id != named) active,
  ];
});

class FocusController extends Notifier<List<FocusPrompt>> {
  /// Longer than this without a tick means that the PC was asleep.
  static const maxGap = Duration(minutes: 2);
  static const _saveSeenEvery = Duration(seconds: 30);

  /// Each change first reads the open sessions, so it never works with a
  /// session that an earlier change has just paused or ended.
  final _changes = ChangeQueue();
  late FocusRepository _sessions;
  Timer? _timer;
  List<ActiveSession> _running = const [];
  late DateTime _lastTick;
  late DateTime _lastSaved;

  @override
  List<FocusPrompt> build() {
    _sessions = ref.watch(focusRepositoryProvider);
    // Before anything can start: open sessions are from before this start.
    unawaited(
      _changes.add(
        () async => _interrupt(
          await _sessions.getOpen(),
          at: (session) => session.lastSeenAt ?? session.startedAt,
        ),
      ),
    );
    ref
      ..listen(openSessionsProvider, (_, next) {
        if (next.value case final open?) _onOpenChanged(open);
      }, fireImmediately: true)
      ..onDispose(() => _timer?.cancel());
    return const [];
  }

  void _onOpenChanged(List<ActiveSession> open) {
    _running = [
      for (final active in open)
        if (active.isRunning) active,
    ];
    if (_running.isEmpty) {
      _timer?.cancel();
      _timer = null;
    } else if (_timer == null) {
      _lastTick = _lastSaved = utcNow();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    }
  }

  Future<void> _tick() async {
    // The next tick is soon enough.
    if (_changes.isChanging) return;
    final now = utcNow();
    final lastTick = _lastTick;
    _lastTick = now;
    if (now.difference(lastTick) > maxGap) {
      await _changes.add(
        () async => _interrupt(await _getRunning(), at: (_) => lastTick),
      );
    } else if (_running.any((active) => _isOver(active, now))) {
      await _changes.add(() async {
        for (final active in await _getRunning()) {
          if (_isOver(active, now)) {
            await _end(active, SessionOutcome.completed);
          }
        }
      });
    } else if (now.difference(_lastSaved) >= _saveSeenEvery) {
      _lastSaved = now;
      await _sessions.markSeen(now);
    }
  }

  /// Starts a session on [task], next to those of other tasks. It lasts
  /// [minutes], else the time of the task, else the default. If the task is
  /// paused, it continues.
  Future<void> start(Task task, {int? minutes}) => _changes.add(() async {
    for (final active in await _sessions.getOpen()) {
      if (active.item.task.id == task.id) return _resume(active);
    }
    final settings = await ref.read(settingsRepositoryProvider).get();
    await _sessions.start(
      task,
      minutes: minutes ?? task.estimateMinutes ?? settings.focusMinutes,
    );
  });

  Future<void> togglePause(String sessionId) => _changeOpen(
    (active) => active.id == sessionId,
    (active) => active.isRunning
        ? _sessions.pause(active.session, at: utcNow())
        : _resume(active),
  );

  Future<void> stop(String sessionId) =>
      _changeOpen((active) => active.id == sessionId, _endByUser);

  /// Stops the session of this task, which is done or deleted, if it has one.
  Future<void> stopIfOn(String taskId) =>
      _changeOpen((active) => active.item.task.id == taskId, _endByUser);

  /// Continues every session of the [ResumePrompt].
  Future<void> resumeAll() => _changeOpen(_wasInterrupted, _resume);

  /// Ends every session of the [ResumePrompt].
  Future<void> endAll() => _changeOpen(_wasInterrupted, _endByUser);

  /// Saves the answer to [prompt]. An empty answer skips it.
  Future<void> answerNextStep(NextStepPrompt prompt, String text) =>
      _changes.add(() async {
        if (!state.contains(prompt)) return;
        final note = text.trim();
        if (note.isNotEmpty) {
          await ref
              .read(handoffRepositoryProvider)
              .save(
                projectId: prompt.project.id,
                sessionId: prompt.sessionId,
                text: note,
              );
        }
        state = [
          for (final waiting in state)
            if (waiting != prompt) waiting,
        ];
      });

  /// Call before the app closes, so that no focus time is lost.
  Future<void> prepareToQuit() =>
      _changes.add(() => _sessions.markSeen(utcNow()));

  Future<void> _changeOpen(
    bool Function(ActiveSession active) test,
    Future<void> Function(ActiveSession active) change,
  ) => _changes.add(() async {
    final chosen = (await _sessions.getOpen()).where(test).toList();
    for (final active in chosen) {
      await change(active);
    }
  });

  Future<List<ActiveSession>> _getRunning() async => [
    for (final active in await _sessions.getOpen())
      if (active.isRunning) active,
  ];

  bool _isOver(ActiveSession active, DateTime now) =>
      timeLeft(active.session, now) == Duration.zero;

  List<ActiveSession> get _interrupted => [
    for (final prompt in state.whereType<ResumePrompt>()) ...prompt.sessions,
  ];

  bool _wasInterrupted(ActiveSession active) =>
      _interrupted.any((other) => other.id == active.id);

  /// Replaces the [ResumePrompt], which goes away without sessions.
  void _askToResume(List<ActiveSession> sessions) => state = [
    if (sessions.isNotEmpty) ResumePrompt(sessions),
    ...state.whereType<NextStepPrompt>(),
  ];

  void _removeFromResumePrompt(ActiveSession active) {
    if (!_wasInterrupted(active)) return;
    _askToResume([
      for (final other in _interrupted)
        if (other.id != active.id) other,
    ]);
  }

  Future<void> _resume(ActiveSession active) async {
    if (active.isRunning) return;
    await _sessions.resume(active.session);
    _removeFromResumePrompt(active);
  }

  Future<void> _interrupt(
    List<ActiveSession> sessions, {
    required DateTime Function(FocusSession session) at,
  }) async {
    if (sessions.isEmpty) return;
    for (final active in sessions) {
      if (active.isRunning) {
        await _sessions.pause(active.session, at: at(active.session));
      }
    }
    _askToResume([
      for (final other in _interrupted)
        if (!sessions.any((active) => active.id == other.id)) other,
      ...sessions,
    ]);
  }

  Future<void> _endByUser(ActiveSession active) => _end(
    active,
    _wasInterrupted(active)
        ? SessionOutcome.interrupted
        : SessionOutcome.stopped,
  );

  Future<void> _end(ActiveSession active, SessionOutcome outcome) async {
    final session = active.session;
    // A completed session ended when its time ran out, maybe a moment ago.
    final at = outcome == SessionOutcome.completed
        ? session.runningSince!.add(timeLeft(session, session.runningSince!))
        : utcNow();
    await _sessions.end(session, outcome: outcome, at: at);
    _removeFromResumePrompt(active);
    final project = active.item.project;
    // A question that waits already stays, as the user may be typing.
    if (project == null ||
        state.any((p) => p is NextStepPrompt && p.project.id == project.id)) {
      return;
    }
    state = [
      ...state,
      NextStepPrompt(
        sessionId: session.id,
        task: active.item.task,
        project: project,
        outcome: outcome,
      ),
    ];
  }
}

/// The current moment, once a second, for a countdown on screen.
final secondsProvider = StreamProvider.autoDispose<DateTime>(
  (ref) => Stream.periodic(const Duration(seconds: 1), (_) => clock.now()),
);
