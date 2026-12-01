import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ctrl/core/services.dart';
import 'package:ctrl/core/exceptions.dart';
import 'package:ctrl/features/settings.dart';
import 'package:ctrl/features/player.dart';

class _TestPlayerRepository extends Fake implements PlayerRepository {
  @override
  Future<Player> get() async => Player.defaults();
}

class FakeStore extends InAppPurchasePlatform {
  final updates = StreamController<List<PurchaseDetails>>.broadcast();
  final completions = <PurchaseDetails>[];
  final requests = <PurchaseParam>[];
  final consumptions = <bool>[];
  bool startSucceeds = true;
  bool failQuery = false;
  Set<String>? requestedIds;
  Future<ProductDetailsResponse>? queryResponse;
  final queryStarted = Completer<void>();
  final product = ProductDetails(
    id: 'ctrl_coffee_donation',
    title: 'Coffee',
    description: 'Support',
    price: '€1,19',
    rawPrice: 1.19,
    currencyCode: 'EUR',
  );

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => updates.stream;

  @override
  Future<ProductDetailsResponse> queryProductDetails(
    Set<String> identifiers,
  ) async {
    requestedIds = identifiers;
    if (!queryStarted.isCompleted) queryStarted.complete();
    if (queryResponse != null) return queryResponse!;
    if (failQuery) throw StateError('store unavailable');
    return ProductDetailsResponse(productDetails: [product], notFoundIDs: []);
  }

  @override
  Future<bool> buyConsumable({
    required PurchaseParam purchaseParam,
    bool autoConsume = true,
  }) async {
    requests.add(purchaseParam);
    consumptions.add(autoConsume);
    return startSucceeds;
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {
    completions.add(purchase);
  }
}

PurchaseDetails donation(String id, {bool pendingCompletion = true}) =>
    PurchaseDetails(
      purchaseID: id,
      productID: 'ctrl_coffee_donation',
      verificationData: PurchaseVerificationData(
        localVerificationData: '',
        serverVerificationData: '',
        source: 'test-store',
      ),
      transactionDate: '1',
      status: PurchaseStatus.purchased,
    )..pendingCompletePurchase = pendingCompletion;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeStore store;
  final received = <PurchaseDetails>[];

  setUpAll(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    InAppPurchase.instance;
  });
  tearDownAll(() {
    debugDefaultTargetPlatformOverride = null;
  });
  setUp(() async {
    store = FakeStore();
    InAppPurchasePlatform.instance = store;
    received.clear();
    await PurchaseService.initialize(onData: received.add);
  });
  tearDown(() async {
    await PurchaseService.instance.dispose();
    await store.updates.close();
  });

  test(
    'same donation remains consumable and repeatable through the singleton',
    () async {
      final singleton = PurchaseService.instance;
      await PurchaseService.initialize();
      expect(PurchaseService.instance, same(singleton));
      for (var i = 0; i < 3; i++) {
        await PurchaseService.instance.purchase('ctrl_coffee_donation');
        final transaction = donation('donation-$i');
        store.updates.add([transaction]);
        await Future<void>.delayed(Duration.zero);
        await PurchaseService.instance.complete(transaction);
      }
      expect(store.requests, hasLength(3));
      expect(store.consumptions, [true, true, true]);
      expect(received.map((purchase) => purchase.purchaseID), [
        'donation-0',
        'donation-1',
        'donation-2',
      ]);
      expect(store.completions, hasLength(3));
    },
  );

  test('completion follows the store pending-completion flag', () async {
    await PurchaseService.instance.complete(
      donation('finished', pendingCompletion: false),
    );
    expect(store.completions, isEmpty);
    await PurchaseService.instance.complete(donation('pending'));
    expect(store.completions.single.purchaseID, 'pending');
  });

  test('a rejected donation does not prevent another attempt', () async {
    store.startSucceeds = false;
    await expectLater(
      PurchaseService.instance.purchase('ctrl_coffee_donation'),
      throwsA(isA<PurchaseException>()),
    );
    store.startSucceeds = true;
    await PurchaseService.instance.purchase('ctrl_coffee_donation');
    expect(store.requests, hasLength(2));
    expect(store.consumptions, everyElement(isTrue));
  });

  Future<ProviderContainer> settingsContainer() async {
    SharedPreferences.setMockInitialValues({
      'language': 'ES',
      'allow_sounds': false,
    });
    final preferences = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        playerRepositoryProvider.overrideWithValue(_TestPlayerRepository()),
        preferencesRepositoryProvider.overrideWithValue(
          PreferencesRepositoryImpl(
            SharedPreferencesDataSourceImpl(preferences),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(settingsControllerProvider, (_, _) {});
    return container;
  }

  Future<SettingsState> waitForPrices(ProviderContainer container) async {
    final result = Completer<SettingsState>();
    final subscription = container.listen(settingsControllerProvider, (
      _,
      next,
    ) {
      final settings = next.valueOrNull;
      if (settings != null &&
          settings.donationOptions.first.price != null &&
          !result.isCompleted) {
        result.complete(settings);
      }
    }, fireImmediately: true);
    try {
      return await result.future.timeout(const Duration(seconds: 2));
    } finally {
      subscription.close();
    }
  }

  test('settings controller supplies legal links and nullable, localized donation prices', () async {
    final container = await settingsContainer();
    final settings = await waitForPrices(container);
    expect(settings.legalOptions.map((option) => option.source), [
      'https://ctrl.msbx.dev/privacy',
      'https://ctrl.msbx.dev/terms',
    ]);
    expect(settings.donationOptions.map((option) => option.code), [
      'ctrl_coffee_donation',
      'ctrl_pizza_donation',
      'ctrl_support_donation',
    ]);
    expect(
      store.requestedIds,
      settings.donationOptions.map((option) => option.code).toSet(),
    );
    expect(settings.donationOptions.first.price, '€1,19');
    expect(
      settings.donationOptions.skip(1).map((option) => option.price),
      everyElement(isNull),
    );
    expect(settings.player.name, 'Player');
  });

  test(
    'unavailable prices do not block settings and refresh can load them later',
    () async {
      store.failQuery = true;
      final container = await settingsContainer();
      final settings = await container.read(settingsControllerProvider.future);
      expect(settings.donationOptions, hasLength(3));
      expect(
        settings.donationOptions.map((option) => option.price),
        everyElement(isNull),
      );
      expect(settings.legalOptions, hasLength(2));
      expect(settings.language, AppLanguage.es);
      expect(settings.allowSoundEffects, isFalse);
      store.failQuery = false;
      await container.read(settingsControllerProvider.notifier).refresh();
      expect(
        (await waitForPrices(container)).donationOptions.first.price,
        '€1,19',
      );
    },
  );

  test('settings become available before a delayed store response', () async {
    final delayed = Completer<ProductDetailsResponse>();
    store.queryResponse = delayed.future;
    final container = await settingsContainer();
    final initial = await container
        .read(settingsControllerProvider.future)
        .timeout(const Duration(seconds: 2));
    await store.queryStarted.future;
    expect(delayed.isCompleted, isFalse);
    expect(initial.player.name, 'Player');
    expect(initial.language, AppLanguage.es);
    expect(initial.allowSoundEffects, isFalse);
    expect(initial.legalOptions, hasLength(2));
    expect(
      initial.donationOptions.map((option) => option.price),
      everyElement(isNull),
    );
    expect(container.read(settingsControllerProvider).isLoading, isFalse);

    final updated = waitForPrices(container);
    delayed.complete(
      ProductDetailsResponse(productDetails: [store.product], notFoundIDs: []),
    );
    expect((await updated).donationOptions.first.price, '€1,19');
    expect(container.read(settingsControllerProvider).isLoading, isFalse);
  });

  test('an old store response cannot overwrite refreshed settings', () async {
    final delayed = Completer<ProductDetailsResponse>();
    store.queryResponse = delayed.future;
    final container = await settingsContainer();
    await container.read(settingsControllerProvider.future);
    await store.queryStarted.future;

    store.queryResponse = Future.value(
      ProductDetailsResponse(
        productDetails: [
          ProductDetails(
            id: store.product.id,
            title: 'Coffee',
            description: 'Support',
            price: '€2,00',
            rawPrice: 2,
            currencyCode: 'EUR',
          ),
        ],
        notFoundIDs: [],
      ),
    );
    await container.read(settingsControllerProvider.notifier).refresh();
    expect(
      (await waitForPrices(container)).donationOptions.first.price,
      '€2,00',
    );

    delayed.complete(
      ProductDetailsResponse(productDetails: [store.product], notFoundIDs: []),
    );
    await Future<void>.delayed(Duration.zero);
    expect(
      container
          .read(settingsControllerProvider)
          .requireValue
          .donationOptions
          .first
          .price,
      '€2,00',
    );
  });
}
