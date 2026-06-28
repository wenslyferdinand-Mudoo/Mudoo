import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/media_library/services/duplicate_detection_service.dart';

final duplicateDetectionProvider = StateNotifierProvider<DuplicateDetectionNotifier, DuplicateDetectionState>((ref) {
  return DuplicateDetectionNotifier(DuplicateDetectionService());
});

class DuplicateDetectionState {
  final bool isScanning;
  final List<DuplicateGroup> groups;
  final String? error;

  DuplicateDetectionState({
    this.isScanning = false,
    this.groups = const [],
    this.error,
  });

  DuplicateDetectionState copyWith({
    bool? isScanning,
    List<DuplicateGroup>? groups,
    String? error,
  }) {
    return DuplicateDetectionState(
      isScanning: isScanning ?? this.isScanning,
      groups: groups ?? this.groups,
      error: error,
    );
  }
}

class DuplicateDetectionNotifier extends StateNotifier<DuplicateDetectionState> {
  final DuplicateDetectionService _service;

  DuplicateDetectionNotifier(this._service) : super(DuplicateDetectionState()) {
    loadStored();
  }

  Future<void> loadStored() async {
    final groups = await _service.getStoredDuplicates();
    state = state.copyWith(groups: groups);
  }

  Future<void> scanForDuplicates() async {
    state = state.copyWith(isScanning: true, error: null);
    try {
      final groups = await _service.findDuplicates();
      state = state.copyWith(isScanning: false, groups: groups);
    } catch (e) {
      state = state.copyWith(isScanning: false, error: e.toString());
    }
  }
}
