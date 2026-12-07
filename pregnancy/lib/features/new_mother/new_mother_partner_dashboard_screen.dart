import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'new_mother_create_partner_offer_screen.dart';
import 'new_mother_partner_impact_screen.dart';
import 'new_mother_partner_request_details_screen.dart';

class _PartnerRequest {
  const _PartnerRequest({
    required this.name,
    required this.support,
    required this.requested,
    required this.initial,
    required this.avatarColor,
    required this.avatarAsset,
    required this.note,
  });

  final String name;
  final String support;
  final String requested;
  final String initial;
  final Color avatarColor;
  final String avatarAsset;
  final String note;
}

/// New-mother side: partner dashboard for offers & requests.
class NewMotherPartnerDashboardScreen extends StatefulWidget {
  const NewMotherPartnerDashboardScreen({super.key});

  @override
  State<NewMotherPartnerDashboardScreen> createState() =>
      _NewMotherPartnerDashboardScreenState();
}

class _NewMotherPartnerDashboardScreenState
    extends State<NewMotherPartnerDashboardScreen> {
  int _tab = 0;

  static const _newRequests = [
    _PartnerRequest(
      name: 'Ammara S.',
      support: 'Meal Support (3 days)',
      requested: '12 Feb',
      initial: 'A',
      avatarColor: Color(0xFFE8A0B8),
      avatarAsset: 'assets/images/bride_community_avatar1.png',
      note: 'I recently delivered and need meal support for a few days.',
    ),
    _PartnerRequest(
      name: 'Sara K.',
      support: 'Meal Support (2 days)',
      requested: '12 Feb',
      initial: 'S',
      avatarColor: Color(0xFFB8A0D8),
      avatarAsset: 'assets/images/bride_community_avatar2.png',
      note: 'Twins at home — would love dinner help this week.',
    ),
    _PartnerRequest(
      name: 'Zainab R.',
      support: 'Meal Support (3 days)',
      requested: '11 Feb',
      initial: 'Z',
      avatarColor: Color(0xFFA0C8C0),
      avatarAsset: 'assets/images/bride_community_avatar3.png',
      note: 'Recovering after C-section; soft meals would help a lot.',
    ),
  ];

  static const _ongoingRequests = [
    _PartnerRequest(
      name: 'Hira M.',
      support: 'Meal Support (3 days)',
      requested: '10 Feb',
      initial: 'H',
      avatarColor: Color(0xFFD0B090),
      avatarAsset: 'assets/images/bride_community_avatar1.png',
      note: 'Delivery confirmed for today afternoon.',
    ),
    _PartnerRequest(
      name: 'Noor F.',
      support: 'Baby Essentials Kit',
      requested: '9 Feb',
      initial: 'N',
      avatarColor: Color(0xFFE8A0B8),
      avatarAsset: 'assets/images/bride_community_avatar2.png',
      note: 'Kit is packed and ready for drop-off.',
    ),
  ];

  static const _completedRequests = [
    _PartnerRequest(
      name: 'Ayesha B.',
      support: 'Meal Support (3 days)',
      requested: '5 Feb',
      initial: 'A',
      avatarColor: Color(0xFFB8A0D8),
      avatarAsset: 'assets/images/bride_community_avatar3.png',
      note: 'Support completed successfully.',
    ),
  ];

  List<_PartnerRequest> get _requests {
    switch (_tab) {
      case 1:
        return _ongoingRequests;
      case 2:
        return _completedRequests;
      default:
        return _newRequests;
    }
  }

  Future<void> _openCreateOffer() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const NewMotherCreatePartnerOfferScreen(),
      ),
    );
  }

  Future<void> _openImpact() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const NewMotherPartnerImpactScreen(),
      ),
    );
  }

  Future<void> _openReview(_PartnerRequest request) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NewMotherPartnerRequestDetailsScreen(
          name: request.name,
          supportLabel: 'New Mom ${request.support}',
          note: request.note,
          initial: request.initial,
          avatarColor: request.avatarColor,
          avatarAsset: request.avatarAsset,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final requests = _requests;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8FB),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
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
                        'Partner Dashboard',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _openImpact,
                      tooltip: 'Your Impact',
                      icon: const Icon(
                        Icons.favorite_border_rounded,
                        color: AppColors.magenta,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.softPink,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: _StatCell(value: '12', label: 'Offers'),
                    ),
                    Container(width: 1, height: 34, color: AppColors.ringPink),
                    const Expanded(
                      child: _StatCell(
                        value: '8',
                        label: 'Requests',
                        valueColor: AppColors.magentaBright,
                      ),
                    ),
                    Container(width: 1, height: 34, color: AppColors.ringPink),
                    const Expanded(
                      child: _StatCell(value: '5', label: 'Completed'),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: _DashChip(
                      label: 'New (${_newRequests.length})',
                      selected: _tab == 0,
                      onTap: () => setState(() => _tab = 0),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _DashChip(
                      label: 'Ongoing (${_ongoingRequests.length})',
                      selected: _tab == 1,
                      onTap: () => setState(() => _tab = 1),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _DashChip(
                      label: 'Completed',
                      selected: _tab == 2,
                      onTap: () => setState(() => _tab = 2),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                itemCount: requests.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final r = requests[i];
                  return _RequestRow(
                    request: r,
                    onReview: () => _openReview(r),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton.icon(
            onPressed: _openCreateOffer,
            icon: const Icon(Icons.add_rounded),
            label: const Text(
              'Create a New Offer',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.magenta,
              foregroundColor: AppColors.white,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({
    required this.value,
    required this.label,
    this.valueColor = AppColors.magenta,
  });

  final String value;
  final String label;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: valueColor,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _DashChip extends StatelessWidget {
  const _DashChip({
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
      color: selected ? AppColors.magenta : AppColors.white,
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Container(
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: selected ? AppColors.magenta : AppColors.ringPink,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: selected ? AppColors.white : AppColors.textDark,
            ),
          ),
        ),
      ),
    );
  }
}

class _RequestRow extends StatelessWidget {
  const _RequestRow({
    required this.request,
    required this.onReview,
  });

  final _PartnerRequest request;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.ringPink),
      ),
      child: Row(
        children: [
          ClipOval(
            child: Image.asset(
              request.avatarAsset,
              width: 44,
              height: 44,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => CircleAvatar(
                radius: 22,
                backgroundColor: request.avatarColor,
                child: Text(
                  request.initial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  request.name,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${request.support}\nRequested: ${request.requested}',
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.3,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: onReview,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.magenta,
              side: const BorderSide(color: AppColors.magenta),
              minimumSize: const Size(0, 34),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Review',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}
