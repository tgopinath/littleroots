import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../app/state.dart';

const productIds = {'littleroots_monthly', 'littleroots_yearly', 'littleroots_lifetime'};

enum StorePhase { loading, unavailable, ready, waiting }

class StoreState {
  const StoreState(this.phase, {this.products = const [], this.message});
  final StorePhase phase;
  final List<ProductDetails> products;
  final String? message;
}

/// Talks to the App Store or Google Play. Created only when a grown-up opens the library page, so a child never meets it.
class Store extends Notifier<StoreState> {
  StreamSubscription<List<PurchaseDetails>>? _sub;
  InAppPurchase get _iap => InAppPurchase.instance;

  @override
  StoreState build() {
    ref.onDispose(() => _sub?.cancel());
    if (!kFullLibraryOpen) Future.microtask(load);
    return const StoreState(StorePhase.loading);
  }

  Future<void> load() async {
    try {
      _sub ??= _iap.purchaseStream.listen(_updates, onError: (Object e) => debugPrint('store: $e'));
      if (!await _iap.isAvailable()) {
        state = const StoreState(StorePhase.unavailable);
        return;
      }
      final r = await _iap.queryProductDetails(productIds);
      state = r.productDetails.isEmpty ? const StoreState(StorePhase.unavailable) : StoreState(StorePhase.ready, products: r.productDetails..sort((a, b) => a.rawPrice.compareTo(b.rawPrice)));
    } catch (e) {
      debugPrint('store: $e');
      state = const StoreState(StorePhase.unavailable);
    }
  }

  Future<void> buy(ProductDetails p) async {
    state = StoreState(StorePhase.waiting, products: state.products);
    try {
      await _iap.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: p));
    } catch (e) {
      state = StoreState(StorePhase.ready, products: state.products, message: 'The store could not start this purchase. Nothing was charged.');
    }
  }

  Future<void> restore() async {
    state = StoreState(StorePhase.waiting, products: state.products);
    try {
      await _iap.restorePurchases();
      await Future<void>.delayed(const Duration(seconds: 2));
      final ok = await ref.read(dbProvider).watchEntitled().first;
      state = StoreState(state.products.isEmpty ? StorePhase.unavailable : StorePhase.ready, products: state.products, message: ok ? 'Your purchase is restored.' : 'No earlier purchase was found for this store account.');
    } catch (e) {
      state = StoreState(state.products.isEmpty ? StorePhase.unavailable : StorePhase.ready, products: state.products, message: 'The store could not be reached. Please try again later.');
    }
  }

  Future<void> _updates(List<PurchaseDetails> all) async {
    for (final p in all) {
      if (p.status == PurchaseStatus.pending) continue;
      if ((p.status == PurchaseStatus.purchased || p.status == PurchaseStatus.restored) && productIds.contains(p.productID)) await ref.read(dbProvider).setEntitlement(p.productID, 'active');
      if (p.pendingCompletePurchase) await _iap.completePurchase(p);
      final msg = switch (p.status) { PurchaseStatus.error => 'The purchase did not go through. Nothing was charged.', PurchaseStatus.canceled => null, _ => 'Thank you. The full library is open.' };
      state = StoreState(StorePhase.ready, products: state.products, message: msg);
    }
  }
}

final storeProvider = NotifierProvider<Store, StoreState>(Store.new);
