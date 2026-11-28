import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:easy_localization/easy_localization.dart';

import 'package:msbx/helpers.dart';

import 'package:ctrl/core/services.dart';
import 'package:ctrl/features/home.dart';
import 'package:ctrl/features/level.dart';
import 'package:ctrl/features/player.dart';
import 'package:ctrl/features/settings.dart';

Future<bool> resetApp(BuildContext context) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final preferences = container.read(preferencesNotifierProvider.notifier);
  // Capture the message before resetting the preferred language.
  final success = 'settings.reset.success'.tr();
  final failure = 'errors.reset'.tr();

  try {
    await DatabaseService.instance.reset();
    await preferences.reset();

    container.invalidate(playerRepositoryProvider);
    container.invalidate(levelRepositoryProvider);
    container.invalidate(levelProgressRepositoryProvider);
    container.invalidate(levelControllerProvider);
    container.invalidate(levelsControllerProvider);
    container.invalidate(homeControllerProvider);
    container.invalidate(settingsControllerProvider);

    if (context.mounted) {
      showSnackbar(context, success);
    }

    return true;
  } catch (_) {
    if (context.mounted) {
      showSnackbar(context, failure);
    }

    return false;
  }
}
