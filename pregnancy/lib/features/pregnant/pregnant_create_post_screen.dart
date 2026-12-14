import 'package:flutter/material.dart';

import 'create_community_post_screen.dart';

/// Pregnancy Create Post — same UI as new mother, pregnancy defaults.
class PregnantCreatePostScreen extends StatelessWidget {
  const PregnantCreatePostScreen({
    super.key,
    this.journeyId = 'pregnant',
    this.groupNames = const [],
    this.groupIdsByName = const {},
    this.initialGroup,
    this.postId,
    this.initialBody,
    this.initialPostType,
    this.initialMedia = const [],
  });

  final String journeyId;
  final List<String> groupNames;
  final Map<String, String> groupIdsByName;
  final String? initialGroup;
  final String? postId;
  final String? initialBody;
  final String? initialPostType;
  final List<String> initialMedia;

  @override
  Widget build(BuildContext context) {
    return CreateCommunityPostScreen(
      journeyType: 'pregnant',
      journeyId: journeyId,
      groupNames: groupNames,
      groupIdsByName: groupIdsByName,
      initialGroup: initialGroup,
      postId: postId,
      initialBody: initialBody,
      initialPostType: initialPostType,
      initialMedia: initialMedia,
    );
  }
}
