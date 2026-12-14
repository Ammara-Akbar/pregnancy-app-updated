import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

Future<int?> showCommunityPostCommentsSheet({
  required BuildContext context,
  required String postId,
  required String journeyType,
  required String postBody,
  required String authorName,
  int initialCommentsCount = 0,
  ValueChanged<int>? onLiveCount,
}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.softPink,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) {
      return _CommunityPostCommentsSheet(
        postId: postId,
        journeyType: journeyType,
        postBody: postBody,
        authorName: authorName,
        initialCommentsCount: initialCommentsCount,
        onLiveCount: onLiveCount,
      );
    },
  );
}

class _CommunityPostCommentsSheet extends StatefulWidget {
  const _CommunityPostCommentsSheet({
    required this.postId,
    required this.journeyType,
    required this.postBody,
    required this.authorName,
    required this.initialCommentsCount,
    this.onLiveCount,
  });

  final String postId;
  final String journeyType;
  final String postBody;
  final String authorName;
  final int initialCommentsCount;
  final ValueChanged<int>? onLiveCount;

  @override
  State<_CommunityPostCommentsSheet> createState() =>
      _CommunityPostCommentsSheetState();
}

class _CommunityPostCommentsSheetState
    extends State<_CommunityPostCommentsSheet> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _focus = FocusNode();
  StreamSubscription<({List<Map<String, dynamic>> comments, bool fromCache})>?
      _sub;
  List<Map<String, dynamic>> _comments = const [];
  bool _loading = true;
  bool _failed = false;
  bool _sending = false;
  int _shown = 0;
  static const _commentLimit = 200;

  @override
  void initState() {
    super.initState();
    _shown = widget.initialCommentsCount;
    UserRepository.instance.markCommunityAlertsSeen(
      journeyId: widget.journeyType,
      screen: 'posts',
      sourceId: widget.postId,
    );
    _sub = UserRepository.instance
        .watchCommunityPostComments(
          postId: widget.postId,
          limit: _commentLimit,
        )
        .listen((update) {
      if (!mounted) return;
      final rows = update.comments;
      if (update.fromCache && rows.isEmpty && widget.initialCommentsCount > 0) {
        return;
      }
      final raise = !update.fromCache &&
          rows.length < _commentLimit &&
          rows.length > _shown;
      setState(() {
        _comments = rows;
        _loading = false;
        _failed = false;
        if (raise) _shown = rows.length;
      });
      if (raise) {
        widget.onLiveCount?.call(rows.length);
        UserRepository.instance
            .alignCommunityPostCommentCount(
              postId: widget.postId,
              count: rows.length,
            )
            .catchError((_) {});
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scroll.hasClients) return;
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      });
    }, onError: (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _input.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  Color _parseColor(String? hex) {
    if (hex == null || hex.isEmpty) return AppColors.magenta;
    var cleaned = hex.replaceFirst('#', '');
    if (cleaned.length == 6) cleaned = 'FF$cleaned';
    final value = int.tryParse(cleaned, radix: 16);
    return value == null ? AppColors.magenta : Color(value);
  }

  String _timeAgo(int ms) {
    if (ms <= 0) return 'Just now';
    final diff =
        DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(ms));
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${(diff.inDays / 7).floor()}w';
  }

  Future<void> _send() async {
    if (_sending) return;
    final text = _input.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    try {
      await UserRepository.instance.addCommunityPostComment(
        journeyType: widget.journeyType,
        postId: widget.postId,
        text: text,
      );
      if (!mounted) return;
      setState(() => _shown++);
      widget.onLiveCount?.call(_shown);
      _input.clear();
      _focus.requestFocus();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(UserRepository.instance.messageFor(e)),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _delete(Map<String, dynamic> comment) async {
    final id = comment['id']?.toString() ?? '';
    if (id.isEmpty) return;
    try {
      await UserRepository.instance.deleteCommunityPostComment(
        postId: widget.postId,
        commentId: id,
        journeyType: widget.journeyType,
      );
      if (!mounted) return;
      setState(() => _shown = _shown > 0 ? _shown - 1 : 0);
      widget.onLiveCount?.call(_shown);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(UserRepository.instance.messageFor(e)),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final count = _shown;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.of(context).pop(count);
      },
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.78,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.mistPink,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      count == 0
                          ? 'Comments'
                          : '$count comment${count == 1 ? '' : 's'}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(count),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.ringPink),
                ),
                child: Text(
                  '${widget.authorName}: ${widget.postBody}',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ),
            const Divider(height: 1, color: Color(0xFFF0E6EC)),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.magenta,
                        strokeWidth: 2.5,
                      ),
                    )
                  : _comments.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'No comments yet. Say something kind.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: _scroll,
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                          itemCount: _comments.length,
                          itemBuilder: (context, index) {
                            final c = _comments[index];
                            final name =
                                c['authorName']?.toString() ?? 'Member';
                            final initial =
                                c['authorInitials']?.toString().isNotEmpty ==
                                        true
                                    ? c['authorInitials'].toString()[0]
                                    : name[0];
                            final mine = c['authorId']?.toString() == uid;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    radius: 16,
                                    backgroundColor: _parseColor(
                                      c['authorColorHex']?.toString(),
                                    ),
                                    child: Text(
                                      initial.toUpperCase(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        RichText(
                                          text: TextSpan(
                                            children: [
                                              TextSpan(
                                                text: name,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  color: AppColors.textDark,
                                                  fontSize: 13.5,
                                                ),
                                              ),
                                              const TextSpan(text: '  '),
                                              TextSpan(
                                                text: c['text']?.toString() ??
                                                    '',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w500,
                                                  color: AppColors.textDark,
                                                  fontSize: 13.5,
                                                  height: 1.35,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Text(
                                              _timeAgo(
                                                (c['createdAtMs'] as num?)
                                                        ?.toInt() ??
                                                    0,
                                              ),
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                color: AppColors.textMuted,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            if (mine) ...[
                                              const SizedBox(width: 12),
                                              GestureDetector(
                                                onTap: () => _delete(c),
                                                child: const Text(
                                                  'Delete',
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    color: AppColors.textMuted,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(12, 8, 12, 10 + bottom),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _input,
                        focusNode: _focus,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        decoration: InputDecoration(
                          hintText: 'Add a comment…',
                          hintStyle: const TextStyle(
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                          filled: true,
                          fillColor: AppColors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(22),
                            borderSide:
                                const BorderSide(color: AppColors.ringPink),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(22),
                            borderSide:
                                const BorderSide(color: AppColors.ringPink),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(22),
                            borderSide: const BorderSide(
                              color: AppColors.magenta,
                              width: 1.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _sending ? null : _send,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.magenta,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                            AppColors.magenta.withValues(alpha: 0.5),
                      ),
                      icon: _sending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send_rounded, size: 20),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
