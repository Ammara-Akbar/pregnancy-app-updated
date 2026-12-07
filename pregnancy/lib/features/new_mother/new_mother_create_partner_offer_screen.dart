import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// New-mother side: partner creates a local offer.
class NewMotherCreatePartnerOfferScreen extends StatefulWidget {
  const NewMotherCreatePartnerOfferScreen({super.key});

  @override
  State<NewMotherCreatePartnerOfferScreen> createState() =>
      _NewMotherCreatePartnerOfferScreenState();
}

class _NewMotherCreatePartnerOfferScreenState
    extends State<NewMotherCreatePartnerOfferScreen> {
  static const _samplePhotos = [
    'assets/images/nm_meal_lunch.png',
    'assets/images/nm_meal_dinner.png',
    'assets/images/new_mother_nutrition_hero_bowl.png',
  ];

  final _title = TextEditingController(text: 'New Mom Meal Support');
  final _details = TextEditingController(
    text: 'Free home-cooked meals for new mothers (up to 3 days).',
  );
  String _category = 'Meals';
  String _offerType = 'Free Support';
  bool _limitArea = true;
  final List<String> _photos = [_samplePhotos.first];
  bool _publishing = false;

  @override
  void dispose() {
    _title.dispose();
    _details.dispose();
    super.dispose();
  }

  void _addPhoto() {
    if (_photos.length >= 4) return;
    setState(() {
      _photos.add(_samplePhotos[_photos.length % _samplePhotos.length]);
    });
  }

  Future<void> _pickCategory() async {
    const options = ['Meals', 'For Baby', 'For Me', 'Essentials', 'Discount'];
    final picked = await _pickOption('Category', options, _category);
    if (picked == null || !mounted) return;
    setState(() => _category = picked);
  }

  Future<void> _pickOfferType() async {
    const options = ['Free Support', 'Discount', 'Sponsorship', 'Donation'];
    final picked = await _pickOption('Offer Type', options, _offerType);
    if (picked == null || !mounted) return;
    setState(() => _offerType = picked);
  }

  Future<String?> _pickOption(
    String title,
    List<String> options,
    String current,
  ) {
    return showModalBottomSheet<String>(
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
                Text(
                  title,
                  style: const TextStyle(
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
                        color: o == current
                            ? AppColors.magenta
                            : AppColors.textDark,
                      ),
                    ),
                    trailing: o == current
                        ? const Icon(
                            Icons.check_rounded,
                            color: AppColors.magenta,
                          )
                        : null,
                    onTap: () => Navigator.pop(context, o),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _publish() async {
    if (_publishing) return;
    if (_title.text.trim().isEmpty) return;
    setState(() => _publishing = true);
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    setState(() => _publishing = false);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop(true);
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Offer published — you can manage requests now'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  InputDecoration _fieldDecoration() {
    return InputDecoration(
      filled: true,
      fillColor: AppColors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.magenta, width: 1.4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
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
                      'Create a New Offer',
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
                  SizedBox(
                    height: 84,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final photo in _photos) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.asset(
                              photo,
                              width: 84,
                              height: 84,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 84,
                                height: 84,
                                color: AppColors.softPink,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Material(
                          color: AppColors.softPink,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            onTap: _addPhoto,
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              width: 84,
                              height: 84,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.ringPink),
                              ),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.photo_camera_outlined,
                                    color: AppColors.magenta,
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Add Photo',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.magenta,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Offer Title',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _title,
                    decoration: _fieldDecoration(),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Category',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _DropdownLike(
                    value: _category,
                    onTap: _pickCategory,
                    decoration: _fieldDecoration(),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Offer Type',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _DropdownLike(
                    value: _offerType,
                    onTap: _pickOfferType,
                    decoration: _fieldDecoration(),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Details',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _details,
                    maxLines: 4,
                    minLines: 3,
                    decoration: _fieldDecoration(),
                    style: const TextStyle(
                      fontSize: 14.5,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () => setState(() => _limitArea = !_limitArea),
                    borderRadius: BorderRadius.circular(8),
                    child: Row(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: _limitArea
                                ? AppColors.magenta
                                : AppColors.white,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: _limitArea
                                  ? AppColors.magenta
                                  : Colors.grey.shade400,
                            ),
                          ),
                          child: _limitArea
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Limit to my area (e.g. 5 km)',
                            style: TextStyle(
                              fontSize: 14,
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
                  onPressed: _publishing ? null : _publish,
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
                  child: _publishing
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: AppColors.white,
                          ),
                        )
                      : const Text(
                          'Publish Offer',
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

class _DropdownLike extends StatelessWidget {
  const _DropdownLike({
    required this.value,
    required this.onTap,
    required this.decoration,
  });

  final String value;
  final VoidCallback onTap;
  final InputDecoration decoration;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: decoration.copyWith(
          suffixIcon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppColors.textMuted,
          ),
        ),
        child: Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark,
          ),
        ),
      ),
    );
  }
}
