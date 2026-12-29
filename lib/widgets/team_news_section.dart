import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/team_model.dart';
import 'package:lockerroom/model/team_news_model.dart';
import 'package:lockerroom/page/news/team_news_detail_page.dart';
import 'package:lockerroom/page/news/team_news_list_page.dart';
import 'package:lockerroom/provider/team_news_provider.dart';
import 'package:provider/provider.dart';

/// 기사 원문을 앱 내부 상세 페이지(WebView)로 열기
Future<void> openNewsArticle(
  BuildContext context,
  TeamNewsModel article,
) async {
  if (article.url.trim().isEmpty) return;
  await Navigator.push(
    context,
    MaterialPageRoute(settings: const RouteSettings(name: '팀뉴스_상세'), builder: (_) => TeamNewsDetailPage(article: article)),
  );
}

class NewsCategoryBadge extends StatelessWidget {
  final NewsCategory category;

  const NewsCategoryBadge({super.key, required this.category});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final Color fg;
    final Color bg;
    switch (category) {
      case NewsCategory.game:
        fg = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF1E3A5F);
        bg = isDark
            ? const Color(0xFF94A3B8).withValues(alpha: 0.16)
            : const Color(0xFF1E3A5F).withValues(alpha: 0.09);
      case NewsCategory.transfer:
        fg = isDark ? const Color(0xFFE05A4E) : const Color(0xFFC9473B);
        bg = isDark
            ? const Color(0xFFE05A4E).withValues(alpha: 0.16)
            : const Color(0xFFFDF2F1);
      case NewsCategory.player:
      case NewsCategory.all:
        fg = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
        bg = isDark
            ? const Color(0xFF94A3B8).withValues(alpha: 0.14)
            : const Color(0xFFF1F5F9);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        category.label,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.1,
          color: fg,
          height: 1.1,
        ),
      ),
    );
  }
}

class TeamNewsSection extends StatefulWidget {
  final TeamModel selectedTeam;

  const TeamNewsSection({super.key, required this.selectedTeam});

  @override
  State<TeamNewsSection> createState() => _TeamNewsSectionState();
}

class _TeamNewsSectionState extends State<TeamNewsSection> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<TeamNewsProvider>().loadTeamNews(
        widget.selectedTeam.symplename,
      );
    });
  }

  @override
  void didUpdateWidget(covariant TeamNewsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedTeam.symplename != widget.selectedTeam.symplename) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<TeamNewsProvider>().loadTeamNews(
          widget.selectedTeam.symplename,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final team = widget.selectedTeam;
    final teamColor = team.color;
    final isDark = context.isDarkMode;
    final cardBg = isDark ? const Color(0xFF162138) : Colors.white;
    final ruleColor = isDark
        ? const Color(0xFF24324F)
        : const Color(0xFFE2E8F0);
    final fg = isDark ? Colors.white : const Color(0xFF0D1526);
    final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final coral = isDark ? const Color(0xFFE05A4E) : const Color(0xFFC9473B);

    return Consumer<TeamNewsProvider>(
      builder: (context, np, _) {
        final newsList = np.newsForTeam(team.symplename);
        final isLoading = np.isLoading(team.symplename);
        final error = np.errorForTeam(team.symplename);

        return SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'TEAM NEWS',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                      color: muted,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      '${team.symplename} 주요뉴스',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.2,
                        color: fg,
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: teamColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            color: coral,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'LIVE',
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                            color: WHITE,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          settings: const RouteSettings(name: '팀뉴스_목록'),
                          builder: (_) => TeamNewsListPage(initialTeam: team),
                        ),
                      );
                    },
                    child: Text(
                      '전체 →',
                      style: TextStyle(
                        color: muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 11),
              if (isLoading && newsList.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: ruleColor),
                  ),
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: fg,
                      ),
                    ),
                  ),
                )
              else if (error != null && newsList.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: ruleColor),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          error,
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                      ),
                      TextButton(
                        onPressed: () => np.loadTeamNews(
                          team.symplename,
                          forceRefresh: true,
                        ),
                        child: Text(
                          '다시 시도',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: coral,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else if (newsList.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: ruleColor),
                  ),
                  child: Text(
                    '현재 표시할 최신 뉴스가 없습니다.',
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                )
              else
                _RollingNewsCard(articles: newsList, teamColor: teamColor),
            ],
          ),
        );
      },
    );
  }
}

class _RollingNewsCard extends StatefulWidget {
  final List<TeamNewsModel> articles;
  final Color teamColor;

  const _RollingNewsCard({required this.articles, required this.teamColor});

  @override
  State<_RollingNewsCard> createState() => _RollingNewsCardState();
}

class _RollingNewsCardState extends State<_RollingNewsCard>
    with WidgetsBindingObserver {
  Timer? _timer;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startTimer();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_timer == null || !_timer!.isActive) {
        _startTimer();
      }
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void didUpdateWidget(covariant _RollingNewsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.articles != widget.articles) {
      _currentIndex = 0;
      _timer?.cancel();
      _startTimer();
    }
  }

  void _startTimer() {
    if (widget.articles.length <= 1) return;
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      setState(() {
        _currentIndex = (_currentIndex + 1) % widget.articles.length;
      });
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final cardBg = isDark ? const Color(0xFF162138) : Colors.white;
    final ruleColor = isDark
        ? const Color(0xFF24324F)
        : const Color(0xFFE2E8F0);
    final fg = isDark ? Colors.white : const Color(0xFF0D1526);
    final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final coral = isDark ? const Color(0xFFE05A4E) : const Color(0xFFC9473B);

    final total = widget.articles.length;
    final activeIdx = _currentIndex % total;
    final article = widget.articles[activeIdx];
    final dotCount = total > 4 ? 4 : total;
    final activeDot = activeIdx % dotCount;

    final subArticles = <TeamNewsModel>[];
    if (total > 1) {
      for (int i = 1; i <= 2 && i < total; i++) {
        subArticles.add(widget.articles[(activeIdx + i) % total]);
      }
    }

    return Column(
      children: [
        // 대표 기사 솔리드 카드 (그라데이션 제거 · 좌측 3px 응원팀 컬러 레일)
        InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: () => openNewsArticle(context, article),
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: ruleColor),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 3, color: widget.teamColor),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
                      child: ClipRect(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 380),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, animation) {
                            final isIncoming =
                                child.key == ValueKey(article.id);
                            final offsetAnimation = Tween<Offset>(
                              begin: isIncoming
                                  ? const Offset(0, 0.35)
                                  : const Offset(0, -0.35),
                              end: Offset.zero,
                            ).animate(animation);
                            return SlideTransition(
                              position: offsetAnimation,
                              child: FadeTransition(
                                opacity: animation,
                                child: child,
                              ),
                            );
                          },
                          child: Column(
                            key: ValueKey(article.id),
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  NewsCategoryBadge(category: article.category),
                                  const SizedBox(width: 7),
                                  Expanded(
                                    child: Text(
                                      article.relativeTimeText,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: muted,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 16,
                                    color: muted,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                article.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: fg,
                                  height: 1.42,
                                  letterSpacing: -0.25,
                                ),
                              ),
                              const SizedBox(height: 11),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      article.source,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: muted,
                                      ),
                                    ),
                                  ),
                                  if (dotCount > 1)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: List.generate(dotCount, (i) {
                                        final isOn = i == activeDot;
                                        return GestureDetector(
                                          onTap: () {
                                            setState(() => _currentIndex = i);
                                            _timer?.cancel();
                                            _startTimer();
                                          },
                                          child: AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 220,
                                            ),
                                            margin: const EdgeInsets.only(
                                              left: 4,
                                            ),
                                            width: isOn ? 16 : 6,
                                            height: 2.5,
                                            decoration: BoxDecoration(
                                              color: isOn ? fg : ruleColor,
                                              borderRadius:
                                                  BorderRadius.circular(2),
                                            ),
                                          ),
                                        );
                                      }),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // 하위 기사 2건 (오픈 헤어라인 에디토리얼 리스트)
        if (subArticles.isNotEmpty) ...[
          const SizedBox(height: 6),
          for (int i = 0; i < subArticles.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: ruleColor),
            InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => openNewsArticle(context, subArticles[i]),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  2,
                  11,
                  2,
                  i == subArticles.length - 1 ? 4 : 11,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 22,
                      child: Text(
                        '0${i + 2}',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: coral,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            subArticles[i].title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                              color: fg,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${subArticles[i].category.label} · ${subArticles[i].relativeTimeText} · ${subArticles[i].source}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.2,
                              fontWeight: FontWeight.w600,
                              color: muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(Icons.chevron_right_rounded, size: 16, color: muted),
                  ],
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}
