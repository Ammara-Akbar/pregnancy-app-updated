import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import 'pregnant_baby_growth_guide.dart';
import 'pregnant_baby_size.dart';
import 'pregnant_needs_dates_gate.dart';

abstract final class _Sg {
  static const bg = Color(0xFFFFF9F5);
  static const peach = Color(0xFFFFE8DC);
  static const line = Color(0xFFFFD2C2);
  static const ink = Color(0xFF4A2A24);
  static const muted = Color(0xFF8A6A62);
  static const magenta = Color(0xFFC24D7F);
  static const coral = Color(0xFFE06A45);
  static const white = Colors.white;
}

class PregnantBabySizeGuideScreen extends StatefulWidget {
  const PregnantBabySizeGuideScreen({
    super.key,
    this.weeksPregnant,
  });

  final int? weeksPregnant;

  @override
  State<PregnantBabySizeGuideScreen> createState() =>
      _PregnantBabySizeGuideScreenState();
}

class _PregnantBabySizeGuideScreenState
    extends State<PregnantBabySizeGuideScreen> {
  static const _min = PregnantBabySize.minWeek;
  static const _max = PregnantBabySize.maxWeek;

  late int _week;
  late int _myWeek;
  late PageController _pageCtrl;
  late ScrollController _stripCtrl;
  bool _metric = false;

  BabyGrowthWeek get _info => PregnantBabyGrowthGuide.forWeek(_week);
  PregnantBabySize get _size => PregnantBabySize.forWeek(_week);

  @override
  void initState() {
    super.initState();
    _myWeek = (widget.weeksPregnant ??
            UserPreferences.instance.currentPregnancyWeek)
        .clamp(_min, _max);
    _week = _myWeek;
    _pageCtrl = PageController(initialPage: _week - _min, viewportFraction: 0.78);
    _stripCtrl = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollStripToWeek());
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _stripCtrl.dispose();
    super.dispose();
  }

  void _scrollStripToWeek() {
    if (!_stripCtrl.hasClients) return;
    const itemWidth = 52.0;
    final target = ((_week - _min) * itemWidth) -
        (MediaQuery.sizeOf(context).width / 2) +
        (itemWidth / 2) +
        16;
    _stripCtrl.animateTo(
      target.clamp(0.0, _stripCtrl.position.maxScrollExtent),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _goToWeek(int week) {
    final w = week.clamp(_min, _max);
    if (w == _week) return;
    setState(() => _week = w);
    _pageCtrl.animateToPage(
      w - _min,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
    _scrollStripToWeek();
  }

  @override
  Widget build(BuildContext context) {
    final body = Scaffold(
      backgroundColor: _Sg.bg,
      appBar: AppBar(
        backgroundColor: _Sg.bg,
        elevation: 0,
        foregroundColor: _Sg.ink,
        title: const Text(
          'Size Guide',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: _metric ? 'Show inches / oz' : 'Show cm / g',
            onPressed: () => setState(() => _metric = !_metric),
            icon: Icon(
              _metric ? Icons.straighten_rounded : Icons.square_foot_rounded,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _WeekStrip(
            controller: _stripCtrl,
            selected: _week,
            myWeek: _myWeek,
            min: _min,
            max: _max,
            onSelect: _goToWeek,
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final fruitHeight =
                    (constraints.maxHeight * 0.42).clamp(260.0, 340.0);
                return ListView(
                  padding: const EdgeInsets.fromLTRB(0, 8, 0, 28),
                  children: [
                    SizedBox(
                      height: fruitHeight,
                      child: PageView.builder(
                        controller: _pageCtrl,
                        itemCount: _max - _min + 1,
                        onPageChanged: (i) {
                          final w = _min + i;
                          setState(() => _week = w);
                          _scrollStripToWeek();
                          HapticFeedback.selectionClick();
                        },
                        itemBuilder: (context, i) {
                          final w = _min + i;
                          final size = PregnantBabySize.forWeek(w);
                          final selected = w == _week;
                          return AnimatedScale(
                            scale: selected ? 1 : 0.9,
                            duration: const Duration(milliseconds: 220),
                            child: AnimatedOpacity(
                              opacity: selected ? 1 : 0.5,
                              duration: const Duration(milliseconds: 220),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                child: Material(
                                  color: _Sg.white,
                                  elevation: selected ? 2 : 0,
                                  shadowColor:
                                      _Sg.magenta.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(24),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(24),
                                      border: Border.all(
                                        color: selected
                                            ? _Sg.magenta
                                            : _Sg.line,
                                        width: selected ? 1.5 : 1,
                                      ),
                                    ),
                                    // Same frame size for every week — fruit
                                    // sits centered with equal padding.
                                    child: Padding(
                                      padding: const EdgeInsets.all(28),
                                      child: Image.asset(
                                        size.imageAsset,
                                        fit: BoxFit.contain,
                                        alignment: Alignment.center,
                                        errorBuilder: (_, _, _) => const Icon(
                                          Icons.eco_rounded,
                                          size: 64,
                                          color: _Sg.magenta,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        _size.hasSize
                            ? _size.fruitName
                            : 'Too early for a size',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: _Sg.ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (!_size.hasSize)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _Sg.peach.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _Sg.line),
                          ),
                          child: const Text(
                            'No fruit size yet — your baby is still too small to compare. '
                            'Swipe ahead to week 3 to see the first seed-size comparison.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.4,
                              fontWeight: FontWeight.w600,
                              color: _Sg.ink,
                            ),
                          ),
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          children: [
                            Expanded(
                              child: _MeasureCard(
                                value: _metric
                                    ? _info.lengthLabel
                                    : _info.lengthInchesLabel,
                                label: _info.lengthMeasureHint,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _MeasureCard(
                                value: _metric
                                    ? _info.weightLabel
                                    : _info.weightImperialLabel,
                                label: 'Weight',
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _Sg.peach.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _Sg.line),
                        ),
                        child: Text(
                          _size.blurb,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                            color: _Sg.ink,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );

    return PregnantDatesGate(
      message:
          'Size Guide uses your pregnancy week. Add your date to unlock it.',
      child: body,
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.controller,
    required this.selected,
    required this.myWeek,
    required this.min,
    required this.max,
    required this.onSelect,
  });

  final ScrollController controller;
  final int selected;
  final int myWeek;
  final int min;
  final int max;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 56,
          child: ListView.builder(
            controller: controller,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: max - min + 1,
            itemBuilder: (context, i) {
              final w = min + i;
              final isSelected = w == selected;
              final isMine = w == myWeek;
              return GestureDetector(
                onTap: () => onSelect(w),
                child: SizedBox(
                  width: 52,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$w',
                        style: TextStyle(
                          fontSize: isSelected ? 22 : 16,
                          fontWeight:
                              isSelected ? FontWeight.w900 : FontWeight.w600,
                          color: isSelected
                              ? _Sg.magenta
                              : _Sg.muted.withValues(alpha: 0.7),
                        ),
                      ),
                      if (isSelected) ...[
                        const SizedBox(height: 2),
                        const Text(
                          'WEEKS',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                            color: _Sg.magenta,
                          ),
                        ),
                      ] else if (isMine)
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          width: 5,
                          height: 5,
                          decoration: const BoxDecoration(
                            color: _Sg.coral,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const Divider(height: 1, color: _Sg.line),
      ],
    );
  }
}

class _MeasureCard extends StatelessWidget {
  const _MeasureCard({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    // Split unit suffix for big-number styling when possible.
    final match = RegExp(r'^([\d.]+)([a-zA-Z]+)$').firstMatch(value);
    final number = match?.group(1) ?? value;
    final unit = match?.group(2) ?? '';

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
      decoration: BoxDecoration(
        color: _Sg.peach.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _Sg.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: number,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: _Sg.ink,
                    height: 1,
                  ),
                ),
                if (unit.isNotEmpty)
                  TextSpan(
                    text: unit,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: _Sg.ink,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: _Sg.muted,
            ),
          ),
        ],
      ),
    );
  }
}
