import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/reminder_notification_service.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'pregnant_needs_dates_gate.dart';

const _kBg = Color(0xFFFFF5F7);
const _kBorder = Color(0xFFF0D5DE);
const _kText = Color(0xFF2C2430);
const _kMuted = Color(0xFF8A7A84);
const _kSoft = Color(0xFFFFF0F5);
const _kBagHero = 'assets/images/hospital_bag_home_hero.png';
const _kMomHero = 'assets/images/contraction_home_hero.png';

const _months = [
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

String _bagError(Object error) {
  try {
    return UserRepository.instance.messageFor(error);
  } catch (_) {
    return 'Could not update hospital bag.';
  }
}

String _longDate(DateTime d) => '${_months[d.month - 1]} ${d.day}, ${d.year}';

String _clock(int hour, int minute) {
  final h = hour % 12 == 0 ? 12 : hour % 12;
  final m = minute.toString().padLeft(2, '0');
  return '$h:$m ${hour >= 12 ? 'PM' : 'AM'}';
}

class _BagItem {
  _BagItem({
    required this.id,
    required this.label,
    required this.category,
    required this.tip,
    this.packed = false,
    this.custom = false,
  });

  final String id;
  final String label;
  final String category;
  final String tip;
  bool packed;
  final bool custom;
}

class _BagCategory {
  const _BagCategory({
    required this.id,
    required this.title,
    required this.icon,
  });

  final String id;
  final String title;
  final IconData icon;
}

const _categories = [
  _BagCategory(id: 'mom', title: 'For Mom', icon: Icons.person_outline_rounded),
  _BagCategory(id: 'baby', title: 'For Baby', icon: Icons.child_care_outlined),
  _BagCategory(
    id: 'partner',
    title: 'For Partner',
    icon: Icons.favorite_border_rounded,
  ),
  _BagCategory(
    id: 'documents',
    title: 'Documents',
    icon: Icons.description_outlined,
  ),
];

List<_BagItem> _defaultItems() => [
  _BagItem(
    id: 'mom_outfit',
    label: 'Comfortable birth outfit',
    category: 'mom',
    tip: 'Choose something loose and easy to change out of.',
  ),
  _BagItem(
    id: 'mom_bras',
    label: 'Nursing bras (2–3)',
    category: 'mom',
    tip: 'Soft bras are more comfortable after birth.',
  ),
  _BagItem(
    id: 'mom_toiletries',
    label: 'Toiletries (toothbrush, toothpaste, etc.)',
    category: 'mom',
    tip: 'Pack travel sizes so the bag stays light.',
  ),
  _BagItem(
    id: 'mom_slippers',
    label: 'Slippers or flip flops',
    category: 'mom',
    tip: 'Useful for walking to the bathroom and shower.',
  ),
  _BagItem(
    id: 'mom_home',
    label: 'Going-home outfit',
    category: 'mom',
    tip: 'Bring clothes that fit a late-pregnancy body.',
  ),
  _BagItem(
    id: 'mom_pads',
    label: 'Maternity pads',
    category: 'mom',
    tip: 'The hospital may provide some, but extras help.',
  ),
  _BagItem(
    id: 'mom_socks',
    label: 'Warm socks',
    category: 'mom',
    tip: 'Labor rooms can feel cool.',
  ),
  _BagItem(
    id: 'baby_clothes',
    label: 'Newborn clothes (3–4 sets)',
    category: 'baby',
    tip: 'Include both sleepsuits and bodysuits.',
  ),
  _BagItem(
    id: 'baby_diapers',
    label: 'Diapers (a small pack)',
    category: 'baby',
    tip: 'A small newborn pack is enough for the stay.',
  ),
  _BagItem(
    id: 'baby_blanket',
    label: 'Baby blanket',
    category: 'baby',
    tip: 'A light blanket is useful for the trip home.',
  ),
  _BagItem(
    id: 'baby_hat',
    label: 'Hat and mittens',
    category: 'baby',
    tip: 'Newborns lose heat quickly.',
  ),
  _BagItem(
    id: 'baby_home',
    label: 'Going-home outfit',
    category: 'baby',
    tip: 'Choose weather-appropriate clothes.',
  ),
  _BagItem(
    id: 'partner_charger',
    label: 'Charger (phone charger)',
    category: 'partner',
    tip: 'A long cable is easier beside a hospital bed.',
  ),
  _BagItem(
    id: 'partner_snacks',
    label: 'Snacks (e.g., nuts, energy bars)',
    category: 'partner',
    tip: 'Labor can be long, so easy snacks help.',
  ),
  _BagItem(
    id: 'partner_clothes',
    label: 'Change of clothes (1 set)',
    category: 'partner',
    tip: 'A spare outfit is useful for an overnight stay.',
  ),
  _BagItem(
    id: 'partner_water',
    label: 'Water bottle',
    category: 'partner',
    tip: 'Keep one bottle for you and one for your partner.',
  ),
  _BagItem(
    id: 'docs_id',
    label: 'Mother ID / Passport',
    category: 'documents',
    tip: 'Keep photo ID at the top of the folder.',
  ),
  _BagItem(
    id: 'docs_insurance',
    label: 'Insurance Card',
    category: 'documents',
    tip: 'Bring the card your hospital asked for.',
  ),
  _BagItem(
    id: 'docs_registration',
    label: 'Hospital Registration Papers',
    category: 'documents',
    tip: 'Include any pre-registration forms.',
  ),
  _BagItem(
    id: 'docs_records',
    label: 'Pregnancy Records / Maternity Notes',
    category: 'documents',
    tip: 'These help the maternity team see your history.',
  ),
  _BagItem(
    id: 'docs_reports',
    label: 'Doctor Reports / Ultrasound Reports',
    category: 'documents',
    tip: 'Pack the latest reports if you have them.',
  ),
  _BagItem(
    id: 'docs_birth_plan',
    label: 'Birth Plan',
    category: 'documents',
    tip: 'A short printed copy is easy to share.',
  ),
  _BagItem(
    id: 'docs_emergency',
    label: 'Emergency Contact Details',
    category: 'documents',
    tip: 'Write names and phone numbers clearly.',
  ),
  _BagItem(
    id: 'docs_payment',
    label: 'Payment Method (card/cash/transfer)',
    category: 'documents',
    tip: 'Keep payment details with the documents folder.',
  ),
];

class _BagSnapshot {
  _BagSnapshot({
    required this.items,
    required this.notes,
    required this.reminder,
  });

  final List<_BagItem> items;
  final String notes;
  final Map<String, dynamic> reminder;

  int get packedCount => items.where((i) => i.packed).length;
  int get total => items.length;
  int get percent => total == 0 ? 0 : ((packedCount / total) * 100).round();
}

Future<_BagSnapshot> _loadBag(String journeyId) async {
  final items = _defaultItems();
  var notes = '';
  var reminder = <String, dynamic>{
    'type': 'weekly',
    'dateMs': DateTime.now().millisecondsSinceEpoch,
    'hour': 10,
    'minute': 0,
    'enabled': true,
    'topics': <String>['documents', 'checklist', 'baby'],
  };
  try {
    final data = await UserRepository.instance.getHospitalBagChecklist(
      journeyId: journeyId,
    );
    final packed = <String, bool>{};
    final packedRaw = data['packed'];
    if (packedRaw is Map) {
      packedRaw.forEach((k, v) => packed[k.toString()] = v == true);
    }
    for (final item in items) {
      if (packed.containsKey(item.id)) item.packed = packed[item.id] == true;
    }
    final customRaw = data['customItems'];
    if (customRaw is List) {
      for (final raw in customRaw) {
        if (raw is! Map) continue;
        final map = Map<String, dynamic>.from(raw);
        final id = map['id']?.toString() ?? '';
        if (id.isEmpty || items.any((i) => i.id == id)) continue;
        items.add(
          _BagItem(
            id: id,
            label: map['label']?.toString() ?? 'Custom item',
            category: map['side']?.toString() ?? 'mom',
            tip: 'Your added item.',
            packed: map['packed'] == true || packed[id] == true,
            custom: true,
          ),
        );
      }
    }
    notes = data['notes']?.toString() ?? '';
    if (data['reminder'] is Map) {
      reminder = Map<String, dynamic>.from(data['reminder'] as Map);
    }
  } catch (_) {}
  return _BagSnapshot(items: items, notes: notes, reminder: reminder);
}

Future<void> _saveBag(
  String journeyId,
  _BagSnapshot snapshot, {
  String? notes,
  Map<String, dynamic>? reminder,
}) async {
  final packed = <String, bool>{
    for (final item in snapshot.items) item.id: item.packed,
  };
  final custom = [
    for (final item in snapshot.items)
      if (item.custom)
        {
          'id': item.id,
          'label': item.label,
          'side': item.category,
          'categoryId': item.category,
          'packed': item.packed,
        },
  ];
  await UserRepository.instance.saveHospitalBagChecklist(
    journeyId: journeyId,
    packed: packed,
    customItems: custom,
    notes: notes ?? snapshot.notes,
    reminder: reminder ?? snapshot.reminder,
  );
}

class PregnantHospitalBagScreen extends StatefulWidget {
  const PregnantHospitalBagScreen({super.key, this.journeyId});

  final String? journeyId;

  @override
  State<PregnantHospitalBagScreen> createState() =>
      _PregnantHospitalBagScreenState();
}

class _PregnantHospitalBagScreenState extends State<PregnantHospitalBagScreen> {
  bool _loading = true;
  _BagSnapshot? _bag;

  String get _journeyId =>
      widget.journeyId ?? UserPreferences.instance.journeyId ?? 'pregnant';

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  Future<void> _load() async {
    final bag = await _loadBag(_journeyId);
    if (!mounted) return;
    setState(() {
      _bag = bag;
      _loading = false;
    });
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) await _load();
  }

  void _showInfo() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Hospital Bag'),
        content: const Text(
          'Use this checklist to pack for delivery, keep documents together, and set a reminder before you leave.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bag = _bag;
    return PregnantDatesGate(
      message:
          'Hospital bag tips use your pregnancy week. Add your date to unlock it.',
      child: Scaffold(
        backgroundColor: _kBg,
        body: SafeArea(
          child: _loading || bag == null
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.magenta),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  children: [
                    _Header(
                      title: 'Hospital Bag',
                      trailing: IconButton(
                        onPressed: _showInfo,
                        icon: const Icon(
                          Icons.info_outline_rounded,
                          color: AppColors.magenta,
                        ),
                      ),
                    ),
                    const _HomeHero(),
                    const SizedBox(height: 12),
                    _ProgressCard(packed: bag.packedCount, total: bag.total),
                    const SizedBox(height: 12),
                    _MenuCard(
                      children: [
                        _MenuRow(
                          icon: Icons.checklist_rounded,
                          title: 'Packing Checklist',
                          subtitle: 'Essential items for you and your baby',
                          onTap: () => _open(
                            _PackingChecklistScreen(journeyId: _journeyId),
                          ),
                        ),
                        _MenuRow(
                          icon: Icons.description_outlined,
                          title: "Mom's Documents",
                          subtitle: 'Important paperwork for delivery',
                          onTap: () =>
                              _open(_DocumentsScreen(journeyId: _journeyId)),
                        ),
                        _MenuRow(
                          icon: Icons.calendar_month_outlined,
                          title: 'Recommended by Stage',
                          subtitle: 'What to pack and when',
                          onTap: () => _open(const _StageScreen()),
                        ),
                        _MenuRow(
                          icon: Icons.work_outline_rounded,
                          title: 'My Packed Items',
                          subtitle: 'Your saved checklist and notes',
                          onTap: () =>
                              _open(_PackedItemsScreen(journeyId: _journeyId)),
                        ),
                        _MenuRow(
                          icon: Icons.lightbulb_outline_rounded,
                          title: 'Tips & Reminders',
                          subtitle: 'Helpful advice for a smooth stay',
                          showDivider: false,
                          onTap: () =>
                              _open(_TipsScreen(journeyId: _journeyId)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const _EarlyCard(),
                  ],
                ),
        ),
      ),
    );
  }
}

class _PackingChecklistScreen extends StatefulWidget {
  const _PackingChecklistScreen({required this.journeyId});

  final String journeyId;

  @override
  State<_PackingChecklistScreen> createState() =>
      _PackingChecklistScreenState();
}

class _PackingChecklistScreenState extends State<_PackingChecklistScreen> {
  bool _loading = true;
  String _tab = 'all';
  final Set<String> _collapsed = {};
  _BagSnapshot? _bag;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final bag = await _loadBag(widget.journeyId);
    if (!mounted) return;
    setState(() {
      _bag = bag;
      _loading = false;
    });
  }

  Future<void> _toggle(_BagItem item) async {
    final bag = _bag;
    if (bag == null) return;
    HapticFeedback.selectionClick();
    setState(() => item.packed = !item.packed);
    try {
      await _saveBag(widget.journeyId, bag);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_bagError(error))));
    }
  }

  Future<void> _addItem() async {
    final bag = _bag;
    if (bag == null) return;
    final label = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) => const _AddItemSheet(),
    );
    if (label == null || label.isEmpty || !mounted) return;
    final category = _tab == 'all' ? 'mom' : _tab;
    bag.items.add(
      _BagItem(
        id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
        label: label,
        category: category,
        tip: 'Your added item.',
        custom: true,
      ),
    );
    setState(() {});
    try {
      await _saveBag(widget.journeyId, bag);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_bagError(error))));
    }
  }

  void _showTip(_BagItem item) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(item.label),
        content: Text(item.tip),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bag = _bag;
    final visibleCategories = _tab == 'all'
        ? _categories
        : _categories.where((c) => c.id == _tab).toList();
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: _loading || bag == null
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                    child: _Header(
                      title: 'Packing Checklist',
                      trailing: IconButton(
                        onPressed: _addItem,
                        icon: const Icon(
                          Icons.edit_outlined,
                          color: AppColors.magenta,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      children: [
                        SizedBox(
                          height: 78,
                          child: Row(
                            children: [
                              Expanded(
                                child: _TabChip(
                                  label: 'All',
                                  icon: Icons.apps_rounded,
                                  selected: _tab == 'all',
                                  onTap: () => setState(() => _tab = 'all'),
                                ),
                              ),
                              for (final category in _categories)
                                Expanded(
                                  child: _TabChip(
                                    label: switch (category.id) {
                                      'partner' => 'Partner',
                                      'documents' => 'Documents',
                                      _ => category.title,
                                    },
                                    icon: category.icon,
                                    selected: _tab == category.id,
                                    onTap: () =>
                                        setState(() => _tab = category.id),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Packed: ${bag.packedCount} of ${bag.total} items (${bag.percent}%)',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: _kText,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: bag.total == 0
                                ? 0
                                : bag.packedCount / bag.total,
                            minHeight: 8,
                            backgroundColor: _kBorder,
                            color: AppColors.magenta,
                          ),
                        ),
                        const SizedBox(height: 14),
                        for (final category in visibleCategories) ...[
                          _CategoryBlock(
                            category: category,
                            items: bag.items
                                .where((i) => i.category == category.id)
                                .toList(),
                            collapsed: _collapsed.contains(category.id),
                            onToggleCollapse: () => setState(() {
                              if (!_collapsed.add(category.id)) {
                                _collapsed.remove(category.id);
                              }
                            }),
                            onToggle: _toggle,
                            onInfo: _showTip,
                          ),
                          const SizedBox(height: 10),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _DocumentsScreen extends StatefulWidget {
  const _DocumentsScreen({required this.journeyId});

  final String journeyId;

  @override
  State<_DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<_DocumentsScreen> {
  bool _loading = true;
  _BagSnapshot? _bag;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final bag = await _loadBag(widget.journeyId);
    if (!mounted) return;
    setState(() {
      _bag = bag;
      _loading = false;
    });
  }

  Future<void> _toggle(_BagItem item) async {
    final bag = _bag;
    if (bag == null) return;
    setState(() => item.packed = !item.packed);
    try {
      await _saveBag(widget.journeyId, bag);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_bagError(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final docs =
        _bag?.items.where((i) => i.category == 'documents').toList() ??
        const <_BagItem>[];
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                children: [
                  const _Header(title: "Mom's Documents"),
                  const SizedBox(height: 8),
                  const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Mom's\nDocuments",
                              style: TextStyle(
                                fontSize: 28,
                                height: 1.05,
                                fontWeight: FontWeight.w800,
                                color: _kText,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Keep all the important paperwork ready for admission, delivery, and postpartum care.',
                              style: TextStyle(
                                color: _kMuted,
                                height: 1.35,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 8),
                      _DocumentsArt(),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 14, 8, 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: _kBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.description_outlined,
                              color: AppColors.magenta,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Important Documents',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.magenta,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'These are the key documents you’ll likely need at the hospital. Keep them organized and ready in one place.',
                          style: TextStyle(color: _kMuted, height: 1.35),
                        ),
                        const SizedBox(height: 8),
                        for (final item in docs)
                          _CheckRow(
                            item: item,
                            onToggle: () => _toggle(item),
                            onInfo: () => showDialog<void>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: Text(item.label),
                                content: Text(item.tip),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Got it'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _kSoft,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.folder_outlined, color: AppColors.magenta),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Keep these in an easy-to-reach folder',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.magenta,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Use a dedicated folder or document pouch so you can find everything quickly at the hospital.',
                                style: TextStyle(color: _kText, height: 1.35),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _StageScreen extends StatelessWidget {
  const _StageScreen();

  @override
  Widget build(BuildContext context) {
    final week = UserPreferences.instance.currentPregnancyWeek;
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            const _Header(title: 'Recommended by Stage'),
            const SizedBox(height: 8),
            const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'What to Pack\nand When',
                        style: TextStyle(
                          fontSize: 28,
                          height: 1.05,
                          fontWeight: FontWeight.w800,
                          color: _kText,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'A simple guide to help you prepare your hospital bag step by step.',
                        style: TextStyle(color: _kMuted, height: 1.35),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 120,
                  height: 140,
                  child: Image(
                    image: AssetImage(_kMomHero),
                    fit: BoxFit.contain,
                    alignment: Alignment.bottomRight,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _StageCard(
              done: week >= 33,
              title: '28 – 32 Weeks',
              icon: Icons.luggage_outlined,
              points: [
                'Start your checklist and gather the basic essentials.',
                'Focus on your birth outfit, nursing bras, and toiletries.',
              ],
            ),
            _StageCard(
              done: week >= 37,
              title: '34 – 36 Weeks',
              icon: Icons.shopping_bag_outlined,
              points: [
                'Pack most of the items, including your clothes, toiletries, baby essentials, and important documents.',
                'Double-check your checklist and prepare a separate bag for your partner.',
              ],
            ),
            _StageCard(
              done: week >= 40,
              title: '37 Weeks and Beyond',
              icon: Icons.medical_services_outlined,
              points: [
                'Have your hospital bag ready and keep it by the door.',
                'Make sure all key items are packed (documents, clothes, baby items) so you can go to the hospital anytime.',
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _kBorder),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Helpful Reminders',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.magenta,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    '• Keep important documents (ID, insurance, hospital paperwork) ready.',
                  ),
                  SizedBox(height: 6),
                  Text('• Ensure your phone and charger are packed.'),
                  SizedBox(height: 6),
                  Text(
                    '• Use a small, easy-to-carry bag for labor essentials (e.g., phone, lip balm, hair tie).',
                  ),
                  SizedBox(height: 6),
                  Text(
                    '• You can also prepare a separate bag for your partner or support person.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PackedItemsScreen extends StatefulWidget {
  const _PackedItemsScreen({required this.journeyId});

  final String journeyId;

  @override
  State<_PackedItemsScreen> createState() => _PackedItemsScreenState();
}

class _PackedItemsScreenState extends State<_PackedItemsScreen> {
  bool _loading = true;
  _BagSnapshot? _bag;
  late final TextEditingController _notes;

  @override
  void initState() {
    super.initState();
    _notes = TextEditingController();
    _reload();
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final bag = await _loadBag(widget.journeyId);
    if (!mounted) return;
    _notes.text = bag.notes;
    setState(() {
      _bag = bag;
      _loading = false;
    });
  }

  Future<void> _saveNotes() async {
    final bag = _bag;
    if (bag == null) return;
    try {
      await _saveBag(widget.journeyId, bag, notes: _notes.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Notes saved')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_bagError(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final packed = _bag?.items.where((i) => i.packed).toList() ?? const [];
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                children: [
                  const _Header(title: 'My Packed Items'),
                  const SizedBox(height: 8),
                  if (packed.isEmpty)
                    const Text(
                      'No items packed yet. Open the packing checklist and tick what is already in the bag.',
                      style: TextStyle(color: _kMuted, height: 1.35),
                    )
                  else
                    for (final item in packed)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _kBorder),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.magenta,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                item.label,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: _kText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _notes,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: 'Add a note for your hospital bag',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: _kBorder),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _PrimaryButton(label: 'Save Notes', onTap: _saveNotes),
                ],
              ),
      ),
    );
  }
}

class _TipsScreen extends StatelessWidget {
  const _TipsScreen({required this.journeyId});

  final String journeyId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            const _Header(title: 'Tips & Reminders'),
            const SizedBox(height: 8),
            const _TipLine('Pack by 36 weeks so the bag is ready early.'),
            const _TipLine('Keep documents in one folder near the bag.'),
            const _TipLine('Charge your phone the night before you leave.'),
            const _TipLine('Put the bag by the door once you reach 37 weeks.'),
            const SizedBox(height: 16),
            _PrimaryButton(
              label: 'Set Hospital Bag Reminder',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => _ReminderScreen(journeyId: journeyId),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ReminderScreen extends StatefulWidget {
  const _ReminderScreen({required this.journeyId});

  final String journeyId;

  @override
  State<_ReminderScreen> createState() => _ReminderScreenState();
}

class _ReminderScreenState extends State<_ReminderScreen> {
  bool _loading = true;
  String _type = 'weekly';
  DateTime _date = DateTime.now();
  TimeOfDay _time = const TimeOfDay(hour: 10, minute: 0);
  bool _enabled = true;
  final Set<String> _topics = {'documents', 'checklist', 'baby'};
  _BagSnapshot? _bag;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final bag = await _loadBag(widget.journeyId);
    if (!mounted) return;
    final reminder = bag.reminder;
    final dateMs = (reminder['dateMs'] as num?)?.toInt() ?? 0;
    setState(() {
      _bag = bag;
      _type = reminder['type']?.toString() ?? 'weekly';
      _date = dateMs > 0
          ? DateTime.fromMillisecondsSinceEpoch(dateMs)
          : DateTime.now();
      _time = TimeOfDay(
        hour: (reminder['hour'] as num?)?.toInt() ?? 10,
        minute: (reminder['minute'] as num?)?.toInt() ?? 0,
      );
      _enabled = reminder['enabled'] != false;
      _topics
        ..clear()
        ..addAll([
          for (final topic in (reminder['topics'] as List? ?? const []))
            topic.toString(),
        ]);
      if (_topics.isEmpty) {
        _topics.addAll({'documents', 'checklist', 'baby'});
      }
      _loading = false;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked == null || !mounted) return;
    setState(() => _time = picked);
  }

  Future<void> _save() async {
    final bag = _bag;
    if (bag == null) return;
    final reminder = {
      'type': _type,
      'dateMs': DateTime(
        _date.year,
        _date.month,
        _date.day,
      ).millisecondsSinceEpoch,
      'hour': _time.hour,
      'minute': _time.minute,
      'enabled': _enabled,
      'topics': _topics.toList(),
    };
    try {
      await _saveBag(widget.journeyId, bag, reminder: reminder);
      try {
        await ReminderNotificationService.instance.syncFromRepository(
          journeyId: widget.journeyId,
        );
      } catch (_) {}
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Reminder saved')));
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_bagError(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      children: [
                        const _Header(title: 'Hospital Bag Reminder'),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: _kSoft,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.notifications_active_outlined,
                                color: AppColors.magenta,
                                size: 36,
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Set a reminder to prepare your hospital bag, review your checklist, or finish packing before delivery.',
                                  style: TextStyle(color: _kText, height: 1.35),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Reminder Type',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: _kText,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _TypeCard(
                              label: 'Weekly\nReminder',
                              icon: Icons.calendar_month_outlined,
                              selected: _type == 'weekly',
                              onTap: () => setState(() => _type = 'weekly'),
                            ),
                            const SizedBox(width: 8),
                            _TypeCard(
                              label: 'One-Time\nReminder',
                              icon: Icons.notifications_none_rounded,
                              selected: _type == 'once',
                              onTap: () => setState(() => _type = 'once'),
                            ),
                            const SizedBox(width: 8),
                            _TypeCard(
                              label: 'Custom',
                              icon: Icons.tune_rounded,
                              selected: _type == 'custom',
                              onTap: () => setState(() => _type = 'custom'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _PickerField(
                                label: 'Date',
                                value: _longDate(_date),
                                icon: Icons.calendar_today_outlined,
                                onTap: _pickDate,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _PickerField(
                                label: 'Time',
                                value: _clock(_time.hour, _time.minute),
                                icon: Icons.schedule_rounded,
                                onTap: _pickTime,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _kBorder),
                          ),
                          child: SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            secondary: const Icon(
                              Icons.notifications_none_rounded,
                              color: AppColors.magenta,
                            ),
                            title: const Text(
                              'Notification',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            subtitle: const Text(
                              'Get a reminder on your phone',
                            ),
                            value: _enabled,
                            activeThumbColor: Colors.white,
                            activeTrackColor: AppColors.magenta,
                            onChanged: (value) =>
                                setState(() => _enabled = value),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Reminder Topics',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: _kText,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _TopicTile(
                          title: 'Pack Documents',
                          subtitle: 'ID, insurance card, registration, etc.',
                          selected: _topics.contains('documents'),
                          onTap: () => setState(() {
                            if (!_topics.add('documents')) {
                              _topics.remove('documents');
                            }
                          }),
                        ),
                        _TopicTile(
                          title: 'Review Checklist',
                          subtitle: 'Go through your full packing checklist.',
                          selected: _topics.contains('checklist'),
                          onTap: () => setState(() {
                            if (!_topics.add('checklist')) {
                              _topics.remove('checklist');
                            }
                          }),
                        ),
                        _TopicTile(
                          title: 'Pack Baby Items',
                          subtitle:
                              'Clothes, diapers, blanket, and other essentials.',
                          selected: _topics.contains('baby'),
                          onTap: () => setState(() {
                            if (!_topics.add('baby')) _topics.remove('baby');
                          }),
                        ),
                        _TopicTile(
                          title: 'Final Bag Check',
                          subtitle: 'Confirm everything is packed and ready.',
                          selected: _topics.contains('final'),
                          onTap: () => setState(() {
                            if (!_topics.add('final')) _topics.remove('final');
                          }),
                        ),
                      ],
                    ),
                  ),
                  ColoredBox(
                    color: _kBg,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: _PrimaryButton(
                        label: 'Save Reminder',
                        icon: Icons.notifications_none_rounded,
                        onTap: _save,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: _kText,
          ),
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: _kText,
            ),
          ),
        ),
        trailing ?? const SizedBox(width: 48),
      ],
    );
  }
}

class _HomeHero extends StatelessWidget {
  const _HomeHero();

  @override
  Widget build(BuildContext context) {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hospital Bag',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: _kText,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Be ready for your delivery with a complete and customizable hospital bag checklist.',
                style: TextStyle(
                  color: _kMuted,
                  height: 1.35,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: 8),
        SizedBox(
          width: 132,
          height: 132,
          child: Image(image: AssetImage(_kBagHero), fit: BoxFit.contain),
        ),
      ],
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.packed, required this.total});

  final int packed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final percent = total == 0 ? 0 : ((packed / total) * 100).round();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _kSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.shopping_bag_outlined,
                  color: AppColors.magenta,
                  size: 20,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Your Packing Progress',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _kText,
                  ),
                ),
              ),
              Text(
                '$percent%',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.magenta,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : packed / total,
              minHeight: 8,
              backgroundColor: _kBorder,
              color: AppColors.magenta,
            ),
          ),
        ],
      ),
    );
  }
}

class _EarlyCard extends StatelessWidget {
  const _EarlyCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _kSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.event_available_outlined, color: AppColors.magenta),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Have Your Bag Ready Early',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.magenta,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'It’s a good idea to have your hospital bag ready by around 34–36 weeks of pregnancy.',
                  style: TextStyle(color: _kText, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kBorder),
      ),
      child: Column(children: children),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.showDivider = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          onTap: onTap,
          leading: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _kSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppColors.magenta),
          ),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w800, color: _kText),
          ),
          subtitle: Text(subtitle, style: const TextStyle(color: _kMuted)),
          trailing: const Icon(Icons.chevron_right_rounded, color: _kMuted),
        ),
        if (showDivider)
          const Divider(height: 1, indent: 70, endIndent: 16, color: _kBorder),
      ],
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
          decoration: BoxDecoration(
            color: selected ? AppColors.magenta : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? AppColors.magenta : _kBorder),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: selected ? Colors.white : AppColors.magenta,
                size: 20,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : _kText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryBlock extends StatelessWidget {
  const _CategoryBlock({
    required this.category,
    required this.items,
    required this.collapsed,
    required this.onToggleCollapse,
    required this.onToggle,
    required this.onInfo,
  });

  final _BagCategory category;
  final List<_BagItem> items;
  final bool collapsed;
  final VoidCallback onToggleCollapse;
  final ValueChanged<_BagItem> onToggle;
  final ValueChanged<_BagItem> onInfo;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        children: [
          ListTile(
            onTap: onToggleCollapse,
            leading: Icon(category.icon, color: AppColors.magenta),
            title: Text(
              '${category.title} (${items.length} items)',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.magenta,
              ),
            ),
            trailing: Icon(
              collapsed
                  ? Icons.keyboard_arrow_down_rounded
                  : Icons.keyboard_arrow_up_rounded,
              color: _kMuted,
            ),
          ),
          if (!collapsed)
            for (final item in items)
              _CheckRow(
                item: item,
                onToggle: () => onToggle(item),
                onInfo: () => onInfo(item),
              ),
        ],
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.item,
    required this.onToggle,
    required this.onInfo,
  });

  final _BagItem item;
  final VoidCallback onToggle;
  final VoidCallback onInfo;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: item.packed ? AppColors.magenta : Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: item.packed ? AppColors.magenta : _kBorder,
                  width: 1.6,
                ),
              ),
              child: item.packed
                  ? const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: Colors.white,
                    )
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                item.label,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _kText,
                ),
              ),
            ),
            IconButton(
              onPressed: onInfo,
              icon: const Icon(
                Icons.info_outline_rounded,
                color: AppColors.magenta,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DocumentsArt extends StatelessWidget {
  const _DocumentsArt();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 118,
      height: 118,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            right: 8,
            top: 10,
            child: Icon(
              Icons.medical_information_outlined,
              color: AppColors.magenta,
              size: 34,
            ),
          ),
          Icon(Icons.folder_rounded, color: AppColors.magenta, size: 72),
          Positioned(
            left: 10,
            bottom: 18,
            child: Icon(Icons.badge_outlined, color: _kText, size: 26),
          ),
          Positioned(
            right: 14,
            bottom: 16,
            child: Icon(Icons.image_outlined, color: _kText, size: 24),
          ),
        ],
      ),
    );
  }
}

class _StageCard extends StatelessWidget {
  const _StageCard({
    required this.done,
    required this.title,
    required this.icon,
    required this.points,
  });

  final bool done;
  final String title;
  final IconData icon;
  final List<String> points;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                const SizedBox(height: 16),
                Icon(
                  done ? Icons.check_circle_rounded : Icons.circle_outlined,
                  color: AppColors.magenta,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _kBorder),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.magenta,
                          ),
                        ),
                        const SizedBox(height: 6),
                        for (final point in points) ...[
                          Text(
                            '• $point',
                            style: const TextStyle(height: 1.35, color: _kText),
                          ),
                          const SizedBox(height: 4),
                        ],
                      ],
                    ),
                  ),
                  Icon(icon, color: AppColors.magenta),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TipLine extends StatelessWidget {
  const _TipLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle_outline, color: AppColors.magenta),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: _kText, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 84,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: selected ? AppColors.magenta : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? AppColors.magenta : _kBorder),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: selected ? Colors.white : AppColors.magenta),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : _kText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w800, color: _kText),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _kBorder),
            ),
            child: Row(
              children: [
                Icon(icon, size: 18, color: AppColors.magenta),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    value,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _kText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TopicTile extends StatelessWidget {
  const _TopicTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.check_box_rounded
                    : Icons.check_box_outline_blank_rounded,
                color: AppColors.magenta,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _kText,
                      ),
                    ),
                    Text(subtitle, style: const TextStyle(color: _kMuted)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.onTap, this.icon});

  final String label;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton.icon(
        onPressed: onTap,
        icon: Icon(icon ?? Icons.check_rounded),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.magenta,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
      ),
    );
  }
}

class _AddItemSheet extends StatefulWidget {
  const _AddItemSheet();

  @override
  State<_AddItemSheet> createState() => _AddItemSheetState();
}

class _AddItemSheetState extends State<_AddItemSheet> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Add item',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: _kText,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(hintText: 'Item name'),
            onSubmitted: (value) => Navigator.pop(context, value.trim()),
          ),
          const SizedBox(height: 12),
          _PrimaryButton(
            label: 'Add item',
            onTap: () => Navigator.pop(context, _controller.text.trim()),
          ),
        ],
      ),
    );
  }
}
