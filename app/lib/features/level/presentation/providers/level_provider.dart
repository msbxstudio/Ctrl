import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ctrl/core/services.dart';
import 'package:ctrl/features/level.dart';

/// Provides the state of the answer verification operation.
final checkAnswerMutationProvider = AutoDisposeStateProvider<AsyncValue<bool?>>(
  (_) {
    return AsyncValue.data(null);
  },
);

final levelControllerProvider = AutoDisposeAsyncNotifierProviderFamily(() {
  return LevelController();
});

final levelsControllerProvider = AutoDisposeAsyncNotifierProvider(() {
  return LevelsController();
});

final levelRepositoryProvider = AutoDisposeProvider<LevelRepository>((_) {
  return LevelRepositoryImpl(
    LocalLevelDataSourceImpl(DatabaseService.instance),
  );
});

final levelProgressRepositoryProvider =
    AutoDisposeProvider<LevelProgressRepository>((_) {
      return LevelProgressRepositoryImpl(
        LocalLevelProgressDataSourceImpl(
          DatabaseService.instance,
        ),
      );
    });
