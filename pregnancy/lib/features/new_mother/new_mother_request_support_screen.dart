import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'new_mother_support_requests_screen.dart';

/// New-mother only: request a local offer / support package.
class NewMotherRequestSupportScreen extends StatefulWidget {
  const NewMotherRequestSupportScreen({
    super.key,
    this.offerId = '',
    this.title = 'New Mom Meal Support',
    this.summary = 'Up to 3 days',
    this.imageAsset = 'assets/images/nm_meal_lunch.png',
    this.providerName = 'Happy Kitchen',
    this.partnerId = '',
    this.catalog = true,
    this.categories = const [],
    this.deliveryLabel = 'Within 5 km',
  });

  final String offerId;
  final String title;
  final String summary;
  final String imageAsset;
  final String providerName;
  final String partnerId;
  final bool catalog;
  final List<String> categories;
  final String deliveryLabel;

  @override
  State<NewMotherRequestSupportScreen> createState() =>
      _NewMotherRequestSupportScreenState();
}

class _NewMotherRequestSupportScreenState
    extends State<NewMotherRequestSupportScreen> {
  static const _maxChars = 200;
  static const _dayOptions = [1, 2, 3, 5, 7];

  late DateTime _needDate;
  int _days = 3;
  final _note = TextEditingController();
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _needDate = DateTime(now.year, now.month, now.day + 1);
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  String get _dateLabel {
    final d = _needDate;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _needDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 1),
      helpText: 'When do you need it?',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.magenta,
                  onPrimary: AppColors.white,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() => _needDate = picked);
  }

  Future<void> _pickDays() async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'How many days?',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                for (final d in _dayOptions)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '$d day${d == 1 ? '' : 's'}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: d == _days
                            ? AppColors.magenta
                            : AppColors.textDark,
                      ),
                    ),
                    trailing: d == _days
                        ? const Icon(
                            Icons.check_rounded,
                            color: AppColors.magenta,
                          )
                        : null,
                    onTap: () => Navigator.pop(context, d),
                  ),
              ],
            ),
          ),
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() => _days = picked);
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await UserRepository.instance.createLocalSupportRequest(
        offerId: widget.offerId,
        title: widget.title,
        summary: '$_days day${_days == 1 ? '' : 's'} · ${widget.summary}',
        imageAsset: widget.imageAsset,
        providerName: widget.providerName,
        partnerId: widget.partnerId,
        catalog: widget.catalog,
        categories: widget.categories,
        deliveryLabel: widget.deliveryLabel,
        needDate: _needDate,
        days: _days,
        note: _note.text,
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Request sent. All of your requests are in My Requests.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => const NewMotherSupportRequestsScreen(),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(UserRepository.instance.messageFor(e)),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = _note.text.characters.length.clamp(0, _maxChars);

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8FB),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: SizedBox(
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Text(
                      'Request Support',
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
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  _OfferSummaryCard(
                    title: widget.title,
                    summary: widget.summary,
                    imageAsset: widget.imageAsset,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Delivery need',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _SelectField(
                    icon: Icons.calendar_today_outlined,
                    label: 'When do you need it?',
                    value: _dateLabel,
                    onTap: _pickDate,
                  ),
                  const SizedBox(height: 10),
                  _SelectField(
                    icon: Icons.date_range_outlined,
                    label: 'How many days?',
                    value: '$_days day${_days == 1 ? '' : 's'}',
                    onTap: _pickDays,
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Add a note (optional)',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _note,
                    maxLength: _maxChars,
                    maxLines: 4,
                    minLines: 3,
                    onChanged: (_) => setState(() {}),
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(_maxChars),
                    ],
                    decoration: InputDecoration(
                      hintText:
                          'Optional. Example: I just delivered and need meals for a few days.',
                      hintStyle: const TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                      counterText: '$count/$_maxChars',
                      counterStyle: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                      filled: true,
                      fillColor: AppColors.white,
                      contentPadding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.ringPink),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.ringPink),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: AppColors.magenta,
                          width: 1.4,
                        ),
                      ),
                    ),
                    style: const TextStyle(
                      fontSize: 14.5,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                    decoration: BoxDecoration(
                      color: AppColors.softPink,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 18,
                          color: AppColors.magenta,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Your address and contact will only be shared with the approved helper/store.',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.35,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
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
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: _submitting ? null : _submit,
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
                  child: _submitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: AppColors.white,
                          ),
                        )
                      : const Text(
                          'Submit Request',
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

class _OfferSummaryCard extends StatelessWidget {
  const _OfferSummaryCard({
    required this.title,
    required this.summary,
    required this.imageAsset,
  });

  final String title;
  final String summary;
  final String imageAsset;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.ringPink),
        boxShadow: [
          BoxShadow(
            color: AppColors.magenta.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              imageAsset,
              width: 56,
              height: 56,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 56,
                height: 56,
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
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  summary,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectField extends StatelessWidget {
  const _SelectField({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.ringPink),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.magenta, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
