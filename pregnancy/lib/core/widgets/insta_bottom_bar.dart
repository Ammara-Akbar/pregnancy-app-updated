import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

/// Floating pill tab bar inspired by WhatsApp iOS, tinted with app theme colors.
class InstaBottomBar extends StatefulWidget {
  const InstaBottomBar({
    super.key,
    required this.index,
    required this.items,
    required this.onSelect,
  });

  final int index;
  final List<InstaBottomBarItem> items;
  final ValueChanged<int> onSelect;

  @override
  State<InstaBottomBar> createState() => _InstaBottomBarState();
}

class _InstaBottomBarState extends State<InstaBottomBar> {
  int? _pressed;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final count = widget.items.length;

    return Material(
      type: MaterialType.transparency,
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, 0, 12, bottom > 0 ? bottom : 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(38),
            boxShadow: [
              BoxShadow(
                color: AppColors.burgundy.withValues(alpha: 0.16),
                blurRadius: 32,
                offset: const Offset(0, 12),
              ),
              BoxShadow(
                color: AppColors.magenta.withValues(alpha: 0.14),
                blurRadius: 18,
                offset: const Offset(0, 5),
              ),
              BoxShadow(
                color: AppColors.white.withValues(alpha: 0.8),
                blurRadius: 0,
                offset: const Offset(0, -0.5),
                spreadRadius: 0,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(38),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 36, sigmaY: 36),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(38),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.white.withValues(alpha: 0.96),
                      AppColors.softPink.withValues(alpha: 0.90),
                      AppColors.blush.withValues(alpha: 0.92),
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                  border: Border.all(
                    color: AppColors.ringPink.withValues(alpha: 0.85),
                    width: 1.1,
                  ),
                ),
                child: Stack(
                  children: [
                    // Soft top sheen
                    Positioned(
                      left: 10,
                      right: 10,
                      top: 1,
                      height: 18,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                AppColors.white.withValues(alpha: 0.75),
                                AppColors.white.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(5, 6, 5, 6),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final slot = constraints.maxWidth / count;
                          return Stack(
                            children: [
                              // Sliding selection pill
                              AnimatedPositioned(
                                duration: const Duration(milliseconds: 320),
                                curve: Curves.easeOutCubic,
                                left: widget.index * slot + 2,
                                top: 0,
                                width: slot - 4,
                                bottom: 0,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(26),
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        AppColors.mistPink,
                                        AppColors.ringPink.withValues(
                                          alpha: 0.85,
                                        ),
                                      ],
                                    ),
                                    border: Border.all(
                                      color: AppColors.magenta
                                          .withValues(alpha: 0.22),
                                      width: 0.9,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.magenta
                                            .withValues(alpha: 0.18),
                                        blurRadius: 10,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Row(
                                children: [
                                  for (var i = 0; i < count; i++)
                                    _Tab(
                                      item: widget.items[i],
                                      selected: widget.index == i,
                                      pressed: _pressed == i,
                                      onTapDown: () =>
                                          setState(() => _pressed = i),
                                      onTapCancel: () =>
                                          setState(() => _pressed = null),
                                      onTap: () {
                                        setState(() => _pressed = null);
                                        if (widget.index == i) return;
                                        HapticFeedback.selectionClick();
                                        widget.onSelect(i);
                                      },
                                    ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class InstaBottomBarItem {
  const InstaBottomBarItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.profileInitial,
    this.showDot = false,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool showDot;

  /// When set, renders as a circular profile avatar instead of an icon.
  final String? profileInitial;

  bool get isProfile => profileInitial != null;
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.item,
    required this.selected,
    required this.pressed,
    required this.onTap,
    required this.onTapDown,
    required this.onTapCancel,
  });

  final InstaBottomBarItem item;
  final bool selected;
  final bool pressed;
  final VoidCallback onTap;
  final VoidCallback onTapDown;
  final VoidCallback onTapCancel;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.magenta : AppColors.textMuted;

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: item.label,
          child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => onTapDown(),
          onTapCancel: onTapCancel,
          onTap: onTap,
          child: AnimatedScale(
            scale: pressed ? 0.92 : (selected ? 1.0 : 0.98),
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            child: SizedBox(
              height: 54,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedScale(
                    scale: selected ? 1.08 : 1.0,
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutBack,
                    child: item.isProfile
                        ? _ProfileAvatar(
                            initial: item.profileInitial!,
                            selected: selected,
                          )
                        : Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Icon(
                                selected ? item.selectedIcon : item.icon,
                                size: 24,
                                color: color,
                              ),
                              if (item.showDot)
                                const Positioned(
                                  right: -3,
                                  top: -2,
                                  child: _AlertDot(),
                                ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 3),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 200),
                    style: TextStyle(
                      fontSize: 10,
                      height: 1.1,
                      letterSpacing: -0.12,
                      fontWeight:
                          selected ? FontWeight.w700 : FontWeight.w500,
                      color: color,
                    ),
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AlertDot extends StatelessWidget {
  const _AlertDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(
        color: AppColors.magenta,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.white, width: 1.4),
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({
    required this.initial,
    required this.selected,
  });

  final String initial;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      width: 26,
      height: 26,
      padding: EdgeInsets.all(selected ? 1.8 : 0),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: selected
            ? const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  AppColors.magentaBright,
                  AppColors.magenta,
                  AppColors.burgundy,
                ],
              )
            : null,
        border: selected
            ? null
            : Border.all(
                color: AppColors.ringPink.withValues(alpha: 0.9),
                width: 1.2,
              ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: AppColors.magenta.withValues(alpha: 0.35),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.white,
          border: selected
              ? Border.all(color: AppColors.white, width: 1.3)
              : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: ColoredBox(
          color: AppColors.blush,
          child: Center(
            child: Text(
              initial,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: selected ? AppColors.burgundy : AppColors.textDark,
                height: 1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
