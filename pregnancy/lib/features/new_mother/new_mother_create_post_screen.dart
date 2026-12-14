import 'package:flutter/material.dart';

import '../pregnant/create_community_post_screen.dart';

/// New-mother Create Post — same UI as pregnancy, postpartum defaults.
class NewMotherCreatePostScreen extends StatelessWidget {
  const NewMotherCreatePostScreen({
    super.key,
    this.journeyId = 'new_mother',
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
      journeyType: 'new_mother',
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
