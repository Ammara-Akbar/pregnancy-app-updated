import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/utils/doctor_share.dart';
import 'pregnant_needs_dates_gate.dart';

abstract final class _B {
  static const bg = Color(0xFFFFF9F5);
  static const magenta = Color(0xFFC24D7F);
  static const ink = Color(0xFF4A2A24);
  static const muted = Color(0xFF8A6A62);
  static const white = Colors.white;
  static const line = Color(0xFFFFD2C2);
  static const teal = Color(0xFF2F8F8A);
}

class _BagItem {
  _BagItem({
    required this.id,
    required this.label,
    required this.sectionId,
    this.packed = false,
    this.custom = false,
  });

  final String id;
  final String label;
  final String sectionId;
  bool packed;
  final bool custom;
}

class _BagSection {
  const _BagSection({
    required this.id,
    required this.title,
  });

  final String id;
  final String title;
}

String _slug(String value) => value
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
    .replaceAll(RegExp(r'_+'), '_')
    .replaceAll(RegExp(r'^_|_$'), '');

const _momSections = [
  _BagSection(id: 'mom_docs', title: 'Documents'),
  _BagSection(id: 'mom_clothes', title: 'Clothes'),
  _BagSection(id: 'mom_care', title: 'Toiletries'),
  _BagSection(id: 'mom_extras', title: 'Extras'),
];

const _babySections = [
  _BagSection(id: 'baby_clothes', title: 'Clothes'),
  _BagSection(id: 'baby_care', title: 'Care'),
  _BagSection(id: 'baby_safety', title: 'Going home'),
];

List<_BagItem> _defaultMomItems() => [
      _BagItem(id: 'mom_docs_id', label: 'ID / passport', sectionId: 'mom_docs'),
      _BagItem(
        id: 'mom_docs_insurance',
        label: 'Health insurance card',
        sectionId: 'mom_docs',
      ),
      _BagItem(
        id: 'mom_docs_records',
        label: 'Prenatal records',
        sectionId: 'mom_docs',
      ),
      _BagItem(
        id: 'mom_docs_birth_plan',
        label: 'Birth plan copies',
        sectionId: 'mom_docs',
      ),
      _BagItem(
        id: 'mom_clothes_gown',
        label: 'Nightgowns / loose dresses (2–3)',
        sectionId: 'mom_clothes',
      ),
      _BagItem(
        id: 'mom_clothes_robe',
        label: 'Robe or cardigan',
        sectionId: 'mom_clothes',
      ),
      _BagItem(
        id: 'mom_clothes_socks',
        label: 'Socks & slippers',
        sectionId: 'mom_clothes',
      ),
      _BagItem(
        id: 'mom_clothes_nursing',
        label: 'Nursing bras & pads',
        sectionId: 'mom_clothes',
      ),
      _BagItem(
        id: 'mom_clothes_home',
        label: 'Going-home outfit',
        sectionId: 'mom_clothes',
      ),
      _BagItem(
        id: 'mom_care_brush',
        label: 'Toothbrush & toothpaste',
        sectionId: 'mom_care',
      ),
      _BagItem(id: 'mom_care_lip', label: 'Lip balm', sectionId: 'mom_care'),
      _BagItem(
        id: 'mom_care_pads',
        label: 'Maternity pads',
        sectionId: 'mom_care',
      ),
      _BagItem(
        id: 'mom_care_meds',
        label: 'Approved meds / vitamins',
        sectionId: 'mom_care',
      ),
      _BagItem(
        id: 'mom_extras_charger',
        label: 'Phone charger',
        sectionId: 'mom_extras',
      ),
      _BagItem(
        id: 'mom_extras_snacks',
        label: 'Snacks & water bottle',
        sectionId: 'mom_extras',
      ),
    ];

List<_BagItem> _defaultBabyItems() => [
      _BagItem(
        id: 'baby_clothes_onesie',
        label: 'Onesies / bodysuits',
        sectionId: 'baby_clothes',
      ),
      _BagItem(
        id: 'baby_clothes_sleep',
        label: 'Sleepsuits',
        sectionId: 'baby_clothes',
      ),
      _BagItem(
        id: 'baby_clothes_hat',
        label: 'Hat & mittens',
        sectionId: 'baby_clothes',
      ),
      _BagItem(
        id: 'baby_clothes_home',
        label: 'Going-home outfit',
        sectionId: 'baby_clothes',
      ),
      _BagItem(
        id: 'baby_care_diapers',
        label: 'Newborn diapers',
        sectionId: 'baby_care',
      ),
      _BagItem(
        id: 'baby_care_wipes',
        label: 'Baby wipes',
        sectionId: 'baby_care',
      ),
      _BagItem(
        id: 'baby_care_swaddle',
        label: 'Swaddle blankets',
        sectionId: 'baby_care',
      ),
      _BagItem(
        id: 'baby_safety_seat',
        label: 'Car seat installed',
        sectionId: 'baby_safety',
      ),
      _BagItem(
        id: 'baby_safety_blanket',
        label: 'Baby blanket',
        sectionId: 'baby_safety',
      ),
    ];

class PregnantHospitalBagScreen extends StatefulWidget {
  const PregnantHospitalBagScreen({
    super.key,
    this.journeyId,
  });

  final String? journeyId;

  @override
  State<PregnantHospitalBagScreen> createState() =>
      _PregnantHospitalBagScreenState();
}

class _PregnantHospitalBagScreenState extends State<PregnantHospitalBagScreen> {
  bool _forBaby = false;
  bool _loading = true;
  bool _saving = false;
  late List<_BagItem> _momItems;
  late List<_BagItem> _babyItems;

  String get _journeyId =>
      widget.journeyId ??
      UserPreferences.instance.journeyId ??
      'pregnant';

  List<_BagItem> get _items => _forBaby ? _babyItems : _momItems;

  List<_BagSection> get _sections => _forBaby ? _babySections : _momSections;

  int get _packed => _items.where((i) => i.packed).length;

  int get _total => _items.length;

  int get _allPacked =>
      [..._momItems, ..._babyItems].where((i) => i.packed).length;

  int get _allTotal => _momItems.length + _babyItems.length;

  @override
  void initState() {
    super.initState();
    _momItems = _defaultMomItems();
    _babyItems = _defaultBabyItems();
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await UserRepository.instance.getHospitalBagChecklist(
        journeyId: _journeyId,
      );
      if (!mounted) return;

      final packed = <String, bool>{};
      final packedRaw = data['packed'];
      if (packedRaw is Map) {
        packedRaw.forEach((k, v) => packed[k.toString()] = v == true);
      }

      void applyPacked(List<_BagItem> items) {
        for (final item in items) {
          if (packed.containsKey(item.id)) {
            item.packed = packed[item.id] == true;
          }
        }
      }

      final mom = _defaultMomItems();
      final baby = _defaultBabyItems();
      applyPacked(mom);
      applyPacked(baby);

      final customRaw = data['customItems'];
      if (customRaw is List) {
        for (final raw in customRaw) {
          if (raw is! Map) continue;
          final map = Map<String, dynamic>.from(raw);
          final side = map['side']?.toString() == 'baby' ? 'baby' : 'mom';
          final sectionId = map['categoryId']?.toString() ??
              (side == 'baby' ? 'baby_safety' : 'mom_extras');
          final item = _BagItem(
            id: map['id']?.toString() ??
                'custom_${DateTime.now().millisecondsSinceEpoch}',
            label: map['label']?.toString() ?? 'Custom item',
            sectionId: sectionId,
            packed: map['packed'] == true || packed[map['id']?.toString()] == true,
            custom: true,
          );
          final list = side == 'baby' ? baby : mom;
          if (!list.any((i) => i.id == item.id || i.label == item.label)) {
            list.add(item);
          }
        }
      }

      setState(() {
        _momItems = mom;
        _babyItems = baby;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _persist() async {
    final packed = <String, bool>{};
    final custom = <Map<String, dynamic>>[];

    void collect(List<_BagItem> items, String side) {
      for (final item in items) {
        packed[item.id] = item.packed;
        if (item.custom) {
          custom.add({
            'id': item.id,
            'label': item.label,
            'side': side,
            'categoryId': item.sectionId,
            'packed': item.packed,
          });
        }
      }
    }

    collect(_momItems, 'mom');
    collect(_babyItems, 'baby');

    setState(() => _saving = true);
    try {
      await UserRepository.instance.saveHospitalBagChecklist(
        journeyId: _journeyId,
        packed: packed,
        customItems: custom,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _toggle(_BagItem item) async {
    HapticFeedback.selectionClick();
    setState(() => item.packed = !item.packed);
    await _persist();
  }

  Future<void> _deleteCustom(_BagItem item) async {
    if (!item.custom) return;
    setState(() {
      if (_forBaby) {
        _babyItems = _babyItems.where((i) => i.id != item.id).toList();
      } else {
        _momItems = _momItems.where((i) => i.id != item.id).toList();
      }
    });
    await _persist();
  }

  Future<void> _addItem() async {
    final label = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: _B.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) => _AddBagItemSheet(
        title: _forBaby ? 'Add to baby bag' : 'Add to mom bag',
      ),
    );
    if (label == null || label.isEmpty || !mounted) return;

    final sectionId = _forBaby ? 'baby_safety' : 'mom_extras';
    final id =
        'custom_${_slug(label)}_${DateTime.now().millisecondsSinceEpoch}';
    final item = _BagItem(
      id: id,
      label: label,
      sectionId: sectionId,
      custom: true,
    );
    setState(() {
      if (_forBaby) {
        _babyItems = [..._babyItems, item];
      } else {
        _momItems = [..._momItems, item];
      }
    });
    await _persist();
  }

  Future<void> _shareWithDoctor() async {
    final week = UserPreferences.instance.currentPregnancyWeek;
    List<List<String>> rows(List<_BagItem> items) => [
          for (final i in items)
            [i.label, i.packed ? 'Packed' : 'Not packed'],
        ];

    await DoctorShare.present(
      context,
      subject: 'Hospital bag checklist for my care team',
      report: DoctorReport(
        title: 'Hospital Bag Checklist',
        clinicalFocus: 'Birth / hospital admission preparation',
        pregnancyWeek: week,
        summary: [
          DoctorKv('Packed overall', '$_allPacked of $_allTotal'),
          DoctorKv(
            'Mom bag',
            '${_momItems.where((i) => i.packed).length} of ${_momItems.length}',
          ),
          DoctorKv(
            'Baby bag',
            '${_babyItems.where((i) => i.packed).length} of ${_babyItems.length}',
          ),
        ],
        sections: [
          DoctorSection(
            title: 'Mom bag',
            tableHeaders: const ['Item', 'Status'],
            tableRows: rows(_momItems),
          ),
          DoctorSection(
            title: 'Baby bag',
            tableHeaders: const ['Item', 'Status'],
            tableRows: rows(_babyItems),
          ),
        ],
      ),
      emptyMessage: 'Checklist is empty.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return PregnantDatesGate(
      message:
          'Hospital bag tips use your pregnancy week. Add your date to unlock it.',
      child: Scaffold(
        backgroundColor: _B.bg,
        appBar: AppBar(
          backgroundColor: _B.bg,
          elevation: 0,
          foregroundColor: _B.ink,
          centerTitle: true,
          title: const Text(
            'Hospital Bag',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
          actions: [
            IconButton(
              tooltip: 'Add item',
              onPressed: _loading || _saving ? null : _addItem,
              icon: const Icon(Icons.add_rounded),
            ),
            IconButton(
              tooltip: 'Share with doctor',
              onPressed: _loading ? null : _shareWithDoctor,
              icon: const Icon(Icons.ios_share_rounded),
            ),
          ],
        ),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(color: _B.magenta),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$_allPacked of $_allTotal packed',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: _B.ink,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: _allTotal == 0
                                ? 0
                                : _allPacked / _allTotal,
                            minHeight: 8,
                            backgroundColor: _B.line,
                            color: _allPacked == _allTotal && _allTotal > 0
                                ? _B.teal
                                : _B.magenta,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Tap an item when it’s in the bag.',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: _B.muted,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _SideChip(
                                label: 'Mom',
                                selected: !_forBaby,
                                count:
                                    '${_momItems.where((i) => i.packed).length}/${_momItems.length}',
                                onTap: () => setState(() => _forBaby = false),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _SideChip(
                                label: 'Baby',
                                selected: _forBaby,
                                count:
                                    '${_babyItems.where((i) => i.packed).length}/${_babyItems.length}',
                                onTap: () => setState(() => _forBaby = true),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: RefreshIndicator(
                      color: _B.magenta,
                      onRefresh: _load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                        children: [
                          for (final section in _sections) ...[
                            Padding(
                              padding: const EdgeInsets.only(
                                top: 8,
                                bottom: 8,
                              ),
                              child: Text(
                                section.title,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: _B.ink,
                                ),
                              ),
                            ),
                            Container(
                              decoration: BoxDecoration(
                                color: _B.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: _B.line),
                              ),
                              child: Column(
                                children: [
                                  for (final entry in _items
                                      .where((i) => i.sectionId == section.id)
                                      .toList()
                                      .asMap()
                                      .entries) ...[
                                    if (entry.key > 0)
                                      const Divider(
                                        height: 1,
                                        indent: 52,
                                        color: _B.line,
                                      ),
                                    _ItemRow(
                                      item: entry.value,
                                      onToggle: () => _toggle(entry.value),
                                      onDelete: entry.value.custom
                                          ? () => _deleteCustom(entry.value)
                                          : null,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                          if (_saving)
                            const Padding(
                              padding: EdgeInsets.only(top: 16),
                              child: Center(
                                child: Text(
                                  'Saving…',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: _B.muted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          const SizedBox(height: 12),
                          Text(
                            'This list · $_packed of $_total on ${_forBaby ? 'baby' : 'mom'} bag',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _B.muted,
                            ),
                          ),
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

class _SideChip extends StatelessWidget {
  const _SideChip({
    required this.label,
    required this.selected,
    required this.count,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final String count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? _B.magenta : _B.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? _B.magenta : _B.line),
          ),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: selected ? _B.white : _B.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                count,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? _B.white.withValues(alpha: 0.9)
                      : _B.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({
    required this.item,
    required this.onToggle,
    this.onDelete,
  });

  final _BagItem item;
  final VoidCallback onToggle;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: item.packed ? _B.magenta : Colors.transparent,
                border: Border.all(
                  color: item.packed ? _B.magenta : _B.line,
                  width: 2,
                ),
              ),
              child: item.packed
                  ? const Icon(Icons.check_rounded, size: 16, color: _B.white)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                item.label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _B.ink,
                  decoration: item.packed ? TextDecoration.lineThrough : null,
                  decorationColor: _B.muted,
                ),
              ),
            ),
            if (onDelete != null)
              IconButton(
                onPressed: onDelete,
                tooltip: 'Remove',
                icon: const Icon(Icons.close_rounded, size: 18),
                color: _B.muted,
              ),
          ],
        ),
      ),
    );
  }
}

class _AddBagItemSheet extends StatefulWidget {
  const _AddBagItemSheet({required this.title});

  final String title;

  @override
  State<_AddBagItemSheet> createState() => _AddBagItemSheetState();
}

class _AddBagItemSheetState extends State<_AddBagItemSheet> {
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

  void _submit() {
    Navigator.pop(context, _controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _B.line,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              widget.title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: _B.ink,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                hintText: 'Item name',
                filled: true,
                fillColor: _B.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _B.line),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _B.line),
                ),
              ),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _submit,
              style: FilledButton.styleFrom(
                backgroundColor: _B.magenta,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Add item',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
