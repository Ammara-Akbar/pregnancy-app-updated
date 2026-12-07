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
  });

  final String journeyId;
  final List<String> groupNames;
  final Map<String, String> groupIdsByName;
  final String? initialGroup;

  @override
  Widget build(BuildContext context) {
    return CreateCommunityPostScreen(
      journeyType: 'pregnant',
      journeyId: journeyId,
      groupNames: groupNames,
      groupIdsByName: groupIdsByName,
      initialGroup: initialGroup,
    );
  }
}
