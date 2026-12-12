import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/baseball_memo_book_model.dart';
import 'package:lockerroom/model/dakku_layer_model.dart';
import 'package:lockerroom/page/intution_record/baseball_memo_book_detail_page.dart';
import 'package:lockerroom/page/intution_record/widgets/baseball_memo_book_cover_widget.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/services/baseball_memo_book_service.dart';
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

  static const List<({String label, int paper, int accent})> _colorPresets = [
    (label: '베이비 핑크', paper: 0xFFFFF1F7, accent: 0xFFEC4899),
    (label: '크림 버터', paper: 0xFFFEFCE8, accent: 0xFFD97706),
    (label: '소다 스카이', paper: 0xFFF0F9FF, accent: 0xFF0284C7),
    (label: '라일락', paper: 0xFFF5F3FF, accent: 0xFF8B5CF6),
    (label: '민트 크림', paper: 0xFFECFDF5, accent: 0xFF059669),
    (label: '피치 코랄', paper: 0xFFFFF7ED, accent: 0xFFF97316),
    (label: '모노 아이보리', paper: 0xFFF8FAFC, accent: 0xFF475569),
  ];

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
    final team = context.read<TeamProvider>().selectedTeam;
    final teamColor = team?.color ?? BUTTON;
    final titleCtrl = TextEditingController(
      text: '${DateTime.now().year} 원정 직관 다이어리',
    );
    var selectedCover = BaseballMemoCoverTheme.teamMatte;
    var selectedDesign = BaseballMemoType.gingham;
    var selectedPaperVal = Color.lerp(
      Colors.white,
      teamColor,
      0.08,
    )!.toARGB32();
    var selectedAccentVal = teamColor.toARGB32();

    final created = await showModalBottomSheet<BaseballMemoBook>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final isTeamColor = selectedAccentVal == teamColor.toARGB32();
          final previewBook = BaseballMemoBook(
            id: 'preview',
            title: titleCtrl.text,
            coverTheme: selectedCover,
            teamName: team?.symplename ?? 'ILU',
            teamColorValue: teamColor.toARGB32(),
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              18,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  '새 야구 다이어리 만들기',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    SizedBox(
                      width: 78,
                      height: 100,
                      child: BaseballMemoBookCoverWidget(
                        book: previewBook,
                        compact: true,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            controller: titleCtrl,
                            decoration: InputDecoration(
                              hintText: '다이어리 이름',
                              filled: true,
                              fillColor: const Color(0xFFF8FAFC),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color(0xFFE2E8F0),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            '표지 컬러',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: BaseballMemoCoverTheme.values.map((t) {
                              final sel = selectedCover == t;
                              return GestureDetector(
                                onTap: () =>
                                    setModalState(() => selectedCover = t),
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  margin: const EdgeInsets.only(right: 8),
                                  decoration: BoxDecoration(
                                    color: t.resolveBackground(teamColor),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: sel
                                          ? Colors.black87
                                          : Colors.black12,
                                      width: sel ? 2.2 : 1,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  '기본 다이어리 디자인',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      BaseballMemoType.gingham,
                      BaseballMemoType.ticket,
                      BaseballMemoType.pinstripe,
                      BaseballMemoType.nightBoard,
                      BaseballMemoType.gridTape,
                    ].map((d) {
                      final sel = selectedDesign == d;
                      return GestureDetector(
                        onTap: () => setModalState(() => selectedDesign = d),
                        child: Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: sel ? teamColor : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            d.label,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: sel
                                  ? Colors.white
                                  : const Color(0xFF334155),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  '기본 다이어리 색상',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => setModalState(() {
                          selectedPaperVal = Color.lerp(
                            Colors.white,
                            teamColor,
                            0.08,
                          )!.toARGB32();
                          selectedAccentVal = teamColor.toARGB32();
                        }),
                        child: Container(
                          height: 26,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: teamColor,
                            borderRadius: BorderRadius.circular(999),
                            border: isTeamColor
                                ? Border.all(color: Colors.black87, width: 1.8)
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            '응원팀',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      ..._colorPresets.map((c) {
                        final sel =
                            !isTeamColor && selectedAccentVal == c.accent;
                        return GestureDetector(
                          onTap: () => setModalState(() {
                            selectedPaperVal = c.paper;
                            selectedAccentVal = c.accent;
                          }),
                          child: Container(
                            width: 26,
                            height: 26,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              color: Color(c.accent),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: sel ? Colors.black87 : Colors.black12,
                                width: sel ? 2.2 : 1,
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: () {
                    final now = DateTime.now();
                    final newBook = BaseballMemoBook(
                      id: 'book_${now.millisecondsSinceEpoch}',
                      title: titleCtrl.text.trim().isEmpty
                          ? '새 야구 다이어리'
                          : titleCtrl.text.trim(),
                      coverTheme: selectedCover,
                      defaultMemoType: selectedDesign,
                      defaultPaperColorValue: selectedPaperVal,
                      defaultAccentColorValue: selectedAccentVal,
                      teamName: team?.symplename ?? 'ILU',
                      teamColorValue: teamColor.toARGB32(),
                      createdAt: now,
                      updatedAt: now,
                    );
                    Navigator.pop(ctx, newBook);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: teamColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    '다이어리 생성하기',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (created == null || !mounted) return;
    await BaseballMemoBookService.instance.saveBook(created);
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

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF9FAFC),
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          '내 야구 다이어리',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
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
                                  color: Colors.white.withValues(alpha: 0.7),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: const Color(0xFFCBD5E1),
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
                                          alpha: 0.12,
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.add_rounded,
                                        color: teamColor,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      '새 다이어리 만들기',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF64748B),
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
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: const Color(0xFFE2E8F0),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.04),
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
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${book.pages.length}장 기록',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFF64748B),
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
                                            alpha: 0.1,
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
                                            color: teamColor,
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
