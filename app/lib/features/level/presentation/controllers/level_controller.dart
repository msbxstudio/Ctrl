import 'package:flutter_riverpod/flutter_riverpod.dart' hide Refreshable;

import 'package:msbx/contracts.dart';
import 'package:msbx/exceptions.dart';

import 'package:ctrl/features/home.dart';
import 'package:ctrl/features/level.dart';

/// Controller for [LevelPage] view.
final class LevelController
    extends AutoDisposeFamilyAsyncNotifier<LevelState, int>
    implements Refreshable {
  // Riverpod preserves this notifier across rebuilds, including refresh().
  // Start timing after the first successful load and keep that session origin.
  DateTime? _startTime;
  bool _submitting = false;

  @override
  Future<LevelState> build(int levelId) async {
    final levels = await ref.read(levelRepositoryProvider).getAll();
    final index = levels.indexWhere((level) => level.id == levelId);
    if (index < 0) throw const NotFoundException('errors.levels.missing');
    final level = levels[index];

    // Try to upsert level progress. If it doesn't exist, create it with default values.
    final progress = await ref
        .read(levelProgressRepositoryProvider)
        .getOne(LevelProgressByLevelId(levelId))
        .onError((e, _) {
          // If the error is a NotFoundException, it means the level progress doesn't exist,
          // so we create it with default values.
          if (e is! NotFoundException) throw e as Exception;

          return ref
              .read(levelProgressRepositoryProvider)
              .create(levelId: levelId, attempts: 0, ellapsedTime: 0);
        });

    return LevelState(
      count: levels.length,
      nextLevelId: index + 1 < levels.length ? levels[index + 1].id : null,
      level: level,
      progress: progress,

      startTime: _startTime ??= DateTime.now(),
    );
  }

  @override
  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  /// Checks whether the provided answer matches the current level.
  Future<bool> checkAnswer(String answer) async {
    if (_submitting) return false;
    _submitting = true;

    final keepAlive = ref.keepAlive();
    final mutation = ref.read(checkAnswerMutationProvider.notifier);

    mutation.state = const AsyncValue.loading();

    try {
      AsyncValue<bool> result;

      try {
        final current = state.requireValue;
        final match = current.level.answer == answer;

        if (!current.progress.completed) {
          final updated = await ref
              .read(levelProgressRepositoryProvider)
              .recordAnswer(
                current.progress.id,
                correct: match,
                elapsedTime: DateTime.now()
                    .difference(current.startTime)
                    .inMilliseconds,
              );

          state = AsyncData(current.copyWith(progress: updated));

          if (match) {
            ref.invalidate(homeControllerProvider);
            ref.invalidate(levelsControllerProvider);
          }
        }

        result = AsyncData(match);
      } catch (error, stackTrace) {
        result = AsyncError(error, stackTrace);
      }

      if (mutation.mounted) {
        mutation.state = result;
      }

      return result.valueOrNull ?? false;
    } finally {
      _submitting = false;
      keepAlive.close();
    }
  }
}
