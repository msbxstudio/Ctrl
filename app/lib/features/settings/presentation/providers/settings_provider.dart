import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ctrl/features/settings.dart';

final settingsControllerProvider = AutoDisposeAsyncNotifierProvider(() {
  return SettingsController();
});
