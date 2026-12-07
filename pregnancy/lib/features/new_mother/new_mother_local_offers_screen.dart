import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'new_mother_become_partner_screen.dart';
import 'new_mother_local_offer_details_screen.dart';
import 'new_mother_support_requests_screen.dart';

enum _OfferCategory { forMe, forBaby, meals, all }

class _LocalOffer {
  const _LocalOffer({
    required this.title,
    required this.subtitle,
    required this.detailSubtitle,
    required this.by,
    required this.providerLabel,
    required this.imageAsset,
    required this.categories,
    this.durationLabel = 'Up to 3 days',
    this.deliveryLabel = 'Within 5 km',
    this.included = const [
      'Fresh, home-cooked meals',
      'Nutritious & recovery friendly',
      'Contactless delivery',
    ],
    this.sponsored = true,
  });

  final String title;
  final String subtitle;
  final String detailSubtitle;
  final String by;
  final String providerLabel;
  final String imageAsset;
  final Set<_OfferCategory> categories;
  final String durationLabel;
  final String deliveryLabel;
  final List<String> included;
  final bool sponsored;
}

/// New-mother only: nearby store & community offers.
class NewMotherLocalOffersScreen extends StatefulWidget {
  const NewMotherLocalOffersScreen({super.key});

  @override
  State<NewMotherLocalOffersScreen> createState() =>
      _NewMotherLocalOffersScreenState();
}

class _NewMotherLocalOffersScreenState
    extends State<NewMotherLocalOffersScreen> {
  static const _offers = [
    _LocalOffer(
      title: 'New Mom Meal Support',
      subtitle: 'Free home-cooked meals (3 days)',
      detailSubtitle:
          'Free home-cooked meals for new mothers (up to 3 days)',
      by: 'Happy Kitchen',
      providerLabel: 'Happy Kitchen (Local Partner)',
      imageAsset: 'assets/images/nm_meal_lunch.png',
      categories: {
        _OfferCategory.forMe,
        _OfferCategory.meals,
        _OfferCategory.all,
      },
    ),
    _LocalOffer(
      title: 'Baby Essentials Kit',
      subtitle: 'Diapers, wipes & baby care set',
      detailSubtitle: 'Diapers, wipes & baby care essentials for newborns',
      by: 'Little Ones Store',
      providerLabel: 'Little Ones Store (Local Partner)',
      imageAsset: 'assets/images/new_mother_tool_diaper.png',
      durationLabel: 'One-time kit',
      deliveryLabel: 'Within 5 km',
      included: const [
        'Diapers & wipes',
        'Gentle baby care basics',
        'Contactless delivery',
      ],
      categories: {_OfferCategory.forBaby, _OfferCategory.all},
    ),
    _LocalOffer(
      title: '20% off on Baby Products',
      subtitle: 'Diapers, formula, clothes & more',
      detailSubtitle: 'Save 20% on diapers, formula, clothes & more',
      by: 'Baby Mart',
      providerLabel: 'Baby Mart (Local Partner)',
      imageAsset: 'assets/images/hospital_bag_hero.png',
      durationLabel: 'This week only',
      deliveryLabel: 'In-store & delivery',
      included: const [
        'Diapers & formula',
        'Clothes & accessories',
        'Valid with local ID',
      ],
      categories: {_OfferCategory.forBaby, _OfferCategory.all},
    ),
    _LocalOffer(
      title: 'Postpartum Recovery Pack',
      subtitle: 'Pads, cooling packs & comfort items',
      detailSubtitle: 'Comfort kit to support early postpartum recovery',
      by: 'Care Corner',
      providerLabel: 'Care Corner (Local Partner)',
      imageAsset: 'assets/images/new_mother_recovery_physical.png',
      durationLabel: 'One-time pack',
      included: const [
        'Pads & cooling packs',
        'Comfort essentials',
        'Contactless delivery',
      ],
      categories: {_OfferCategory.forMe, _OfferCategory.all},
    ),
    _LocalOffer(
      title: 'Community Dinner Drop',
      subtitle: 'Warm dinner for you & baby tonight',
      detailSubtitle: 'A warm dinner drop for you and baby tonight',
      by: 'Neighborhood Moms',
      providerLabel: 'Neighborhood Moms (Community)',
      imageAsset: 'assets/images/nm_meal_dinner.png',
      durationLabel: 'Tonight',
      included: const [
        'Fresh, home-cooked dinner',
        'Nutritious & recovery friendly',
        'Contactless delivery',
      ],
      categories: {
        _OfferCategory.forMe,
        _OfferCategory.meals,
        _OfferCategory.all,
      },
    ),
  ];

  _OfferCategory _category = _OfferCategory.forMe;
  final Set<int> _favorites = {};
  String _radiusLabel = '5 km';

  List<_LocalOffer> get _filtered {
    if (_category == _OfferCategory.all) return _offers;
    return [
      for (final o in _offers)
        if (o.categories.contains(_category)) o,
    ];
  }

  Future<void> _openDetails(_LocalOffer offer) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NewMotherLocalOfferDetailsScreen(
          title: offer.title,
          subtitle: offer.detailSubtitle,
          imageAsset: offer.imageAsset,
          durationLabel: offer.durationLabel,
          deliveryLabel: offer.deliveryLabel,
          providerLabel: offer.providerLabel,
          included: offer.included,
          sponsored: offer.sponsored,
        ),
      ),
    );
  }

  Future<void> _openMyRequests() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const NewMotherSupportRequestsScreen(),
      ),
    );
  }

  Future<void> _openBecomePartner() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const NewMotherBecomePartnerScreen(),
      ),
    );
  }

  Future<void> _changeRadius() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        const options = ['2 km', '5 km', '10 km', '20 km'];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Search radius',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                for (final o in options)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      o,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: o == _radiusLabel
                            ? AppColors.magenta
                            : AppColors.textDark,
                      ),
                    ),
                    trailing: o == _radiusLabel
                        ? const Icon(Icons.check_rounded, color: AppColors.magenta)
                        : null,
                    onTap: () => Navigator.pop(context, o),
                  ),
              ],
            ),
          ),
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() => _radiusLabel = picked);
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8FB),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
              child: SizedBox(
                height: 48,
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 20,
                        color: AppColors.textDark,
                      ),
                    ),
                    const Expanded(
                      child: Text(
                        'Local Offers & Support',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _openMyRequests,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.magenta,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'My Requests',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _CategoryChip(
                    label: 'For Me',
                    selected: _category == _OfferCategory.forMe,
                    onTap: () =>
                        setState(() => _category = _OfferCategory.forMe),
                  ),
                  const SizedBox(width: 8),
                  _CategoryChip(
                    label: 'For Baby',
                    selected: _category == _OfferCategory.forBaby,
                    onTap: () =>
                        setState(() => _category = _OfferCategory.forBaby),
                  ),
                  const SizedBox(width: 8),
                  _CategoryChip(
                    label: 'Meals',
                    selected: _category == _OfferCategory.meals,
                    onTap: () =>
                        setState(() => _category = _OfferCategory.meals),
                  ),
                  const SizedBox(width: 8),
                  _CategoryChip(
                    label: 'All',
                    selected: _category == _OfferCategory.all,
                    onTap: () =>
                        setState(() => _category = _OfferCategory.all),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.location_on_rounded,
                    size: 18,
                    color: AppColors.magenta,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Near You • $_radiusLabel',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _changeRadius,
                    child: const Text(
                      'Change',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.magenta,
                        decoration: TextDecoration.underline,
                        decorationColor: AppColors.magenta,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                children: [
                  if (filtered.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Text(
                          'No offers in this category yet',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    )
                  else
                    for (final offer in filtered) ...[
                      _OfferCard(
                        offer: offer,
                        liked: _favorites.contains(_offers.indexOf(offer)),
                        onTap: () => _openDetails(offer),
                        onToggleLike: () {
                          final globalIndex = _offers.indexOf(offer);
                          setState(() {
                            if (_favorites.contains(globalIndex)) {
                              _favorites.remove(globalIndex);
                            } else {
                              _favorites.add(globalIndex);
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                  const SizedBox(height: 4),
                  _PartnerInviteCard(onTap: _openBecomePartner),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.magenta : AppColors.softPink,
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: selected ? AppColors.magenta : AppColors.ringPink,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: selected ? AppColors.white : AppColors.textDark,
            ),
          ),
        ),
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.offer,
    required this.liked,
    required this.onTap,
    required this.onToggleLike,
  });

  final _LocalOffer offer;
  final bool liked;
  final VoidCallback onTap;
  final VoidCallback onToggleLike;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border:
                Border.all(color: AppColors.ringPink.withValues(alpha: 0.65)),
            boxShadow: [
              BoxShadow(
                color: AppColors.magenta.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(
                  offer.imageAsset,
                  width: 72,
                  height: 72,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 72,
                    height: 72,
                    color: AppColors.softPink,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.local_offer_rounded,
                      color: AppColors.magenta,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      offer.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      offer.subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.3,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.softPink,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.storefront_rounded,
                            size: 13,
                            color: AppColors.magenta,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'By ${offer.by}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onToggleLike,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                icon: Icon(
                  liked
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: AppColors.magenta,
                  size: 22,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PartnerInviteCard extends StatelessWidget {
  const _PartnerInviteCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.softPink,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.ringPink),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.magenta,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.volunteer_activism_rounded,
                  color: AppColors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Help moms near you',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'No signup — publish an offer with your existing account',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.3,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.magenta,
                size: 26,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
