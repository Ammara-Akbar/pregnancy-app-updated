import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'local_support_models.dart';
import 'new_mother_create_partner_offer_screen.dart';
import 'new_mother_my_offers_screen.dart';
import 'new_mother_partner_impact_screen.dart';
import 'new_mother_partner_request_details_screen.dart';

class _PartnerRequest {
  const _PartnerRequest({
    required this.id,
    required this.name,
    required this.support,
    required this.requested,
    required this.initial,
    required this.avatarColor,
    required this.avatarAsset,
    required this.note,
    required this.status,
    required this.deliveryLabel,
  });

  final String id;
  final String name;
  final String support;
  final String requested;
  final String initial;
  final Color avatarColor;
  final String avatarAsset;
  final String note;
  final String status;
  final String deliveryLabel;

  factory _PartnerRequest.fromSupport(NmSupportRequest request, int index) {
    const colors = [
      Color(0xFFE8A0B8),
      Color(0xFFB8A0D8),
      Color(0xFFA0C8C0),
      Color(0xFFD0B090),
    ];
    const assets = [
      'assets/images/bride_community_avatar1.png',
      'assets/images/bride_community_avatar2.png',
      'assets/images/bride_community_avatar3.png',
    ];
    final name = request.authorName.trim().isEmpty
        ? 'Mother'
        : request.authorName.trim();
    return _PartnerRequest(
      id: request.id,
      name: name,
      support: '${request.title} (${request.days} day${request.days == 1 ? '' : 's'})',
      requested: formatSupportDay(request.createdAtMs),
      initial: name.isEmpty ? 'M' : name[0].toUpperCase(),
      avatarColor: colors[index % colors.length],
      avatarAsset: assets[index % assets.length],
      note: request.note.trim().isEmpty
          ? 'No extra note was added.'
          : request.note.trim(),
      status: request.status,
      deliveryLabel: request.deliveryLabel,
    );
  }
}

/// New-mother side: partner dashboard for offers & requests.
class NewMotherPartnerDashboardScreen extends StatefulWidget {
  const NewMotherPartnerDashboardScreen({super.key});

  @override
  State<NewMotherPartnerDashboardScreen> createState() =>
      _NewMotherPartnerDashboardScreenState();
}

class _NewMotherPartnerDashboardScreenState
    extends State<NewMotherPartnerDashboardScreen> with WidgetsBindingObserver {
  int _tab = 0;
  bool _loading = true;
  String? _actingId;
  int _offerCount = 0;
  List<_PartnerRequest> _all = const [];

  List<_PartnerRequest> get _newRequests =>
      _all.where((item) => item.status == 'submitted').toList();

  List<_PartnerRequest> get _ongoingRequests => _all
      .where((item) => item.status == 'approved' || item.status == 'delivering')
      .toList();

  List<_PartnerRequest> get _completedRequests => _all
      .where((item) => item.status == 'completed' || item.status == 'declined')
      .toList();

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
    List<Map<String, dynamic>> rows = const [];
    var offers = 0;
    Object? failure;
    try {
      rows = await UserRepository.instance.getPartnerLocalSupportRequests();
    } catch (e) {
      failure = e;
    }
    try {
      final mine = await UserRepository.instance.getMyLocalOffers();
      offers = mine.length;
    } catch (e) {
      failure ??= e;
    }
    if (!mounted) return;
    setState(() {
      _all = [
        for (var i = 0; i < rows.length; i++)
          _PartnerRequest.fromSupport(NmSupportRequest.fromMap(rows[i]), i),
      ];
      _offerCount = offers;
      _loading = false;
    });
    if (failure != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(failure))),
      );
    }
  }

  Future<void> _setStatus(_PartnerRequest request, String status) async {
    if (_actingId != null) return;
    setState(() => _actingId = request.id);
    try {
      await UserRepository.instance.updateLocalSupportStatus(
        requestId: request.id,
        status: status,
      );
      if (!mounted) return;
      final message = switch (status) {
        'approved' => 'Accepted. She will see Preparing on My Requests.',
        'declined' => 'Cancelled. She will see Declined on My Requests.',
        'delivering' => 'Marked on the way.',
        'completed' => 'Marked delivered.',
        _ => 'Status updated.',
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _actingId = null);
    }
  }

  Future<void> _openCreateOffer() async {
    final published = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const NewMotherCreatePartnerOfferScreen(),
      ),
    );
    if (published == true) await _load();
  }

  Future<void> _openMyOffers() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const NewMotherMyOffersScreen(),
      ),
    );
    if (changed == true) await _load();
  }

  Future<void> _openImpact() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const NewMotherPartnerImpactScreen(),
      ),
    );
  }

  Future<void> _openReview(_PartnerRequest request) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => NewMotherPartnerRequestDetailsScreen(
          requestId: request.id,
          status: request.status,
          name: request.name,
          supportLabel: request.support,
          note: request.note,
          deliveryArea: request.deliveryLabel,
          initial: request.initial,
          avatarColor: request.avatarColor,
          avatarAsset: request.avatarAsset,
        ),
      ),
    );
    if (changed == true) await _load();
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
                    Expanded(
                      child: GestureDetector(
                        onTap: _openMyOffers,
                        child: _StatCell(value: '$_offerCount', label: 'Offers'),
                      ),
                    ),
                    Container(width: 1, height: 34, color: AppColors.ringPink),
                    Expanded(
                      child: _StatCell(
                        value: '${_all.length}',
                        label: 'Requests',
                        valueColor: AppColors.magentaBright,
                      ),
                    ),
                    Container(width: 1, height: 34, color: AppColors.ringPink),
                    Expanded(
                      child: _StatCell(
                        value: '${_completedRequests.where((r) => r.status == 'completed').length}',
                        label: 'Completed',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            TextButton(
              onPressed: _openMyOffers,
              child: const Text(
                'View and edit your offers',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.magenta,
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
              child: RefreshIndicator(
                color: AppColors.magenta,
                onRefresh: _load,
                child: _loading
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [
                          Padding(
                            padding: EdgeInsets.only(top: 48),
                            child: Center(
                              child: CircularProgressIndicator(
                                color: AppColors.magenta,
                              ),
                            ),
                          ),
                        ],
                      )
                    : requests.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(24, 48, 24, 100),
                            children: [
                              Text(
                                _tab == 1
                                    ? 'Accepted requests show here. Mark them on the way, then delivered.'
                                    : _tab == 2
                                        ? 'Delivered and cancelled requests show here.'
                                        : 'New requests show here. Accept or cancel each one. Pull to refresh.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  height: 1.4,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                            itemCount: requests.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, i) {
                              final r = requests[i];
                              return _RequestRow(
                                request: r,
                                busy: _actingId == r.id,
                                onReview: () => _openReview(r),
                                onAccept: () => _setStatus(r, 'approved'),
                                onCancel: () => _setStatus(r, 'declined'),
                                onTheWay: () => _setStatus(r, 'delivering'),
                                onDelivered: () => _setStatus(r, 'completed'),
                              );
                            },
                          ),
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
    required this.onAccept,
    required this.onCancel,
    required this.onTheWay,
    required this.onDelivered,
    required this.busy,
  });

  final _PartnerRequest request;
  final VoidCallback onReview;
  final VoidCallback onAccept;
  final VoidCallback onCancel;
  final VoidCallback onTheWay;
  final VoidCallback onDelivered;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.ringPink),
      ),
      child: Column(
        children: [
          Row(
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
            onPressed: busy ? null : onReview,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.magenta,
              side: const BorderSide(color: AppColors.magenta),
              minimumSize: const Size(0, 34),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              request.status == 'submitted' ? 'Review' : 'Details',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
            ),
          ),
            ],
          ),
          if (request.status == 'submitted') ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: busy ? null : onAccept,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF2F9E6B),
                      foregroundColor: AppColors.white,
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text(
                      'Accept',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: busy ? null : onCancel,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.magenta,
                      side: const BorderSide(color: AppColors.magenta),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ] else if (request.status == 'approved' ||
              request.status == 'delivering') ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: busy
                    ? null
                    : request.status == 'approved'
                        ? onTheWay
                        : onDelivered,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.magenta,
                  foregroundColor: AppColors.white,
                  visualDensity: VisualDensity.compact,
                ),
                child: Text(
                  request.status == 'approved'
                      ? 'Mark on the way'
                      : 'Mark delivered',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
