import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';

const _kBg = Color(0xFFFFF5F7);
const _kBorder = Color(0xFFF0D5DE);
const _kText = Color(0xFF2C2430);
const _kMuted = Color(0xFF8A7A84);
const _kMagenta = Color(0xFFC24D7F);
const _kSearch = 'assets/images/guide_icon_search.png';
const _kClock = 'assets/images/guide_icon_clock.png';
const _kBookmark = 'assets/images/guide_icon_bookmark.png';
const _kBookmarkOn = 'assets/images/guide_icon_bookmark_filled.png';

class _GuideSection {
  const _GuideSection({required this.title, required this.body});

  final String title;
  final String body;
}

class _CareGuide {
  const _CareGuide({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.minutes,
    required this.image,
    required this.hero,
    required this.sections,
  });

  final String id;
  final String title;
  final String subtitle;
  final int minutes;
  final String image;
  final String hero;
  final List<_GuideSection> sections;
}

List<_CareGuide> _guidesFor(String babyName) {
  final name = babyName.trim().isEmpty ? 'your baby' : babyName.trim();
  return [
    _CareGuide(
      id: 'crying',
      title: 'Understanding baby crying',
      subtitle: 'Common reasons babies cry and simple ways to respond.',
      minutes: 5,
      image: 'assets/images/guide_crying.jpg',
      hero: 'assets/images/guide_crying_detail.jpg',
      sections: [
        const _GuideSection(
          title: 'Understanding your baby',
          body:
              'Crying is a normal and healthy way for babies to communicate. It can have different causes, such as hunger, tiredness, a need for comfort, a wet or soiled diaper, feeling too hot or cold, or simply needing closeness.',
        ),
        const _GuideSection(
          title: 'Observing patterns',
          body:
              'Over time, you may notice patterns in when and why your baby cries, such as at certain times of day or in specific situations. Keeping a few simple notes, such as when the crying happens, how long it lasts, and what helps, can make it easier to understand your baby’s needs.',
        ),
        const _GuideSection(
          title: 'When to get help',
          body:
              'Most crying is part of normal development, but it’s a good idea to seek professional advice if the crying feels unusual for your baby, doesn’t improve with usual comfort measures, or is accompanied by other changes that concern you. Your notes can also help explain what you’ve observed to a healthcare professional.',
        ),
      ],
    ),
    _CareGuide(
      id: 'bathing',
      title: 'Baby bathing basics',
      subtitle:
          'A gentle, step-by-step guide to keeping bath time safe and calm.',
      minutes: 4,
      image: 'assets/images/guide_bath.jpg',
      hero: 'assets/images/guide_bath_detail.jpg',
      sections: [
        _GuideSection(
          title: 'Getting ready',
          body:
              'Gather a towel, clean clothes, and a mild cleanser before you start, so $name is never left alone near water. Use a warm room and lukewarm water.',
        ),
        const _GuideSection(
          title: 'During the bath',
          body:
              'Support the head and neck the whole time. Keep the bath short, wash the face and skin folds gently, and rinse well. A sponge bath is fine until the cord stump has healed.',
        ),
        const _GuideSection(
          title: 'After the bath',
          body:
              'Pat the skin dry, especially in the neck, underarms, and diaper area. Dress promptly so your baby stays warm.',
        ),
      ],
    ),
    _CareGuide(
      id: 'feeding',
      title: 'Feeding your baby',
      subtitle:
          'Feeding options, practical tips, and what to expect as your baby grows.',
      minutes: 6,
      image: 'assets/images/guide_feeding.jpg',
      hero: 'assets/images/guide_feeding.jpg',
      sections: [
        _GuideSection(
          title: 'Hunger cues',
          body:
              'Early cues include rooting, lip smacking, and bringing hands to the mouth. Feeding $name before crying becomes intense is often easier for both of you.',
        ),
        const _GuideSection(
          title: 'During a feed',
          body:
              'Hold your baby close, keep the head a little higher than the tummy, and pause to burp. Follow your baby’s pace rather than a fixed clock.',
        ),
        const _GuideSection(
          title: 'What to watch',
          body:
              'Wet diapers, steady weight checks, and your baby settling after feeds are useful signs. Ask your clinic if feeding feels painful, your baby is hard to wake for feeds, or you are worried about intake.',
        ),
      ],
    ),
    _CareGuide(
      id: 'sleep',
      title: 'Baby sleep basics',
      subtitle:
          'Simple, evidence-informed ways to support better sleep for your baby.',
      minutes: 5,
      image: 'assets/images/guide_sleep.jpg',
      hero: 'assets/images/guide_sleep.jpg',
      sections: [
        _GuideSection(
          title: 'A safe sleep space',
          body:
              'Place $name on their back on a firm, flat surface. Keep the sleep space clear of pillows, loose blankets, and soft toys.',
        ),
        const _GuideSection(
          title: 'A calm routine',
          body:
              'A short wind-down helps: dim lights, a quiet voice, and the same few steps each night. Daytime light and regular feeds also support a steadier night rhythm.',
        ),
        const _GuideSection(
          title: 'Night waking',
          body:
              'Newborns wake often to feed. Respond calmly, keep lights low, and settle your baby back to sleep after the feed.',
        ),
      ],
    ),
    _CareGuide(
      id: 'diaper',
      title: 'Diaper care',
      subtitle: 'How to keep your baby comfortable, clean, and protected.',
      minutes: 4,
      image: 'assets/images/guide_diaper.jpg',
      hero: 'assets/images/guide_diaper.jpg',
      sections: [
        _GuideSection(
          title: 'Changing basics',
          body:
              'Change $name when the diaper is wet or soiled. Clean from front to back, then dry the skin before putting on a clean diaper.',
        ),
        const _GuideSection(
          title: 'Protecting the skin',
          body:
              'Give a little air time when you can. If the skin looks red, change more often and use a thin layer of barrier cream if your clinic recommends it.',
        ),
        const _GuideSection(
          title: 'When to ask for help',
          body:
              'Contact your clinic if a rash spreads, blisters, bleeds, or your baby seems uncomfortable and the usual care is not helping.',
        ),
      ],
    ),
  ];
}

class NewMotherCareGuidesScreen extends StatefulWidget {
  const NewMotherCareGuidesScreen({super.key, this.babyName = 'Baby'});

  final String babyName;

  @override
  State<NewMotherCareGuidesScreen> createState() =>
      _NewMotherCareGuidesScreenState();
}

class _NewMotherCareGuidesScreenState extends State<NewMotherCareGuidesScreen> {
  static const _journeyId = 'new_mother';
  static const _toolType = 'baby_care_guides';

  final _searchCtrl = TextEditingController();
  String _query = '';
  Set<String> _savedIds = {};

  late final List<_CareGuide> _guides = _guidesFor(widget.babyName);

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSaved() async {
    try {
      final items = await UserRepository.instance.getProfileToolItems(
        journeyId: _journeyId,
        toolType: _toolType,
      );
      if (!mounted) return;
      setState(() {
        _savedIds = {
          for (final item in items)
            if ((item['id']?.toString() ?? '').isNotEmpty)
              item['id'].toString(),
        };
      });
    } catch (_) {}
  }

  Future<void> _toggleSaved(_CareGuide guide) async {
    final next = Set<String>.from(_savedIds);
    if (next.contains(guide.id)) {
      next.remove(guide.id);
    } else {
      next.add(guide.id);
    }
    setState(() => _savedIds = next);
    try {
      await UserRepository.instance.saveProfileToolItems(
        journeyId: _journeyId,
        toolType: _toolType,
        items: [
          for (final item in _guides)
            if (next.contains(item.id))
              {
                'id': item.id,
                'title': item.title,
                'subtitle': item.subtitle,
                'enabled': true,
              },
        ],
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  List<_CareGuide> get _filtered {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _guides;
    return _guides
        .where(
          (g) =>
              g.title.toLowerCase().contains(q) ||
              g.subtitle.toLowerCase().contains(q),
        )
        .toList();
  }

  Future<void> _openGuide(_CareGuide guide) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _GuideDetailsScreen(
          guide: guide,
          babyName: widget.babyName,
          saved: _savedIds.contains(guide.id),
          onToggleSaved: () => _toggleSaved(guide),
        ),
      ),
    );
    await _loadSaved();
  }

  Future<void> _openSaved() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _SavedGuidesScreen(
          guides: _guides,
          loadSavedIds: () async {
            await _loadSaved();
            return _savedIds;
          },
          onToggleSaved: _toggleSaved,
          onOpen: _openGuide,
        ),
      ),
    );
    await _loadSaved();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            _GuideHeader(
              title: 'Care Guides',
              trailing: IconButton(
                tooltip: 'Saved guides',
                onPressed: _openSaved,
                icon: Image.asset(_kBookmark, width: 22, height: 22),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  _SearchField(
                    controller: _searchCtrl,
                    hint: 'Search articles',
                    onChanged: (v) => setState(() => _query = v),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'All articles',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: _kText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Text(
                        'No articles match that search.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: _kMuted,
                        ),
                      ),
                    )
                  else
                    for (final guide in items) ...[
                      _GuideCard(
                        guide: guide,
                        saved: _savedIds.contains(guide.id),
                        onTap: () => _openGuide(guide),
                        onBookmark: () => _toggleSaved(guide),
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

class _GuideHeader extends StatelessWidget {
  const _GuideHeader({required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
      child: SizedBox(
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: _kText,
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 18,
                  color: _kText,
                ),
              ),
            ),
            if (trailing != null)
              Align(alignment: Alignment.centerRight, child: trailing),
          ],
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF6EEF1),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Image.asset(_kSearch, width: 18, height: 18),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                border: InputBorder.none,
                isDense: true,
                hintText: hint,
                hintStyle: const TextStyle(
                  color: _kMuted,
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
              ),
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: _kText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  const _GuideCard({
    required this.guide,
    required this.saved,
    required this.onTap,
    required this.onBookmark,
  });

  final _CareGuide guide;
  final bool saved;
  final VoidCallback onTap;
  final VoidCallback onBookmark;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  guide.image,
                  width: 72,
                  height: 72,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      guide.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _kText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      guide.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.3,
                        fontWeight: FontWeight.w500,
                        color: _kMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Image.asset(_kClock, width: 14, height: 14),
                        const SizedBox(width: 4),
                        Text(
                          '${guide.minutes} min read',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _kMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onBookmark,
                visualDensity: VisualDensity.compact,
                icon: Image.asset(
                  saved ? _kBookmarkOn : _kBookmark,
                  width: 20,
                  height: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideDetailsScreen extends StatefulWidget {
  const _GuideDetailsScreen({
    required this.guide,
    required this.babyName,
    required this.saved,
    required this.onToggleSaved,
  });

  final _CareGuide guide;
  final String babyName;
  final bool saved;
  final Future<void> Function() onToggleSaved;

  @override
  State<_GuideDetailsScreen> createState() => _GuideDetailsScreenState();
}

class _GuideDetailsScreenState extends State<_GuideDetailsScreen> {
  late bool _saved = widget.saved;

  Future<void> _toggle() async {
    setState(() => _saved = !_saved);
    await widget.onToggleSaved();
  }

  @override
  Widget build(BuildContext context) {
    final guide = widget.guide;
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            _GuideHeader(
              title: 'Guide details',
              trailing: IconButton(
                onPressed: _toggle,
                icon: Image.asset(
                  _saved ? _kBookmarkOn : _kBookmark,
                  width: 22,
                  height: 22,
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: _kBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.asset(
                            guide.hero,
                            height: 168,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          guide.title,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: _kText,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Image.asset(_kClock, width: 16, height: 16),
                            const SizedBox(width: 6),
                            Text(
                              '${guide.minutes} min read',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _kMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        for (final section in guide.sections) ...[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 4,
                                height: 18,
                                margin: const EdgeInsets.only(top: 3, right: 8),
                                decoration: BoxDecoration(
                                  color: _kMagenta,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  section.title,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: _kText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            section.body,
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.45,
                              fontWeight: FontWeight.w500,
                              color: _kText,
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        InkWell(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    _GuideHelpScreen(babyName: widget.babyName),
                              ),
                            );
                          },
                          child: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'When to contact a healthcare professional',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: _kMagenta,
                                      decoration: TextDecoration.underline,
                                      decorationColor: _kMagenta,
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: _kMagenta,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: _kBorder),
                          ),
                          child: const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Sources & review',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: _kText,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Review required before publication',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: _kMuted,
                                ),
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
          ],
        ),
      ),
    );
  }
}

class _SavedGuidesScreen extends StatefulWidget {
  const _SavedGuidesScreen({
    required this.guides,
    required this.loadSavedIds,
    required this.onToggleSaved,
    required this.onOpen,
  });

  final List<_CareGuide> guides;
  final Future<Set<String>> Function() loadSavedIds;
  final Future<void> Function(_CareGuide guide) onToggleSaved;
  final Future<void> Function(_CareGuide guide) onOpen;

  @override
  State<_SavedGuidesScreen> createState() => _SavedGuidesScreenState();
}

class _SavedGuidesScreenState extends State<_SavedGuidesScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  Set<String> _savedIds = {};

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final ids = await widget.loadSavedIds();
    if (!mounted) return;
    setState(() => _savedIds = Set<String>.from(ids));
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<_CareGuide> get _items {
    final q = _query.trim().toLowerCase();
    return widget.guides.where((g) {
      if (!_savedIds.contains(g.id)) return false;
      if (q.isEmpty) return true;
      return g.title.toLowerCase().contains(q) ||
          g.subtitle.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            const _GuideHeader(title: 'Saved Guides'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  _SearchField(
                    controller: _searchCtrl,
                    hint: 'Search saved articles',
                    onChanged: (v) => setState(() => _query = v),
                  ),
                  const SizedBox(height: 16),
                  if (items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Text(
                        'No saved guides yet.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: _kMuted,
                        ),
                      ),
                    )
                  else
                    for (final guide in items) ...[
                      _GuideCard(
                        guide: guide,
                        saved: true,
                        onTap: () async {
                          await widget.onOpen(guide);
                          await _refresh();
                        },
                        onBookmark: () async {
                          await widget.onToggleSaved(guide);
                          await _refresh();
                        },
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

class _GuideHelpScreen extends StatelessWidget {
  const _GuideHelpScreen({required this.babyName});

  final String babyName;

  @override
  Widget build(BuildContext context) {
    final name = babyName.trim().isEmpty ? 'your baby' : babyName.trim();
    final signs = [
      'Fever in a baby under 3 months',
      'Difficulty breathing, or lips that look bluish',
      'Hard to wake, or unusually floppy',
      'Fewer wet diapers or signs of dehydration',
      'Crying that feels unusual and does not settle with usual comfort',
    ];
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            const _GuideHeader(title: 'When to get help'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  Text(
                    'If you are worried about $name, trust your instincts and contact a healthcare professional. These signs need prompt attention:',
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                      color: _kText,
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (final sign in signs) ...[
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _kBorder),
                      ),
                      child: Text(
                        sign,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _kText,
                        ),
                      ),
                    ),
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
