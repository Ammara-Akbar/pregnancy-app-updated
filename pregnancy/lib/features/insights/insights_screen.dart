import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/theme/app_colors.dart';
import 'insights_data.dart';
import 'insights_nav.dart';

/// Flo-style Insights hub — journey cards plus shared guides for everyone.
class InsightsScreen extends StatefulWidget {
  const InsightsScreen({
    super.key,
    this.weeksPregnant,
  });

  final int? weeksPregnant;

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  static const _peachTop = Color(0xFFFFE8DC);
  static const _peachBottom = Color(0xFFFFF9F5);
  static const _muted = Color(0xFF8A6A62);

  final _searchCtrl = TextEditingController();
  String _query = '';

  int get _weeks =>
      (widget.weeksPregnant ?? UserPreferences.instance.currentPregnancyWeek)
          .clamp(1, 42);

  String? get _journeyId => UserPreferences.instance.journeyId;

  bool get _isBride => _journeyId == 'bride';

  /// Bride home uses [AppColors.softPink]; other journeys keep peach.
  Color get _bgTop => _isBride ? AppColors.softPink : _peachTop;
  Color get _bgBottom => _isBride ? AppColors.softPink : _peachBottom;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<InsightsSection> get _journeySections =>
      InsightsCatalog.sectionsForJourney(_journeyId);

  List<InsightsQuickChip> get _journeyChips =>
      InsightsCatalog.quickChipsForJourney(_journeyId);

  List<InsightsSection> get _filteredSections {
    final q = _query.trim().toLowerCase();
    final base = _journeySections;
    if (q.isEmpty) return base;

    return base
        .map((section) {
          final cards = section.cards
              .where(
                (c) =>
                    c.title.toLowerCase().contains(q) ||
                    section.title.toLowerCase().contains(q) ||
                    (c.badge?.toLowerCase().contains(q) ?? false),
              )
              .toList();
          return InsightsSection(
            id: section.id,
            title: section.title,
            cards: cards,
          );
        })
        .where((s) => s.cards.isNotEmpty)
        .toList();
  }

  Future<void> _openCard(InsightsCard card) {
    return InsightsNav.openCard(
      context,
      card,
      weeksPregnant: _weeks,
    );
  }

  Future<void> _openChip(InsightsQuickChip chip) {
    return InsightsNav.openRoute(
      context,
      chip.route,
      articleId: chip.articleId,
      weeksPregnant: _weeks,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: UserPreferences.instance,
      builder: (context, _) {
        final sections = _filteredSections;
        final chips = _journeyChips;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark.copyWith(
            statusBarColor: Colors.transparent,
          ),
          child: Scaffold(
            backgroundColor: _bgBottom,
            appBar: _InsightsAppBar(
              controller: _searchCtrl,
              chips: chips,
              onChanged: (v) => setState(() => _query = v),
              onChipTap: _openChip,
              bgColor: _bgTop,
              lineColor: _isBride ? AppColors.mistPink : const Color(0xFFFFD2C2),
            ),
            body: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [_bgTop, _bgBottom, _bgBottom],
                  stops: const [0, 0.18, 1],
                ),
              ),
              child: sections.isEmpty
                  ? const Center(
                      child: Text(
                        'No topics match your search',
                        style: TextStyle(
                          color: _muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 110),
                      physics: const BouncingScrollPhysics(),
                      itemCount: sections.length,
                      itemBuilder: (context, index) {
                        return _SectionBlock(
                          section: sections[index],
                          onOpen: _openCard,
                        );
                      },
                    ),
            ),
          ),
        );
      },
    );
  }
}

class _InsightsAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _InsightsAppBar({
    required this.controller,
    required this.chips,
    required this.onChanged,
    required this.onChipTap,
    required this.bgColor,
    required this.lineColor,
  });

  final TextEditingController controller;
  final List<InsightsQuickChip> chips;
  final ValueChanged<String> onChanged;
  final ValueChanged<InsightsQuickChip> onChipTap;
  final Color bgColor;
  final Color lineColor;

  static const _ink = Color(0xFF4A2A24);
  static const _muted = Color(0xFF8A6A62);

  @override
  Size get preferredSize => const Size.fromHeight(142);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: bgColor,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      automaticallyImplyLeading: false,
      toolbarHeight: 142,
      titleSpacing: 0,
      title: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Insights',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: _ink,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: lineColor),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.search_rounded,
                    color: _muted,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      onChanged: onChanged,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: _ink,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Search topics',
                        hintStyle: TextStyle(
                          color: _muted,
                          fontWeight: FontWeight.w500,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: controller,
                    builder: (context, value, _) {
                      if (value.text.isEmpty) return const SizedBox.shrink();
                      return IconButton(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                        onPressed: () {
                          controller.clear();
                          onChanged('');
                        },
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: _muted,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: chips.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final chip = chips[i];
                  return _QuickTopic(
                    label: chip.label,
                    icon: _iconForChip(chip),
                    onTap: () => onChipTap(chip),
                    lineColor: lineColor,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  static IconData _iconForChip(InsightsQuickChip chip) {
    final id = chip.articleId ?? chip.label.toLowerCase();
    if (id.contains('orgasm') || id.contains('pleasure')) {
      return Icons.back_hand_outlined;
    }
    if (id.contains('discharge')) return Icons.water_drop_outlined;
    if (id.contains('pregnant') || id.contains('get_pregnant')) {
      return Icons.favorite_border_rounded;
    }
    if (id.contains('pill') || id.contains('birth')) {
      return Icons.medication_outlined;
    }
    if (id.contains('nausea')) return Icons.sick_outlined;
    if (id.contains('skincare') || chip.label.toLowerCase().contains('glow')) {
      return Icons.spa_outlined;
    }
    if (id.contains('feeding') || chip.label.toLowerCase().contains('feeding')) {
      return Icons.child_care_outlined;
    }
    if (chip.label.toLowerCase().contains('healing')) {
      return Icons.favorite_outline_rounded;
    }
    return Icons.auto_awesome_outlined;
  }
}

class _QuickTopic extends StatelessWidget {
  const _QuickTopic({
    required this.label,
    required this.icon,
    required this.onTap,
    this.lineColor = const Color(0xFFFFD2C2),
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final Color lineColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: lineColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: const Color(0xFFC24D7F)),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF4A2A24),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionBlock extends StatelessWidget {
  const _SectionBlock({
    required this.section,
    required this.onOpen,
  });

  final InsightsSection section;
  final ValueChanged<InsightsCard> onOpen;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              section.title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A1A1A),
                letterSpacing: -0.35,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 248,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: section.cards.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final card = section.cards[i];
                return _InsightCard(
                  card: card,
                  onTap: () => onOpen(card),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({
    required this.card,
    required this.onTap,
  });

  final InsightsCard card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = card.title.replaceAll('\n', ' ');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          width: 152,
          height: 248,
          decoration: BoxDecoration(
            color: card.bgColor,
            borderRadius: BorderRadius.circular(20),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Full-bleed cover image (Flo card style).
                Image.asset(
                  card.imageAsset,
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  width: double.infinity,
                  height: double.infinity,
                  errorBuilder: (_, _, _) => ColoredBox(
                    color: card.bgColor,
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      size: 40,
                      color: const Color(0xFF1A1A1A).withValues(alpha: 0.25),
                    ),
                  ),
                ),
                // Bottom fade so title stays readable on any image.
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 100,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          card.bgColor.withValues(alpha: 0),
                          card.bgColor.withValues(alpha: 0.88),
                          card.bgColor,
                        ],
                        stops: const [0, 0.5, 1],
                      ),
                    ),
                  ),
                ),
                if (card.badge != null)
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (card.badge == 'Video Course') ...[
                            const Icon(
                              Icons.play_arrow_rounded,
                              size: 11,
                              color: Color(0xFF1A1A1A),
                            ),
                            const SizedBox(width: 1),
                          ],
                          Text(
                            card.badge!,
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A1A1A),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 14,
                  child: Text(
                    title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111111),
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
