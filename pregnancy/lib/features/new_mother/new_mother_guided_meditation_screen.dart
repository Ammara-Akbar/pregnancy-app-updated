import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

/// Guided Meditation — Firebase progress + animated audio sessions.
class NewMotherGuidedMeditationScreen extends StatefulWidget {
  const NewMotherGuidedMeditationScreen({
    super.key,
    this.journeyId = 'new_mother',
  });

  final String journeyId;

  @override
  State<NewMotherGuidedMeditationScreen> createState() =>
      _NewMotherGuidedMeditationScreenState();
}

enum _MedCategory { all, relaxation, stressRelief, sleep, selfLove }

class _Meditation {
  const _Meditation({
    required this.id,
    required this.title,
    required this.durationLabel,
    required this.minutes,
    required this.description,
    required this.imageAsset,
    required this.audioAsset,
    required this.category,
  });

  final String id;
  final String title;
  final String durationLabel;
  final int minutes;
  final String description;
  final String imageAsset;
  final String audioAsset;
  final _MedCategory category;
}

const _meditations = [
  _Meditation(
    id: 'calm_relax',
    title: 'Calm & Relax',
    durationLabel: 'Audio',
    minutes: 10,
    description: 'A short meditation to help you unwind and find your calm.',
    imageAsset: 'assets/images/nm_med_calm_relax.png',
    audioAsset: 'assets/audio/calm_and_relax.mp3',
    category: _MedCategory.relaxation,
  ),
  _Meditation(
    id: 'let_go_stress',
    title: 'Let Go of Stress',
    durationLabel: 'Audio',
    minutes: 15,
    description: 'Release tension and feel lighter with guided breathing.',
    imageAsset: 'assets/images/nm_med_let_go_stress.png',
    audioAsset: 'assets/audio/let_go_of_stress.mp3',
    category: _MedCategory.stressRelief,
  ),
  _Meditation(
    id: 'morning_gratitude',
    title: 'Morning Gratitude',
    durationLabel: 'Audio',
    minutes: 8,
    description: 'Start your day with positivity and thankfulness.',
    imageAsset: 'assets/images/nm_med_morning_gratitude.png',
    audioAsset: 'assets/audio/morning_gratitude.mp3',
    category: _MedCategory.selfLove,
  ),
  _Meditation(
    id: 'deep_sleep',
    title: 'Deep Sleep',
    durationLabel: 'Audio',
    minutes: 20,
    description: 'Drift into restful sleep with soothing guidance.',
    imageAsset: 'assets/images/nm_med_deep_sleep.png',
    audioAsset: 'assets/audio/deep_sleep.mp3',
    category: _MedCategory.sleep,
  ),
];

class _CategoryItem {
  const _CategoryItem({
    required this.id,
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
  });

  final _MedCategory id;
  final String label;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
}

const _categories = [
  _CategoryItem(
    id: _MedCategory.all,
    label: 'All',
    icon: Icons.eco_rounded,
    iconColor: AppColors.magenta,
    iconBg: Color(0xFFFFE8F0),
  ),
  _CategoryItem(
    id: _MedCategory.relaxation,
    label: 'Relaxation',
    icon: Icons.spa_rounded,
    iconColor: Color(0xFFB86BA8),
    iconBg: Color(0xFFF5E8F8),
  ),
  _CategoryItem(
    id: _MedCategory.stressRelief,
    label: 'Stress Relief',
    icon: Icons.filter_vintage_rounded,
    iconColor: Color(0xFFD45A8C),
    iconBg: Color(0xFFFFEAF2),
  ),
  _CategoryItem(
    id: _MedCategory.sleep,
    label: 'Sleep',
    icon: Icons.nightlight_round,
    iconColor: Color(0xFF8B4F9A),
    iconBg: Color(0xFFF3E8FA),
  ),
  _CategoryItem(
    id: _MedCategory.selfLove,
    label: 'Self Love',
    icon: Icons.favorite_rounded,
    iconColor: Color(0xFFE86B9A),
    iconBg: Color(0xFFFFE8F0),
  ),
];

class _NewMotherGuidedMeditationScreenState
    extends State<NewMotherGuidedMeditationScreen> {
  String get _journeyId => widget.journeyId;

  bool get _isMiscarriage => _journeyId == 'miscarriage_support';

  static const _bg = AppColors.softPink;
  static const _ink = Color(0xFF1E2A3A);
  static const _muted = Color(0xFF6B7280);
  static const _heroCardBg = Color(0xFFFDE2EA);
  static const _heroTitle = AppColors.burgundy;

  bool _loading = true;
  bool _bookmarked = false;
  _MedCategory _selectedCategory = _MedCategory.all;
  Set<String> _completedIds = {};
  Map<String, int> _playCounts = {};
  int _totalMinutes = 0;

  List<_Meditation> get _filtered {
    if (_selectedCategory == _MedCategory.all) return _meditations;
    return _meditations
        .where((m) => m.category == _selectedCategory)
        .toList(growable: false);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  _MedCategory _categoryFromName(String? raw) {
    for (final c in _MedCategory.values) {
      if (c.name == raw) return c;
    }
    return _MedCategory.all;
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await UserRepository.instance.getMeditationSettings(
        journeyId: _journeyId,
      );
      if (!mounted) return;

      final completed = <String>{};
      final rawCompleted = data['completedIds'];
      if (rawCompleted is List) {
        for (final item in rawCompleted) {
          final id = item?.toString() ?? '';
          if (id.isNotEmpty) completed.add(id);
        }
      }

      final counts = <String, int>{};
      final rawCounts = data['playCounts'];
      if (rawCounts is Map) {
        rawCounts.forEach((key, value) {
          final id = key.toString();
          final n = (value as num?)?.toInt() ?? 0;
          if (id.isNotEmpty && n > 0) counts[id] = n;
        });
      }

      setState(() {
        _bookmarked = data['bookmarked'] == true;
        _selectedCategory = _categoryFromName(data['category']?.toString());
        _completedIds = completed;
        _playCounts = counts;
        _totalMinutes = (data['totalMinutes'] as num?)?.toInt() ?? 0;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _persist(Map<String, dynamic> patch) async {
    try {
      await UserRepository.instance.saveMeditationSettings(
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

  Future<void> _toggleBookmark() async {
    final next = !_bookmarked;
    setState(() => _bookmarked = next);
    await _persist({'bookmarked': next});
  }

  Future<void> _selectCategory(_MedCategory category) async {
    setState(() => _selectedCategory = category);
    await _persist({'category': category.name});
  }

  Future<void> _openSession(_Meditation med) async {
    final result = await Navigator.of(context).push<_SessionResult>(
      PageRouteBuilder<_SessionResult>(
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (_, animation, __) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: _MeditationSessionScreen(meditation: med),
        ),
      ),
    );
    if (result == null || !result.completed || !mounted) return;

    final minutes =
        result.minutesPlayed > 0 ? result.minutesPlayed : med.minutes;

    try {
      await UserRepository.instance.recordMeditationCompletion(
        journeyId: _journeyId,
        meditationId: med.id,
        minutes: minutes,
      );
      if (!mounted) return;
      setState(() {
        _completedIds = {..._completedIds, med.id};
        _playCounts = {
          ..._playCounts,
          med.id: (_playCounts[med.id] ?? 0) + 1,
        };
        _totalMinutes += minutes;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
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
                      'Guided Meditation',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _ink,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _loading ? null : _toggleBookmark,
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
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.magenta,
                      ),
                    )
                  : RefreshIndicator(
                      color: AppColors.magenta,
                      onRefresh: _load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
                        children: [
                          _HeroCard(
                            cardBg: _heroCardBg,
                            titleColor: _heroTitle,
                            muted: _muted,
                            title: _isMiscarriage
                                ? 'Find a soft place\nto land'
                                : 'Find peace\nwithin yourself',
                            subtitle: _isMiscarriage
                                ? 'Guided meditations to help you settle grief waves, reduce stress, and feel steadier.'
                                : 'Guided meditations to help you relax, reduce stress and feel more centered.',
                          ),
                          if (_totalMinutes > 0 || _completedIds.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            _ProgressStrip(
                              completedCount: _completedIds.length,
                              totalSessions: _meditations.length,
                              totalMinutes: _totalMinutes,
                            ),
                          ],
                          const SizedBox(height: 20),
                          SizedBox(
                            height: 108,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              itemCount: _categories.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 10),
                              itemBuilder: (context, i) {
                                final c = _categories[i];
                                return _CategoryChip(
                                  item: c,
                                  selected: c.id == _selectedCategory,
                                  onTap: () => _selectCategory(c.id),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Recommended for you',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: _ink,
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (list.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 32),
                              child: Text(
                                'No sessions in this category yet.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: _muted,
                                ),
                              ),
                            )
                          else
                            for (var i = 0; i < list.length; i++) ...[
                              _MeditationRow(
                                meditation: list[i],
                                completed: _completedIds.contains(list[i].id),
                                playCount: _playCounts[list[i].id] ?? 0,
                                onPlay: () => _openSession(list[i]),
                              ),
                              if (i != list.length - 1)
                                const SizedBox(height: 14),
                            ],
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

class _SessionResult {
  const _SessionResult({
    required this.completed,
    required this.minutesPlayed,
  });

  final bool completed;
  final int minutesPlayed;
}

class _ProgressStrip extends StatelessWidget {
  const _ProgressStrip({
    required this.completedCount,
    required this.totalSessions,
    required this.totalMinutes,
  });

  final int completedCount;
  final int totalSessions;
  final int totalMinutes;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.ringPink.withValues(alpha: 0.55)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$completedCount of $totalSessions sessions done',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF4A3A44),
              ),
            ),
          ),
          Text(
            '$totalMinutes min practiced',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.magenta,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.cardBg,
    required this.titleColor,
    required this.muted,
    this.title = 'Find peace\nwithin yourself',
    this.subtitle =
        'Guided meditations to help you relax, reduce stress and feel more centered.',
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
      height: 168,
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(24),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Image.asset(
              'assets/images/nm_guided_meditation_hero.png',
              height: 168,
              fit: BoxFit.fitHeight,
              alignment: Alignment.centerRight,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, __, ___) => const Padding(
                padding: EdgeInsets.only(right: 18),
                child: Icon(
                  Icons.self_improvement_rounded,
                  size: 72,
                  color: AppColors.magenta,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 150, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    height: 1.18,
                    color: titleColor,
                    letterSpacing: -0.35,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                    color: muted,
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

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _CategoryItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        width: 86,
        padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.white.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? AppColors.magenta.withValues(alpha: 0.45)
                : AppColors.ringPink.withValues(alpha: 0.55),
            width: selected ? 1.4 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.magenta.withValues(alpha: 0.12),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? AppColors.magenta : item.iconBg,
              ),
              child: Icon(
                item.icon,
                size: 22,
                color: selected ? Colors.white : item.iconColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.1,
                color: selected ? AppColors.magenta : const Color(0xFF4A3A44),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MeditationRow extends StatelessWidget {
  const _MeditationRow({
    required this.meditation,
    required this.completed,
    required this.playCount,
    required this.onPlay,
  });

  final _Meditation meditation;
  final bool completed;
  final int playCount;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onPlay,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 10, 8),
          child: Row(
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      meditation.imageAsset,
                      width: 68,
                      height: 68,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 68,
                        height: 68,
                        color: AppColors.softPink,
                        child: const Icon(
                          Icons.spa_rounded,
                          color: AppColors.magenta,
                        ),
                      ),
                    ),
                  ),
                  if (completed)
                    Positioned(
                      right: 4,
                      bottom: 4,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: const BoxDecoration(
                          color: AppColors.magenta,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            meditation.title,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1E2A3A),
                              height: 1.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.headphones_rounded,
                            size: 16,
                            color: Color(0xFF9CA3AF),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      meditation.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                    if (playCount > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        playCount == 1
                            ? 'Played once'
                            : 'Played $playCount times',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.magenta,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: const Color(0xFFFFE8F0),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onPlay,
                  child: const SizedBox(
                    width: 42,
                    height: 42,
                    child: Icon(
                      Icons.play_arrow_rounded,
                      color: AppColors.magenta,
                      size: 28,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Animated audio detail / session
// ═══════════════════════════════════════════════════════════════════════════

class _MeditationSessionScreen extends StatefulWidget {
  const _MeditationSessionScreen({required this.meditation});

  final _Meditation meditation;

  @override
  State<_MeditationSessionScreen> createState() =>
      _MeditationSessionScreenState();
}

class _MeditationSessionScreenState extends State<_MeditationSessionScreen>
    with TickerProviderStateMixin {
  AudioPlayer? _player;

  late final AnimationController _pulseCtrl;
  late final AnimationController _orbitCtrl;
  late final AnimationController _waveCtrl;
  late final AnimationController _fadeInCtrl;

  StreamSubscription<Duration>? _posSub;
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<Duration?>? _durSub;

  bool _loadingAudio = true;
  bool _audioFailed = false;
  bool _earnedCredit = false;
  bool _completed = false;
  bool _seeking = false;

  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  late final List<String> _cues;

  @override
  void initState() {
    super.initState();
    _cues = _buildCues(widget.meditation);
    _duration = Duration(minutes: widget.meditation.minutes);

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _orbitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    )..repeat();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _fadeInCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _initAudio();
    });
  }

  Future<void> _initAudio() async {
    try {
      final player = AudioPlayer();
      _player = player;
      final dur = await player.setAsset(widget.meditation.audioAsset);
      if (!mounted) return;
      setState(() {
        if (dur != null && dur.inMilliseconds > 0) _duration = dur;
        _loadingAudio = false;
        _audioFailed = false;
      });

      _posSub = player.positionStream.listen((pos) {
        if (!mounted || _seeking) return;
        setState(() => _position = pos);
      }, onError: (_) {});
      _durSub = player.durationStream.listen((dur) {
        if (!mounted || dur == null) return;
        setState(() => _duration = dur);
      }, onError: (_) {});
      _stateSub = player.playerStateStream.listen((state) {
        if (!mounted) return;
        if (state.playing) {
          if (!_pulseCtrl.isAnimating) _pulseCtrl.repeat(reverse: true);
          if (!_waveCtrl.isAnimating) _waveCtrl.repeat();
        } else {
          if (_pulseCtrl.isAnimating) {
            _pulseCtrl.stop();
            _pulseCtrl.value = 0;
          }
          if (_waveCtrl.isAnimating) _waveCtrl.stop();
        }
        if (state.processingState == ProcessingState.completed) {
          _onAudioCompleted();
        }
        setState(() {});
      }, onError: (_) {
        if (!mounted) return;
        setState(() {
          _loadingAudio = false;
          _audioFailed = true;
        });
      });
    } on MissingPluginException catch (_) {
      await _markAudioFailed();
    } catch (_) {
      await _markAudioFailed();
    }
  }

  Future<void> _markAudioFailed() async {
    try {
      await _player?.dispose();
    } catch (_) {}
    _player = null;
    if (!mounted) return;
    setState(() {
      _loadingAudio = false;
      _audioFailed = true;
    });
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _stateSub?.cancel();
    _durSub?.cancel();
    _pulseCtrl.dispose();
    _orbitCtrl.dispose();
    _waveCtrl.dispose();
    _fadeInCtrl.dispose();
    _player?.dispose();
    super.dispose();
  }

  List<String> _buildCues(_Meditation med) {
    return switch (med.id) {
      'calm_relax' => [
          'Find a comfortable seat. Soften your shoulders.',
          'Notice your breath without changing it.',
          'With each exhale, let the day settle a little more.',
          'Rest here in quiet — you are safe to pause.',
        ],
      'let_go_stress' => [
          'Place a hand on your heart or belly.',
          'Breathe in gently… and sigh the tension out.',
          'Name one worry, then set it aside for now.',
          'Feel your body soften — stress can wait.',
        ],
      'morning_gratitude' => [
          'Welcome this new day with a soft breath.',
          'Think of one thing you are grateful for.',
          'Offer yourself kindness for how far you’ve come.',
          'Carry this warmth into the hours ahead.',
        ],
      'deep_sleep' => [
          'Lie down and let your body grow heavy.',
          'Relax your jaw, your hands, your feet.',
          'Follow each breath a little slower.',
          'Drift… rest is healing.',
        ],
      _ => [
          'Settle in. Soften your gaze or close your eyes.',
          'Follow your breath, gently and without force.',
          'When thoughts arise, return to the breath.',
          'Rest here for a few quiet moments.',
        ],
    };
  }

  bool get _playing => _player?.playing ?? false;

  double get _progress {
    final total = _duration.inMilliseconds;
    if (total <= 0) return 0;
    return (_position.inMilliseconds / total).clamp(0.0, 1.0);
  }

  int get _cueIndex {
    if (_progress <= 0) return 0;
    final step = (_progress * _cues.length).floor();
    return step.clamp(0, _cues.length - 1);
  }

  String _fmt(Duration d) {
    final total = d.inSeconds.clamp(0, 24 * 3600);
    final m = total ~/ 60;
    final s = total % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  int get _minutesPlayed {
    final secs = _duration.inSeconds > 0
        ? _duration.inSeconds
        : widget.meditation.minutes * 60;
    return math.max(1, (secs / 60).ceil());
  }

  Future<void> _toggle() async {
    if (_loadingAudio) return;
    if (_completed) {
      await _restart();
      await _player?.play();
      return;
    }
    if (_audioFailed || _player == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Audio unavailable. Add the MP3 files to assets/audio and fully restart the app.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    HapticFeedback.selectionClick();
    final player = _player!;
    if (_playing) {
      await player.pause();
    } else {
      if (player.processingState == ProcessingState.completed) {
        await player.seek(Duration.zero);
      }
      await player.play();
    }
  }

  Future<void> _seekBy(Duration delta) async {
    if (_audioFailed || _loadingAudio || _player == null) return;
    final target = _position + delta;
    final clamped = Duration(
      milliseconds: target.inMilliseconds.clamp(0, _duration.inMilliseconds),
    );
    await _player!.seek(clamped);
  }

  Future<void> _restart() async {
    HapticFeedback.lightImpact();
    final player = _player;
    if (player != null) {
      try {
        await player.pause();
        await player.seek(Duration.zero);
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _completed = false;
      _position = Duration.zero;
    });
  }

  void _onAudioCompleted() {
    if (_completed) return;
    setState(() {
      _completed = true;
      _earnedCredit = true;
      _position = _duration;
    });
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Nice work — ${widget.meditation.title} complete.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  _SessionResult get _result => _SessionResult(
        completed: _earnedCredit,
        minutesPlayed: _minutesPlayed,
      );

  Future<void> _close() async {
    if (_playing) {
      final leave = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Leave session?'),
          content: const Text(
            'Audio will stop. Completions are saved when you finish the track.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Stay'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Leave'),
            ),
          ],
        ),
      );
      if (leave != true || !mounted) return;
    }
    try {
      await _player?.stop();
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context).pop(_result);
  }

  @override
  Widget build(BuildContext context) {
    final med = widget.meditation;
    final size = MediaQuery.sizeOf(context);

    return PopScope(
      canPop: !_playing,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _close();
      },
      child: Scaffold(
        body: AnimatedBuilder(
          animation: Listenable.merge([
            _pulseCtrl,
            _orbitCtrl,
            _waveCtrl,
            _fadeInCtrl,
          ]),
          builder: (context, _) {
            final pulse = _playing ? (0.55 + 0.45 * _pulseCtrl.value) : 0.35;
            return Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        const Color(0xFFFFF0F5),
                        Color.lerp(
                          const Color(0xFFFFD6E4),
                          const Color(0xFFE8D5F0),
                          _orbitCtrl.value,
                        )!,
                        const Color(0xFFF8C8D8),
                      ],
                    ),
                  ),
                ),
                ..._buildOrbs(size),
                SafeArea(
                  child: FadeTransition(
                    opacity: CurvedAnimation(
                      parent: _fadeInCtrl,
                      curve: Curves.easeOutCubic,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                      child: Column(
                        children: [
                          _SessionAppBar(
                            title: med.title,
                            onClose: _close,
                            onRestart: _restart,
                          ),
                          const SizedBox(height: 8),
                          Expanded(
                            child: Column(
                              children: [
                                const Spacer(flex: 1),
                                _BreathingArtwork(
                                  imageAsset: med.imageAsset,
                                  progress: _progress,
                                  pulse: pulse,
                                  orbit: _orbitCtrl.value,
                                  playing: _playing,
                                  wave: _waveCtrl.value,
                                ),
                                const SizedBox(height: 24),
                                Text(
                                  _completed
                                      ? 'Complete'
                                      : _fmt(
                                          (_duration - _position).isNegative
                                              ? Duration.zero
                                              : _duration - _position,
                                        ),
                                  style: const TextStyle(
                                    fontSize: 40,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.burgundy,
                                    letterSpacing: 1.2,
                                    height: 1,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _loadingAudio
                                      ? 'Loading audio…'
                                      : (_audioFailed
                                          ? 'Audio unavailable'
                                          : 'Guided audio · ${_fmt(_duration)}'),
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textMuted.withValues(
                                      alpha: 0.9,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 18),
                                _EqualizerBars(
                                  active: _playing,
                                  t: _waveCtrl.value,
                                ),
                                const SizedBox(height: 18),
                                _CueCard(
                                  text: _completed
                                      ? 'Well done. Carry this calm with you.'
                                      : _cues[_cueIndex],
                                  cueKey: _completed ? 'done' : '$_cueIndex',
                                ),
                                const Spacer(flex: 2),
                              ],
                            ),
                          ),
                          _PlayerPanel(
                            position: _position,
                            duration: _duration,
                            progress: _progress,
                            playing: _playing,
                            loading: _loadingAudio,
                            completed: _completed,
                            onToggle: _toggle,
                            onSeekStart: () => setState(() => _seeking = true),
                            onSeek: (v) {
                              final ms =
                                  (v * _duration.inMilliseconds).round();
                              setState(
                                () => _position = Duration(milliseconds: ms),
                              );
                            },
                            onSeekEnd: (v) async {
                              final player = _player;
                              if (player == null) {
                                if (mounted) {
                                  setState(() => _seeking = false);
                                }
                                return;
                              }
                              final ms =
                                  (v * _duration.inMilliseconds).round();
                              try {
                                await player.seek(Duration(milliseconds: ms));
                              } catch (_) {}
                              if (!mounted) return;
                              setState(() => _seeking = false);
                            },
                            onBack10: () =>
                                _seekBy(const Duration(seconds: -10)),
                            onFwd10: () =>
                                _seekBy(const Duration(seconds: 10)),
                          ),
                          if (_completed) ...[
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () =>
                                  Navigator.of(context).pop(_result),
                              child: const Text(
                                'Done',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.burgundy,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildOrbs(Size size) {
    final t = _orbitCtrl.value * math.pi * 2;
    return [
      Positioned(
        left: size.width * 0.08 + math.cos(t) * 18,
        top: size.height * 0.14 + math.sin(t) * 12,
        child: _GlowOrb(
          size: 120,
          color: AppColors.magenta.withValues(alpha: 0.14),
        ),
      ),
      Positioned(
        right: size.width * 0.02 + math.sin(t * 0.8) * 22,
        top: size.height * 0.28 + math.cos(t * 0.8) * 16,
        child: _GlowOrb(
          size: 90,
          color: const Color(0xFFB86BA8).withValues(alpha: 0.16),
        ),
      ),
      Positioned(
        left: size.width * 0.2 + math.sin(t * 1.1) * 14,
        bottom: size.height * 0.18 + math.cos(t * 1.1) * 10,
        child: _GlowOrb(
          size: 140,
          color: const Color(0xFFFFB4C8).withValues(alpha: 0.22),
        ),
      ),
    ];
  }

  // ignore: non_constant_identifier_names
  Widget _EqualizerBars({required bool active, required double t}) {
    return _equalizerBars(active: active, t: t);
  }

  Widget _equalizerBars({required bool active, required double t}) {
    const heights = [0.35, 0.7, 1.0, 0.55, 0.85, 0.45, 0.75];
    return SizedBox(
      height: 28,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < heights.length; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: 5,
              height: active
                  ? 8 +
                      20 *
                          heights[i] *
                          (0.45 +
                              0.55 *
                                  (0.5 +
                                      0.5 *
                                          math.sin(
                                            (t * math.pi * 2) + i * 0.9,
                                          )))
                  : 6,
              decoration: BoxDecoration(
                color: AppColors.magenta.withValues(
                  alpha: active ? 0.75 : 0.25,
                ),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

class _SessionAppBar extends StatelessWidget {
  const _SessionAppBar({
    required this.title,
    required this.onClose,
    required this.onRestart,
  });

  final String title;
  final VoidCallback onClose;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _GlassIconButton(icon: Icons.close_rounded, onTap: onClose),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
        ),
        _GlassIconButton(icon: Icons.replay_rounded, onTap: onRestart),
      ],
    );
  }
}

class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Material(
          color: Colors.white.withValues(alpha: 0.45),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 42,
              height: 42,
              child: Icon(icon, color: AppColors.textDark, size: 22),
            ),
          ),
        ),
      ),
    );
  }
}

class _BreathingArtwork extends StatelessWidget {
  const _BreathingArtwork({
    required this.imageAsset,
    required this.progress,
    required this.pulse,
    required this.orbit,
    required this.playing,
    required this.wave,
  });

  final String imageAsset;
  final double progress;
  final double pulse;
  final double orbit;
  final bool playing;
  final double wave;

  @override
  Widget build(BuildContext context) {
    const artSize = 220.0;
    final ringScale = playing ? (1.0 + 0.06 * pulse) : 1.0;

    return SizedBox(
      width: artSize + 56,
      height: artSize + 56,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.scale(
            scale: ringScale,
            child: Container(
              width: artSize + 48,
              height: artSize + 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.magenta.withValues(alpha: 0.12 * pulse),
                  width: 2,
                ),
              ),
            ),
          ),
          Transform.scale(
            scale: 0.92 + 0.08 * pulse,
            child: Container(
              width: artSize + 28,
              height: artSize + 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.magenta.withValues(alpha: 0.06 * pulse),
              ),
            ),
          ),
          SizedBox(
            width: artSize + 18,
            height: artSize + 18,
            child: CustomPaint(
              painter: _ProgressRingPainter(
                progress: progress,
                trackColor: Colors.white.withValues(alpha: 0.45),
                progressColor: AppColors.magenta,
              ),
            ),
          ),
          Transform.rotate(
            angle: playing ? orbit * math.pi * 2 * 0.015 : 0,
            child: Container(
              width: artSize,
              height: artSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.magenta.withValues(
                      alpha: playing ? 0.28 : 0.16,
                    ),
                    blurRadius: playing ? 30 : 16,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset(
                imageAsset,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: AppColors.blush,
                  child: const Icon(
                    Icons.spa_rounded,
                    size: 72,
                    color: AppColors.magenta,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  _ProgressRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;
    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final prog = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, track);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      prog,
    );
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.progressColor != progressColor;
}

class _CueCard extends StatelessWidget {
  const _CueCard({required this.text, required this.cueKey});

  final String text;
  final String cueKey;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 420),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.08),
            end: Offset.zero,
          ).animate(anim),
          child: child,
        ),
      ),
      child: ClipRRect(
        key: ValueKey(cueKey),
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.7)),
            ),
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15.5,
                height: 1.45,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayerPanel extends StatelessWidget {
  const _PlayerPanel({
    required this.position,
    required this.duration,
    required this.progress,
    required this.playing,
    required this.loading,
    required this.completed,
    required this.onToggle,
    required this.onSeekStart,
    required this.onSeek,
    required this.onSeekEnd,
    required this.onBack10,
    required this.onFwd10,
  });

  final Duration position;
  final Duration duration;
  final double progress;
  final bool playing;
  final bool loading;
  final bool completed;
  final VoidCallback onToggle;
  final VoidCallback onSeekStart;
  final ValueChanged<double> onSeek;
  final ValueChanged<double> onSeekEnd;
  final VoidCallback onBack10;
  final VoidCallback onFwd10;

  String _fmt(Duration d) {
    final total = d.inSeconds.clamp(0, 24 * 3600);
    final m = total ~/ 60;
    final s = total % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.62),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withValues(alpha: 0.75)),
            boxShadow: [
              BoxShadow(
                color: AppColors.magenta.withValues(alpha: 0.1),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            children: [
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 4,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 7,
                  ),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 14,
                  ),
                  activeTrackColor: AppColors.magenta,
                  inactiveTrackColor: AppColors.mistPink,
                  thumbColor: AppColors.magenta,
                  overlayColor: AppColors.magenta.withValues(alpha: 0.15),
                ),
                child: Slider(
                  value: progress.clamp(0.0, 1.0),
                  onChangeStart: (_) => onSeekStart(),
                  onChanged: onSeek,
                  onChangeEnd: onSeekEnd,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  children: [
                    Text(
                      _fmt(position),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      _fmt(duration),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _ControlButton(
                    icon: Icons.replay_10_rounded,
                    onTap: onBack10,
                    size: 48,
                  ),
                  const SizedBox(width: 18),
                  Material(
                    color: AppColors.magenta,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: loading ? null : onToggle,
                      child: SizedBox(
                        width: 72,
                        height: 72,
                        child: loading
                            ? const Padding(
                                padding: EdgeInsets.all(22),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                completed
                                    ? Icons.replay_rounded
                                    : (playing
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded),
                                color: Colors.white,
                                size: 36,
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  _ControlButton(
                    icon: Icons.forward_10_rounded,
                    onTap: onFwd10,
                    size: 48,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  const _ControlButton({
    required this.icon,
    required this.onTap,
    required this.size,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.7),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, color: AppColors.burgundy, size: 26),
        ),
      ),
    );
  }
}
