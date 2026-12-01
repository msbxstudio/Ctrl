import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ctrl/core/services.dart';
import 'package:ctrl/features/player.dart';

final playerRepositoryProvider = AutoDisposeProvider<PlayerRepository>((_) {
  return PlayerRepositoryImpl(
    LocalPlayerDataSourceImpl(DatabaseService.instance),
  );
});
