import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

/// Journal hub — soft pink theme, Firebase-backed entries.
class NewMotherJournalScreen extends StatefulWidget {
  const NewMotherJournalScreen({
    super.key,
    this.journeyId = 'new_mother',
  });

  final String journeyId;

  @override
  State<NewMotherJournalScreen> createState() => _NewMotherJournalScreenState();
}

enum _JournalKind { freeWrite, gratitude, mood, goals }

class _JournalEntry {
  const _JournalEntry({
    required this.id,
    required this.text,
    required this.createdAt,
    required this.kind,
  });

  final String id;
  final String text;
  final DateTime createdAt;
  final _JournalKind kind;

  Map<String, dynamic> toMap() => {
        'id': id,
        'text': text,
        'createdAtMs': createdAt.millisecondsSinceEpoch,
        'kind': kind.name,
      };

  factory _JournalEntry.fromMap(Map<String, dynamic> json) {
    final ms = (json['createdAtMs'] as num?)?.toInt();
    final createdAt = ms != null
        ? DateTime.fromMillisecondsSinceEpoch(ms)
        : (DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
            DateTime.now());
    return _JournalEntry(
      id: json['id']?.toString() ?? '',
      text: json['text']?.toString() ?? '',
      createdAt: createdAt,
      kind: _JournalKind.values.firstWhere(
        (k) => k.name == json['kind']?.toString(),
        orElse: () => _JournalKind.freeWrite,
      ),
    );
  }
}

class _NewMotherJournalScreenState extends State<NewMotherJournalScreen> {
  String get _journeyId => widget.journeyId;

  bool get _isMiscarriage => _journeyId == 'miscarriage_support';

  static const _bg = AppColors.softPink;
  static const _ink = AppColors.textDark;
  static const _muted = AppColors.textMuted;
  static const _heroCardBg = Color(0xFFFCEBEF);
  static const _heroTitle = AppColors.burgundy;
  static const _encourageBg = Color(0xFFFFF0F5);

  bool _loading = true;
  bool _bookmarked = false;
  List<_JournalEntry> _entries = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final repo = UserRepository.instance;
      final results = await Future.wait([
        repo.getJournalEntries(journeyId: _journeyId),
        repo.getJournalSettings(journeyId: _journeyId),
      ]);
      if (!mounted) return;
      final raw = results[0] as List<Map<String, dynamic>>;
      final settings = results[1] as Map<String, dynamic>;
      setState(() {
        _entries = [for (final m in raw) _JournalEntry.fromMap(m)];
        _bookmarked = settings['bookmarked'] == true;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _toggleBookmark() async {
    final next = !_bookmarked;
    setState(() => _bookmarked = next);
    try {
      await UserRepository.instance.saveJournalSettings(
        journeyId: _journeyId,
        patch: {'bookmarked': next},
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _bookmarked = !next);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _openWrite({_JournalKind kind = _JournalKind.freeWrite}) async {
    final draft = await showModalBottomSheet<_JournalEntry>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => _WriteSheet(kind: kind),
    );
    if (draft == null || !mounted) return;
    try {
      final saved = await UserRepository.instance.saveJournalEntry(
        journeyId: _journeyId,
        entry: draft.toMap(),
      );
      if (!mounted) return;
      final mapped = _JournalEntry.fromMap(saved);
      setState(() {
        _entries = [
          mapped,
          ..._entries.where((e) => e.id != mapped.id),
        ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Entry saved'),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<_JournalEntry?> _editEntry(_JournalEntry entry) async {
    final draft = await showModalBottomSheet<_JournalEntry>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => _WriteSheet(kind: entry.kind, initial: entry),
    );
    if (draft == null || !mounted) return null;
    try {
      final saved = await UserRepository.instance.saveJournalEntry(
        journeyId: _journeyId,
        entry: draft.toMap(),
      );
      if (!mounted) return null;
      final mapped = _JournalEntry.fromMap(saved);
      setState(() {
        _entries = [
          for (final e in _entries)
            if (e.id == mapped.id) mapped else e,
        ];
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Entry updated'),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
      return mapped;
    } catch (e) {
      if (!mounted) return null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
      return null;
    }
  }

  Future<bool> _deleteEntry(_JournalEntry entry) async {
    try {
      await UserRepository.instance.deleteJournalEntry(
        journeyId: _journeyId,
        entryId: entry.id,
      );
      if (!mounted) return false;
      setState(() {
        _entries = _entries.where((e) => e.id != entry.id).toList();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Entry deleted'),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
      return true;
    } catch (e) {
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
      return false;
    }
  }

  Future<bool> _confirmDelete(_JournalEntry entry) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete entry?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFE45A7A),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return false;
    return _deleteEntry(entry);
  }

  Future<({bool deleted, _JournalEntry? updated})> _openEntry(
    _JournalEntry entry,
  ) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _formatDate(entry.createdAt),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                entry.text,
                style: const TextStyle(
                  fontSize: 15.5,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, 'delete'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFE45A7A),
                        side: const BorderSide(color: Color(0xFFE45A7A)),
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: const Text(
                        'Delete',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, 'edit'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.magenta,
                        side: const BorderSide(color: AppColors.magenta),
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: const Text(
                        'Edit',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, 'close'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.magenta,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: const Text(
                        'Close',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
    if (action == 'delete') {
      final ok = await _confirmDelete(entry);
      return (deleted: ok, updated: null);
    }
    if (action == 'edit') {
      final updated = await _editEntry(entry);
      return (deleted: false, updated: updated);
    }
    return (deleted: false, updated: null);
  }

  void _viewAll() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _AllEntriesScreen(
          entries: _entries,
          onOpen: _openEntry,
          onEdit: _editEntry,
          onDelete: _confirmDelete,
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(dt.year, dt.month, dt.day);
    const months = [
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
    final time =
        '${dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour)}:${dt.minute.toString().padLeft(2, '0')} ${dt.hour >= 12 ? 'PM' : 'AM'}';
    if (day == today) return 'Today, ${dt.day} ${months[dt.month - 1]} · $time';
    if (day == today.subtract(const Duration(days: 1))) {
      return 'Yesterday, ${dt.day} ${months[dt.month - 1]} · $time';
    }
    return '${dt.day} ${months[dt.month - 1]} ${dt.year} · $time';
  }

  @override
  Widget build(BuildContext context) {
    final recent = _entries.take(3).toList();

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
                            'Journal',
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
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                        children: [
                          _HeroCard(
                            cardBg: _heroCardBg,
                            titleColor: _heroTitle,
                            muted: _muted,
                            title: _isMiscarriage
                                ? 'Write. Release.\nBe held.'
                                : 'Write. Reflect.\nHeal. Grow.',
                            subtitle: _isMiscarriage
                                ? 'Your journal is a private place for grief, hope, anger, and everything in between.'
                                : 'Your journal is a safe space to express your thoughts and feelings.',
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Expanded(
                                child: _QuickAction(
                                  icon: Icons.edit_rounded,
                                  label: 'Write',
                                  bg: const Color(0xFFFFE8F0),
                                  fg: AppColors.magenta,
                                  onTap: () => _openWrite(),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _QuickAction(
                                  icon: Icons.favorite_rounded,
                                  label: 'Gratitude',
                                  bg: const Color(0xFFFFF0E6),
                                  fg: const Color(0xFFE07A4A),
                                  onTap: () =>
                                      _openWrite(kind: _JournalKind.gratitude),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _QuickAction(
                                  icon: Icons.sentiment_satisfied_alt_rounded,
                                  label: 'Mood',
                                  bg: const Color(0xFFE8F2FB),
                                  fg: const Color(0xFF5B8FB8),
                                  onTap: () =>
                                      _openWrite(kind: _JournalKind.mood),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _QuickAction(
                                  icon: Icons.track_changes_rounded,
                                  label: 'Goals',
                                  bg: const Color(0xFFF0E8F8),
                                  fg: const Color(0xFF8B6BA8),
                                  onTap: () =>
                                      _openWrite(kind: _JournalKind.goals),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Recent Entries',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: _ink,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: _entries.isEmpty ? null : _viewAll,
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.magenta,
                                  padding: EdgeInsets.zero,
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: const Text(
                                  'View All',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (recent.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.9),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: AppColors.ringPink),
                              ),
                              child: const Text(
                                'No entries yet. Tap Write to begin.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            )
                          else
                            for (final e in recent) ...[
                              _EntryCard(
                                entry: e,
                                dateLabel: _formatDate(e.createdAt),
                                onTap: () => _openEntry(e),
                                onEdit: () => _editEntry(e),
                                onDelete: () => _confirmDelete(e),
                              ),
                              const SizedBox(height: 10),
                            ],
                          const SizedBox(height: 8),
                          const _EncourageCard(bg: _encourageBg),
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
  const _HeroCard({
    required this.cardBg,
    required this.titleColor,
    required this.muted,
    this.title = 'Write. Reflect.\nHeal. Grow.',
    this.subtitle =
        'Your journal is a safe space to express your thoughts and feelings.',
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
        border: Border.all(color: AppColors.ringPink.withValues(alpha: 0.65)),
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
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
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
                  'assets/images/nm_journal_hero.png',
                  fit: BoxFit.contain,
                  alignment: Alignment.centerRight,
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (_, __, ___) => const Center(
                    child: Icon(
                      Icons.menu_book_rounded,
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

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.ringPink.withValues(alpha: 0.5),
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: fg, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({
    required this.entry,
    required this.dateLabel,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final _JournalEntry entry;
  final String dateLabel;
  final VoidCallback onTap;
  final Future<_JournalEntry?> Function() onEdit;
  final Future<bool> Function() onDelete;

  IconData get _thumbIcon => switch (entry.kind) {
        _JournalKind.gratitude => Icons.favorite_rounded,
        _JournalKind.mood => Icons.sentiment_satisfied_alt_rounded,
        _JournalKind.goals => Icons.track_changes_rounded,
        _JournalKind.freeWrite => Icons.eco_rounded,
      };

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey('journal_${entry.id}'),
      direction: DismissDirection.horizontal,
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          await onEdit();
          return false;
        }
        return onDelete();
      },
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        decoration: BoxDecoration(
          color: const Color(0xFF5B8FB8),
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Row(
          children: [
            Icon(Icons.edit_rounded, color: Colors.white),
            SizedBox(width: 8),
            Text(
              'Edit',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: const Color(0xFFE45A7A),
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              'Delete',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(width: 8),
            Icon(Icons.delete_outline_rounded, color: Colors.white),
          ],
        ),
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColors.ringPink.withValues(alpha: 0.55),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.softPink,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(_thumbIcon, color: AppColors.magenta, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dateLabel,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        entry.text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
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

class _EncourageCard extends StatelessWidget {
  const _EncourageCard({required this.bg});

  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 14, 18),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.ringPink.withValues(alpha: 0.55)),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      "You're doing great!",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.burgundy,
                      ),
                    ),
                    SizedBox(width: 6),
                    Icon(
                      Icons.favorite_rounded,
                      size: 16,
                      color: AppColors.magenta,
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Text(
                  'Writing your thoughts can help you feel lighter and more in control.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.local_florist_rounded,
            size: 48,
            color: AppColors.magenta.withValues(alpha: 0.28),
          ),
        ],
      ),
    );
  }
}

class _WriteSheet extends StatefulWidget {
  const _WriteSheet({
    required this.kind,
    this.initial,
  });

  final _JournalKind kind;
  final _JournalEntry? initial;

  @override
  State<_WriteSheet> createState() => _WriteSheetState();
}

class _WriteSheetState extends State<_WriteSheet> {
  late final TextEditingController _ctrl;
  late final String _title;
  late final String _hint;
  late final bool _isEdit;

  @override
  void initState() {
    super.initState();
    _isEdit = widget.initial != null;
    _ctrl = TextEditingController(text: widget.initial?.text ?? '');
    switch (widget.kind) {
      case _JournalKind.gratitude:
        _title = _isEdit ? 'Edit Gratitude' : 'Gratitude';
        _hint = 'What are you grateful for today?';
      case _JournalKind.mood:
        _title = _isEdit ? 'Edit Mood' : 'Mood';
        _hint = 'How are you feeling right now?';
      case _JournalKind.goals:
        _title = _isEdit ? 'Edit Goals' : 'Goals';
        _hint = 'What intention or goal will you hold gently?';
      case _JournalKind.freeWrite:
        _title = _isEdit ? 'Edit Entry' : 'Write';
        _hint = 'Write freely — there is no right or wrong here.';
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _save() {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    final existing = widget.initial;
    Navigator.pop(
      context,
      _JournalEntry(
        id: existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        text: text,
        createdAt: existing?.createdAt ?? DateTime.now(),
        kind: widget.kind,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Your words sync privately to your account.',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _ctrl,
              maxLines: 6,
              autofocus: true,
              decoration: InputDecoration(
                hintText: _hint,
                filled: true,
                fillColor: AppColors.softPink,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.magenta,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: Text(
                  _isEdit ? 'Update entry' : 'Save entry',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AllEntriesScreen extends StatefulWidget {
  const _AllEntriesScreen({
    required this.entries,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  final List<_JournalEntry> entries;
  final Future<({bool deleted, _JournalEntry? updated})> Function(_JournalEntry)
      onOpen;
  final Future<_JournalEntry?> Function(_JournalEntry) onEdit;
  final Future<bool> Function(_JournalEntry) onDelete;

  @override
  State<_AllEntriesScreen> createState() => _AllEntriesScreenState();
}

class _AllEntriesScreenState extends State<_AllEntriesScreen> {
  late List<_JournalEntry> _entries;

  @override
  void initState() {
    super.initState();
    _entries = List<_JournalEntry>.of(widget.entries);
  }

  String _formatDate(DateTime dt) {
    const months = [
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
    final time =
        '${dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour)}:${dt.minute.toString().padLeft(2, '0')} ${dt.hour >= 12 ? 'PM' : 'AM'}';
    return '${dt.day} ${months[dt.month - 1]} ${dt.year} · $time';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      appBar: AppBar(
        backgroundColor: AppColors.softPink,
        elevation: 0,
        foregroundColor: AppColors.textDark,
        title: const Text(
          'All Entries',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        centerTitle: true,
      ),
      body: _entries.isEmpty
          ? const Center(
              child: Text(
                'No entries yet.',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              itemCount: _entries.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final e = _entries[i];
                return _EntryCard(
                  entry: e,
                  dateLabel: _formatDate(e.createdAt),
                  onTap: () async {
                    final result = await widget.onOpen(e);
                    if (!mounted) return;
                    if (result.deleted) {
                      setState(() {
                        _entries =
                            _entries.where((x) => x.id != e.id).toList();
                      });
                    } else if (result.updated != null) {
                      final updated = result.updated!;
                      setState(() {
                        _entries = [
                          for (final x in _entries)
                            if (x.id == updated.id) updated else x,
                        ];
                      });
                    }
                  },
                  onEdit: () async {
                    final updated = await widget.onEdit(e);
                    if (!mounted || updated == null) return null;
                    setState(() {
                      _entries = [
                        for (final x in _entries)
                          if (x.id == updated.id) updated else x,
                      ];
                    });
                    return updated;
                  },
                  onDelete: () async {
                    final ok = await widget.onDelete(e);
                    if (!mounted || !ok) return false;
                    setState(() {
                      _entries = _entries.where((x) => x.id != e.id).toList();
                    });
                    return true;
                  },
                );
              },
            ),
    );
  }
}
