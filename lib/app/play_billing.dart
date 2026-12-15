import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import 'play_plans.dart';

bool get playBillingSupported => !kIsWeb && Platform.isAndroid;

enum PlayBillingNotice { canceled, pending, failed }

/// One subscription offer the parent can buy. The price string is Play's.
class PlayPlan {
  const PlayPlan({
    required this.product,
    required this.offerToken,
    required this.price,
    required this.period,
    required this.trialPeriod,
  });

  final ProductDetails product;
  final String offerToken;
  final String price;
  final String period;
  final String? trialPeriod;

  String get id => product.id;
}

/// Play Billing for the two Sumlet subscriptions. There is no Sumlet server,
/// so an active purchase is whatever Play still returns for this Google account.
class PlayBilling {
  PlayBilling(this._apply, this._changed);

  final Future<void> Function(bool active) _apply;
  final VoidCallback _changed;

  final List<PlayPlan> plans = [];
  /// Product ids Play did not return on the last query. Empty when both
  /// Sumlet subscriptions resolved, or when billing was unavailable.
  List<String> missingIds = const [];
  bool available = false;
  bool ready = false;
  PlayBillingNotice? notice;
  GooglePlayPurchaseDetails? owned;

  StreamSubscription<List<PurchaseDetails>>? _updates;

  Future<void> start() async {
    _updates ??= InAppPurchase.instance.purchaseStream.listen(
      _onPurchases,
      onError: (Object _) {
        notice = PlayBillingNotice.failed;
        _changed();
      },
    );
    await refresh();
  }

  Future<void> refresh() async {
    try {
      available = await InAppPurchase.instance.isAvailable();
      if (!available) {
        missingIds = const [];
        plans.clear();
        ready = true;
        _changed();
        return;
      }
      final response = await InAppPurchase.instance.queryProductDetails(
        playProductIds,
      );
      missingIds = List<String>.from(response.notFoundIDs)..sort();
      plans
        ..clear()
        ..addAll(plansFromDetails(response.productDetails));
      final past = await InAppPurchase.instance
          .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>()
          .queryPastPurchases();
      if (past.error != null) {
        ready = true;
        _changed();
        return;
      }
      GooglePlayPurchaseDetails? active;
      for (final purchase in past.pastPurchases) {
        if (!_grants(purchase)) continue;
        active = purchase;
        if (purchase.pendingCompletePurchase) {
          await InAppPurchase.instance.completePurchase(purchase);
        }
      }
      owned = active;
      await _apply(active != null);
    } catch (_) {
      notice = PlayBillingNotice.failed;
    }
    ready = true;
    _changed();
  }

  Future<bool> buy(PlayPlan plan) async {
    notice = null;
    try {
      final old = owned != null && owned!.productID != plan.id ? owned : null;
      final started = await InAppPurchase.instance.buyNonConsumable(
        purchaseParam: GooglePlayPurchaseParam(
          productDetails: plan.product,
          offerToken: plan.offerToken,
          changeSubscriptionParam: old == null
              ? null
              : ChangeSubscriptionParam(
                  oldPurchaseDetails: old,
                  replacementMode: ReplacementMode.withTimeProration,
                ),
        ),
      );
      if (!started) notice = PlayBillingNotice.failed;
      _changed();
      return started;
    } catch (_) {
      notice = PlayBillingNotice.failed;
      _changed();
      return false;
    }
  }

  void clearNotice() {
    notice = null;
    _changed();
  }

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    try {
      for (final purchase in purchases) {
        if (purchase.status == PurchaseStatus.pending) {
          notice = PlayBillingNotice.pending;
          continue;
        }
        if (purchase.status == PurchaseStatus.canceled) {
          notice = PlayBillingNotice.canceled;
          continue;
        }
        if (purchase.status == PurchaseStatus.error) {
          notice = PlayBillingNotice.failed;
          continue;
        }
        if (!_grants(purchase)) continue;
        if (purchase is GooglePlayPurchaseDetails) owned = purchase;
        if (purchase.pendingCompletePurchase) {
          await InAppPurchase.instance.completePurchase(purchase);
        }
        notice = null;
        await _apply(true);
      }
    } catch (_) {
      notice = PlayBillingNotice.failed;
    }
    _changed();
  }

  bool _grants(PurchaseDetails purchase) {
    if (!playProductIds.contains(purchase.productID)) return false;
    return purchase.status == PurchaseStatus.purchased ||
        purchase.status == PurchaseStatus.restored;
  }
}

List<PlayPlan> plansFromDetails(List<ProductDetails> products) {
  final grouped = <String, List<GooglePlayProductDetails>>{};
  for (final product in products) {
    if (product is! GooglePlayProductDetails) continue;
    if (!playProductIds.contains(product.id)) continue;
    grouped.putIfAbsent(product.id, () => []).add(product);
  }
  final plans = <PlayPlan>[];
  for (final id in const [playAnnualProductId, playMonthlyProductId]) {
    final group = grouped[id];
    if (group == null) continue;
    final slices = <PlayOfferSlice>[];
    final byToken = <String, GooglePlayProductDetails>{};
    for (final item in group) {
      final slice = _slice(item);
      if (slice == null) continue;
      slices.add(slice);
      byToken[slice.token] = item;
    }
    final chosen = choosePlayOffer(slices);
    if (chosen == null) continue;
    final product = byToken[chosen.token];
    if (product == null) continue;
    plans.add(
      PlayPlan(
        product: product,
        offerToken: chosen.token,
        price: chosen.price,
        period: chosen.period,
        trialPeriod: chosen.trialPeriod,
      ),
    );
  }
  return plans;
}

PlayOfferSlice? _slice(GooglePlayProductDetails details) {
  final index = details.subscriptionIndex;
  final offers = details.productDetails.subscriptionOfferDetails;
  if (index == null || offers == null || index >= offers.length) return null;
  final offer = offers[index];
  if (offer.pricingPhases.isEmpty) return null;
  final first = offer.pricingPhases.first;
  final last = offer.pricingPhases.last;
  return PlayOfferSlice(
    token: offer.offerIdToken,
    offerId: offer.offerId,
    firstMicros: first.priceAmountMicros,
    recurringPrice: last.formattedPrice,
    recurringPeriod: last.billingPeriod,
    firstPeriod: first.billingPeriod,
    phaseCount: offer.pricingPhases.length,
  );
}
