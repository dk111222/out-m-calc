/// Product ids created in Play Console for com.ga.math.
/// Each one is a subscription with one base plan. A free trial, if any,
/// is an offer on that base plan, not a price written in the app.
const playAnnualProductId = 'sumlet_plus_annual';
const playMonthlyProductId = 'sumlet_plus_monthly';

const playProductIds = {playAnnualProductId, playMonthlyProductId};

/// One offer Play returned for a subscription product.
class PlayOfferSlice {
  const PlayOfferSlice({
    required this.token,
    required this.offerId,
    required this.firstMicros,
    required this.recurringPrice,
    required this.recurringPeriod,
    required this.firstPeriod,
    required this.phaseCount,
  });

  final String token;
  final String? offerId;
  final int firstMicros;
  final String recurringPrice;
  final String recurringPeriod;
  final String firstPeriod;
  final int phaseCount;
}

/// The offer the buy button uses. A free first phase wins, then the base plan.
class ChosenPlayOffer {
  const ChosenPlayOffer({
    required this.token,
    required this.price,
    required this.period,
    required this.trialPeriod,
  });

  final String token;
  final String price;
  final String period;
  final String? trialPeriod;
}

ChosenPlayOffer? choosePlayOffer(List<PlayOfferSlice> offers) {
  if (offers.isEmpty) return null;
  PlayOfferSlice? free;
  PlayOfferSlice? base;
  for (final offer in offers) {
    if (offer.phaseCount > 0 && offer.firstMicros == 0) {
      free ??= offer;
    }
    if (offer.offerId == null) base ??= offer;
  }
  final chosen = free ?? base ?? offers.first;
  final trial = chosen.firstMicros == 0 && chosen.phaseCount > 1
      ? chosen.firstPeriod
      : null;
  return ChosenPlayOffer(
    token: chosen.token,
    price: chosen.recurringPrice,
    period: chosen.recurringPeriod,
    trialPeriod: trial,
  );
}
