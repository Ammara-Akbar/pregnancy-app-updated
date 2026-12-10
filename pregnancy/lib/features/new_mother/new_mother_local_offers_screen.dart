import 'package:flutter/material.dart';

import '../../core/services/device_location.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'local_support_models.dart';
import 'new_mother_become_partner_screen.dart';
import 'new_mother_local_offer_details_screen.dart';
import 'new_mother_my_offers_screen.dart';
import 'new_mother_support_requests_screen.dart';

enum _OfferCategory { forMe, forBaby, meals, all }

/// New-mother only: nearby store & community offers.
class NewMotherLocalOffersScreen extends StatefulWidget {
  const NewMotherLocalOffersScreen({super.key});

  @override
  State<NewMotherLocalOffersScreen> createState() =>
      _NewMotherLocalOffersScreenState();
}

class _NewMotherLocalOffersScreenState
    extends State<NewMotherLocalOffersScreen> with WidgetsBindingObserver {
  _OfferCategory _category = _OfferCategory.forMe;
  String _radiusLabel = '5 km';
  List<NmLocalOffer> _offers = const [];
  Set<String> _favorites = {};
  bool _loading = true;
  DevicePlace? _here;
  DeviceLocationAccess _access = DeviceLocationAccess.unknown;

  int get _radiusKm => int.tryParse(_radiusLabel.split(' ').first) ?? 5;

  String get _categoryId {
    switch (_category) {
      case _OfferCategory.forBaby:
        return 'forBaby';
      case _OfferCategory.meals:
        return 'meals';
      case _OfferCategory.all:
        return 'all';
      case _OfferCategory.forMe:
        return 'forMe';
    }
  }

  List<({NmLocalOffer offer, double km})> get _nearby {
    final here = _here;
    if (here == null) return const [];
    final ranked = <({NmLocalOffer offer, double km})>[];
    for (final offer in _offers) {
      if (!offer.hasPlace()) continue;
      final km = DeviceLocation.kilometers(
        fromLat: here.latitude,
        fromLng: here.longitude,
        toLat: offer.latitude!,
        toLng: offer.longitude!,
      );
      if (!offer.isNear(
        category: _categoryId,
        selectedRadiusKm: _radiusKm,
        distanceKm: km,
      )) {
        continue;
      }
      ranked.add((offer: offer, km: km));
    }
    ranked.sort((a, b) => a.km.compareTo(b.km));
    return ranked;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    try {
      final access = await DeviceLocation.instance.refreshAccess();
      if (!mounted) return;
      setState(() => _access = access);

      final results = await Future.wait([
        UserRepository.instance.listLocalOffers(),
        UserRepository.instance.getLocalOfferFavorites(),
        DeviceLocation.instance.current(request: false),
      ]);
      if (!mounted) return;
      setState(() {
        _offers = [
          for (final item in results[0] as List<Map<String, dynamic>>)
            NmLocalOffer.fromMap(item),
        ];
        _favorites = results[1] as Set<String>;
        _here = results[2] as DevicePlace? ?? DeviceLocation.instance.cached;
        _access = DeviceLocation.instance.access;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _toggleLike(NmLocalOffer offer) async {
    final liked = _favorites.contains(offer.id);
    setState(() {
      _favorites = {..._favorites};
      if (liked) {
        _favorites.remove(offer.id);
      } else {
        _favorites.add(offer.id);
      }
    });
    try {
      final nowLiked = await UserRepository.instance.toggleLocalOfferFavorite(
        offerId: offer.id,
        currentlyLiked: liked,
      );
      if (!mounted) return;
      setState(() {
        _favorites = {..._favorites};
        if (nowLiked) {
          _favorites.add(offer.id);
        } else {
          _favorites.remove(offer.id);
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _favorites = {..._favorites};
        if (liked) {
          _favorites.add(offer.id);
        } else {
          _favorites.remove(offer.id);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _openDetails(NmLocalOffer offer) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NewMotherLocalOfferDetailsScreen(
          offerId: offer.id,
          title: offer.title,
          subtitle: offer.detailSubtitle,
          imageAsset: offer.imageAsset,
          durationLabel: offer.durationLabel,
          deliveryLabel: offer.deliveryLabel,
          providerLabel: offer.providerLabel,
          included: offer.included,
          sponsored: offer.sponsored,
          favoriteCount: offer.favoriteCount,
          initiallyLiked: _favorites.contains(offer.id),
          partnerId: offer.partnerId,
          catalog: offer.catalog,
          categories: offer.categories,
          providerName: offer.by,
        ),
      ),
    );
    if (!mounted) return;
    await _load();
  }

  Future<void> _openMyRequests() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const NewMotherSupportRequestsScreen(),
      ),
    );
  }

  Future<void> _openMyOffers() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const NewMotherMyOffersScreen(),
      ),
    );
    if (!mounted) return;
    await _load();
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

  Future<void> _enableLocation() async {
    await DeviceLocation.instance.openSettings();
  }

  String _distanceLabel(double km) {
    if (km < 1) return '${(km * 1000).round()} m away';
    final digits = km < 10 ? 1 : 0;
    return '${km.toStringAsFixed(digits)} km away';
  }

  @override
  Widget build(BuildContext context) {
    final nearby = _nearby;
    final locationAllowed = _access == DeviceLocationAccess.granted;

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
                    const SizedBox(width: 48),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: _HeaderAction(
                      label: 'My Offers',
                      onTap: _openMyOffers,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _HeaderAction(
                      label: 'My Requests',
                      onTap: _openMyRequests,
                    ),
                  ),
                ],
              ),
            ),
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
                      locationAllowed
                          ? 'Nearest offers • $_radiusLabel'
                          : 'Location needed for nearby offers',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  if (locationAllowed)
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
                    )
                  else if (!_loading)
                    GestureDetector(
                      onTap: _enableLocation,
                      child: const Text(
                        'Allow',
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
              child: RefreshIndicator(
                color: AppColors.magenta,
                onRefresh: _load,
                child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                children: [
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 36),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.magenta,
                        ),
                      ),
                    )
                  else if (!locationAllowed)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28, horizontal: 12),
                      child: Text(
                        'Allow location to see public offers nearest to you. You can still change the distance after that.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                          color: AppColors.textMuted,
                        ),
                      ),
                    )
                  else if (_here == null)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28, horizontal: 12),
                      child: Text(
                        'Location is allowed. Change sets how far to look once your position is ready.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                          color: AppColors.textMuted,
                        ),
                      ),
                    )
                  else if (nearby.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 12),
                      child: Text(
                        'No public offers within $_radiusLabel. Try a wider distance, or publish one from where you are.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                          color: AppColors.textMuted,
                        ),
                      ),
                    )
                  else
                    for (final item in nearby) ...[
                      _OfferCard(
                        offer: item.offer,
                        distanceLabel: _distanceLabel(item.km),
                        liked: _favorites.contains(item.offer.id),
                        onTap: () => _openDetails(item.offer),
                        onToggleLike: () => _toggleLike(item.offer),
                      ),
                      const SizedBox(height: 12),
                    ],
                  const SizedBox(height: 4),
                  _PartnerInviteCard(onTap: _openBecomePartner),
                ],
              ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.magenta),
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.magenta,
            ),
          ),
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
    required this.distanceLabel,
    required this.liked,
    required this.onTap,
    required this.onToggleLike,
  });

  final NmLocalOffer offer;
  final String distanceLabel;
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
                            '$distanceLabel · ${offer.by}',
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
