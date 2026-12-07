import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

enum _MilestoneStatus { achieved, inProgress, notAchieved }

class _Stage {
  const _Stage({
    required this.key,
    required this.pill,
    required this.title,
    required this.monthHint,
  });

  final String key;
  final String pill;
  final String title;
  final int monthHint; // approximate month number for auto-select
}

class _MilestoneItem {
  _MilestoneItem({
    required this.id,
    required this.ageKey,
    required this.title,
    required this.status,
    this.achievedAtMs,
    this.touched = false,
  });

  final String id;
  final String ageKey;
  final String title;
  _MilestoneStatus status;
  int? achievedAtMs;
  bool touched;
}

/// Baby Milestone Tracker — monthly stages UI + Firebase progress.
class NewMotherMilestoneTrackerScreen extends StatefulWidget {
  const NewMotherMilestoneTrackerScreen({
    super.key,
    this.daysPostpartum,
  });

  final int? daysPostpartum;

  @override
  State<NewMotherMilestoneTrackerScreen> createState() =>
      _NewMotherMilestoneTrackerScreenState();
}

class _NewMotherMilestoneTrackerScreenState
    extends State<NewMotherMilestoneTrackerScreen> {
  static const _journeyId = 'new_mother';
  static const _toolType = 'baby_milestones';

  static const _stages = <_Stage>[
    _Stage(key: '0-1m', pill: '0-1M', title: '0–1 Months', monthHint: 0),
    _Stage(key: '2m', pill: '2M', title: '2 Months', monthHint: 2),
    _Stage(key: '3m', pill: '3M', title: '3 Months', monthHint: 3),
    _Stage(key: '4m', pill: '4M', title: '4 Months', monthHint: 4),
    _Stage(key: '5m', pill: '5M', title: '5 Months', monthHint: 5),
    _Stage(key: '6m', pill: '6M', title: '6 Months', monthHint: 6),
    _Stage(key: '7m', pill: '7M', title: '7 Months', monthHint: 7),
    _Stage(key: '8m', pill: '8M', title: '8 Months', monthHint: 8),
    _Stage(key: '9m', pill: '9M', title: '9 Months', monthHint: 9),
    _Stage(key: '10m', pill: '10M', title: '10 Months', monthHint: 10),
    _Stage(key: '11m', pill: '11M', title: '11 Months', monthHint: 11),
    _Stage(key: '12m', pill: '12M', title: '12 Months', monthHint: 12),
  ];

  late final Map<String, List<_MilestoneItem>> _byStage;
  late final Map<String, List<String>> _tipsByStage;
  int _stageIndex = 1;
  bool _loading = true;
  bool _saving = false;
  int? _daysPostpartum;

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _byStage = _buildCatalog();
    _tipsByStage = _buildTips();
    _daysPostpartum = widget.daysPostpartum;
    _stageIndex = _stageIndexForDays(_daysPostpartum ?? 60);
    _load();
  }

  Map<String, List<_MilestoneItem>> _buildCatalog() {
    _MilestoneItem m(String stage, String title) {
      return _MilestoneItem(
        id: _idFor(stage, title),
        ageKey: stage,
        title: title,
        status: _MilestoneStatus.notAchieved,
      );
    }

    return {
      '0-1m': [
        m('0-1m', 'Startles to loud sounds'),
        m('0-1m', 'Looks toward faces briefly'),
        m('0-1m', 'Strong suck during feeds'),
        m('0-1m', 'Hands stay mostly closed'),
      ],
      '2m': [
        m('2m', 'Smiles at familiar faces'),
        m('2m', 'Follows objects with eyes'),
        m('2m', 'Lifts head during tummy time'),
        m('2m', 'Makes cooing sounds'),
      ],
      '3m': [
        m('3m', 'Social smile more often'),
        m('3m', 'Opens and closes hands'),
        m('3m', 'Holds head more steadily'),
        m('3m', 'Turns toward voices'),
      ],
      '4m': [
        m('4m', 'Laughs aloud'),
        m('4m', 'Reaches for toys'),
        m('4m', 'Holds head steady unsupported'),
        m('4m', 'Pushes up on elbows in tummy time'),
      ],
      '5m': [
        m('5m', 'Rolls front to back'),
        m('5m', 'Babbles with consonant sounds'),
        m('5m', 'Brings toys to mouth'),
        m('5m', 'Shows curiosity about surroundings'),
      ],
      '6m': [
        m('6m', 'Sits with support'),
        m('6m', 'Transfers objects hand to hand'),
        m('6m', 'Rolls both ways'),
        m('6m', 'Responds to own name'),
      ],
      '7m': [
        m('7m', 'Sits briefly without support'),
        m('7m', 'Rakes small objects'),
        m('7m', 'Looks for dropped toys'),
        m('7m', 'Enjoys social games like peekaboo'),
      ],
      '8m': [
        m('8m', 'Crawls or scoots forward'),
        m('8m', 'Pulls to stand with help'),
        m('8m', 'Uses simple gestures'),
        m('8m', 'Explores objects by banging'),
      ],
      '9m': [
        m('9m', 'Sits steadily alone'),
        m('9m', 'Pulls to stand on furniture'),
        m('9m', 'Uses pincer grasp'),
        m('9m', 'Understands “no”'),
      ],
      '10m': [
        m('10m', 'Cruises along furniture'),
        m('10m', 'Waves bye-bye'),
        m('10m', 'Claps hands'),
        m('10m', 'Says mama/dada with meaning'),
      ],
      '11m': [
        m('11m', 'Stands alone briefly'),
        m('11m', 'Takes assisted steps'),
        m('11m', 'Points to show interest'),
        m('11m', 'Imitates simple sounds'),
      ],
      '12m': [
        m('12m', 'Takes first independent steps'),
        m('12m', 'Uses a few clear words'),
        m('12m', 'Follows simple commands'),
        m('12m', 'Shows affection to caregivers'),
      ],
    };
  }

  Map<String, List<String>> _buildTips() {
    return {
      '0-1m': [
        'Keep feeds frequent and watch wet diapers.',
        'Skin-to-skin and soft talking help bonding.',
        'Support the head whenever you lift baby.',
      ],
      '2m': [
        'Do short tummy time sessions daily.',
        'Talk, smile and make eye contact.',
        'Follow your baby’s sleep and feeding cues.',
      ],
      '3m': [
        'Mirror baby’s smiles and coos.',
        'Offer high-contrast toys at arm’s length.',
        'Keep tummy time short but consistent.',
      ],
      '4m': [
        'Play peekaboo during calm awake windows.',
        'Place toys just within reach on the floor.',
        'Give supervised tummy time on a firm surface.',
      ],
      '5m': [
        'Encourage rolling with toys placed nearby.',
        'Narrate routines in simple words.',
        'Offer safe toys they can mouth and hold.',
      ],
      '6m': [
        'Practice supported sitting while you stay close.',
        'Offer lightweight toys for hand transfers.',
        'Use their name often in a warm voice.',
      ],
      '7m': [
        'Create a safe floor zone for exploring.',
        'Play peekaboo and simple cause-and-effect games.',
        'Stay nearby during early sitting practice.',
      ],
      '8m': [
        'Cheer crawling toward a favorite toy.',
        'Baby-proof low furniture and sharp corners.',
        'Model simple gestures like waving.',
      ],
      '9m': [
        'Offer soft finger foods under close watch.',
        'Encourage pull-to-stand with stable furniture.',
        'Keep language playful and responsive.',
      ],
      '10m': [
        'Make a safe cruise path along the sofa.',
        'Wave at every goodbye and celebrate attempts.',
        'Respond excitedly to mama/dada sounds.',
      ],
      '11m': [
        'Offer two-finger support for early steps.',
        'Point at pictures and name them together.',
        'Celebrate imitation — copy their sounds too.',
      ],
      '12m': [
        'Give safe open space for early walking.',
        'Read daily and expand their words.',
        'Use short, clear requests during routines.',
      ],
    };
  }

  static String _idFor(String stage, String title) {
    String slug(String s) => s
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    return '${slug(stage)}_${slug(title)}';
  }

  static int _stageIndexForDays(int days) {
    final months = (days / 30).floor().clamp(0, 12);
    if (months <= 1) return 0;
    final idx = _stages.indexWhere((s) => s.monthHint == months);
    return idx >= 0 ? idx : _stages.length - 1;
  }

  static _MilestoneStatus _statusFrom(String? raw) {
    switch (raw) {
      case 'achieved':
      case 'done':
        return _MilestoneStatus.achieved;
      case 'inProgress':
      case 'in_progress':
        return _MilestoneStatus.inProgress;
      default:
        return _MilestoneStatus.notAchieved;
    }
  }

  static String _statusTo(_MilestoneStatus s) {
    switch (s) {
      case _MilestoneStatus.achieved:
        return 'achieved';
      case _MilestoneStatus.inProgress:
        return 'inProgress';
      case _MilestoneStatus.notAchieved:
        return 'notAchieved';
    }
  }

  _Stage get _stage => _stages[_stageIndex];

  List<_MilestoneItem> get _current => _byStage[_stage.key]!;

  List<String> get _tips => _tipsByStage[_stage.key] ?? const [];

  int get _achieved =>
      _current.where((e) => e.status == _MilestoneStatus.achieved).length;

  double get _progress =>
      _current.isEmpty ? 0 : _achieved / _current.length;

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      if (_daysPostpartum == null) {
        _daysPostpartum =
            await _resolveDaysPostpartum() ?? widget.daysPostpartum ?? 60;
        _stageIndex = _stageIndexForDays(_daysPostpartum!);
      }

      final items = await UserRepository.instance.getProfileToolItems(
        journeyId: _journeyId,
        toolType: _toolType,
      );
      final byId = <String, Map<String, dynamic>>{
        for (final item in items)
          if ((item['id']?.toString() ?? '').isNotEmpty)
            item['id'].toString(): item,
      };

      // Also map by title for older saved entries from previous age bands.
      final byTitle = <String, Map<String, dynamic>>{};
      for (final item in items) {
        final title = item['title']?.toString().trim().toLowerCase() ?? '';
        if (title.isNotEmpty) byTitle[title] = item;
      }

      for (final list in _byStage.values) {
        for (final m in list) {
          final saved = byId[m.id] ?? byTitle[m.title.toLowerCase()];
          if (saved == null) continue;
          m.status = _statusFrom(saved['status']?.toString());
          if (saved['done'] == true) {
            m.status = _MilestoneStatus.achieved;
          }
          final ms = (saved['achievedAtMs'] as num?)?.toInt();
          if (ms != null && ms > 0) m.achievedAtMs = ms;
          m.touched = true;
        }
      }

      if (!mounted) return;
      setState(() => _loading = false);
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<int?> _resolveDaysPostpartum() async {
    try {
      final journey =
          await UserRepository.instance.hydrateLocalFromJourney(_journeyId);
      if (journey == null) return null;
      final days = journey['daysPostpartum'];
      if (days is num && days >= 0) return days.round();
      final dates = journey['dates'];
      if (dates is Map && dates['deliveryDate'] != null) {
        final raw = dates['deliveryDate'];
        DateTime? d;
        if (raw is Timestamp) {
          d = raw.toDate();
        } else if (raw is DateTime) {
          d = raw;
        } else if (raw is String) {
          d = DateTime.tryParse(raw);
        }
        if (d != null) {
          final today = DateTime.now();
          final a = DateTime(today.year, today.month, today.day);
          final b = DateTime(d.year, d.month, d.day);
          return a.difference(b).inDays.clamp(0, 9999);
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> _persistAll() async {
    final items = <Map<String, dynamic>>[];
    for (final list in _byStage.values) {
      for (final m in list) {
        if (m.status == _MilestoneStatus.notAchieved &&
            m.achievedAtMs == null &&
            !m.touched) {
          continue;
        }
        items.add({
          'id': m.id,
          'title': m.title,
          'ageKey': m.ageKey,
          'status': _statusTo(m.status),
          'subtitle': _statusTo(m.status),
          'done': m.status == _MilestoneStatus.achieved,
          if (m.achievedAtMs != null) 'achievedAtMs': m.achievedAtMs,
          'updatedAtMs': DateTime.now().millisecondsSinceEpoch,
        });
      }
    }
    await UserRepository.instance.saveProfileToolItems(
      journeyId: _journeyId,
      toolType: _toolType,
      items: items,
    );
  }

  Future<void> _toggle(_MilestoneItem item) async {
    setState(() {
      if (item.status == _MilestoneStatus.achieved) {
        item.status = _MilestoneStatus.notAchieved;
      } else {
        item.status = _MilestoneStatus.achieved;
        item.achievedAtMs ??= DateTime.now().millisecondsSinceEpoch;
      }
      item.touched = true;
      _saving = true;
    });
    try {
      await _persistAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openAllMilestones() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _AllMilestonesScreen(
          stages: _stages,
          byStage: _byStage,
          initialIndex: _stageIndex,
          onOpenStage: (i) {
            setState(() => _stageIndex = i);
            Navigator.of(context).maybePop();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pct = (_progress * 100).round();

    return Scaffold(
      backgroundColor: AppColors.softPink,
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
                      'Milestones',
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
                          size: 18,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    if (_saving)
                      const Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding: EdgeInsets.only(right: 12),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.magenta,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.magenta),
                    )
                  : RefreshIndicator(
                      color: AppColors.magenta,
                      onRefresh: _load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        children: [
                          SizedBox(
                            height: 40,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: _stages.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (context, i) {
                                final on = i == _stageIndex;
                                return ChoiceChip(
                                  label: Text(_stages[i].pill),
                                  selected: on,
                                  onSelected: (_) =>
                                      setState(() => _stageIndex = i),
                                  showCheckmark: false,
                                  selectedColor: AppColors.magenta,
                                  backgroundColor: AppColors.white,
                                  side: BorderSide(
                                    color: on
                                        ? AppColors.magenta
                                        : const Color(0xFFD8D0D6),
                                  ),
                                  labelStyle: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: on
                                        ? Colors.white
                                        : AppColors.textDark,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 14),
                          _HeroCard(title: _stage.title),
                          const SizedBox(height: 18),
                          Text(
                            'Key Milestones at ${_stage.title}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 10),
                          for (final item in _current)
                            _MilestoneCheckRow(
                              title: item.title,
                              done: item.status == _MilestoneStatus.achieved,
                              onTap: () => _toggle(item),
                            ),
                          const SizedBox(height: 14),
                          _ProgressCard(
                            achieved: _achieved,
                            total: _current.length,
                            percent: pct,
                            progress: _progress,
                          ),
                          const SizedBox(height: 16),
                          _TipsCard(tips: _tips),
                          const SizedBox(height: 18),
                          Material(
                            color: const Color(0xFFFFE8F0),
                            borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              onTap: _openAllMilestones,
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 15,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: AppColors.magenta
                                        .withValues(alpha: 0.45),
                                  ),
                                ),
                                child: const Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'See All Milestones (0 – 12 Months)',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.magenta,
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      color: AppColors.magenta,
                                    ),
                                  ],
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
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFE4EE),
            Color(0xFFF8D6E8),
            Color(0xFFF3D0EA),
          ],
        ),
        border: Border.all(color: AppColors.ringPink, width: 1.2),
      ),
      child: Stack(
        children: [
          Positioned(
            right: 8,
            top: 6,
            child: Icon(
              Icons.favorite_rounded,
              size: 18,
              color: AppColors.magenta.withValues(alpha: 0.28),
            ),
          ),
          Positioned(
            right: 36,
            bottom: 10,
            child: Icon(
              Icons.favorite_rounded,
              size: 14,
              color: AppColors.magenta.withValues(alpha: 0.22),
            ),
          ),
          Row(
            children: [
              Container(
                width: 86,
                height: 86,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.magenta.withValues(alpha: 0.12),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset(
                  'assets/images/new_mother_baby_face.png',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: AppColors.white,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.child_care_rounded,
                      color: AppColors.magenta,
                      size: 40,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Development Stage',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MilestoneCheckRow extends StatelessWidget {
  const _MilestoneCheckRow({
    required this.title,
    required this.done,
    required this.onTap,
  });

  final String title;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Icon(
              done
                  ? Icons.check_circle_rounded
                  : Icons.circle_outlined,
              color: done ? const Color(0xFF2E9E6F) : const Color(0xFFC9C0C6),
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: done
                      ? AppColors.textDark
                      : AppColors.textDark.withValues(alpha: 0.85),
                  decoration: done ? TextDecoration.lineThrough : null,
                  decorationColor: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.achieved,
    required this.total,
    required this.percent,
    required this.progress,
  });

  final int achieved;
  final int total;
  final int percent;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.ringPink),
        boxShadow: [
          BoxShadow(
            color: AppColors.magenta.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Milestone Progress',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$achieved of $total achieved',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              Text(
                '$percent%',
                style: const TextStyle(
                  fontSize: 14,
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
              value: progress.clamp(0.0, 1.0),
              minHeight: 9,
              backgroundColor: const Color(0xFFF0DCE6),
              color: const Color(0xFF8B4F9A),
            ),
          ),
        ],
      ),
    );
  }
}

class _TipsCard extends StatelessWidget {
  const _TipsCard({required this.tips});

  final List<String> tips;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Image.asset(
              'assets/images/baby_care_icon_tip.png',
              width: 22,
              height: 22,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.lightbulb_rounded,
                color: Color(0xFFF0B429),
                size: 22,
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'Tips for This Stage',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final tip in tips)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: AppColors.magenta,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tip,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _AllMilestonesScreen extends StatelessWidget {
  const _AllMilestonesScreen({
    required this.stages,
    required this.byStage,
    required this.initialIndex,
    required this.onOpenStage,
  });

  final List<_Stage> stages;
  final Map<String, List<_MilestoneItem>> byStage;
  final int initialIndex;
  final ValueChanged<int> onOpenStage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      appBar: AppBar(
        backgroundColor: AppColors.softPink,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: AppColors.textDark,
          ),
        ),
        title: const Text(
          'All Milestones (0 – 12 Months)',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        itemCount: stages.length,
        itemBuilder: (context, i) {
          final stage = stages[i];
          final list = byStage[stage.key] ?? const <_MilestoneItem>[];
          final done =
              list.where((e) => e.status == _MilestoneStatus.achieved).length;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                onTap: () => onOpenStage(i),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.ringPink),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: i == initialIndex
                              ? AppColors.magenta
                              : AppColors.blush,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          stage.pill,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: i == initialIndex
                                ? Colors.white
                                : AppColors.magenta,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              stage.title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$done of ${list.length} achieved',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
