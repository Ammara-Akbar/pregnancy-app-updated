import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'community_help_card.dart';

/// Full view of a community help request or offer.
class CommunityHelpDetailScreen extends StatelessWidget {
  const CommunityHelpDetailScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.body,
    required this.meta,
    this.actionLabel,
    this.onAction,
    this.onMessage,
  });

  final String title;
  final String subtitle;
  final String body;
  final String meta;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onMessage;

  @override
  Widget build(BuildContext context) {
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
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: AppColors.textDark,
                  ),
                  const Expanded(
                    child: Text(
                      'Details',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  CommunityHelpCard(
                    title: title,
                    subtitle: subtitle,
                    body: body,
                    meta: meta,
                    actionLabel: actionLabel,
                    onAction: onAction,
                    onMessage: onMessage,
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
