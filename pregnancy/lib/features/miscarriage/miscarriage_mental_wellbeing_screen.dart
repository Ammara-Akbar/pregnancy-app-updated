import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/user_repository.dart';
import '../new_mother/new_mother_breathing_exercise_screen.dart';
import '../new_mother/new_mother_guided_meditation_screen.dart';
import '../new_mother/new_mother_journal_screen.dart';
import '../new_mother/new_mother_positive_affirmations_screen.dart';
import 'miscarriage_community_screen.dart';
import 'miscarriage_daily_checkin_screen.dart';

/// Mental Wellbeing hub for miscarriage — same layout as mother, recovery copy.
class MiscarriageMentalWellbeingScreen extends StatefulWidget {
  const MiscarriageMentalWellbeingScreen({super.key});

  @override
  State<MiscarriageMentalWellbeingScreen> createState() =>
      _MiscarriageMentalWellbeingScreenState();
}

class _MiscarriageMentalWellbeingScreenState
    extends State<MiscarriageMentalWellbeingScreen> {
  static const _journeyId = 'miscarriage_support';
  static const _bookmarkKey = 'ms_mental_wellbeing_bookmarked';

  static const _bg = Color(0xFFF4F7F2);
  static const _primaryGreen = Color(0xFF4A7A52);
  static const _ink = Color(0xFF2A2A2A);
  static const _muted = Color(0xFF6B6B6B);

  static const _moods = [
    _MoodChip('Great', '😊', Color(0xFFE8F6E8), Color(0xFF3D9B4A), 0),
    _MoodChip('Good', '🙂', Color(0xFFE6F2FB), Color(0xFF4A90C8), 1),
    _MoodChip('Okay', '😐', Color(0xFFFFF6E0), Color(0xFFE0A020), 2),
    _MoodChip('Sad', '😔', Color(0xFFFFF0E6), Color(0xFFE07A3A), 3),
    _MoodChip('Very Sad', '😢', Color(0xFFFFE8E8), Color(0xFFE05A5A), 4),
  ];

  bool _loading = true;
  bool _bookmarked = false;
  bool _checkedInToday = false;
  int? _selectedMood;
  String? _checkedInLabel;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final moodData = await UserRepository.instance.getDailyMoodCheckin(
        journeyId: _journeyId,
      );
      final tasks = await UserRepository.instance.getDailyTaskCompletion(
        journeyId: _journeyId,
      );
      if (!mounted) return;

      final checkedIn = moodData != null || tasks['mood'] == true;

      int? selected;
      String? label;
      if (moodData != null) {
        final idx =
            ((moodData['moodIndex'] as num?)?.toInt() ?? 2).clamp(0, 4);
        selected = idx;
        label = (moodData['moodLabel'] ?? '').toString().trim();
        if (label.isEmpty) label = _moods[idx].label;
      } else if (checkedIn) {
        selected = 2;
        label = 'Checked in';
      }

      setState(() {
        _bookmarked = prefs.getBool(_bookmarkKey) ?? false;
        _checkedInToday = checkedIn;
        _selectedMood = selected;
        _checkedInLabel = label;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _toggleBookmark() async {
    final next = !_bookmarked;
    setState(() => _bookmarked = next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_bookmarkKey, next);
  }

  void _selectMood(int designIndex) {
    if (_checkedInToday) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _checkedInLabel == null || _checkedInLabel!.isEmpty
                ? 'You already checked in today'
                : 'Already checked in · $_checkedInLabel',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    setState(() => _selectedMood = designIndex);
  }

  void _open(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Future<void> _openTrackMood() async {
    if (_checkedInToday) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _checkedInLabel == null || _checkedInLabel!.isEmpty
                ? 'You already checked in today'
                : 'Already checked in · $_checkedInLabel',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => MiscarriageDailyCheckinScreen(
          initialMoodIndex: _selectedMood ?? 2,
        ),
      ),
    );
    if (!mounted) return;
    if (saved == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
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
                      'Mental Wellbeing',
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
                    color: _primaryGreen,
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: _primaryGreen),
                    )
                  : RefreshIndicator(
                      color: _primaryGreen,
                      onRefresh: _load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                        children: [
                          const _HeroCard(),
                          const SizedBox(height: 22),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'How are you feeling today?',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: _ink,
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: _openTrackMood,
                                child: Text(
                                  _checkedInToday
                                      ? 'Checked in'
                                      : 'Track Mood',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: _checkedInToday
                                        ? _muted
                                        : _primaryGreen,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_checkedInToday) ...[
                            const SizedBox(height: 8),
                            Text(
                              _checkedInLabel == null ||
                                      _checkedInLabel!.isEmpty
                                  ? 'Mood already logged for today.'
                                  : 'Today’s mood: $_checkedInLabel',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: _muted,
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Opacity(
                            opacity: _checkedInToday ? 0.72 : 1,
                            child: Row(
                              children: [
                                for (var i = 0; i < _moods.length; i++) ...[
                                  if (i > 0) const SizedBox(width: 8),
                                  Expanded(
                                    child: _MoodTile(
                                      mood: _moods[i],
                                      selected: _selectedMood == i,
                                      locked: _checkedInToday,
                                      onTap: () => _selectMood(i),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'Daily Support',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: _ink,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _SupportTile(
                            icon: Icons.self_improvement_rounded,
                            iconBg: const Color(0xFFDFF3EE),
                            iconColor: const Color(0xFF2F9E8A),
                            title: 'Breathing Exercise',
                            subtitle: '5 min • Soften grief waves',
                            trailingPlay: true,
                            onTap: () => _open(
                              const NewMotherBreathingExerciseScreen(
                                journeyId: _journeyId,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          _SupportTile(
                            icon: Icons.spa_rounded,
                            iconBg: const Color(0xFFEFE8F8),
                            iconColor: const Color(0xFF8B6BB8),
                            title: 'Guided Meditation',
                            subtitle: '10 min • Find a soft landing',
                            trailingPlay: true,
                            onTap: () => _open(
                              const NewMotherGuidedMeditationScreen(
                                journeyId: _journeyId,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          _SupportTile(
                            icon: Icons.favorite_rounded,
                            iconBg: const Color(0xFFFFE8EF),
                            iconColor: const Color(0xFFE45A7A),
                            title: 'Gentle Affirmations',
                            subtitle: 'Kind words for healing days',
                            trailingPlay: true,
                            onTap: () => _open(
                              const NewMotherPositiveAffirmationsScreen(
                                journeyId: _journeyId,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          _SupportTile(
                            icon: Icons.menu_book_rounded,
                            iconBg: const Color(0xFFFFF0E3),
                            iconColor: const Color(0xFFE8913A),
                            title: 'Journal',
                            subtitle: 'Write what your heart holds',
                            trailingPlay: false,
                            onTap: () => _open(
                              const NewMotherJournalScreen(
                                journeyId: _journeyId,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          _CommunityCard(
                            onJoin: () => _open(
                              const MiscarriageCommunityScreen(showBack: true),
                            ),
                          ),
                          const SizedBox(height: 14),
                          const _QuoteCard(),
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

class _MoodChip {
  const _MoodChip(
    this.label,
    this.emoji,
    this.bg,
    this.fg,
    this.checkinIndex,
  );

  final String label;
  final String emoji;
  final Color bg;
  final Color fg;
  final int checkinIndex;
}

class _HeroCard extends StatelessWidget {
  const _HeroCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 8, 16),
      decoration: BoxDecoration(
        color: const Color(0xFFE4EFE0),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Stack(
        children: [
          Positioned(
            right: 70,
            top: 8,
            child: Icon(
              Icons.eco_rounded,
              size: 28,
              color: const Color(0xFF7BA878).withValues(alpha: 0.35),
            ),
          ),
          Positioned(
            right: 100,
            bottom: 20,
            child: Icon(
              Icons.favorite_rounded,
              size: 16,
              color: const Color(0xFF7BA878).withValues(alpha: 0.4),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: 6, top: 4, bottom: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'A Gentle Heart,\nA Steady You',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                          color: Color(0xFF3A5A3E),
                          letterSpacing: -0.3,
                        ),
                      ),
                      SizedBox(height: 10),
                      Text(
                        'After loss, your mental health needs the same care as your body.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF5A6A5A),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Image.asset(
                'assets/images/nm_mental_wellbeing_hero.png',
                width: 118,
                height: 118,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.self_improvement_rounded,
                  size: 72,
                  color: Color(0xFF4A7A52),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MoodTile extends StatelessWidget {
  const _MoodTile({
    required this.mood,
    required this.selected,
    required this.onTap,
    this.locked = false,
  });

  final _MoodChip mood;
  final bool selected;
  final VoidCallback onTap;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? mood.fg : const Color(0xFFE8ECE6),
            width: selected ? 1.6 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: mood.bg,
                shape: BoxShape.circle,
              ),
              child: Text(mood.emoji, style: const TextStyle(fontSize: 20)),
            ),
            const SizedBox(height: 6),
            Text(
              mood.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: selected ? mood.fg : const Color(0xFF4A4A4A),
              ),
            ),
            if (locked && selected) ...[
              const SizedBox(height: 2),
              Icon(Icons.lock_rounded, size: 11, color: mood.fg),
            ],
          ],
        ),
      ),
    );
  }
}

class _SupportTile extends StatelessWidget {
  const _SupportTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.trailingPlay,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool trailingPlay;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2A2A2A),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF6B6B6B),
                      ),
                    ),
                  ],
                ),
              ),
              if (trailingPlay)
                Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: Color(0xFF4A7A52),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                )
              else
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF9A9A9A),
                  size: 26,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CommunityCard extends StatelessWidget {
  const _CommunityCard({required this.onJoin});

  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF3EFE8),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "You're Not Alone",
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF2A2A2A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Connect with others who understand pregnancy loss and healing.',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF6B6B6B),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 42,
                    child: ElevatedButton(
                      onPressed: onJoin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4A7A52),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                      ),
                      child: const Text(
                        'Join Community',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Image.asset(
            'assets/images/nm_mental_wellbeing_community.png',
            width: 110,
            height: 110,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.groups_rounded,
              size: 64,
              color: Color(0xFF4A7A52),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuoteCard extends StatelessWidget {
  const _QuoteCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F2E4),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Stack(
        children: [
          const Padding(
            padding: EdgeInsets.only(right: 36),
            child: Text(
              "It's okay to not be okay. Grief has no timeline — breathe, one day at a time.",
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                fontWeight: FontWeight.w600,
                color: Color(0xFF4A5A4A),
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Icon(
              Icons.eco_rounded,
              size: 28,
              color: const Color(0xFF7BA878).withValues(alpha: 0.55),
            ),
          ),
        ],
      ),
    );
  }
}
