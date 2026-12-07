import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/utils/doctor_share.dart';

abstract final class _PlanPeach {
  static const bgTop = Color(0xFFFFE8DC);
  static const cream = Color(0xFFFFF9F5);
  static const magenta = Color(0xFFC24D7F);
  static const coral = Color(0xFFE06A45);
  static const ink = Color(0xFF4A2A24);
  static const muted = Color(0xFF8A6A62);
  static const white = Colors.white;
  static const border = Color(0xFFFFD2C2);
  static const soft = Color(0xFFFFF0E8);
  static const teal = Color(0xFF2F8F8A);
}

class _PrefDef {
  const _PrefDef({
    required this.id,
    required this.label,
    this.tip = '',
    this.options = _yesNoMaybe,
  });

  final String id;
  final String label;
  final String tip;
  final List<String> options;
}

const _yesNoMaybe = ['Yes', 'No', 'Flexible'];
const _roomPeople = ['Partner', 'Family', 'Doula', 'Partner + Doula', 'Just me'];

const _laborPrefs = [
  _PrefDef(
    id: 'labor_updates',
    label: 'I would like clear updates about my labor progress',
    tip: 'Helps you feel informed and calm.',
  ),
  _PrefDef(
    id: 'labor_move',
    label: 'I want freedom to move, walk, or change positions',
    tip: 'Movement can ease discomfort for many women.',
  ),
  _PrefDef(
    id: 'labor_environment',
    label: 'I prefer a calm room (dim lights, quiet voices)',
  ),
  _PrefDef(
    id: 'labor_support',
    label: 'I want my support person with me throughout labor',
  ),
  _PrefDef(
    id: 'labor_music',
    label: 'I would like music or my own playlist',
  ),
  _PrefDef(
    id: 'labor_eat_drink',
    label: 'I would like clear fluids / light snacks if allowed',
  ),
];

const _deliveryMomentPrefs = [
  _PrefDef(
    id: 'delivery_skin',
    label: 'Immediate skin-to-skin contact after birth',
    tip: 'Warm, bonding, and good for baby\'s first hour.',
  ),
  _PrefDef(
    id: 'delivery_cord',
    label: 'Delayed cord clamping if medically safe',
  ),
  _PrefDef(
    id: 'delivery_announce',
    label: 'Partner announces baby’s sex (if unknown)',
  ),
  _PrefDef(
    id: 'delivery_room',
    label: 'Who I want in the delivery room',
    options: _roomPeople,
  ),
];

const _afterPrefs = [
  _PrefDef(
    id: 'after_breastfeed',
    label: 'I plan to breastfeed / chestfeed',
    tip: 'You can still ask for latch help even if unsure.',
  ),
  _PrefDef(
    id: 'after_rooming',
    label: 'I want baby to room-in with me',
  ),
  _PrefDef(
    id: 'after_formula',
    label: 'I am open to formula if medically needed',
  ),
  _PrefDef(
    id: 'after_visitors',
    label: 'Limited visitors in the first day',
  ),
  _PrefDef(
    id: 'after_photo',
    label: 'Okay with photos / videos in the room',
  ),
];

class PregnantBirthPlanScreen extends StatefulWidget {
  const PregnantBirthPlanScreen({super.key, this.journeyId});

  final String? journeyId;

  @override
  State<PregnantBirthPlanScreen> createState() =>
      _PregnantBirthPlanScreenState();
}

class _PregnantBirthPlanScreenState extends State<PregnantBirthPlanScreen> {
  bool _loading = true;
  bool _saving = false;
  bool _dirty = false;
  String? _status;
  Timer? _debounce;

  String _delivery = 'Vaginal Delivery';
  String _painRelief = 'Epidural';
  final Map<String, String> _prefs = {};
  final _supportCtrl = TextEditingController();
  final _hospitalCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String get _journeyId =>
      widget.journeyId ??
      UserPreferences.instance.journeyId ??
      'pregnant';

  int get _weeks {
    try {
      return UserPreferences.instance.currentPregnancyWeek;
    } catch (_) {
      return 0;
    }
  }

  List<_PrefDef> get _allPrefDefs => [
        ..._laborPrefs,
        ..._deliveryMomentPrefs,
        ..._afterPrefs,
      ];

  int get _answeredCount {
    var n = 0;
    for (final def in _allPrefDefs) {
      final v = _prefs[def.id];
      if (v != null && v.isNotEmpty && v != 'Flexible') n++;
    }
    if (_delivery.isNotEmpty) n++;
    if (_painRelief.isNotEmpty) n++;
    return n;
  }

  int get _totalCount => _allPrefDefs.length + 2;

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    for (final def in _allPrefDefs) {
      _prefs[def.id] = def.options.contains('Yes')
          ? 'Yes'
          : def.options.first;
    }
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _supportCtrl.dispose();
    _hospitalCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await UserRepository.instance.getBirthPlan(
        journeyId: _journeyId,
      );
      if (!mounted) return;

      final remotePrefs = data['prefs'];
      if (remotePrefs is Map) {
        remotePrefs.forEach((key, value) {
          final id = key.toString();
          final v = value?.toString() ?? '';
          if (v.isEmpty) return;
          _prefs[id] = v;
        });
      }

      setState(() {
        _delivery = (data['delivery']?.toString().trim().isNotEmpty == true)
            ? data['delivery'].toString()
            : _delivery;
        _painRelief =
            (data['painRelief']?.toString().trim().isNotEmpty == true)
                ? data['painRelief'].toString()
                : _painRelief;
        _supportCtrl.text = data['supportPerson']?.toString() ?? '';
        _hospitalCtrl.text = data['hospitalName']?.toString() ?? '';
        _notesCtrl.text = data['notes']?.toString() ?? '';
        _loading = false;
        _dirty = false;
        _status = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  void _markDirty() {
    _dirty = true;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 700), () {
      if (_dirty && mounted) _save(silent: true);
    });
    setState(() {});
  }

  Future<void> _save({bool silent = false}) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      if (!silent) _status = 'Saving…';
    });
    try {
      await UserRepository.instance.saveBirthPlan(
        journeyId: _journeyId,
        delivery: _delivery,
        painRelief: _painRelief,
        prefs: Map<String, String>.from(_prefs),
        supportPerson: _supportCtrl.text.trim(),
        hospitalName: _hospitalCtrl.text.trim(),
        notes: _notesCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _saving = false;
        _dirty = false;
        _status = silent ? 'Saved' : 'Birth plan saved';
      });
      if (!silent) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: _PlanPeach.ink,
            behavior: SnackBarBehavior.floating,
            content: Text('Birth plan saved to your account.'),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _status = 'Could not save';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: _PlanPeach.coral,
          behavior: SnackBarBehavior.floating,
          content: Text(UserRepository.instance.messageFor(error)),
        ),
      );
    }
  }

  Future<void> _pickValue({
    required String title,
    required String current,
    required List<String> options,
    required ValueChanged<String> onSelected,
  }) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: _PlanPeach.cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _PlanPeach.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: _PlanPeach.ink,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Choose what feels right today — you can change this anytime.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: _PlanPeach.muted,
                  ),
                ),
                const SizedBox(height: 10),
                for (final option in options)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      option,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: option == current
                            ? _PlanPeach.magenta
                            : _PlanPeach.ink,
                      ),
                    ),
                    trailing: option == current
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: _PlanPeach.magenta,
                          )
                        : null,
                    onTap: () => Navigator.pop(context, option),
                  ),
              ],
            ),
          ),
        );
      },
    );
    if (selected != null) onSelected(selected);
  }

  Future<void> _shareWithDoctor() async {
    if (_dirty) await _save(silent: true);

    String prefLine(_PrefDef def) {
      final v = _prefs[def.id] ?? '—';
      return '• ${def.label}: $v';
    }

    return DoctorShare.present(
      context,
      subject: 'Birth plan preferences for my care team',
      report: DoctorReport(
        title: 'Birth Plan Preferences',
        clinicalFocus: 'Labor, delivery & immediate postpartum wishes',
        pregnancyWeek: _weeks > 0 ? _weeks : null,
        patientNote: _notesCtrl.text.trim().isEmpty
            ? null
            : _notesCtrl.text.trim(),
        summary: [
          DoctorKv('Preferred delivery', _delivery),
          DoctorKv('Pain relief', _painRelief),
          if (_supportCtrl.text.trim().isNotEmpty)
            DoctorKv('Support person', _supportCtrl.text.trim()),
          if (_hospitalCtrl.text.trim().isNotEmpty)
            DoctorKv('Hospital / birth place', _hospitalCtrl.text.trim()),
          DoctorKv(
            'Preferences set',
            '$_answeredCount of $_totalCount',
          ),
        ],
        sections: [
          DoctorSection(
            title: 'During labor',
            paragraphs: _laborPrefs.map(prefLine).toList(),
          ),
          DoctorSection(
            title: 'During delivery',
            paragraphs: _deliveryMomentPrefs.map(prefLine).toList(),
          ),
          DoctorSection(
            title: 'After delivery',
            paragraphs: _afterPrefs.map(prefLine).toList(),
          ),
          const DoctorSection(
            title: 'Note for care team',
            paragraphs: [
              'This is a preference guide, not a medical order. '
                  'Please discuss safety and hospital policy with the patient.',
            ],
          ),
        ],
      ),
    );
  }

  Widget _prefBlock(List<_PrefDef> defs) {
    return Column(
      children: [
        for (var i = 0; i < defs.length; i++) ...[
          _PreferenceRow(
            label: defs[i].label,
            tip: defs[i].tip,
            value: _prefs[defs[i].id] ?? defs[i].options.first,
            onTap: () => _pickValue(
              title: defs[i].label,
              current: _prefs[defs[i].id] ?? defs[i].options.first,
              options: defs[i].options,
              onSelected: (value) {
                setState(() => _prefs[defs[i].id] = value);
                _markDirty();
              },
            ),
          ),
          if (i != defs.length - 1)
            const Divider(height: 1, color: _PlanPeach.border),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = _totalCount == 0 ? 0.0 : _answeredCount / _totalCount;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: _PlanPeach.cream,
        appBar: AppBar(
          backgroundColor: _PlanPeach.bgTop,
          elevation: 0,
          foregroundColor: _PlanPeach.ink,
          centerTitle: true,
          title: const Text(
            'Birth Plan',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          actions: [
            DoctorShare.appBarIcon(
              onPressed: _loading ? null : _shareWithDoctor,
              color: _PlanPeach.ink,
            ),
            TextButton(
              onPressed: _loading || _saving ? null : () => _save(),
              style: TextButton.styleFrom(
                foregroundColor: _PlanPeach.magenta,
                visualDensity: VisualDensity.compact,
              ),
              child: Text(
                _saving ? 'Saving…' : 'Save',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_PlanPeach.bgTop, _PlanPeach.cream, _PlanPeach.cream],
            ),
          ),
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: _PlanPeach.magenta),
                )
              : RefreshIndicator(
                  color: _PlanPeach.magenta,
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
                    children: [
                      _ProgressCard(
                        answered: _answeredCount,
                        total: _totalCount,
                        progress: progress,
                        status: _status,
                        dirty: _dirty,
                      ),
                      const SizedBox(height: 12),
                      _SectionCard(
                        number: 1,
                        title: 'Type of delivery',
                        icon: Icons.child_care_rounded,
                        tip: 'Share your hope — your team will advise based on safety.',
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final option in const [
                              'Vaginal Delivery',
                              'C-Section',
                              'Open to Both',
                            ])
                              _ChoiceChip(
                                label: option,
                                selected: _delivery == option,
                                onTap: () {
                                  setState(() => _delivery = option);
                                  _markDirty();
                                },
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _SectionCard(
                        number: 2,
                        title: 'Pain relief preferences',
                        icon: Icons.self_improvement_rounded,
                        tip: 'You can stay flexible — many women combine options.',
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            const gap = 8.0;
                            final tileW = (constraints.maxWidth - gap) / 2;
                            final items = const [
                              (Icons.sentiment_satisfied_alt_rounded,
                                  'No Pain Relief'),
                              (Icons.air_rounded, 'Breathing / Relaxation'),
                              (Icons.medical_services_outlined, 'Epidural'),
                              (Icons.spa_outlined, 'Other / Flexible'),
                            ];
                            return Wrap(
                              spacing: gap,
                              runSpacing: gap,
                              children: [
                                for (final item in items)
                                  SizedBox(
                                    width: tileW,
                                    child: _PainTile(
                                      icon: item.$1,
                                      label: item.$2,
                                      selected: _painRelief == item.$2,
                                      onTap: () {
                                        setState(() => _painRelief = item.$2);
                                        _markDirty();
                                      },
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      _SectionCard(
                        number: 3,
                        title: 'During labor',
                        icon: Icons.favorite_outline_rounded,
                        tip: 'Tell your team what helps you feel safe and supported.',
                        child: _prefBlock(_laborPrefs),
                      ),
                      const SizedBox(height: 12),
                      _SectionCard(
                        number: 4,
                        title: 'During delivery',
                        icon: Icons.volunteer_activism_rounded,
                        tip: 'Golden-hour wishes — ask what is possible at your hospital.',
                        child: _prefBlock(_deliveryMomentPrefs),
                      ),
                      const SizedBox(height: 12),
                      _SectionCard(
                        number: 5,
                        title: 'After delivery',
                        icon: Icons.family_restroom_rounded,
                        tip: 'Feeding and recovery preferences for the first days.',
                        child: _prefBlock(_afterPrefs),
                      ),
                      const SizedBox(height: 12),
                      _SectionCard(
                        number: 6,
                        title: 'People & place',
                        icon: Icons.place_outlined,
                        tip: 'Names help your nurses know who supports you.',
                        child: Column(
                          children: [
                            _Field(
                              controller: _supportCtrl,
                              label: 'Support person name',
                              hint: 'e.g. Partner, mom, doula',
                              onChanged: (_) => _markDirty(),
                            ),
                            const SizedBox(height: 10),
                            _Field(
                              controller: _hospitalCtrl,
                              label: 'Hospital / birth place',
                              hint: 'Optional',
                              onChanged: (_) => _markDirty(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _SectionCard(
                        number: 7,
                        title: 'Anything else?',
                        icon: Icons.edit_note_rounded,
                        tip: 'Allergies, past experiences, cultural wishes, fears…',
                        child: TextField(
                          controller: _notesCtrl,
                          minLines: 3,
                          maxLines: 6,
                          onChanged: (_) => _markDirty(),
                          style: const TextStyle(
                            color: _PlanPeach.ink,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                          decoration: InputDecoration(
                            hintText:
                                'Write anything you want your care team to know…',
                            hintStyle: const TextStyle(
                              color: _PlanPeach.muted,
                              fontWeight: FontWeight.w500,
                            ),
                            filled: true,
                            fillColor: _PlanPeach.soft,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide:
                                  const BorderSide(color: _PlanPeach.border),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide:
                                  const BorderSide(color: _PlanPeach.border),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: _PlanPeach.magenta,
                                width: 1.4,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _ShareBanner(
                        onShare: _loading ? null : _shareWithDoctor,
                        onSave: _loading || _saving ? null : () => _save(),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.answered,
    required this.total,
    required this.progress,
    required this.status,
    required this.dirty,
  });

  final int answered;
  final int total;
  final double progress;
  final String? status;
  final bool dirty;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _PlanPeach.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _PlanPeach.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Your birth preferences',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _PlanPeach.ink,
                  ),
                ),
              ),
              Text(
                '$answered / $total set',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: _PlanPeach.muted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress.clamp(0, 1),
              minHeight: 8,
              backgroundColor: _PlanPeach.border,
              color: progress >= 0.9 ? _PlanPeach.teal : _PlanPeach.magenta,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            dirty
                ? 'Unsaved changes…'
                : (status ??
                    'A guide for your care team — plans can change for safety.'),
            style: TextStyle(
              fontSize: 12,
              height: 1.35,
              fontWeight: FontWeight.w600,
              color: dirty ? _PlanPeach.coral : _PlanPeach.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.number,
    required this.title,
    required this.icon,
    required this.child,
    this.tip = '',
  });

  final int number;
  final String title;
  final IconData icon;
  final Widget child;
  final String tip;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _PlanPeach.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _PlanPeach.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _PlanPeach.soft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: _PlanPeach.coral, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$number. $title',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: _PlanPeach.ink,
                      ),
                    ),
                    if (tip.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        tip,
                        style: const TextStyle(
                          fontSize: 11.5,
                          height: 1.3,
                          color: _PlanPeach.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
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
      color: selected ? _PlanPeach.magenta : _PlanPeach.soft,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? _PlanPeach.magenta : _PlanPeach.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.circle_outlined,
                size: 18,
                color: selected ? _PlanPeach.white : _PlanPeach.muted,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: selected ? _PlanPeach.white : _PlanPeach.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PainTile extends StatelessWidget {
  const _PainTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? _PlanPeach.soft : _PlanPeach.cream,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 88,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? _PlanPeach.magenta : _PlanPeach.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 22,
                color: selected ? _PlanPeach.magenta : _PlanPeach.muted,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                  color: selected ? _PlanPeach.magenta : _PlanPeach.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreferenceRow extends StatelessWidget {
  const _PreferenceRow({
    required this.label,
    required this.value,
    required this.onTap,
    this.tip = '',
  });

  final String label;
  final String tip;
  final String value;
  final VoidCallback onTap;

  Color get _valueColor {
    switch (value) {
      case 'Yes':
        return _PlanPeach.teal;
      case 'No':
        return _PlanPeach.coral;
      default:
        return _PlanPeach.magenta;
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      color: _PlanPeach.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (tip.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      tip,
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.3,
                        color: _PlanPeach.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _valueColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: _valueColor,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: _PlanPeach.muted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: _PlanPeach.ink,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          onChanged: onChanged,
          style: const TextStyle(
            color: _PlanPeach.ink,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: _PlanPeach.muted),
            filled: true,
            fillColor: _PlanPeach.soft,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _PlanPeach.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _PlanPeach.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: _PlanPeach.magenta,
                width: 1.4,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ShareBanner extends StatelessWidget {
  const _ShareBanner({
    required this.onShare,
    required this.onSave,
  });

  final VoidCallback? onShare;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _PlanPeach.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _PlanPeach.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ready for your care team?',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: _PlanPeach.ink,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Save your plan, then share a clear PDF with your doctor or midwife.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.35,
              color: _PlanPeach.muted,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onSave,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _PlanPeach.magenta,
                    side: const BorderSide(color: _PlanPeach.border),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Save plan',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: onShare,
                  style: FilledButton.styleFrom(
                    backgroundColor: _PlanPeach.magenta,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.ios_share_rounded, size: 16),
                  label: const Text(
                    'Share PDF',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
