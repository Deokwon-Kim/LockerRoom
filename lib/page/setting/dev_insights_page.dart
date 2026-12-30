import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lockerroom/model/baseball_memo_book_model.dart';
import 'package:lockerroom/model/dakku_layer_model.dart';
import 'package:lockerroom/page/intution_record/baseball_four_cut_studio_page.dart';
import 'package:lockerroom/page/intution_record/widgets/baseball_memo_book_cover_widget.dart';
import 'package:lockerroom/page/intution_record/widgets/baseball_memo_sheet_widget.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/services/dev_analytics_service.dart';
import 'package:provider/provider.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';

class DevInsightsPage extends StatefulWidget {
  const DevInsightsPage({super.key});

  @override
  State<DevInsightsPage> createState() => _DevInsightsPageState();
}

class _DevInsightsPageState extends State<DevInsightsPage> {
  static const String _devEmail = 'kdw0032@gmail.com';

  bool _loading = true;
  bool _syncing = false;
  String _syncStatus = '';
  String? _error;
  List<DevUsageStatItem> _stats = [];
  DevSyncMeta? _syncMeta;
  int? _daysFilter; // null: 전체, 30: 30일, 7: 7일
  int _mainTab = 0; // 0: 통합 요약, 1: 디자인, 2: 퀴즈, 3: 직관기록
  String _designSub = 'diary_cover';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        DevAnalyticsService.instance.fetchAllStats(),
        DevAnalyticsService.instance.fetchSyncMeta(),
      ]);
      if (!mounted) return;
      setState(() {
        _stats = results[0] as List<DevUsageStatItem>;
        _syncMeta = results[1] as DevSyncMeta?;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _runHistoricalSync() async {
    if (_syncing) return;
    setState(() {
      _syncing = true;
      _syncStatus = '기존 데이터 조회 준비 중...';
    });
    try {
      final meta = await DevAnalyticsService.instance.syncHistoricalData(
        onProgress: (status) {
          if (!mounted) return;
          setState(() => _syncStatus = status);
        },
      );
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      LiquidGlassToast.show(context, '기존 데이터 동기화 완료 (다이어리 ${meta.diaryBooks}권 · 속지 ${meta.diarySheets}장 · 직관 ${meta.attendances}건 · 네컷 ${meta.fourCuts}건 · 퀴즈 ${meta.quizzes}건 · 모의고사 ${meta.mockExams}건)');
    } catch (e) {
      if (!mounted) return;
      LiquidGlassToast.show(context, '동기화 실패: $e');
    } finally {
      if (mounted) {
        setState(() {
          _syncing = false;
          _syncStatus = '';
        });
      }
    }
  }

  List<DevUsageStatItem> _byCategory(String category) {
    final list = _stats
        .where((s) => s.category == category && s.countForDays(_daysFilter) > 0)
        .toList();
    list.sort(
      (a, b) =>
          b.countForDays(_daysFilter).compareTo(a.countForDays(_daysFilter)),
    );
    return list;
  }

  int _sumCategory(String category) {
    return _byCategory(
      category,
    ).fold(0, (acc, e) => acc + e.countForDays(_daysFilter));
  }

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email;
    if (email != _devEmail) {
      return Scaffold(
        appBar: AppBar(title: const Text('접근 제한')),
        body: const Center(child: Text('개발자 전용 화면입니다.')),
      );
    }

    final team = context.watch<TeamProvider>().selectedTeam;
    final teamColor = team?.color ?? const Color(0xFF1E293B);
    final teamName = team?.symplename ?? '두산';

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '개발자 통합 통계',
              style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFF3E8FF),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'DEV ONLY',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF7C3AED),
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  '통계를 불러오지 못했습니다.\n$_error',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
                children: [
                  Row(
                    children: [
                      _periodChip('전체 누적', null),
                      const SizedBox(width: 6),
                      _periodChip('30일', 30),
                      const SizedBox(width: 6),
                      _periodChip('7일', 7),
                      const Spacer(),
                      const Text(
                        '실시간 집계',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildSyncBanner(),
                  const SizedBox(height: 12),
                  _buildMainTabs(),
                  const SizedBox(height: 14),
                  if (_mainTab == 0)
                    _buildSummaryTab()
                  else if (_mainTab == 1)
                    _buildDesignTab(teamColor, teamName)
                  else if (_mainTab == 2)
                    _buildQuizTab()
                  else
                    _buildIntuitionTab(),
                ],
              ),
            ),
    );
  }

  Widget _periodChip(String label, int? days) {
    final sel = _daysFilter == days;
    return GestureDetector(
      onTap: () => setState(() => _daysFilter = days),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: sel ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: sel ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: sel ? Colors.white : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }

  Widget _buildSyncBanner() {
    final meta = _syncMeta;
    final syncedAt = meta?.lastSyncedAt;
    final dateText = syncedAt == null
        ? '아직 기존 Firestore 데이터가 동기화되지 않았어요.'
        : '마지막 동기화: ${syncedAt.year}.${syncedAt.month.toString().padLeft(2, '0')}.${syncedAt.day.toString().padLeft(2, '0')} '
            '${syncedAt.hour.toString().padLeft(2, '0')}:${syncedAt.minute.toString().padLeft(2, '0')} · '
            '다이어리 ${meta!.diaryBooks}권 / 속지 ${meta.diarySheets}장 / 직관 ${meta.attendances}건 / 네컷 ${meta.fourCuts}건 / 퀴즈 ${meta.quizzes}건 / 모의고사 ${meta.mockExams}건';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFFF3E8FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.sync_rounded,
              size: 18,
              color: Color(0xFF7C3AED),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _syncing ? _syncStatus : dateText,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF334155),
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  '중복 합산 없이 기존 데이터와 실시간 통계를 통합합니다 (포토북·스캔여부는 실시간분부터 집계)',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: _syncing ? null : _runHistoricalSync,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF7C3AED),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: _syncing
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    syncedAt == null ? '기존 데이터 연동' : '재동기화',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainTabs() {
    const labels = ['통합 요약', '디자인', '퀴즈', '직관기록'];
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF2F6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: List.generate(labels.length, (i) {
          final sel = _mainTab == i;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _mainTab = i),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: sel ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: sel
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  labels[i],
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: sel
                        ? const Color(0xFF0F172A)
                        : const Color(0xFF64748B),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildSummaryTab() {
    final sourceTotal = _sumCategory('intuition_source');
    final stadiumTotal = _sumCategory('intuition_stadium');
    final totalIntuition =
        sourceTotal >= stadiumTotal ? sourceTotal : stadiumTotal;
    final totalQuiz = _sumCategory('quiz_mode');
    final totalMockExam = _sumCategory('mock_exam_team');
    final totalDiary = _sumCategory('diary_cover');
    final totalCreative = _sumCategory('four_cut') + _sumCategory('photobook');
    final topCover = _byCategory('diary_cover').firstOrNull;
    final topFourCut = _byCategory('four_cut').firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _kpiCard(
                '직관 기록',
                '$totalIntuition건',
                '스캔+직접입력+기존',
                const Color(0xFF2563EB),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _kpiCard(
                '퀴즈 · 모의고사',
                '$totalQuiz회',
                '모의고사 $totalMockExam회 포함',
                const Color(0xFF7C3AED),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _kpiCard(
                '다이어리 생성',
                '$totalDiary권',
                topCover != null ? '1위: ${topCover.label}' : '집계 대기 중',
                const Color(0xFF059669),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _kpiCard(
                '네컷 · 포토북',
                '$totalCreative건',
                topFourCut != null ? '1위: ${topFourCut.label}' : '집계 대기 중',
                const Color(0xFFE11D48),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _barPanel('전체 기능별 사용 비중', [
          ('퀴즈 플레이', (totalQuiz - totalMockExam).clamp(0, totalQuiz), const Color(0xFF7C3AED)),
          ('구단별 모의고사', totalMockExam, const Color(0xFF0F766E)),
          ('직관 기록 등록', totalIntuition, const Color(0xFF2563EB)),
          ('다이어리 · 네컷 · 포토북', totalDiary + totalCreative, const Color(0xFFE11D48)),
        ]),
      ],
    );
  }

  Widget _buildDesignTab(Color teamColor, String teamName) {
    final subTabs = [
      ('diary_cover', '다이어리 표지'),
      ('diary_sheet', '다이어리 속지'),
      ('four_cut', '야구네컷'),
      ('four_cut_design', '네컷 프레임'),
      ('four_cut_layout', '네컷 그리드'),
      ('photobook', '포토북'),
    ];
    final items = _byCategory(_designSub);
    final total = items.fold(0, (a, b) => a + b.countForDays(_daysFilter));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: subTabs.map((t) {
            final sel = _designSub == t.$1;
            return GestureDetector(
              onTap: () => setState(() => _designSub = t.$1),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: sel ? const Color(0xFFEFF6FF) : Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: sel
                        ? const Color(0xFF93C5FD)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Text(
                  t.$2,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: sel
                        ? const Color(0xFF2563EB)
                        : const Color(0xFF64748B),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          _emptyBox('아직 집계된 디자인 사용 데이터가 없습니다.')
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.78,
            ),
            itemBuilder: (_, idx) {
              final item = items[idx];
              final cnt = item.countForDays(_daysFilter);
              final pct = total == 0 ? 0 : ((cnt / total) * 100).round();
              return Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: idx == 0
                                ? const Color(0xFFFEF3C7)
                                : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${idx + 1}위 · $pct%',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: idx == 0
                                  ? const Color(0xFFB45309)
                                  : const Color(0xFF334155),
                            ),
                          ),
                        ),
                        Text(
                          '$cnt회',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF2563EB),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: _buildRealDesignPreview(
                            item,
                            teamColor,
                            teamName,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildRealDesignPreview(
    DevUsageStatItem item,
    Color teamColor,
    String teamName,
  ) {
    final now = DateTime.now();
    if (item.category == 'diary_cover') {
      final style = BaseballMemoCoverStyle.values.firstWhere(
        (e) => e.name == item.key,
        orElse: () => BaseballMemoCoverStyle.classicDiamond,
      );
      return AspectRatio(
        aspectRatio: 0.74,
        child: BaseballMemoBookCoverWidget(
          compact: true,
          book: BaseballMemoBook(
            id: 'stat_${item.key}',
            title: '${now.year} 나의 직관 일기',
            coverStyle: style,
            teamName: teamName,
            teamColorValue: teamColor.toARGB32(),
            createdAt: now,
            updatedAt: now,
          ),
        ),
      );
    }
    if (item.category == 'diary_sheet') {
      final type = BaseballMemoType.values.firstWhere(
        (e) => e.name == item.key,
        orElse: () => BaseballMemoType.gingham,
      );
      return AspectRatio(
        aspectRatio: 0.86,
        child: IgnorePointer(
          child: BaseballMemoSheetWidget(
            compact: true,
            data: BaseballMemoData(
              type: type,
              date: '${now.year}.${now.month}.${now.day}',
              stadium: '잠실',
              awayTeam: '원정',
              homeTeam: teamName,
              awayScore: 1,
              homeScore: 6,
              teamAccentColorValue: teamColor.toARGB32(),
              accentColorValue: teamColor.toARGB32(),
              paperColorValue:
                  Color.lerp(Colors.white, teamColor, 0.08)!.toARGB32(),
              teamLabel: teamName,
            ),
          ),
        ),
      );
    }
    if (item.category == 'four_cut_design') {
      return _buildFourCutDesignPreview(item, teamColor);
    }
    if (item.category == 'four_cut_layout') {
      return _buildFourCutLayoutPreview(item, teamColor);
    }
    if (item.category == 'four_cut') {
      return _buildFourCutStatPreview(item, teamColor);
    }
    return AspectRatio(
      aspectRatio: 0.78,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF1F2),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFFDA4AF)),
        ),
        child: Column(
          children: [
            const Text(
              'PHOTO BOOK',
              style: TextStyle(
                fontSize: 6,
                fontWeight: FontWeight.w900,
                color: Color(0xFFE11D48),
              ),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 3,
                crossAxisSpacing: 3,
                physics: const NeverScrollableScrollPhysics(),
                children: List.generate(
                  4,
                  (_) => Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDA4AF),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFourCutLayoutPreview(DevUsageStatItem item, Color teamColor) {
    final key = item.key.trim();
    Widget cell([int flex = 1]) => Expanded(
      flex: flex,
      child: Container(
        decoration: BoxDecoration(
          color: teamColor.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(2.5),
          border: Border.all(
            color: teamColor.withValues(alpha: 0.6),
            width: 0.9,
          ),
        ),
      ),
    );

    Widget body;
    switch (key) {
      case 'strip1x3':
      case 'strip':
        final count = key == 'strip1x3' ? 3 : 4;
        body = SizedBox(
          width: 24,
          child: Column(
            children: [
              for (int i = 0; i < count; i++) ...[
                cell(),
                if (i != count - 1) const SizedBox(height: 2.5),
              ],
            ],
          ),
        );
        break;
      case 'gridStaggered':
        body = Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  cell(),
                  const SizedBox(height: 2.5),
                  cell(),
                  const SizedBox(height: 6),
                ],
              ),
            ),
            const SizedBox(width: 2.5),
            Expanded(
              child: Column(
                children: [
                  const SizedBox(height: 6),
                  cell(),
                  const SizedBox(height: 2.5),
                  cell(),
                ],
              ),
            ),
          ],
        );
        break;
      case 'grid2x3':
        body = Column(
          children: [
            for (int r = 0; r < 3; r++) ...[
              Expanded(
                child: Row(
                  children: [cell(), const SizedBox(width: 2.5), cell()],
                ),
              ),
              if (r != 2) const SizedBox(height: 2.5),
            ],
          ],
        );
        break;
      case 'landscape2x2':
        body = SizedBox(
          height: 36,
          child: Column(
            children: [
              Expanded(
                child: Row(
                  children: [cell(), const SizedBox(width: 2.5), cell()],
                ),
              ),
              const SizedBox(height: 2.5),
              Expanded(
                child: Row(
                  children: [cell(), const SizedBox(width: 2.5), cell()],
                ),
              ),
            ],
          ),
        );
        break;
      case 'landscape1plus3':
        body = SizedBox(
          height: 36,
          child: Row(
            children: [
              cell(2),
              const SizedBox(width: 2.5),
              Expanded(
                child: Column(
                  children: [
                    cell(),
                    const SizedBox(height: 2),
                    cell(),
                    const SizedBox(height: 2),
                    cell(),
                  ],
                ),
              ),
            ],
          ),
        );
        break;
      default:
        body = Column(
          children: [
            Expanded(
              child: Row(
                children: [cell(), const SizedBox(width: 2.5), cell()],
              ),
            ),
            const SizedBox(height: 2.5),
            Expanded(
              child: Row(
                children: [cell(), const SizedBox(width: 2.5), cell()],
              ),
            ),
          ],
        );
    }

    return AspectRatio(
      aspectRatio: 0.78,
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Center(child: body),
      ),
    );
  }

  Widget _buildFourCutDesignPreview(DevUsageStatItem item, Color teamColor) {
    final key = item.key.trim();
    final design = FourCutFrameDesign.values
        .where((d) => d.name == key)
        .firstOrNull;
    if (design != null) {
      final selectedTeam = context.read<TeamProvider>().selectedTeam;
      return BaseballFourCutStudioPage(
        key: ValueKey<String>('stat_design_${design.name}'),
        initialTeam: selectedTeam,
        initialLayout: FourCutLayout.grid,
        initialDesign: design,
        initialTheme: FourCutTheme.white,
        isEmbeddedPreview: true,
      );
    }
    return _buildFourCutStatPreview(item, teamColor);
  }

  Widget _buildFourCutStatPreview(DevUsageStatItem item, Color teamColor) {
    final parts = item.key.trim().split('_');
    if (parts.length == 2) {
      final layout = FourCutLayout.values
          .where((l) => l.name == parts[0])
          .firstOrNull;
      final theme = FourCutTheme.values
          .where((t) => t.name == parts[1])
          .firstOrNull;
      if (layout != null && theme != null) {
        final selectedTeam = context.read<TeamProvider>().selectedTeam;
        return BaseballFourCutStudioPage(
          key: ValueKey<String>('stat_combo_${item.key}'),
          initialTeam: selectedTeam,
          initialLayout: layout,
          initialDesign: FourCutFrameDesign.classic,
          initialTheme: theme,
          isEmbeddedPreview: true,
        );
      }
    }
    final key = item.key.toLowerCase();
    final label = item.label.toLowerCase();
    final combined = '$key $label';

    // 배경 테마 컬러 매핑
    Color bg;
    Color fg;
    Color slotColor;
    Color? borderColor;
    if (combined.contains('white') || combined.contains('화이트')) {
      bg = Colors.white;
      fg = const Color(0xFF0D1526);
      slotColor = const Color(0xFFE2E8F0);
      borderColor = const Color(0xFFCBD5E1);
    } else if (combined.contains('cream') || combined.contains('크림')) {
      bg = const Color(0xFFF5F1E8);
      fg = const Color(0xFF16231C);
      slotColor = const Color(0xFFE3DAC7);
      borderColor = const Color(0xFFD6CCB6);
    } else if (combined.contains('pastel') || combined.contains('파스텔')) {
      bg = const Color(0xFFFCEEF2);
      fg = const Color(0xFF7A2841);
      slotColor = const Color(0xFFF3D5DF);
      borderColor = const Color(0xFFE8C2CF);
    } else if (combined.contains('team') || combined.contains('구단')) {
      bg = teamColor;
      final isLight = bg.computeLuminance() > 0.55;
      fg = isLight ? const Color(0xFF0D1526) : Colors.white;
      slotColor = isLight
          ? Colors.black.withValues(alpha: 0.14)
          : Colors.white.withValues(alpha: 0.85);
      borderColor = isLight ? Colors.black.withValues(alpha: 0.12) : null;
    } else if (combined.contains('green') || combined.contains('전광판')) {
      bg = const Color(0xFF1D4233);
      fg = const Color(0xFFF3F0E4);
      slotColor = const Color(0xFF2B5B48);
    } else {
      bg = const Color(0xFF131D36);
      fg = Colors.white;
      slotColor = Colors.white.withValues(alpha: 0.82);
    }

    Widget slot([double radius = 1.5]) => Container(
      decoration: BoxDecoration(
        color: slotColor,
        borderRadius: BorderRadius.circular(radius),
      ),
    );

    final isStrip1x3 = combined.contains('strip1x3') || combined.contains('1×3');
    final isStrip = !isStrip1x3 && (combined.contains('1×4') || key.startsWith('strip'));
    final isStaggered = combined.contains('staggered') || combined.contains('스태거드');
    final isGrid2x3 = combined.contains('grid2x3') || combined.contains('2×3');
    final isLand1plus3 = combined.contains('1plus3') || combined.contains('1+3');
    final isLand2x2 = !isLand1plus3 && (combined.contains('landscape') || combined.contains('가로'));

    final double ratio;
    final Widget cuts;
    if (isStrip1x3) {
      ratio = 0.44;
      cuts = Column(
        children: [
          for (int i = 0; i < 3; i++) ...[
            Expanded(child: slot()),
            if (i < 2) const SizedBox(height: 2.5),
          ],
        ],
      );
    } else if (isStrip) {
      ratio = 0.42;
      cuts = Column(
        children: [
          for (int i = 0; i < 4; i++) ...[
            Expanded(child: slot()),
            if (i < 3) const SizedBox(height: 2),
          ],
        ],
      );
    } else if (isStaggered) {
      ratio = 0.68;
      cuts = Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              children: [
                Expanded(child: slot()),
                const SizedBox(height: 2.5),
                Expanded(child: slot()),
                const SizedBox(height: 8),
              ],
            ),
          ),
          const SizedBox(width: 2.5),
          Expanded(
            child: Column(
              children: [
                const SizedBox(height: 8),
                Expanded(child: slot()),
                const SizedBox(height: 2.5),
                Expanded(child: slot()),
              ],
            ),
          ),
        ],
      );
    } else if (isGrid2x3) {
      ratio = 0.62;
      cuts = Column(
        children: [
          for (int r = 0; r < 3; r++) ...[
            Expanded(
              child: Row(
                children: [
                  Expanded(child: slot()),
                  const SizedBox(width: 2.5),
                  Expanded(child: slot()),
                ],
              ),
            ),
            if (r < 2) const SizedBox(height: 2.5),
          ],
        ],
      );
    } else if (isLand1plus3) {
      ratio = 1.25;
      cuts = Row(
        children: [
          Expanded(flex: 10, child: slot()),
          const SizedBox(width: 2.5),
          Expanded(
            flex: 12,
            child: Column(
              children: [
                Expanded(flex: 11, child: slot()),
                const SizedBox(height: 2.5),
                Expanded(
                  flex: 10,
                  child: Row(
                    children: [
                      Expanded(child: slot()),
                      const SizedBox(width: 2.5),
                      Expanded(child: slot()),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    } else if (isLand2x2) {
      ratio = 1.25;
      cuts = Column(
        children: [
          Expanded(
            child: Row(
              children: [
                Expanded(child: slot()),
                const SizedBox(width: 2.5),
                Expanded(child: slot()),
              ],
            ),
          ),
          const SizedBox(height: 2.5),
          Expanded(
            child: Row(
              children: [
                Expanded(child: slot()),
                const SizedBox(width: 2.5),
                Expanded(child: slot()),
              ],
            ),
          ),
        ],
      );
    } else {
      // 2×2 기본 그리드
      ratio = 0.72;
      cuts = Column(
        children: [
          Expanded(
            child: Row(
              children: [
                Expanded(child: slot()),
                const SizedBox(width: 2.5),
                Expanded(child: slot()),
              ],
            ),
          ),
          const SizedBox(height: 2.5),
          Expanded(
            child: Row(
              children: [
                Expanded(child: slot()),
                const SizedBox(width: 2.5),
                Expanded(child: slot()),
              ],
            ),
          ),
        ],
      );
    }

    return AspectRatio(
      aspectRatio: ratio,
      child: Container(
        padding: const EdgeInsets.fromLTRB(5, 5, 5, 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(5),
          border: borderColor != null ? Border.all(color: borderColor) : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Expanded(child: cuts),
            const SizedBox(height: 3),
            Text(
              'ilu',
              style: TextStyle(
                fontSize: 6.5,
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
                letterSpacing: -0.2,
                color: fg.withValues(alpha: 0.85),
                height: 1.0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuizTab() {
    final modes = _byCategory('quiz_mode');
    final cats = _byCategory('quiz_category');
    final teams = _byCategory('quiz_team');
    final mockTeams = _byCategory('mock_exam_team');
    final mockGrades = _byCategory('mock_exam_grade')
      ..sort((a, b) => a.key.compareTo(b.key));
    final mockShares = _byCategory('mock_exam_share');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _statListPanel('모드별 플레이 수', modes, const Color(0xFF7C3AED)),
        const SizedBox(height: 12),
        _statListPanel('모의고사 구단별 응시 수', mockTeams, const Color(0xFF0F766E)),
        const SizedBox(height: 12),
        _statListPanel('모의고사 등급 분포 (1~5등급)', mockGrades, const Color(0xFFD97706)),
        const SizedBox(height: 12),
        _statListPanel('모의고사 성적표 공유 경로', mockShares, const Color(0xFFE11D48)),
        const SizedBox(height: 12),
        _statListPanel('종류(카테고리)별 플레이 수', cats, const Color(0xFF2563EB)),
        const SizedBox(height: 12),
        _statListPanel('구단별 퀴즈 참여 순위', teams, const Color(0xFF059669)),
      ],
    );
  }

  Widget _buildIntuitionTab() {
    final sources = _byCategory('intuition_source');
    final scanEntries = _byCategory('ticket_scan_entry');
    final stadiums = _byCategory('intuition_stadium');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _statListPanel('기록 등록 방식 (스캔 · 직접입력 · 기존)', sources, const Color(0xFF2563EB)),
        const SizedBox(height: 12),
        _statListPanel('홈 티켓 스캔 진입 경로', scanEntries, const Color(0xFFE11D48)),
        const SizedBox(height: 12),
        _statListPanel('구장별 직관 기록 순위', stadiums, const Color(0xFF0F172A)),
      ],
    );
  }

  Widget _statListPanel(
    String title,
    List<DevUsageStatItem> items,
    Color barColor,
  ) {
    if (items.isEmpty) {
      return _emptyBox('$title 데이터가 아직 없습니다.');
    }
    return _barPanel(
      title,
      items
          .map((e) => (e.label, e.countForDays(_daysFilter), barColor))
          .toList(),
    );
  }

  Widget _barPanel(String title, List<(String, int, Color)> rows) {
    final total = rows.fold(0, (a, b) => a + b.$2);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                '총 $total건',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final r in rows) ...[
            Builder(
              builder: (_) {
                final pct = total == 0 ? 0.0 : (r.$2 / total);
                return Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            r.$1,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          '${r.$2}건 (${(pct * 100).round()}%)',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: pct,
                        minHeight: 7,
                        backgroundColor: const Color(0xFFF1F5F9),
                        valueColor: AlwaysStoppedAnimation(r.$3),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 9),
          ],
        ],
      ),
    );
  }

  Widget _kpiCard(String label, String value, String sub, Color color) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyBox(String msg) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      alignment: Alignment.center,
      child: Text(
        msg,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: Color(0xFF64748B),
        ),
      ),
    );
  }
}
