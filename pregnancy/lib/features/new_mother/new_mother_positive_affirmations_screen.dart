import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/reminder_notification_service.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

/// Positive Affirmations — matches design screenshot, soft pink theme.
class NewMotherPositiveAffirmationsScreen extends StatefulWidget {
  const NewMotherPositiveAffirmationsScreen({
    super.key,
    this.journeyId = 'new_mother',
  });

  final String journeyId;

  @override
  State<NewMotherPositiveAffirmationsScreen> createState() =>
      _NewMotherPositiveAffirmationsScreenState();
}

enum _AffirmCategory { all, selfLove, confidence, peace, gratitude }

class _Affirmation {
  const _Affirmation({
    required this.id,
    required this.text,
    required this.category,
  });

  final String id;
  final String text;
  final _AffirmCategory category;
}

const _categories = [
  (_AffirmCategory.all, 'All'),
  (_AffirmCategory.selfLove, 'Self Love'),
  (_AffirmCategory.confidence, 'Confidence'),
  (_AffirmCategory.peace, 'Peace'),
  (_AffirmCategory.gratitude, 'Gratitude'),
];

const _affirmations = [
  // Self Love
  _Affirmation(
    id: 'sl1',
    text: 'I am enough just as I am.',
    category: _AffirmCategory.selfLove,
  ),
  _Affirmation(
    id: 'sl2',
    text: 'I deserve kindness — especially from myself.',
    category: _AffirmCategory.selfLove,
  ),
  _Affirmation(
    id: 'sl3',
    text: 'My feelings are valid and worthy of care.',
    category: _AffirmCategory.selfLove,
  ),
  _Affirmation(
    id: 'sl4',
    text: 'I honor my body for all it does for me and my baby.',
    category: _AffirmCategory.selfLove,
  ),
  _Affirmation(
    id: 'sl5',
    text: 'Rest is productive. Softness is strength.',
    category: _AffirmCategory.selfLove,
  ),
  // Confidence
  _Affirmation(
    id: 'cf1',
    text: 'I am doing my best, and that is enough.',
    category: _AffirmCategory.confidence,
  ),
  _Affirmation(
    id: 'cf2',
    text: 'I trust myself to grow through every season.',
    category: _AffirmCategory.confidence,
  ),
  _Affirmation(
    id: 'cf3',
    text: 'I am capable, resilient, and learning every day.',
    category: _AffirmCategory.confidence,
  ),
  _Affirmation(
    id: 'cf4',
    text: 'I show up with courage, even on the hard days.',
    category: _AffirmCategory.confidence,
  ),
  _Affirmation(
    id: 'cf5',
    text: 'I am becoming the mother my heart already knows.',
    category: _AffirmCategory.confidence,
  ),
  // Peace
  _Affirmation(
    id: 'pc1',
    text: 'I release what I cannot control and breathe into calm.',
    category: _AffirmCategory.peace,
  ),
  _Affirmation(
    id: 'pc2',
    text: 'Peace begins with one gentle breath.',
    category: _AffirmCategory.peace,
  ),
  _Affirmation(
    id: 'pc3',
    text: 'I allow myself to slow down without guilt.',
    category: _AffirmCategory.peace,
  ),
  _Affirmation(
    id: 'pc4',
    text: 'This moment is enough. I am safe here.',
    category: _AffirmCategory.peace,
  ),
  _Affirmation(
    id: 'pc5',
    text: 'I choose calm over chaos, one breath at a time.',
    category: _AffirmCategory.peace,
  ),
  // Gratitude
  _Affirmation(
    id: 'gr1',
    text: 'I am grateful for the love that surrounds me.',
    category: _AffirmCategory.gratitude,
  ),
  _Affirmation(
    id: 'gr2',
    text: 'I notice small joys and let them fill my heart.',
    category: _AffirmCategory.gratitude,
  ),
  _Affirmation(
    id: 'gr3',
    text: 'Today I thank my body for carrying me this far.',
    category: _AffirmCategory.gratitude,
  ),
  _Affirmation(
    id: 'gr4',
    text: 'I welcome today’s blessings, big and small.',
    category: _AffirmCategory.gratitude,
  ),
  _Affirmation(
    id: 'gr5',
    text: 'Gratitude softens my mind and opens my heart.',
    category: _AffirmCategory.gratitude,
  ),
  // Extra mix for 25 total
  _Affirmation(
    id: 'sl6',
    text: 'I am worthy of love, rest, and support.',
    category: _AffirmCategory.selfLove,
  ),
  _Affirmation(
    id: 'cf6',
    text: 'I believe in my ability to handle what comes.',
    category: _AffirmCategory.confidence,
  ),
  _Affirmation(
    id: 'pc6',
    text: 'My mind is quiet. My heart is steady.',
    category: _AffirmCategory.peace,
  ),
  _Affirmation(
    id: 'gr6',
    text: 'I am thankful for this new chapter of my life.',
    category: _AffirmCategory.gratitude,
  ),
  _Affirmation(
    id: 'sl7',
    text: 'I speak to myself with the same warmth I give others.',
    category: _AffirmCategory.selfLove,
  ),
];

const _miscarriageAffirmations = [
  _Affirmation(
    id: 'ms_sl1',
    text: 'I am enough just as I am.',
    category: _AffirmCategory.selfLove,
  ),
  _Affirmation(
    id: 'ms_sl2',
    text: 'I deserve kindness — especially from myself.',
    category: _AffirmCategory.selfLove,
  ),
  _Affirmation(
    id: 'ms_sl3',
    text: 'My grief is valid, and so is my need for rest.',
    category: _AffirmCategory.selfLove,
  ),
  _Affirmation(
    id: 'ms_sl4',
    text: 'I honor my body as it heals, one day at a time.',
    category: _AffirmCategory.selfLove,
  ),
  _Affirmation(
    id: 'ms_sl5',
    text: 'Rest is productive. Softness is strength.',
    category: _AffirmCategory.selfLove,
  ),
  _Affirmation(
    id: 'ms_cf1',
    text: 'I am doing my best, and that is enough.',
    category: _AffirmCategory.confidence,
  ),
  _Affirmation(
    id: 'ms_cf2',
    text: 'I trust myself to heal at my own pace.',
    category: _AffirmCategory.confidence,
  ),
  _Affirmation(
    id: 'ms_cf3',
    text: 'I am capable, resilient, and allowed to take time.',
    category: _AffirmCategory.confidence,
  ),
  _Affirmation(
    id: 'ms_cf4',
    text: 'I show up with courage, even on the hard days.',
    category: _AffirmCategory.confidence,
  ),
  _Affirmation(
    id: 'ms_cf5',
    text: 'Loss does not erase my strength or my worth.',
    category: _AffirmCategory.confidence,
  ),
  _Affirmation(
    id: 'ms_pc1',
    text: 'I release what I cannot control and breathe into calm.',
    category: _AffirmCategory.peace,
  ),
  _Affirmation(
    id: 'ms_pc2',
    text: 'Peace begins with one gentle breath.',
    category: _AffirmCategory.peace,
  ),
  _Affirmation(
    id: 'ms_pc3',
    text: 'I allow myself to slow down without guilt.',
    category: _AffirmCategory.peace,
  ),
  _Affirmation(
    id: 'ms_pc4',
    text: 'This moment is enough. I am safe here.',
    category: _AffirmCategory.peace,
  ),
  _Affirmation(
    id: 'ms_pc5',
    text: 'Healing is not linear — waves of feeling are okay.',
    category: _AffirmCategory.peace,
  ),
  _Affirmation(
    id: 'ms_gr1',
    text: 'I am grateful for the love that surrounds me.',
    category: _AffirmCategory.gratitude,
  ),
  _Affirmation(
    id: 'ms_gr2',
    text: 'I notice small comforts and let them steady me.',
    category: _AffirmCategory.gratitude,
  ),
  _Affirmation(
    id: 'ms_gr3',
    text: 'Today I thank my body for carrying me through this.',
    category: _AffirmCategory.gratitude,
  ),
  _Affirmation(
    id: 'ms_gr4',
    text: 'I welcome today’s gentleness, big and small.',
    category: _AffirmCategory.gratitude,
  ),
  _Affirmation(
    id: 'ms_gr5',
    text: 'I am thankful for the care I give myself today.',
    category: _AffirmCategory.gratitude,
  ),
  _Affirmation(
    id: 'ms_sl6',
    text: 'I am worthy of love, rest, and support.',
    category: _AffirmCategory.selfLove,
  ),
  _Affirmation(
    id: 'ms_cf6',
    text: 'I believe in my ability to get through this chapter.',
    category: _AffirmCategory.confidence,
  ),
  _Affirmation(
    id: 'ms_pc6',
    text: 'My mind can soften. My heart can rest.',
    category: _AffirmCategory.peace,
  ),
  _Affirmation(
    id: 'ms_gr6',
    text: 'I honor what I lost and the love that remains.',
    category: _AffirmCategory.gratitude,
  ),
  _Affirmation(
    id: 'ms_sl7',
    text: 'I speak to myself with the same warmth I give others.',
    category: _AffirmCategory.selfLove,
  ),
];

class _NewMotherPositiveAffirmationsScreenState
    extends State<NewMotherPositiveAffirmationsScreen> {
  String get _journeyId => widget.journeyId;

  bool get _isMiscarriage => _journeyId == 'miscarriage_support';

  static const _bg = AppColors.softPink;
  static const _ink = AppColors.textDark;
  static const _muted = AppColors.textMuted;
  static const _heroCardBg = Color(0xFFFEE9EE);
  static const _heroTitle = AppColors.burgundy;
  static const _chipSelectedBg = Color(0xFFF5E6F4);
  static const _quoteCardInner = Color(0xFFFFF5F8);
  static const _toggleOn = Color(0xFF6FB37B);

  bool _loading = true;
  bool _bookmarked = false;
  bool _reminderOn = false;
  _AffirmCategory _category = _AffirmCategory.all;
  int _index = 0;
  Set<String> _favorites = {};

  List<_Affirmation> get _allAffirmations =>
      _isMiscarriage ? _miscarriageAffirmations : _affirmations;

  List<_Affirmation> get _filtered {
    if (_category == _AffirmCategory.all) return _allAffirmations;
    return _allAffirmations
        .where((a) => a.category == _category)
        .toList(growable: false);
  }

  _Affirmation get _current {
    final list = _filtered;
    if (list.isEmpty) {
      return const _Affirmation(
        id: 'empty',
        text: 'No affirmations in this category.',
        category: _AffirmCategory.all,
      );
    }
    return list[_index.clamp(0, list.length - 1)];
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  _AffirmCategory _categoryFromName(String? raw) {
    for (final c in _AffirmCategory.values) {
      if (c.name == raw) return c;
    }
    return _AffirmCategory.all;
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await UserRepository.instance.getAffirmationSettings(
        journeyId: _journeyId,
      );
      if (!mounted) return;
      final favRaw = data['favorites'];
      final favorites = <String>{};
      if (favRaw is List) {
        for (final item in favRaw) {
          final id = item?.toString() ?? '';
          if (id.isNotEmpty) favorites.add(id);
        }
      }
      setState(() {
        _bookmarked = data['bookmarked'] == true;
        _reminderOn = data['reminderOn'] == true;
        _favorites = favorites;
        _category = _categoryFromName(data['category']?.toString());
        _index = (data['currentIndex'] as num?)?.toInt() ?? 0;
        _clampIndex();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  void _clampIndex() {
    final list = _filtered;
    if (list.isEmpty) {
      _index = 0;
      return;
    }
    _index = _index.clamp(0, list.length - 1);
  }

  Future<void> _persist(Map<String, dynamic> patch) async {
    try {
      await UserRepository.instance.saveAffirmationSettings(
        journeyId: _journeyId,
        patch: patch,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _syncReminderNotifications() async {
    try {
      await ReminderNotificationService.instance.syncFromRepository(
        journeyId: _journeyId,
      );
    } catch (_) {}
  }

  Future<void> _toggleBookmark() async {
    final next = !_bookmarked;
    setState(() => _bookmarked = next);
    await _persist({'bookmarked': next});
  }

  Future<void> _toggleReminder(bool value) async {
    setState(() => _reminderOn = value);
    await _persist({
      'reminderOn': value,
      'reminderHour': 9,
      'reminderMinute': 0,
      'reminderDays': const [1, 2, 3, 4, 5, 6, 7],
    });
    await _syncReminderNotifications();
  }

  Future<void> _toggleFavorite() async {
    final id = _current.id;
    if (id == 'empty') return;
    HapticFeedback.selectionClick();
    setState(() {
      if (_favorites.contains(id)) {
        _favorites.remove(id);
      } else {
        _favorites.add(id);
      }
    });
    await _persist({'favorites': _favorites.toList()});
  }

  void _selectCategory(_AffirmCategory cat) {
    if (cat == _category) return;
    HapticFeedback.selectionClick();
    setState(() {
      _category = cat;
      _index = 0;
    });
    unawaited(_persist({
      'category': cat.name,
      'currentIndex': 0,
    }));
  }

  void _prev() {
    final list = _filtered;
    if (list.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _index = (_index - 1 + list.length) % list.length;
    });
    unawaited(_persist({'currentIndex': _index}));
  }

  void _next() {
    final list = _filtered;
    if (list.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _index = (_index + 1) % list.length;
    });
    unawaited(_persist({'currentIndex': _index}));
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    final current = _current;
    final isFav = _favorites.contains(current.id);
    final countLabel =
        list.isEmpty ? '0 / 0' : '${_index + 1} / ${list.length}';

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.arrow_back_ios_new_rounded),
                          color: _ink,
                          iconSize: 18,
                        ),
                        const Expanded(
                          child: Text(
                            'Positive Affirmations',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: _ink,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: _toggleBookmark,
                          icon: Icon(
                            _bookmarked
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                          ),
                          color: AppColors.magenta,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.magenta,
                      onRefresh: _load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                        children: [
                          _HeroCard(
                            cardBg: _heroCardBg,
                            titleColor: _heroTitle,
                            muted: _muted,
                            title: _isMiscarriage
                                ? 'Gentle words\nfor a healing heart'
                                : 'Positive thoughts\ncreate a positive life',
                            subtitle: _isMiscarriage
                                ? 'Repeat these affirmations gently — grief and self-kindness can live side by side.'
                                : 'Repeat these affirmations daily to build confidence, peace and self-love.',
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 38,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              itemCount: _categories.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (context, i) {
                                final (id, label) = _categories[i];
                                final selected = id == _category;
                                return _CategoryPill(
                                  label: label,
                                  selected: selected,
                                  selectedBg: _chipSelectedBg,
                                  onTap: () => _selectCategory(id),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 16),
                          _AffirmationCard(
                            text: current.text,
                            isFavorite: isFav,
                            countLabel: countLabel,
                            innerBg: _quoteCardInner,
                            onPrev: _prev,
                            onNext: _next,
                            onFavorite: _toggleFavorite,
                          ),
                          const SizedBox(height: 16),
                          _DailyReminderTile(
                            enabled: _reminderOn,
                            toggleOnColor: _toggleOn,
                            onChanged: _toggleReminder,
                            subtitle: _isMiscarriage
                                ? 'Get a gentle daily reminder for a kind affirmation.'
                                : 'Get a daily affirmation reminder to stay positive and motivated.',
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: list.isEmpty ? null : _next,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.magenta,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor:
                              AppColors.magenta.withValues(alpha: 0.4),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        child: const Text(
                          'Next Affirmation',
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

// ─── Hero ────────────────────────────────────────────────────────────────────

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.cardBg,
    required this.titleColor,
    required this.muted,
    this.title = 'Positive thoughts\ncreate a positive life',
    this.subtitle =
        'Repeat these affirmations daily to build confidence, peace and self-love.',
  });

  final Color cardBg;
  final Color titleColor;
  final Color muted;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.ringPink.withValues(alpha: 0.7)),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 11,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 6, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        height: 1.18,
                        color: titleColor,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 9,
              child: ColoredBox(
                color: cardBg,
                child: Image.asset(
                  'assets/images/nm_positive_affirmations_hero.png',
                  fit: BoxFit.contain,
                  alignment: Alignment.centerRight,
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (_, __, ___) => const Center(
                    child: Icon(
                      Icons.favorite_rounded,
                      size: 64,
                      color: AppColors.magenta,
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

// ─── Category pill ───────────────────────────────────────────────────────────

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({
    required this.label,
    required this.selected,
    required this.selectedBg,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color selectedBg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? selectedBg : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: selected ? AppColors.burgundy : AppColors.textDark,
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Affirmation card ────────────────────────────────────────────────────────

class _AffirmationCard extends StatelessWidget {
  const _AffirmationCard({
    required this.text,
    required this.isFavorite,
    required this.countLabel,
    required this.innerBg,
    required this.onPrev,
    required this.onNext,
    required this.onFavorite,
  });

  final String text;
  final bool isFavorite;
  final String countLabel;
  final Color innerBg;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.magenta.withValues(alpha: 0.07),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 200),
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
            decoration: BoxDecoration(
              color: innerBg,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Soft floral corners
                Positioned(
                  left: 0,
                  bottom: 0,
                  child: Icon(
                    Icons.spa_rounded,
                    size: 36,
                    color: AppColors.magenta.withValues(alpha: 0.12),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Icon(
                    Icons.eco_rounded,
                    size: 34,
                    color: AppColors.magenta.withValues(alpha: 0.12),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '“',
                      style: TextStyle(
                        fontSize: 48,
                        height: 0.75,
                        fontWeight: FontWeight.w700,
                        color: AppColors.magenta.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      text,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        height: 1.35,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Icon(
                      Icons.favorite_rounded,
                      size: 18,
                      color: AppColors.magenta.withValues(alpha: 0.55),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _RoundIconButton(
                icon: Icons.chevron_left_rounded,
                onTap: onPrev,
              ),
              const SizedBox(width: 18),
              _RoundIconButton(
                icon: isFavorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                onTap: onFavorite,
                iconColor: AppColors.magenta,
                filled: isFavorite,
              ),
              const SizedBox(width: 18),
              _RoundIconButton(
                icon: Icons.chevron_right_rounded,
                onTap: onNext,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            countLabel,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.onTap,
    this.iconColor = AppColors.textDark,
    this.filled = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color iconColor;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled
          ? AppColors.softPink
          : Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 28, color: iconColor),
        ),
      ),
    );
  }
}

// ─── Daily reminder ──────────────────────────────────────────────────────────

class _DailyReminderTile extends StatelessWidget {
  const _DailyReminderTile({
    required this.enabled,
    required this.toggleOnColor,
    required this.onChanged,
    this.subtitle =
        'Get a daily affirmation reminder to stay positive and motivated.',
  });

  final bool enabled;
  final Color toggleOnColor;
  final ValueChanged<bool> onChanged;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.ringPink.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: AppColors.softPink,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              color: AppColors.magenta,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Daily Reminder',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch.adaptive(
            value: enabled,
            onChanged: onChanged,
            activeColor: Colors.white,
            activeTrackColor: toggleOnColor,
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: AppColors.mistPink,
          ),
        ],
      ),
    );
  }
}
