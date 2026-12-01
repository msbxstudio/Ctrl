import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart' hide Refreshable;

import 'package:msbx/contracts.dart';
import 'package:msbx/helpers.dart';

import 'package:ctrl/core/services.dart';
import 'package:ctrl/core/utils.dart';
import 'package:ctrl/features/player.dart';
import 'package:ctrl/features/settings.dart';

/// Controller for [SettingsPage] view.
final class SettingsController extends AutoDisposeAsyncNotifier<SettingsState>
    implements Refreshable {
  static const List<LegalOption> _legalOptions = [
    (
      key: 'settings.privacy.privacy_policy',
      source: 'https://ctrl.msbx.dev/privacy',
    ),
    (
      key: 'settings.privacy.terms_of_service',
      source: 'https://ctrl.msbx.dev/terms',
    ),
  ];

  static const List<DonationOption> _donationOptions = [
    (
      key: 'settings.donations.coffee',
      picture: 'assets/images/coffee.svg',
      code: 'ctrl_coffee_donation',
      price: null,
    ),
    (
      key: 'settings.donations.pizza',
      picture: 'assets/images/pizza.svg',
      code: 'ctrl_pizza_donation',
      price: null,
    ),
    (
      key: 'settings.donations.support',
      picture: 'assets/images/heart.svg',
      code: 'ctrl_support_donation',
      price: null,
    ),
  ];

  @override
  FutureOr<SettingsState> build() async {
    var active = true;
    ref.onDispose(() => active = false);

    final preferences = ref.watch(preferencesNotifierProvider);
    final player = await ref.read(playerRepositoryProvider).get();

    unawaited(_loadDonationPrices(() => active));

    return SettingsState(
      player: player,
      language: preferences.language,
      allowSoundEffects: preferences.allowSounds,
      legalOptions: _legalOptions,
      donationOptions: _donationOptions,
    );
  }

  Future<void> _loadDonationPrices(bool Function() isActive) async {
    try {
      // Publish the local settings before querying the store, even if it replies immediately.
      await future;
      if (!isActive()) return;

      final products = await PurchaseService.instance.getProducts(
        _donationOptions.map((option) => option.code).toSet(),
      );
      if (!isActive()) return;

      final prices = {
        for (final product in products) product.id: product.price,
      };
      final current = state.requireValue;
      state = AsyncData(
        SettingsState(
          player: current.player,
          language: current.language,
          allowSoundEffects: current.allowSoundEffects,
          legalOptions: current.legalOptions,
          donationOptions: [
            for (final option in current.donationOptions)
              (
                key: option.key,
                picture: option.picture,
                code: option.code,
                price: prices[option.code],
              ),
          ],
        ),
      );
    } catch (_) {
      // Keep the nullable price fallback when the store is unavailable.
    }
  }

  @override
  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  /// Updates the player's name.
  Future<void> updatePlayerName(
    BuildContext context, {
    required String name,
  }) async {
    try {
      await ref.read(playerRepositoryProvider).update(name: name);
      await refresh();
    } catch (error) {
      if (!context.mounted) return;

      showSnackbar(
        context,
        errorMessage(error, fallbackKey: 'errors.player.save'),
      );
    }
  }

  Future<void> updateLanguage(
    BuildContext context, {
    required AppLanguage language,
  }) async {
    try {
      await ref
          .read(preferencesNotifierProvider.notifier)
          .setLanguage(language);
    } catch (e) {
      if (!context.mounted) return;

      showSnackbar(
        context,
        errorMessage(e, fallbackKey: 'errors.settings.save'),
      );
    }
  }

  /// Enables or disables sound effects.
  Future<void> updateAllowSoundEffects(
    BuildContext context, {
    required bool allow,
  }) async {
    try {
      await ref
          .read(preferencesNotifierProvider.notifier)
          .setAllowSounds(allow);
    } catch (e) {
      if (!context.mounted) return;

      showSnackbar(
        context,
        errorMessage(e, fallbackKey: 'errors.settings.save'),
      );
    }
  }

  Future<void> donate(
    BuildContext context, {
    required String productCode,
  }) async {
    try {
      await PurchaseService.instance.purchase(productCode);
    } catch (e) {
      if (!context.mounted) return;

      showSnackbar(
        context,
        errorMessage(e, fallbackKey: 'errors.purchase.start'),
      );
    }
  }

  Future<void> eraseData(BuildContext context) async {
    await resetApp(context);
    await refresh();
  }
}
