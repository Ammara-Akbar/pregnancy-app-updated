import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class _ChatMessage {
  const _ChatMessage({required this.fromUser, required this.text});

  final bool fromUser;
  final String text;
}

/// Bridal AI chat companion for community.
class BrideAiAssistantScreen extends StatefulWidget {
  const BrideAiAssistantScreen({super.key});

  @override
  State<BrideAiAssistantScreen> createState() => _BrideAiAssistantScreenState();
}

class _BrideAiAssistantScreenState extends State<BrideAiAssistantScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  bool _showMoreSuggestions = false;

  final List<_ChatMessage> _messages = [
    const _ChatMessage(
      fromUser: true,
      text: 'How can I get glowing skin before my wedding?',
    ),
    const _ChatMessage(
      fromUser: false,
      text:
          'A simple bridal glow plan works best:\n\n'
          '• Cleanse gently morning and night\n'
          '• Moisturize daily and wear SPF 30+\n'
          '• Drink water and sleep 7–8 hours\n'
          '• Avoid new harsh products in the final weeks\n\n'
          'Consistency beats complicated routines. You’re already on the right path.',
    ),
  ];

  static const _suggestions = [
    'What should I eat for bridal glow?',
    'How do I manage wedding stress?',
    'How often should I wash my hair?',
    'What vitamins help before marriage?',
    'How much water should I drink daily?',
    'Can I start a new skincare product now?',
  ];

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _send([String? preset]) {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty) return;
    setState(() {
      _messages.add(_ChatMessage(fromUser: true, text: text));
      _messages.add(_ChatMessage(fromUser: false, text: _replyFor(text)));
      _controller.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    });
  }

  String _replyFor(String question) {
    final q = question.toLowerCase();
    if (q.contains('eat') || q.contains('diet') || q.contains('food')) {
      return 'Focus on colorful plates: fruits, veggies, daal, yogurt, eggs, '
          'nuts, and iron-rich foods. Limit very oily late-night meals in the '
          'weeks before your wedding so energy and skin stay steadier.';
    }
    if (q.contains('stress') || q.contains('anxious') || q.contains('worry')) {
      return 'Try a short daily reset: 10 minutes of quiet, a walk, or breathing. '
          'Mute non-urgent wedding chats at night and keep one “done for today” '
          'list so planning does not take over sleep.';
    }
    if (q.contains('hair') || q.contains('wash')) {
      return 'Most brides do well washing 2–3 times a week with a mild shampoo, '
          'conditioning the ends, and using heat protectant before styling. '
          'A weekly oil massage can help the scalp feel nourished.';
    }
    if (q.contains('vitamin') || q.contains('supplement')) {
      return 'Common bridal wellness basics include a balanced diet plus any '
          'supplements your clinician recommends (often iron, vitamin D, or '
          'folic acid if you’re planning ahead). Always confirm with your doctor.';
    }
    if (q.contains('water') || q.contains('hydrat')) {
      return 'Aim for about 6–8 glasses a day, more if you’re active or outdoors. '
          'Steady sipping through the day helps skin look fresher than chugging '
          'a lot at once.';
    }
    if (q.contains('skincare') || q.contains('product') || q.contains('cream')) {
      return 'If you’re close to the wedding, stick with products your skin '
          'already knows. Patch-test anything new and avoid strong actives that '
          'could irritate right before makeup trials.';
    }
    if (q.contains('sleep')) {
      return 'Protect 7–8 hours when you can. A consistent bedtime and a short '
          'wind-down without wedding planning chats helps skin and mood more '
          'than late-night product fixes.';
    }
    return 'I can share general bridal wellness tips on skincare, hair, diet, '
        'sleep, and stress. I’m not a doctor — for personal medical advice, '
        'please check with your clinician. What would you like help with next?';
  }

  @override
  Widget build(BuildContext context) {
    final visibleSuggestions = _showMoreSuggestions
        ? _suggestions
        : _suggestions.take(4).toList();

    return Scaffold(
      backgroundColor: AppColors.softPink,
      appBar: AppBar(
        backgroundColor: AppColors.softPink,
        elevation: 0,
        foregroundColor: AppColors.textDark,
        title: const Column(
          children: [
            Text(
              'AI Assistant',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
            Text(
              'Your bridal wellness companion',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.mistPink),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.asset(
                          'assets/images/sehat_ai_robot.png',
                          width: 52,
                          height: 52,
                          fit: BoxFit.cover,
                          errorBuilder: (_, error, stack) => Container(
                            width: 52,
                            height: 52,
                            color: AppColors.softPink,
                            child: const Icon(
                              Icons.auto_awesome,
                              color: AppColors.magenta,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Hi, I’m your bridal AI guide. Ask me about glow, '
                          'haircare, diet, sleep, stress, and gentle wedding prep.',
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Suggested questions',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                for (final suggestion in visibleSuggestions) ...[
                  InkWell(
                    onTap: () => _send(suggestion),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.ringPink),
                      ),
                      child: Text(
                        suggestion,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ),
                ],
                TextButton(
                  onPressed: () => setState(
                    () => _showMoreSuggestions = !_showMoreSuggestions,
                  ),
                  child: Text(
                    _showMoreSuggestions
                        ? 'Show fewer suggestions'
                        : 'View more suggestions',
                    style: const TextStyle(
                      color: AppColors.magenta,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                for (final message in _messages) ...[
                  _ChatBubble(message: message),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: const BoxDecoration(
                color: AppColors.white,
                border: Border(top: BorderSide(color: AppColors.mistPink)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Ask anything…',
                        filled: true,
                        fillColor: AppColors.softPink,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Material(
                    color: AppColors.magenta,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _send,
                      child: const Padding(
                        padding: EdgeInsets.all(12),
                        child: Icon(
                          Icons.send_rounded,
                          color: AppColors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.message});

  final _ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.fromUser;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment:
          isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: [
        if (!isUser) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              'assets/images/sehat_ai_robot.png',
              width: 32,
              height: 32,
              fit: BoxFit.cover,
              errorBuilder: (_, error, stack) => Container(
                width: 32,
                height: 32,
                color: AppColors.softPink,
                child: const Icon(
                  Icons.auto_awesome,
                  size: 16,
                  color: AppColors.magenta,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Column(
            crossAxisAlignment:
                isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              Text(
                isUser ? 'You' : 'Bridal AI',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: isUser ? AppColors.blush : AppColors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(16),
                    topRight: const Radius.circular(16),
                    bottomLeft: Radius.circular(isUser ? 16 : 4),
                    bottomRight: Radius.circular(isUser ? 4 : 16),
                  ),
                  border: Border.all(color: AppColors.mistPink),
                ),
                child: Text(
                  message.text,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
