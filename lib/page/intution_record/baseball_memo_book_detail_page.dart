import 'package:flutter/material.dart';
import 'package:lockerroom/model/baseball_memo_book_model.dart';
import 'package:lockerroom/model/dakku_layer_model.dart';
import 'package:lockerroom/page/intution_record/baseball_memo_book_create_page.dart';
import 'package:lockerroom/page/intution_record/baseball_memo_studio_page.dart';
import 'package:lockerroom/page/intution_record/widgets/baseball_memo_sheet_widget.dart';
import 'package:lockerroom/page/intution_record/widgets/dakku_sticker_widget.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/services/baseball_memo_book_service.dart';
import 'package:lockerroom/services/dev_analytics_service.dart';
import 'package:provider/provider.dart';
import 'package:toastification/toastification.dart';

class BaseballMemoBookDetailPage extends StatefulWidget {
  final BaseballMemoBook book;

  const BaseballMemoBookDetailPage({super.key, required this.book});

  @override
  State<BaseballMemoBookDetailPage> createState() =>
      _BaseballMemoBookDetailPageState();
}

class _BaseballMemoBookDetailPageState
    extends State<BaseballMemoBookDetailPage> {
  late BaseballMemoBook _book;
  late PageController _pageController;
  int _currentIndex = 0;
  bool _isGridMode = false;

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
    _book = widget.book;
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _persistBook(BaseballMemoBook updated) async {
    setState(() => _book = updated);
    await BaseballMemoBookService.instance.saveBook(updated);
  }

  Future<void> _addNewPage() async {
    final team = context.read<TeamProvider>().selectedTeam;
    final now = DateTime.now();
    final today =
        '${now.year}.${now.month.toString().padLeft(2, '0')}.${now.day.toString().padLeft(2, '0')}';

    final seedData = BaseballMemoData(
      type: _book.defaultMemoType,
      date: today,
      stadium: team?.stadium ?? '잠실야구장',
      awayTeam: '원정',
      homeTeam: team?.symplename ?? '홈',
      paperColorValue: _book.defaultPaperColorValue,
      accentColorValue: _book.defaultAccentColorValue,
      teamAccentColorValue:
          team?.color.toARGB32() ?? _book.teamColorValue,
      teamLabel: team?.symplename ?? _book.teamName,
    );

    final result = await Navigator.push<BaseballMemoStudioResult>(
      context,
      MaterialPageRoute(
        builder: (_) => BaseballMemoStudioPage(
          initialMemoData: seedData,
          returnResultOnSave: true,
        ),
      ),
    );
    if (result == null || !mounted) return;

    final newPage = BaseballMemoBookPage(
      id: 'page_${DateTime.now().millisecondsSinceEpoch}',
      memoData: result.memoData,
      dakkuLayers: result.layers,
      strokes: result.strokes,
      updatedAt: DateTime.now(),
    );
    final updatedPages = [..._book.pages, newPage];
    final updated = _book.copyWith(
      pages: updatedPages,
      updatedAt: DateTime.now(),
    );
    await _persistBook(updated);
    DevAnalyticsService.instance.logUsage(
      category: 'diary_sheet',
      key: result.memoData.type.name,
      label: result.memoData.type.label,
    );
    setState(() {
      _isGridMode = false;
      _currentIndex = updatedPages.length - 1;
    });
    if (_pageController.hasClients) {
      _pageController.jumpToPage(_currentIndex);
    }
  }

  Future<void> _editCurrentPage() async {
    if (_book.pages.isEmpty) return;
    final page = _book.pages[_currentIndex];
    final result = await Navigator.push<BaseballMemoStudioResult>(
      context,
      MaterialPageRoute(
        builder: (_) => BaseballMemoStudioPage(
          initialMemoData: page.memoData,
          initialLayers: page.dakkuLayers,
          initialStrokes: page.strokes,
          returnResultOnSave: true,
        ),
      ),
    );
    if (result == null || !mounted) return;

    final updatedPages = List<BaseballMemoBookPage>.from(_book.pages);
    updatedPages[_currentIndex] = page.copyWith(
      memoData: result.memoData,
      dakkuLayers: result.layers,
      strokes: result.strokes,
      updatedAt: DateTime.now(),
    );
    await _persistBook(
      _book.copyWith(pages: updatedPages, updatedAt: DateTime.now()),
    );
  }

  Future<void> _deleteCurrentPage() async {
    if (_book.pages.isEmpty) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          '이 다이어리를 삭제할까요?',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        content: const Text('삭제한 다이어리 페이지는 복구할 수 없어요.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              '삭제',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    final updatedPages = List<BaseballMemoBookPage>.from(_book.pages)
      ..removeAt(_currentIndex);
    final nextIndex = updatedPages.isEmpty
        ? 0
        : _currentIndex.clamp(0, updatedPages.length - 1);
    await _persistBook(
      _book.copyWith(pages: updatedPages, updatedAt: DateTime.now()),
    );
    setState(() => _currentIndex = nextIndex);
    if (mounted) {
      toastification.show(
        context: context,
        type: ToastificationType.info,
        title: const Text('다이어리 페이지를 삭제했어요'),
      );
    }
  }

  void _updateCurrentPageStyle({
    BaseballMemoType? type,
    int? paperColorValue,
    int? accentColorValue,
  }) {
    if (_book.pages.isEmpty) return;
    final page = _book.pages[_currentIndex];
    final updatedPages = List<BaseballMemoBookPage>.from(_book.pages);
    updatedPages[_currentIndex] = page.copyWith(
      memoData: page.memoData.copyWith(
        type: type,
        paperColorValue: paperColorValue,
        accentColorValue: accentColorValue,
      ),
      updatedAt: DateTime.now(),
    );
    _persistBook(
      _book.copyWith(pages: updatedPages, updatedAt: DateTime.now()),
    );
  }

  Future<void> _editBookMeta() async {
    final updated = await Navigator.push<BaseballMemoBook>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => BaseballMemoBookCreatePage(initialBook: _book),
      ),
    );
    if (updated == null || !mounted) return;
    await _persistBook(updated);
    if (!mounted) return;
    toastification.show(
      context: context,
      type: ToastificationType.success,
      title: const Text('다이어리 표지·정보를 수정했어요!'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final teamColor =
        context.watch<TeamProvider>().selectedTeam?.color ?? _book.teamColor;
    final rec = _book.record;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _book);
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF9FAFC),
        appBar: AppBar(
          backgroundColor: const Color(0xFFF9FAFC),
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 19),
            onPressed: () => Navigator.pop(context, _book),
          ),
          title: Text(
            _book.title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
          ),
          actions: [
            IconButton(
              tooltip: '표지 · 이름 수정',
              onPressed: _editBookMeta,
              icon: const Icon(Icons.edit_outlined, size: 20),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: ElevatedButton.icon(
                onPressed: _addNewPage,
                icon: const Icon(Icons.add_rounded, size: 17),
                label: const Text(
                  '새 페이지',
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
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        _segTab(
                          label: '한 장씩 보기',
                          active: !_isGridMode,
                          onTap: () => setState(() => _isGridMode = false),
                        ),
                        _segTab(
                          label: '모아보기',
                          active: _isGridMode,
                          onTap: () => setState(() => _isGridMode = true),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: teamColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${rec.wins}승 ${rec.losses}패${rec.draws > 0 ? ' ${rec.draws}무' : ''}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: teamColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _book.pages.isEmpty
                  ? _buildEmptyState(teamColor)
                  : _isGridMode
                  ? _buildGridView(teamColor)
                  : _buildFlipView(teamColor),
            ),
          ],
        ),
      ),
    );
  }

  Widget _segTab({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 4,
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: active ? const Color(0xFF0F172A) : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(Color teamColor) {
    final team = context.read<TeamProvider>().selectedTeam;
    final now = DateTime.now();
    final today =
        '${now.year}.${now.month.toString().padLeft(2, '0')}.${now.day.toString().padLeft(2, '0')}';
    final previewData = BaseballMemoData(
      type: _book.defaultMemoType,
      date: today,
      stadium: team?.stadium ?? '잠실야구장',
      awayTeam: '원정',
      homeTeam: team?.symplename ?? (_book.teamName.isEmpty ? '홈' : _book.teamName),
      paperColorValue: _book.defaultPaperColorValue,
      accentColorValue: _book.defaultAccentColorValue,
      teamAccentColorValue: team?.color.toARGB32() ?? _book.teamColorValue,
      teamLabel: team?.symplename ?? _book.teamName,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: GestureDetector(
                onTap: _addNewPage,
                child: AspectRatio(
                  aspectRatio: 0.86,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: IgnorePointer(
                      child: BaseballMemoSheetWidget(data: previewData),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _addNewPage,
              icon: const Icon(Icons.edit_note_rounded, size: 20),
              label: const Text(
                '이 속지로 작성 · 꾸미기',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: teamColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFlipView(Color teamColor) {
    final currentPage = _book.pages[_currentIndex];
    final designTypes = [
      BaseballMemoType.gingham,
      BaseballMemoType.ticket,
      BaseballMemoType.pinstripe,
      BaseballMemoType.nightBoard,
      BaseballMemoType.gridTape,
    ];
    final teamPaperVal = Color.lerp(
      Colors.white,
      teamColor,
      0.08,
    )!.toARGB32();
    final isTeamColor =
        currentPage.memoData.accentColorValue == teamColor.toARGB32();

    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            itemCount: _book.pages.length,
            onPageChanged: (i) => setState(() => _currentIndex = i),
            itemBuilder: (context, idx) {
              final page = _book.pages[idx];
              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 6,
                  ),
                  child: AspectRatio(
                    aspectRatio: 0.88,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned.fill(
                              child: BaseballMemoSheetWidget(
                                data: page.memoData,
                              ),
                            ),
                            ...page.dakkuLayers.map((layer) {
                              return Positioned(
                                left: layer.nx * constraints.maxWidth - 40,
                                top: layer.ny * constraints.maxHeight - 20,
                                child: Transform.rotate(
                                  angle: layer.rotation,
                                  child: Transform.scale(
                                    scale: layer.scale,
                                    child: DakkuStickerItemWidget(layer: layer),
                                  ),
                                ),
                              );
                            }),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        // 페이지 인디케이터 + 편집/삭제 버튼
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: List.generate(_book.pages.length, (i) {
                  final active = i == _currentIndex;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    margin: const EdgeInsets.only(right: 5),
                    width: active ? 18 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: active ? teamColor : const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  );
                }),
              ),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _editCurrentPage,
                    icon: const Icon(Icons.edit_outlined, size: 15),
                    label: const Text(
                      '이 장 편집',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1E293B),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    onPressed: _deleteCurrentPage,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: Colors.redAccent,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // 빠른 디자인 & 컬러 전환 바
        Container(
          margin: const EdgeInsets.fromLTRB(16, 4, 16, 14),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: designTypes.map((t) {
                    final sel = currentPage.memoData.type == t;
                    return GestureDetector(
                      onTap: () => _updateCurrentPageStyle(type: t),
                      child: Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: sel ? teamColor : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          t.label,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: sel ? Colors.white : const Color(0xFF334155),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => _updateCurrentPageStyle(
                        paperColorValue: teamPaperVal,
                        accentColorValue: teamColor.toARGB32(),
                      ),
                      child: Container(
                        height: 24,
                        padding: const EdgeInsets.symmetric(horizontal: 9),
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
                          !isTeamColor &&
                          currentPage.memoData.accentColorValue == c.accent;
                      return GestureDetector(
                        onTap: () => _updateCurrentPageStyle(
                          paperColorValue: c.paper,
                          accentColorValue: c.accent,
                        ),
                        child: Container(
                          width: 24,
                          height: 24,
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
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGridView(Color teamColor) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.78,
      ),
      itemCount: _book.pages.length,
      itemBuilder: (context, idx) {
        final page = _book.pages[idx];
        final d = page.memoData;
        return GestureDetector(
          onTap: () {
            setState(() {
              _currentIndex = idx;
              _isGridMode = false;
            });
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (_pageController.hasClients) {
                _pageController.jumpToPage(idx);
              }
            });
          },
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                Expanded(
                  child: IgnorePointer(
                    child: BaseballMemoSheetWidget(data: d, compact: true),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      d.date,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    Text(
                      d.awayScore != null && d.homeScore != null
                          ? '${d.awayScore}:${d.homeScore}'
                          : d.awayTeam,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        color: teamColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
