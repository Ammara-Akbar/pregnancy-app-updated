import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'new_mother_request_support_screen.dart';

/// New-mother only: detail view for a local offer / support listing.
class NewMotherLocalOfferDetailsScreen extends StatefulWidget {
  const NewMotherLocalOfferDetailsScreen({
    super.key,
    this.title = 'New Mom Meal Support',
    this.subtitle =
        'Free home-cooked meals for new mothers (up to 3 days)',
    this.imageAsset = 'assets/images/nm_meal_lunch.png',
    this.durationLabel = 'Up to 3 days',
    this.deliveryLabel = 'Within 5 km',
    this.providerLabel = 'Happy Kitchen (Local Partner)',
    this.included = const [
      'Fresh, home-cooked meals',
      'Nutritious & recovery friendly',
      'Contactless delivery',
    ],
    this.sponsored = true,
    this.favoriteCount = 0,
    this.offerId = '',
    this.initiallyLiked = false,
    this.partnerId = '',
    this.authorId = '',
    this.catalog = true,
    this.categories = const [],
    this.providerName = 'Happy Kitchen',
  });

  final String title;
  final String subtitle;
  final String imageAsset;
  final String durationLabel;
  final String deliveryLabel;
  final String providerLabel;
  final List<String> included;
  final bool sponsored;
  final int favoriteCount;
  final String offerId;
  final bool initiallyLiked;
  final String partnerId;
  final String authorId;
  final bool catalog;
  final List<String> categories;
  final String providerName;

  @override
  State<NewMotherLocalOfferDetailsScreen> createState() =>
      _NewMotherLocalOfferDetailsScreenState();
}

class _NewMotherLocalOfferDetailsScreenState
    extends State<NewMotherLocalOfferDetailsScreen> {
  late bool _liked;
  bool _requesting = false;
  bool _savingLike = false;

  @override
  void initState() {
    super.initState();
    _liked = widget.initiallyLiked;
  }

  Future<void> _toggleLike() async {
    if (_savingLike || widget.offerId.isEmpty) {
      setState(() => _liked = !_liked);
      return;
    }
    final wasLiked = _liked;
    setState(() {
      _liked = !wasLiked;
      _savingLike = true;
    });
    try {
      final nowLiked = await UserRepository.instance.toggleLocalOfferFavorite(
        offerId: widget.offerId,
        currentlyLiked: wasLiked,
      );
      if (!mounted) return;
      setState(() => _liked = nowLiked);
    } catch (e) {
      if (!mounted) return;
      setState(() => _liked = wasLiked);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _savingLike = false);
    }
  }

  bool get _ownOffer => UserRepository.instance.ownsLocalOffer(
        partnerId: widget.partnerId,
        authorId: widget.authorId,
      );

  Future<void> _request() async {
    if (_requesting || _ownOffer) return;
    setState(() => _requesting = true);
    final provider = widget.providerName.trim().isNotEmpty
        ? widget.providerName.trim()
        : widget.providerLabel
            .replaceAll('(Local Partner)', '')
            .replaceAll('(Community)', '')
            .trim();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NewMotherRequestSupportScreen(
          offerId: widget.offerId,
          title: widget.title,
          summary: widget.durationLabel,
          imageAsset: widget.imageAsset,
          providerName: provider.isEmpty ? 'Local partner' : provider,
          partnerId: widget.partnerId,
          catalog: widget.catalog,
          categories: widget.categories,
          deliveryLabel: widget.deliveryLabel,
        ),
      ),
    );
    if (!mounted) return;
    setState(() => _requesting = false);
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.favoriteCount - (widget.initiallyLiked ? 1 : 0);
    final favCount = (base + (_liked ? 1 : 0)).clamp(0, 9999);

    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
              child: SizedBox(
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Text(
                      'Offer Details',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 20,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: IconButton(
                        onPressed: _toggleLike,
                        icon: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Icon(
                              _liked
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              color: AppColors.magenta,
                              size: 26,
                            ),
                            if (favCount > 0)
                              Positioned(
                                right: -6,
                                top: -4,
                                child: Container(
                                  width: 16,
                                  height: 16,
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(
                                    color: AppColors.magentaBright,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    favCount > 9 ? '9+' : '$favCount',
                                    style: const TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.white,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: AspectRatio(
                          aspectRatio: 16 / 10,
                          child: Image.asset(
                            widget.imageAsset,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            errorBuilder: (_, __, ___) => Container(
                              color: AppColors.softPink,
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.local_offer_rounded,
                                size: 40,
                                color: AppColors.magenta,
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (widget.sponsored)
                        Positioned(
                          right: 12,
                          bottom: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.magenta,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: const Text(
                              'Sponsored',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    widget.title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.subtitle,
                    style: const TextStyle(
                      fontSize: 14.5,
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 22),
                  _DetailRow(
                    icon: Icons.calendar_today_outlined,
                    title: 'Support Duration',
                    subtitle: widget.durationLabel,
                  ),
                  const SizedBox(height: 16),
                  _DetailRow(
                    icon: Icons.local_shipping_outlined,
                    title: 'Delivery',
                    subtitle: widget.deliveryLabel,
                  ),
                  const SizedBox(height: 16),
                  _DetailRow(
                    icon: Icons.groups_outlined,
                    title: 'Provided by',
                    subtitle: widget.providerLabel,
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    "What's Included",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final item in widget.included) ...[
                    _IncludedRow(label: item),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                16 + MediaQuery.paddingOf(context).bottom,
              ),
              child: _ownOffer
                  ? const SizedBox(
                      height: 54,
                      child: Center(
                        child: Text(
                          'This is your offer',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    )
                  : SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: _requesting ? null : _request,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: AppColors.white,
                    disabledBackgroundColor:
                        AppColors.magenta.withValues(alpha: 0.55),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: _requesting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: AppColors.white,
                          ),
                        )
                      : const Text(
                          'Request This Support',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: AppColors.magenta),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _IncludedRow extends StatelessWidget {
  const _IncludedRow({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.check_circle_rounded,
          size: 20,
          color: Color(0xFF3CB371),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
        ),
      ],
    );
  }
}
