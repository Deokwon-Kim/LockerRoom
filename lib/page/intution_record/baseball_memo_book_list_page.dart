import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/baseball_memo_book_model.dart';
import 'package:lockerroom/model/dakku_layer_model.dart';
import 'package:lockerroom/page/intution_record/baseball_memo_book_create_page.dart';
import 'package:lockerroom/page/intution_record/baseball_memo_book_detail_page.dart';
import 'package:lockerroom/page/intution_record/widgets/baseball_memo_book_cover_widget.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/services/baseball_memo_book_service.dart';
import 'package:lockerroom/services/dev_analytics_service.dart';
import 'package:provider/provider.dart';

class BaseballMemoBookListPage extends StatefulWidget {
  const BaseballMemoBookListPage({super.key});

  @override
  State<BaseballMemoBookListPage> createState() =>
      _BaseballMemoBookListPageState();
}

class _BaseballMemoBookListPageState extends State<BaseballMemoBookListPage>
    with SingleTickerProviderStateMixin {
  List<BaseballMemoBook> _books = [];
  bool _loading = true;

  // 3D 표지 열림 애니메이션 상태
  late final AnimationController _openController;
  BaseballMemoBook? _openingBook;

  @override
  void initState() {
    super.initState();
    _openController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _loadBooks();
  }

  @override
  void dispose() {
    _openController.dispose();
    super.dispose();
  }

  Future<void> _loadBooks() async {
    setState(() => _loading = true);
    final loaded = await BaseballMemoBookService.instance.fetchBooks();
    if (!mounted) return;
    if (loaded.isEmpty) {
      final team = context.read<TeamProvider>().selectedTeam;
      final now = DateTime.now();
      final teamColorVal = team?.color.toARGB32() ?? BUTTON.toARGB32();
      final defaultBook = BaseballMemoBook(
        id: 'book_${now.millisecondsSinceEpoch}',
        title: '${now.year} 시즌 직관 다이어리',
        coverTheme: BaseballMemoCoverTheme.teamMatte,
        defaultMemoType: BaseballMemoType.gingham,
        defaultPaperColorValue: team != null
            ? Color.lerp(Colors.white, team.color, 0.08)!.toARGB32()
            : 0xFFFFF1F7,
        defaultAccentColorValue: teamColorVal,
        teamName: team?.symplename ?? 'ILU',
        teamColorValue: teamColorVal,
        createdAt: now,
        updatedAt: now,
      );
      await BaseballMemoBookService.instance.saveBook(defaultBook);
      if (!mounted) return;
      setState(() {
        _books = [defaultBook];
        _loading = false;
      });
      return;
    }
    setState(() {
      _books = loaded;
      _loading = false;
    });
  }

  Future<void> _openBookWithCoverFlip(BaseballMemoBook book) async {
    if (_openingBook != null) return;
    setState(() => _openingBook = book);
    await _openController.forward(from: 0);
    if (!mounted) return;

    final updated = await Navigator.push<BaseballMemoBook>(
      context,
      PageRouteBuilder(
        settings: const RouteSettings(name: '야구메모북_상세'),
        pageBuilder: (_, _, _) => BaseballMemoBookDetailPage(book: book),
        transitionsBuilder: (_, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 200),
      ),
    );
    _openController.reset();
    if (!mounted) return;
    setState(() {
      _openingBook = null;
      if (updated != null) {
        final idx = _books.indexWhere((b) => b.id == updated.id);
        if (idx >= 0) _books[idx] = updated;
      }
    });
  }

  Future<void> _showCreateBookSheet() async {
    final created = await Navigator.push<BaseballMemoBook>(
      context,
      MaterialPageRoute(
        settings: const RouteSettings(name: '야구메모북_생성'),
        fullscreenDialog: true,
        builder: (_) => const BaseballMemoBookCreatePage(),
      ),
    );

    if (created == null || !mounted) return;
    await BaseballMemoBookService.instance.saveBook(created);
    DevAnalyticsService.instance.logUsage(
      category: 'diary_cover',
      key: created.coverStyle.name,
      label: created.coverStyle.label,
    );
    setState(() => _books.insert(0, created));
  }

  @override
  Widget build(BuildContext context) {
    final team = context.watch<TeamProvider>().selectedTeam;
    final teamColor = team?.color ?? BUTTON;
    final teamName = team?.symplename ?? 'ILU';

    final totalPages = _books.fold<int>(0, (s, b) => s + b.pages.length);
    final totalWins = _books.fold<int>(0, (s, b) => s + b.record.wins);
    final totalLosses = _books.fold<int>(0, (s, b) => s + b.record.losses);
    final decided = totalWins + totalLosses;
    final winRate = decided > 0 ? ((totalWins / decided) * 100).round() : 0;

    final pageBg = context.isDarkMode ? context.bgColor : const Color(0xFFF9FAFC);
    final readableTeam = context.readableColor(teamColor);

    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        backgroundColor: pageBg,
        foregroundColor: context.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          '내 야구 다이어리',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: context.textPrimary,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ElevatedButton.icon(
              onPressed: _showCreateBookSheet,
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text(
                '새 다이어리',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: teamColor,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          _loading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _loadBooks,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              teamColor,
                              Color.lerp(teamColor, Colors.black, 0.22)!,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$teamName 직관 다이어리',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '총 ${_books.length}권 · $totalPages장의 기록',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    '$winRate%',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    '통합 승요율',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.9,
                                      ),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 14,
                              childAspectRatio: 0.65,
                            ),
                        itemCount: _books.length + 1,
                        itemBuilder: (context, idx) {
                          if (idx == _books.length) {
                            return GestureDetector(
                              onTap: _showCreateBookSheet,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: context.isDarkMode
                                      ? context.cardColor.withValues(alpha: 0.7)
                                      : Colors.white.withValues(alpha: 0.7),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: context.borderColor,
                                    width: 1.5,
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: teamColor.withValues(
                                          alpha: context.isDarkMode
                                              ? 0.24
                                              : 0.12,
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.add_rounded,
                                        color: readableTeam,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '새 다이어리 만들기',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: context.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }

                          final book = _books[idx];
                          final rec = book.record;
                          return GestureDetector(
                            onTap: () => _openBookWithCoverFlip(book),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: context.cardColor,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: context.borderColor,
                                ),
                                boxShadow: context.isDarkMode
                                    ? null
                                    : [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.04,
                                          ),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: BaseballMemoBookCoverWidget(
                                      book: book,
                                      compact: true,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    book.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: context.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${book.pages.length}장 기록',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: context.textSecondary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: teamColor.withValues(
                                            alpha: context.isDarkMode
                                                ? 0.24
                                                : 0.1,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Text(
                                          '${rec.wins}승 ${rec.losses}패',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            color: readableTeam,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

          // 3D 표지 열림(Cover Flip) 애니메이션 오버레이
          if (_openingBook != null)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.35),
                alignment: Alignment.center,
                child: AnimatedBuilder(
                  animation: _openController,
                  builder: (context, _) {
                    final t = Curves.easeInOutCubic.transform(
                      _openController.value,
                    );
                    final angle = t * (math.pi * 0.55);
                    return SizedBox(
                      width: 240,
                      height: 310,
                      child: Stack(
                        children: [
                          // 아래에 깔리는 속지
                          Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFDF8),
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 18,
                                ),
                              ],
                            ),
                          ),
                          // 왼쪽 축으로 회전하며 열리는 표지
                          Transform(
                            alignment: Alignment.centerLeft,
                            transform: Matrix4.identity()
                              ..setEntry(3, 2, 0.0014)
                              ..rotateY(angle),
                            child: Opacity(
                              opacity: (1.0 - t * 0.65).clamp(0.0, 1.0),
                              child: BaseballMemoBookCoverWidget(
                                book: _openingBook!,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
