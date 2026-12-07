import 'package:flutter/material.dart';

import 'insights_data.dart';

/// Professional educational guide opened from any Insights card.
class InsightsArticleDetailScreen extends StatelessWidget {
  const InsightsArticleDetailScreen({super.key, required this.article});

  final InsightsArticle article;

  static const _bg = Color(0xFFFAFAFB);
  static const _ink = Color(0xFF1A1A1A);
  static const _muted = Color(0xFF6B6B6B);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            backgroundColor: _bg,
            leading: IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 16,
                  color: _ink,
                ),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    article.imageAsset,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: article.accent.withValues(alpha: 0.12),
                      child: Icon(
                        Icons.menu_book_rounded,
                        size: 56,
                        color: article.accent,
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.05),
                          Colors.black.withValues(alpha: 0.55),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 22,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Women’s health guide',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          article.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 48),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _Pill(
                        label: article.category,
                        color: article.accent,
                      ),
                      const SizedBox(width: 8),
                      _Pill(
                        label: article.readTime,
                        color: _muted,
                        soft: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    article.subtitle,
                    style: const TextStyle(
                      fontSize: 16,
                      height: 1.4,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFE8E8EC)),
                    ),
                    child: Text(
                      article.intro,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.55,
                        color: _ink,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  for (var i = 0; i < article.sections.length; i++) ...[
                    const SizedBox(height: 22),
                    _DocumentSection(
                      index: i + 1,
                      section: article.sections[i],
                      accent: article.accent,
                    ),
                  ],
                  if (article.takeaway != null) ...[
                    const SizedBox(height: 24),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: article.accent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: article.accent.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.lightbulb_rounded,
                                size: 18,
                                color: article.accent,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Key takeaway',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: article.accent,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            article.takeaway!,
                            style: const TextStyle(
                              fontSize: 14.5,
                              height: 1.45,
                              fontWeight: FontWeight.w600,
                              color: _ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF4F0),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFFFD5C8)),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Medical note',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFB5472F),
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'This guide is for education and self-advocacy. It is not a diagnosis or treatment plan. Seek urgent care for severe pain, heavy bleeding, fever, fainting, sudden swelling with headache/vision changes, or thoughts of harming yourself or your baby.',
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.45,
                            color: Color(0xFF5C4038),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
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

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.color,
    this.soft = false,
  });

  final String label;
  final Color color;
  final bool soft;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: soft ? const Color(0xFFF0F0F3) : color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: soft ? InsightsArticleDetailScreen._muted : color,
        ),
      ),
    );
  }
}

class _DocumentSection extends StatelessWidget {
  const _DocumentSection({
    required this.index,
    required this.section,
    required this.accent,
  });

  final int index;
  final InsightsArticleSection section;
  final Color accent;

  Color get _toneBg {
    switch (section.tone) {
      case InsightsSectionTone.tip:
        return const Color(0xFFEDF8F3);
      case InsightsSectionTone.caution:
        return const Color(0xFFFFF7E8);
      case InsightsSectionTone.urgent:
        return const Color(0xFFFFF0F0);
      case InsightsSectionTone.normal:
        return Colors.white;
    }
  }

  Color get _toneBorder {
    switch (section.tone) {
      case InsightsSectionTone.tip:
        return const Color(0xFFB8E0CC);
      case InsightsSectionTone.caution:
        return const Color(0xFFFFE0A8);
      case InsightsSectionTone.urgent:
        return const Color(0xFFFFC4C4);
      case InsightsSectionTone.normal:
        return const Color(0xFFE8E8EC);
    }
  }

  IconData get _toneIcon {
    switch (section.tone) {
      case InsightsSectionTone.tip:
        return Icons.check_circle_outline_rounded;
      case InsightsSectionTone.caution:
        return Icons.info_outline_rounded;
      case InsightsSectionTone.urgent:
        return Icons.priority_high_rounded;
      case InsightsSectionTone.normal:
        return Icons.menu_book_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _toneBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _toneBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  '$index',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(_toneIcon, size: 16, color: accent),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            section.heading,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: InsightsArticleDetailScreen._ink,
                              height: 1.25,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (section.imageAsset != null) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: Image.asset(
                  section.imageAsset!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => ColoredBox(
                    color: accent.withValues(alpha: 0.08),
                    child: Icon(Icons.image_outlined, color: accent),
                  ),
                ),
              ),
            ),
            if (section.imageCaption != null) ...[
              const SizedBox(height: 8),
              Text(
                section.imageCaption!,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.35,
                  fontWeight: FontWeight.w500,
                  color: InsightsArticleDetailScreen._muted,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ],
          if (section.body != null && section.body!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              section.body!,
              style: const TextStyle(
                fontSize: 14.5,
                height: 1.55,
                color: InsightsArticleDetailScreen._ink,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          for (final bullet in section.bullets) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    bullet,
                    style: const TextStyle(
                      fontSize: 14.5,
                      height: 1.45,
                      color: InsightsArticleDetailScreen._ink,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
