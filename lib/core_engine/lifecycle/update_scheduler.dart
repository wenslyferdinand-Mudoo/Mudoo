import 'dart:convert';
import 'dart:io';
import '../config/feature_flags.dart';
import '../../utils/logger.dart';

/// Tracks whether the 60-day update cycle is due.
class UpdateSchedulerState {
  final DateTime firstLaunchDate;
  final DateTime? lastCycleDate;
  final int cycleCount;

  const UpdateSchedulerState({
    required this.firstLaunchDate,
    this.lastCycleDate,
    required this.cycleCount,
  });

  /// Next scheduled update date.
  DateTime get nextCycleDate {
    if (lastCycleDate != null) {
      return lastCycleDate!.add(const Duration(days: 60));
    }
    return firstLaunchDate.add(const Duration(days: 60));
  }

  bool get isCycleDue => DateTime.now().isAfter(nextCycleDate);

  int get daysUntilNextCycle {
    final diff = nextCycleDate.difference(DateTime.now()).inDays;
    return diff < 0 ? 0 : diff;
  }

  Map<String, dynamic> toJson() => {
    'firstLaunchDate': firstLaunchDate.toIso8601String(),
    'lastCycleDate': lastCycleDate?.toIso8601String(),
    'cycleCount': cycleCount,
  };

  factory UpdateSchedulerState.fromJson(Map<String, dynamic> json) =>
      UpdateSchedulerState(
        firstLaunchDate: DateTime.parse(json['firstLaunchDate'] as String),
        lastCycleDate: json['lastCycleDate'] != null
            ? DateTime.parse(json['lastCycleDate'] as String)
            : null,
        cycleCount: json['cycleCount'] as int? ?? 0,
      );

  UpdateSchedulerState copyWith({DateTime? lastCycleDate, int? cycleCount}) =>
      UpdateSchedulerState(
        firstLaunchDate: firstLaunchDate,
        lastCycleDate: lastCycleDate ?? this.lastCycleDate,
        cycleCount: cycleCount ?? this.cycleCount,
      );
}

/// 60-Day Update Scheduler.
///
/// On every app open ([checkOnLaunch]):
///   • First open ever → records [firstLaunchDate]
///   • Subsequent opens → checks if 60 days have elapsed since last cycle
///   • If due → returns true so the workflow triggers the update pipeline
///
/// ACTIVE by default: [MudooVersionFlags.autoUpdateCycle] = true
class UpdateScheduler {
  final String _statePath;
  UpdateSchedulerState? _state;

  static const int cycleDays = 60;

  UpdateScheduler({required String projectPath})
      : _statePath = '$projectPath/.update_scheduler.json';

  // ── Public API ─────────────────────────────────────────────

  /// Call on every app open. Returns true if update cycle should trigger.
  Future<bool> checkOnLaunch() async {
    if (!MudooVersionFlags.autoUpdateCycle) return false;

    await _loadState();

    if (_state == null) {
      // First ever launch — record it
      _state = UpdateSchedulerState(
        firstLaunchDate: DateTime.now(),
        cycleCount: 0,
      );
      await _persist();
      Logger.info(
        'UpdateScheduler: first launch recorded — '
        'next cycle in $cycleDays days',
      );
      return false;
    }

    if (_state!.isCycleDue) {
      Logger.info(
        'UpdateScheduler: 60-day cycle DUE '
        '(cycle #${_state!.cycleCount + 1})',
      );
      return true;
    }

    Logger.debug(
      'UpdateScheduler: cycle not due — '
      '${_state!.daysUntilNextCycle} day(s) remaining',
    );
    return false;
  }

  /// Call after a successful update cycle completes.
  Future<void> markCycleCompleted() async {
    if (_state == null) return;
    _state = _state!.copyWith(
      lastCycleDate: DateTime.now(),
      cycleCount: _state!.cycleCount + 1,
    );
    await _persist();
    Logger.info(
      'UpdateScheduler: cycle #${_state!.cycleCount} recorded — '
      'next in $cycleDays days',
    );
  }

  UpdateSchedulerState? get state => _state;

  // ── Persistence ────────────────────────────────────────────

  Future<void> _loadState() async {
    try {
      final file = File(_statePath);
      if (!file.existsSync()) return;
      final json = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      _state = UpdateSchedulerState.fromJson(json);
    } catch (e) {
      Logger.warning('UpdateScheduler: could not load state — $e');
    }
  }

  Future<void> _persist() async {
    try {
      final file = File(_statePath);
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(_state!.toJson()),
      );
    } catch (e) {
      Logger.warning('UpdateScheduler: could not persist state — $e');
    }
  }
}
