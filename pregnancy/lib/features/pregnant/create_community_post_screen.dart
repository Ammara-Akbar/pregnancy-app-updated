import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

enum CreatePostType { question, tip, experience }

/// Shared community create-post UI for pregnancy + new mother (and others).
class CreateCommunityPostScreen extends StatefulWidget {
  const CreateCommunityPostScreen({
    super.key,
    this.journeyType = 'pregnant',
    this.journeyId,
    this.groupNames = const [],
    this.groupIdsByName = const {},
    this.initialGroup,
  });

  final String journeyType;
  final String? journeyId;
  final List<String> groupNames;
  final Map<String, String> groupIdsByName;
  final String? initialGroup;

  @override
  State<CreateCommunityPostScreen> createState() =>
      _CreateCommunityPostScreenState();
}

class _CreateCommunityPostScreenState extends State<CreateCommunityPostScreen> {
  late final bool _isNewMother = widget.journeyType == 'new_mother';

  late final List<String> _sampleImages = _isNewMother
      ? const [
          'assets/images/new_mother_baby_sleep.png',
          'assets/images/new_mother_home_hero_mama.png',
          'assets/images/new_mother_tool_feeding.png',
          'assets/images/new_mother_recovery_physical.png',
        ]
      : const [
          'assets/images/pregnant_group_support.png',
          'assets/images/pregnant_group_first_time.png',
          'assets/images/pregnant_group_third_tri.png',
          'assets/images/pregnant_group_birth_prep.png',
        ];

  late final String _fallbackGroup = _isNewMother
      ? 'Newborn Care (0–3m)'
      : 'Pregnancy Support';

  CreatePostType _type = CreatePostType.question;
  final TextEditingController _body = TextEditingController();
  late String _postTo;
  final List<String> _media = <String>[];
  bool _posting = false;

  String get _journeyId =>
      widget.journeyId ??
      (_isNewMother ? 'new_mother' : 'pregnant');

  String get _hintText => _isNewMother
      ? 'Share a feeding tip, sleep question, or postpartum win…'
      : 'Ask a question, share a tip, or write about your week…';

  @override
  void initState() {
    super.initState();
    final options = _groupOptions;
    final preferred = widget.initialGroup?.trim();
    if (preferred != null &&
        preferred.isNotEmpty &&
        options.contains(preferred)) {
      _postTo = preferred;
    } else if (options.contains(_fallbackGroup)) {
      _postTo = _fallbackGroup;
    } else {
      _postTo = options.first;
    }
  }

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  List<String> get _groupOptions {
    final unique = <String>{};
    final out = <String>[];
    void add(String raw) {
      final t = raw.trim();
      if (t.isEmpty || unique.contains(t)) return;
      unique.add(t);
      out.add(t);
    }

    add(_fallbackGroup);
    for (final g in widget.groupNames) {
      add(g);
    }
    if (out.isEmpty) add(_fallbackGroup);
    return out;
  }

  void _addMedia() {
    if (_media.length >= 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You can add up to 4 photos'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final next = _sampleImages[_media.length % _sampleImages.length];
    setState(() => _media.add(next));
  }

  void _removeMedia(int index) {
    setState(() => _media.removeAt(index));
  }

  Future<void> _post() async {
    if (_posting) return;
    final text = _body.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Write something before posting'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    setState(() => _posting = true);
    try {
      final postType = switch (_type) {
        CreatePostType.tip => 'tip',
        CreatePostType.experience => 'experience',
        CreatePostType.question => 'question',
      };
      await UserRepository.instance.createCommunityPost(
        journeyId: _journeyId,
        journeyType: widget.journeyType,
        body: text,
        postType: postType,
        groupTitle: _postTo,
        groupId: widget.groupIdsByName[_postTo] ?? '',
        mediaAssets: List<String>.of(_media),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Posted to $_postTo'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(UserRepository.instance.messageFor(e)),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = _groupOptions;
    final selectedGroup =
        options.contains(_postTo) ? _postTo : options.first;

    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: SizedBox(
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Text(
                      'Create Post',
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
                          size: 20,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  Row(
                    children: [
                      _TypePill(
                        label: 'Question',
                        selected: _type == CreatePostType.question,
                        onTap: () =>
                            setState(() => _type = CreatePostType.question),
                      ),
                      const SizedBox(width: 10),
                      _TypePill(
                        label: 'Tip',
                        selected: _type == CreatePostType.tip,
                        onTap: () =>
                            setState(() => _type = CreatePostType.tip),
                      ),
                      const SizedBox(width: 10),
                      _TypePill(
                        label: 'Experience',
                        selected: _type == CreatePostType.experience,
                        onTap: () => setState(
                          () => _type = CreatePostType.experience,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _body,
                    maxLines: 6,
                    minLines: 5,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: _hintText,
                      hintStyle: const TextStyle(
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                      filled: true,
                      fillColor: AppColors.white,
                      contentPadding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: Colors.grey.shade300,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: Colors.grey.shade300,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: AppColors.magenta,
                          width: 1.4,
                        ),
                      ),
                    ),
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.45,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 72,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (var i = 0; i < _media.length; i++) ...[
                          _MediaThumb(
                            asset: _media[i],
                            onRemove: () => _removeMedia(i),
                          ),
                          const SizedBox(width: 10),
                        ],
                        _AddMediaButton(onTap: _addMedia),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      const Text(
                        'Post to:',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F3F5),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: selectedGroup,
                              isExpanded: true,
                              icon: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: AppColors.textMuted,
                              ),
                              borderRadius: BorderRadius.circular(14),
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textDark,
                              ),
                              items: [
                                for (final g in options)
                                  DropdownMenuItem(
                                    value: g,
                                    child: Text(
                                      g,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: (v) {
                                if (v == null) return;
                                setState(() => _postTo = v);
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                16 + MediaQuery.paddingOf(context).bottom,
              ),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: _posting ? null : _post,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: AppColors.white,
                    disabledBackgroundColor:
                        AppColors.magenta.withValues(alpha: 0.55),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: _posting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: AppColors.white,
                          ),
                        )
                      : const Text(
                          'Post',
                          style: TextStyle(
                            fontSize: 17,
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

class _TypePill extends StatelessWidget {
  const _TypePill({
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
      color: selected ? AppColors.magenta : const Color(0xFFF0F0F2),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.magenta : const Color(0xFFE4E4E8),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: selected ? AppColors.white : AppColors.textDark,
            ),
          ),
        ),
      ),
    );
  }
}

class _MediaThumb extends StatelessWidget {
  const _MediaThumb({
    required this.asset,
    required this.onRemove,
  });

  final String asset;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.asset(
            asset,
            width: 72,
            height: 72,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              width: 72,
              height: 72,
              color: AppColors.blush,
              alignment: Alignment.center,
              child: const Icon(
                Icons.image_rounded,
                color: AppColors.magenta,
              ),
            ),
          ),
        ),
        Positioned(
          top: -6,
          right: -6,
          child: Material(
            color: AppColors.textDark.withValues(alpha: 0.72),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onRemove,
              child: const Padding(
                padding: EdgeInsets.all(3),
                child: Icon(Icons.close_rounded, size: 14, color: Colors.white),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AddMediaButton extends StatelessWidget {
  const _AddMediaButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: CustomPaint(
          painter: _DashedRRectPainter(
            color: Colors.grey.shade400,
            radius: 12,
          ),
          child: const SizedBox(
            width: 72,
            height: 72,
            child: Center(
              child: Icon(
                Icons.add_rounded,
                size: 28,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  _DashedRRectPainter({
    required this.color,
    required this.radius,
  });

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(1, 1, size.width - 2, size.height - 2),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      const dash = 5.0;
      const gap = 4.0;
      while (distance < metric.length) {
        final next = (distance + dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}
