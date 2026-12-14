/// Discount math for a local offer. Free support leaves prices at zero.
class OfferPriceQuote {
  const OfferPriceQuote({
    required this.discountType,
    required this.discountValue,
    required this.originalPrice,
    required this.discountedPrice,
    required this.discountPercent,
  });

  final String discountType;
  final double discountValue;
  final double originalPrice;
  final double discountedPrice;
  final double discountPercent;

  bool get hasDiscount => discountType != 'none' && discountValue > 0;
}

/// Returns an error message when the prices cannot be published.
String? validateOfferPrice({
  required String discountType,
  required double discountValue,
  required double originalPrice,
}) {
  final type = discountType.trim().toLowerCase();
  if (type.isEmpty || type == 'none') {
    if (discountValue < 0 || originalPrice < 0) {
      return 'Prices cannot be negative.';
    }
    return null;
  }
  if (originalPrice <= 0) return 'Add an original price greater than zero.';
  if (discountValue <= 0) return 'Add a discount greater than zero.';
  if (type == 'percent' || type == 'percentage') {
    if (discountValue > 100) return 'A percentage discount cannot be more than 100%.';
    return null;
  }
  if (type == 'fixed' || type == 'amount') {
    if (discountValue > originalPrice) {
      return 'The discount cannot be more than the original price.';
    }
    return null;
  }
  return 'Choose a percentage or a fixed discount.';
}

OfferPriceQuote quoteOfferPrice({
  required String discountType,
  required double discountValue,
  required double originalPrice,
}) {
  final error = validateOfferPrice(
    discountType: discountType,
    discountValue: discountValue,
    originalPrice: originalPrice,
  );
  if (error != null) {
    throw StateError(error);
  }
  final type = discountType.trim().toLowerCase();
  if (type.isEmpty || type == 'none' || discountValue <= 0) {
    return OfferPriceQuote(
      discountType: 'none',
      discountValue: 0,
      originalPrice: originalPrice < 0 ? 0 : originalPrice,
      discountedPrice: originalPrice < 0 ? 0 : originalPrice,
      discountPercent: 0,
    );
  }
  if (type == 'percent' || type == 'percentage') {
    final discounted = originalPrice * (1 - discountValue / 100);
    return OfferPriceQuote(
      discountType: 'percent',
      discountValue: discountValue,
      originalPrice: originalPrice,
      discountedPrice: discounted,
      discountPercent: discountValue,
    );
  }
  final discounted = originalPrice - discountValue;
  return OfferPriceQuote(
    discountType: 'fixed',
    discountValue: discountValue,
    originalPrice: originalPrice,
    discountedPrice: discounted,
    discountPercent: discountValue / originalPrice * 100,
  );
}

String formatOfferMoney(double value) {
  if (value == value.roundToDouble()) return value.toStringAsFixed(0);
  return value.toStringAsFixed(2);
}
