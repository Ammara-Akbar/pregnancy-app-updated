import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

IconData helpNeedIcon(String needId) {
  return switch (needId) {
    'meals' => Icons.dinner_dining_rounded,
    'groceries' => Icons.shopping_cart_outlined,
    'baby' => Icons.child_care_outlined,
    'errands' => Icons.directions_car_outlined,
    'emotional' => Icons.favorite_border_rounded,
    _ => Icons.volunteer_activism_rounded,
  };
}

/// Request card used on My Requests and inside a community group.
class CommunityRequestCard extends StatelessWidget {
  const CommunityRequestCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.meta,
    this.onTap,
    this.trailing,
    this.children = const [],
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String meta;
  final VoidCallback? onTap;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 4, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.ringPink),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.softPink,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: AppColors.iconFamily, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        if (meta.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            meta,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.magenta,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  ?trailing,
                ],
              ),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

/// Same help card used on Requests / Offers and inside a community chat.
class CommunityHelpCard extends StatelessWidget {
  const CommunityHelpCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.body,
    required this.meta,
    this.actionLabel,
    this.onAction,
    this.onMessage,
    this.onTap,
    this.highlighted = false,
  });

  final String title;
  final String subtitle;
  final String body;
  final String meta;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onMessage;
  final VoidCallback? onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: highlighted ? AppColors.magenta : AppColors.ringPink,
              width: highlighted ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.magenta,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                body,
                style: const TextStyle(color: AppColors.textDark, height: 1.35),
              ),
              if (meta.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  meta,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
              if (onMessage != null) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: onMessage,
                    icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                    label: const Text('Message'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.magenta,
                      side: const BorderSide(color: AppColors.magenta),
                    ),
                  ),
                ),
              ],
              if (actionLabel != null) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: onAction,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.magenta,
                      disabledBackgroundColor: AppColors.softPink,
                      disabledForegroundColor: AppColors.magenta,
                    ),
                    child: Text(actionLabel!),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
