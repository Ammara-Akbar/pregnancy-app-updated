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
    this.postId,
    this.initialBody,
    this.initialPostType,
    this.initialMedia = const [],
  });

  final String journeyType;
  final String? journeyId;
  final List<String> groupNames;
  final Map<String, String> groupIdsByName;
  final String? initialGroup;
  final String? postId;
  final String? initialBody;
  final String? initialPostType;
  final List<String> initialMedia;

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

  bool get _editing =>
      widget.postId != null && widget.postId!.trim().isNotEmpty;

  String get _hintText => _isNewMother
      ? 'Share a feeding tip, sleep question, or postpartum win…'
      : 'Ask a question, share a tip, or write about your week…';

  @override
  void initState() {
    super.initState();
    final initialBody = widget.initialBody?.trim();
    if (initialBody != null && initialBody.isNotEmpty) {
      _body.text = initialBody;
    }
    _type = switch (widget.initialPostType) {
      'tip' => CreatePostType.tip,
      'experience' => CreatePostType.experience,
      _ => CreatePostType.question,
    };
    _media.addAll(widget.initialMedia.take(4));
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
    add(widget.initialGroup ?? '');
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
      if (_editing) {
        await UserRepository.instance.updateCommunityPost(
          journeyType: widget.journeyType,
          postId: widget.postId!.trim(),
          body: text,
          postType: postType,
          groupTitle: _postTo,
          groupId: widget.groupIdsByName[_postTo] ?? '',
          mediaAssets: List<String>.of(_media),
        );
      } else {
        await UserRepository.instance.createCommunityPost(
          journeyId: _journeyId,
          journeyType: widget.journeyType,
          body: text,
          postType: postType,
          groupTitle: _postTo,
          groupId: widget.groupIdsByName[_postTo] ?? '',
          mediaAssets: List<String>.of(_media),
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_editing ? 'Post updated' : 'Posted to $_postTo'),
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
    final letters = _body.text.trim().length;

    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 20,
                      color: AppColors.textDark,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _editing ? 'Edit post' : 'Create post',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _editing
                              ? 'Update what you shared'
                              : 'Share something with your community',
                          style: const TextStyle(
                            fontSize: 13,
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
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.ringPink),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _TypePill(
                            label: 'Question',
                            icon: Icons.help_outline_rounded,
                            selected: _type == CreatePostType.question,
                            onTap: () => setState(
                              () => _type = CreatePostType.question,
                            ),
                          ),
                        ),
                        Expanded(
                          child: _TypePill(
                            label: 'Tip',
                            icon: Icons.lightbulb_outline_rounded,
                            selected: _type == CreatePostType.tip,
                            onTap: () =>
                                setState(() => _type = CreatePostType.tip),
                          ),
                        ),
                        Expanded(
                          child: _TypePill(
                            label: 'Experience',
                            icon: Icons.auto_stories_outlined,
                            selected: _type == CreatePostType.experience,
                            onTap: () => setState(
                              () => _type = CreatePostType.experience,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.ringPink),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Your post',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textMuted,
                          ),
                        ),
                        TextField(
                          controller: _body,
                          maxLines: 7,
                          minLines: 6,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: _hintText,
                            hintStyle: const TextStyle(
                              color: AppColors.skipGrey,
                              fontWeight: FontWeight.w500,
                              height: 1.4,
                            ),
                            filled: false,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 10,
                            ),
                          ),
                          style: const TextStyle(
                            fontSize: 16,
                            height: 1.45,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textDark,
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            '$letters/2000',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: letters > 2000
                                  ? AppColors.magenta
                                  : AppColors.skipGrey,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.ringPink),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Text(
                              'Photos',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                            ),
                            Spacer(),
                            Text(
                              'Optional · up to 4',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 84,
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
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.ringPink),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Share with',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        Row(
                          children: [
                            const Icon(
                              Icons.groups_rounded,
                              size: 20,
                              color: AppColors.magenta,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: selectedGroup,
                                  isExpanded: true,
                                  icon: const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    color: AppColors.magenta,
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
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
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              decoration: const BoxDecoration(
                color: AppColors.white,
                border: Border(
                  top: BorderSide(color: AppColors.ringPink),
                ),
              ),
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                12 + MediaQuery.paddingOf(context).bottom,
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
                      borderRadius: BorderRadius.circular(16),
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
                      : Text(
                          _editing ? 'Save changes' : 'Post to $selectedGroup',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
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

class _TypePill extends StatelessWidget {
  const _TypePill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.magenta : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? AppColors.white : AppColors.magenta,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: selected ? AppColors.white : AppColors.textDark,
                ),
              ),
            ],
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
          borderRadius: BorderRadius.circular(16),
          child: Image.asset(
            asset,
            width: 84,
            height: 84,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              width: 84,
              height: 84,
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
          top: 4,
          right: 4,
          child: Material(
            color: AppColors.white,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onRemove,
              child: const Padding(
                padding: EdgeInsets.all(2),
                child: Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: AppColors.magenta,
                ),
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
      color: AppColors.blush,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: const SizedBox(
          width: 84,
          height: 84,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.add_rounded,
                size: 26,
                color: AppColors.magenta,
              ),
              SizedBox(height: 2),
              Text(
                'Add',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.magenta,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
