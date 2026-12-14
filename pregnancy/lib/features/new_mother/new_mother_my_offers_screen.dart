import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'local_support_models.dart';
import 'new_mother_create_partner_offer_screen.dart';
import 'new_mother_partner_request_details_screen.dart';

/// Offers the signed-in mother published, with edit and incoming requests.
class NewMotherMyOffersScreen extends StatefulWidget {
  const NewMotherMyOffersScreen({super.key});

  @override
  State<NewMotherMyOffersScreen> createState() =>
      _NewMotherMyOffersScreenState();
}

class _NewMotherMyOffersScreenState extends State<NewMotherMyOffersScreen> {
  bool _loading = true;
  bool _changed = false;
  List<NmLocalOffer> _offers = const [];
  List<NmSupportRequest> _requests = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        UserRepository.instance.getMyLocalOffers(),
        UserRepository.instance.getPartnerLocalSupportRequests(),
      ]);
      if (!mounted) return;
      setState(() {
        _offers = [
          for (final row in results[0]) NmLocalOffer.fromMap(row),
        ];
        _requests = [
          for (final row in results[1]) NmSupportRequest.fromMap(row),
        ];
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

  Future<void> _create() async {
    final published = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const NewMotherCreatePartnerOfferScreen(),
      ),
    );
    if (published == true) {
      _changed = true;
      await _load();
    }
  }

  Future<void> _edit(NmLocalOffer offer) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => NewMotherCreatePartnerOfferScreen(
          offerId: offer.id,
          initialTitle: offer.title,
          initialDetails: offer.detailSubtitle,
          initialCategory: offer.editCategory,
          initialOfferType: offer.offerType,
          initialLimitArea: offer.radiusKm <= 5,
          initialImageAsset: offer.imageAsset,
          initialLatitude: offer.latitude,
          initialLongitude: offer.longitude,
          initialPlaceLabel: offer.placeLabel,
          initialStoreName: offer.displayStore,
          initialSubcategory: offer.subcategory,
          initialDiscountType: offer.discountType,
          initialDiscountValue: offer.discountValue,
          initialOriginalPrice: offer.originalPrice,
          initialStartsAtMs: offer.startsAtMs,
          initialExpiresAtMs: offer.expiresAtMs,
          initialTerms: offer.terms,
        ),
      ),
    );
    if (saved == true) {
      _changed = true;
      await _load();
    }
  }

  Future<void> _toggleActive(NmLocalOffer offer) async {
    try {
      await UserRepository.instance.setLocalOfferActive(
        offerId: offer.id,
        active: offer.status == 'inactive',
      );
      _changed = true;
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _delete(NmLocalOffer offer) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this offer?'),
        content: Text(offer.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await UserRepository.instance.deleteLocalOffer(offer.id);
      _changed = true;
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _openRequest(NmSupportRequest request) async {
    final name = request.authorName.trim().isEmpty
        ? 'Mother'
        : request.authorName.trim();
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => NewMotherPartnerRequestDetailsScreen(
          requestId: request.id,
          status: request.status,
          name: name,
          supportLabel:
              '${request.title} (${request.days} day${request.days == 1 ? '' : 's'})',
          note: request.note.trim().isEmpty
              ? 'No extra note was added.'
              : request.note.trim(),
          deliveryArea: request.deliveryLabel,
          initial: name.isEmpty ? 'M' : name[0].toUpperCase(),
        ),
      ),
    );
    if (changed == true) {
      _changed = true;
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFFFF8FB),
        body: SafeArea(
          child: Column(
            children: [
              SizedBox(
                height: 48,
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(_changed),
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 20,
                        color: AppColors.textDark,
                      ),
                    ),
                    const Expanded(
                      child: Text(
                        'My Offers',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.magenta,
                  onRefresh: _load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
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
                      else if (_offers.isEmpty)
                        const Padding(
                          padding: EdgeInsets.fromLTRB(12, 48, 12, 24),
                          child: Text(
                            'You have not published an offer yet. Create one and mothers near you can request it.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14.5,
                              height: 1.4,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                        )
                      else
                        for (final offer in _offers) ...[
                          _OfferEditorCard(
                            offer: offer,
                            requests: _requests
                                .where((item) => item.offerId == offer.id)
                                .toList(),
                            onEdit: () => _edit(offer),
                            onOpenRequest: _openRequest,
                            onToggleActive: () => _toggleActive(offer),
                            onDelete: () => _delete(offer),
                          ),
                          const SizedBox(height: 12),
                        ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        floatingActionButton: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: _create,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Create a New Offer',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.magenta,
                foregroundColor: AppColors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
            ),
          ),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      ),
    );
  }
}

class _OfferEditorCard extends StatelessWidget {
  const _OfferEditorCard({
    required this.offer,
    required this.requests,
    required this.onEdit,
    required this.onOpenRequest,
    required this.onToggleActive,
    required this.onDelete,
  });

  final NmLocalOffer offer;
  final List<NmSupportRequest> requests;
  final VoidCallback onEdit;
  final ValueChanged<NmSupportRequest> onOpenRequest;
  final VoidCallback onToggleActive;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final place = offer.placeLabel.trim().isNotEmpty
        ? offer.placeLabel.trim()
        : offer.deliveryLabel;
    final waiting = requests.where((item) => item.status == 'submitted').length;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.ringPink),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  offer.imageAsset,
                  width: 64,
                  height: 64,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: 64,
                    height: 64,
                    color: AppColors.softPink,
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
                    const SizedBox(height: 2),
                    Text(
                      '${offer.editCategory} · ${offer.offerType}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      place,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.3,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: onToggleActive,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.magenta,
                  side: const BorderSide(color: AppColors.magenta),
                  visualDensity: VisualDensity.compact,
                ),
                child: Text(
                  offer.status == 'inactive' ? 'Activate' : 'Deactivate',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              OutlinedButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text(
                  'Edit',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.magenta,
                  side: const BorderSide(color: AppColors.magenta),
                  visualDensity: VisualDensity.compact,
                ),
              ),
              OutlinedButton(
                onPressed: onDelete,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.magenta,
                  side: const BorderSide(color: AppColors.magenta),
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text(
                  'Delete',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const Divider(height: 16),
          Text(
            waiting == 0
                ? 'Requests'
                : 'Requests · $waiting waiting',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          if (requests.isEmpty)
            const Text(
              'No one has requested this offer yet.',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            )
          else
            for (final request in requests)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(
                  request.authorName.trim().isEmpty
                      ? 'Mother'
                      : request.authorName.trim(),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                subtitle: Text(
                  '${request.days} day${request.days == 1 ? '' : 's'} · ${request.statusLabel}',
                ),
                trailing: Text(
                  request.status == 'submitted' ? 'Review' : 'Update',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.magenta,
                  ),
                ),
                onTap: () => onOpenRequest(request),
              ),
        ],
      ),
    );
  }
}
