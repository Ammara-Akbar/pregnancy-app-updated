import 'package:flutter/material.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'new_mother_offer_help_screen.dart';
import 'new_mother_private_chat_screen.dart';

class NewMotherCommunityOffersScreen extends StatefulWidget {
  const NewMotherCommunityOffersScreen({
    super.key,
    this.journeyId = 'new_mother',
    this.showBack = true,
    this.embedded = false,
  });
  final String journeyId;
  final bool showBack;
  final bool embedded;
  @override
  State<NewMotherCommunityOffersScreen> createState() => _OffersState();
}

class _OffersState extends State<NewMotherCommunityOffersScreen> {
  int _tab = 0;
  bool _loading = true;
  List<Map<String, dynamic>> _all = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final maps = await UserRepository.instance
          .getHelpOffersForMe(journeyId: widget.journeyId);
      if (!mounted) return;
      setState(() {
        _all = maps;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _offers {
    final want = _tab == 1
        ? 'accepted'
        : _tab == 2
            ? 'completed'
            : 'new';
    return [
      for (final o in _all)
        if ((o['status']?.toString() ?? 'new') == want ||
            (_tab == 0 && (o['status']?.toString() ?? '').isEmpty))
          o,
    ];
  }

  String _name(Map<String, dynamic> o) =>
      o['authorName']?.toString().trim().isNotEmpty == true
          ? o['authorName'].toString().trim()
          : 'Helper';

  Future<void> _chat(Map<String, dynamic> o) async {
    final name = _name(o);
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NewMotherPrivateChatScreen(
          offerId: o['id']?.toString(),
          peerName: name,
          peerInitial: name[0].toUpperCase(),
        ),
      ),
    );
  }

  Future<void> _accept(Map<String, dynamic> o) async {
    try {
      await UserRepository.instance.acceptHelpOffer(
        offerId: o['id']?.toString() ?? '',
        journeyId: widget.journeyId,
      );
      if (!mounted) return;
      await _load();
      if (mounted) await _chat(o);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final offers = _offers;
    final body = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            children: [
              if (widget.showBack && !widget.embedded)
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                ),
              const Expanded(
                child: Text(
                  'Offers to Help',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              TextButton(
                onPressed: () async {
                  final ok = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) =>
                          NewMotherOfferHelpScreen(journeyId: widget.journeyId),
                    ),
                  );
                  if (ok == true) await _load();
                },
                child: const Text(
                  'Offer Help',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.magenta,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    label: Text(
                      i == 0
                          ? 'New'
                          : i == 1
                              ? 'Accepted'
                              : 'Completed',
                    ),
                    selected: _tab == i,
                    onSelected: (_) => setState(() => _tab = i),
                    selectedColor: AppColors.magenta,
                    labelStyle: TextStyle(
                      color: _tab == i ? Colors.white : AppColors.textDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.magenta,
            onRefresh: _load,
            child: _loading
                ? ListView(
                    children: const [
                      SizedBox(height: 80),
                      Center(
                        child: CircularProgressIndicator(
                          color: AppColors.magenta,
                        ),
                      ),
                    ],
                  )
                : offers.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.all(24),
                        children: const [
                          Text(
                            'No offers here yet',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              color: AppColors.textDark,
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          widget.embedded ? 120 : 24,
                        ),
                        itemCount: offers.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final o = offers[i];
                          final name = _name(o);
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.ringPink),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  o['note']?.toString().trim().isNotEmpty ==
                                          true
                                      ? o['note'].toString()
                                      : 'Happy to help',
                                  style: const TextStyle(
                                    color: AppColors.textDark,
                                    height: 1.35,
                                  ),
                                ),
                                if (_tab == 0) ...[
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton(
                                          onPressed: () => _chat(o),
                                          child: const Text('View'),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: FilledButton(
                                          onPressed: () => _accept(o),
                                          style: FilledButton.styleFrom(
                                            backgroundColor: AppColors.magenta,
                                          ),
                                          child: const Text('Accept'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ] else
                                  TextButton(
                                    onPressed: () => _chat(o),
                                    child: const Text('Open chat'),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ),
      ],
    );
    if (widget.embedded) return body;
    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(child: body),
    );
  }
}
