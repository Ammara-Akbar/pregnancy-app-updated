import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'new_mother_private_chat_screen.dart';

/// New-mother side: partner reviews a mother's support request.
class NewMotherPartnerRequestDetailsScreen extends StatelessWidget {
  const NewMotherPartnerRequestDetailsScreen({
    super.key,
    this.requestId = '',
    this.status = 'submitted',
    this.name = 'Ammara S.',
    this.supportLabel = 'New Mom Meal Support (3 days)',
    this.note =
        'I recently delivered and need meal support for a few days.',
    this.deliveryArea = 'Within 5 km',
    this.initial = 'A',
    this.avatarColor = const Color(0xFFE8A0B8),
    this.avatarAsset = 'assets/images/bride_community_avatar1.png',
  });

  final String requestId;
  final String status;
  final String name;
  final String supportLabel;
  final String note;
  final String deliveryArea;
  final String initial;
  final Color avatarColor;
  final String avatarAsset;

  Future<void> _setStatus(BuildContext context, String status) async {
    if (requestId.isEmpty) return;
    try {
      await UserRepository.instance.updateLocalSupportStatus(
        requestId: requestId,
        status: status,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_statusMessage(status)),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  String _statusMessage(String next) {
    switch (next) {
      case 'approved':
        return 'Approved. She will see Preparing on My Requests.';
      case 'declined':
        return 'Declined. She will see this on My Requests.';
      case 'delivering':
        return 'Marked on the way. She will see this on My Requests.';
      case 'completed':
        return 'Marked delivered. She will see this on My Requests.';
      default:
        return 'Status updated.';
    }
  }

  Future<void> _message(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NewMotherPrivateChatScreen(
          supportRequestId: requestId,
          peerName: name,
          peerInitial: initial,
          peerAvatarColor: avatarColor,
          peerAvatarAsset: avatarAsset,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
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
                      'Request Details',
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
                      ClipOval(
                        child: Image.asset(
                          avatarAsset,
                          width: 64,
                          height: 64,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => CircleAvatar(
                            radius: 32,
                            backgroundColor: avatarColor,
                            child: Text(
                              initial,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 22,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              supportLabel,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.softPink,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Note from Mother:',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          note,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 20,
                        color: AppColors.magenta,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Delivery Area: $deliveryArea',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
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
              child: Column(
                children: [
                  if (status == 'submitted')
                    _StatusButton(
                      label: 'Approve Request',
                      icon: Icons.check_rounded,
                      filled: true,
                      color: const Color(0xFF2F9E6B),
                      onPressed: () => _setStatus(context, 'approved'),
                    ),
                  if (status == 'approved')
                    _StatusButton(
                      label: 'Mark on the way',
                      icon: Icons.delivery_dining_rounded,
                      filled: true,
                      color: AppColors.magenta,
                      onPressed: () => _setStatus(context, 'delivering'),
                    ),
                  if (status == 'delivering')
                    _StatusButton(
                      label: 'Mark delivered',
                      icon: Icons.inventory_2_rounded,
                      filled: true,
                      color: const Color(0xFF2F9E6B),
                      onPressed: () => _setStatus(context, 'completed'),
                    ),
                  const SizedBox(height: 10),
                  _StatusButton(
                    label: 'Message Mother',
                    icon: Icons.chat_bubble_outline_rounded,
                    filled: false,
                    color: AppColors.magenta,
                    onPressed: () => _message(context),
                  ),
                  if (status == 'submitted') ...[
                    const SizedBox(height: 10),
                    _StatusButton(
                      label: 'Decline Request',
                      icon: Icons.block_rounded,
                      filled: false,
                      color: AppColors.magenta,
                      onPressed: () => _setStatus(context, 'declined'),
                    ),
                  ] else
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        status == 'approved'
                            ? 'She sees Preparing on My Requests. Mark it on the way when you leave.'
                            : status == 'delivering'
                                ? 'She sees On the way. Mark delivered when she has it.'
                                : status == 'completed'
                                    ? 'This support is delivered.'
                                    : 'This request was declined.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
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

class _StatusButton extends StatelessWidget {
  const _StatusButton({
    required this.label,
    required this.icon,
    required this.filled,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool filled;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      backgroundColor: color,
      foregroundColor: AppColors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );
    final outlined = OutlinedButton.styleFrom(
      foregroundColor: color,
      side: BorderSide(color: color),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 20),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    );
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: filled
          ? FilledButton(onPressed: onPressed, style: style, child: child)
          : OutlinedButton(onPressed: onPressed, style: outlined, child: child),
    );
  }
}
