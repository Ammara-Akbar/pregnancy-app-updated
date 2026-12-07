import 'package:flutter/material.dart';

import '../pregnant/pregnant_community_screen.dart';

/// New Mom community — same Discover feed + groups flow as pregnancy.
class NewMotherCommunityScreen extends StatelessWidget {
  const NewMotherCommunityScreen({
    super.key,
    this.showBack = false,
    this.userName = 'You',
  });

  final bool showBack;
  final String userName;

  @override
  Widget build(BuildContext context) {
    return PregnantCommunityScreen(
      journeyId: 'new_mother',
      journeyType: 'new_mother',
      showBack: showBack,
    );
  }
}
