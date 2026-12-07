import 'package:flutter/material.dart';

import '../pregnant/pregnant_community_screen.dart';

/// Miscarriage support community — same groups + chat flow as mother community.
class MiscarriageCommunityScreen extends StatelessWidget {
  const MiscarriageCommunityScreen({super.key, this.showBack = false});

  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return PregnantCommunityScreen(
      journeyId: 'miscarriage_support',
      journeyType: 'miscarriage_support',
      showBack: showBack,
    );
  }
}
