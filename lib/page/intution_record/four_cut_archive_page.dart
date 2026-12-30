import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lockerroom/model/four_cut_item.dart';
import 'package:lockerroom/page/intution_record/baseball_four_cut_studio_page.dart';
import 'package:lockerroom/page/intution_record/four_cut_detail_page.dart';
import 'package:lockerroom/provider/four_cut_archive_provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/provider/ticket_book_provider.dart';
import 'package:lockerroom/widgets/tap_bounce.dart';
import 'package:provider/provider.dart';

enum _ArchiveFilter { all, solo, linked, gallery }

/// 야구네컷 독립 저장 뷰 (가변 비율 2열 Masonry 아카이브)
class FourCutArchivePage extends StatefulWidget {
  final String? highlightItemId;

  const FourCutArchivePage({super.key, this.highlightItemId});

  /// 언제든 네컷 보관함(저장 뷰) 또는 특정 프레임 스튜디오를 여는 통합 진입점
  static Future<void> openEntry(
    BuildContext context, {
    FourCutFrameDesign? initialDesign,
  }) {
    if (initialDesign != null) {
      return Navigator.push<void>(
        context,
        MaterialPageRoute(
          settings: const RouteSettings(name: '직관기록_야구네컷'),
          builder: (_) =>
              BaseballFourCutStudioPage(initialDesign: initialDesign),
        ),
      );
    }
    return Navigator.push<void>(
      context,
      MaterialPageRoute(settings: const RouteSettings(name: '야구네컷_저장뷰'), builder: (_) => const FourCutArchivePage()),
    );
  }

  @override
  State<FourCutArchivePage> createState() => _FourCutArchivePageState();
}

class _FourCutArchivePageState extends State<FourCutArchivePage> {
  _ArchiveFilter _filter = _ArchiveFilter.all;
  String? _dismissedHighlightId;
  String? _runtimeHighlightId;

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: '야구네컷_저장뷰',
      screenClass: 'FourCutArchivePage',
    );
  }

  List<FourCutItem> _applyFilter(List<FourCutItem> items) {
    return items.where((item) {
      switch (_filter) {
        case _ArchiveFilter.all:
          return true;
        case _ArchiveFilter.solo:
          return !item.isLinkedToRecord;
        case _ArchiveFilter.linked:
          return item.isLinkedToRecord;
        case _ArchiveFilter.gallery:
          return item.exportedToGallery;
      }
    }).toList();
  }

  Future<void> _openStudio() async {
    final savedId = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        settings: const RouteSettings(name: '직관기록_야구네컷'),
        builder: (_) => const BaseballFourCutStudioPage(popWithSavedId: true),
      ),
    );
    if (savedId != null && savedId.isNotEmpty && mounted) {
      setState(() {
        _runtimeHighlightId = savedId;
        _dismissedHighlightId = null;
      });
    }
  }

  void _openDetail(FourCutItem item) {
    Navigator.push<void>(
      context,
      MaterialPageRoute(settings: const RouteSettings(name: '야구네컷_상세뷰'), builder: (_) => FourCutDetailPage(itemId: item.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final archiveProvider = context.watch<FourCutArchiveProvider>();
    final ticketProvider = context.watch<TicketBookProvider>();
    final selectedTeam = context.watch<TeamProvider>().selectedTeam;
    final accentColor = selectedTeam?.color ?? const Color(0xFF0E1528);
    final user = FirebaseAuth.instance.currentUser;

    final allItems = archiveProvider.items;
    final filtered = _applyFilter(allItems);
    final isPro = ticketProvider.isPro;

    final rawHighlightId = _runtimeHighlightId ?? widget.highlightItemId;
    final highlightId =
        rawHighlightId != null && rawHighlightId != _dismissedHighlightId
        ? rawHighlightId
        : null;
    final highlightItem = archiveProvider.findById(highlightId);

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF9FAFC),
        foregroundColor: const Color(0xFF0E1528),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        title: Row(
          children: [
            const Text(
              '내 네컷 보관함',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                color: Color(0xFF0E1528),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                isPro
                    ? '${allItems.length}장'
                    : '${allItems.length}/${FourCutArchiveProvider.freeFourCutLimit}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: accentColor,
                ),
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: TextButton.icon(
              onPressed: _openStudio,
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text(
                '새 네컷',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
              ),
              style: TextButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 7,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        ],
      ),
      body: user == null
          ? _buildGuestView(accentColor)
          : archiveProvider.isLoading && allItems.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : allItems.isEmpty
          ? _buildEmptyView(accentColor)
          : RefreshIndicator(
              onRefresh: () async {
                archiveProvider.listenToArchive(user.uid);
              },
              child: CustomScrollView(
                slivers: [
                  if (highlightItem != null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                        child: _buildHighlightBanner(
                          highlightItem,
                          accentColor,
                        ),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: _buildFilterBar(allItems, accentColor),
                  ),
                  if (filtered.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _buildNoMatchFilterView(),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 36),
                      sliver: SliverToBoxAdapter(
                        child: _buildMasonryColumns(
                          filtered,
                          highlightId: highlightId,
                          accentColor: accentColor,
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildHighlightBanner(FourCutItem item, Color accentColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFECFDF5), Color(0xFFF0FDF4)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFA7F3D0)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              color: Color(0xFF047857),
              size: 19,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '보관함에 저장했어요.',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF065F46),
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  '상세에서 바로 사진첩에 저장하거나 공유할 수 있어요.',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF047857),
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () {
              setState(() => _dismissedHighlightId = item.id);
              _openDetail(item);
            },
            style: TextButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF047857),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            child: const Text(
              '상세',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar(List<FourCutItem> allItems, Color accentColor) {
    final soloCount = allItems.where((e) => !e.isLinkedToRecord).length;
    final linkedCount = allItems.where((e) => e.isLinkedToRecord).length;
    final galCount = allItems.where((e) => e.exportedToGallery).length;

    final chips = [
      (_ArchiveFilter.all, '전체 ${allItems.length}'),
      (_ArchiveFilter.solo, '데일리·비직관 $soloCount'),
      (_ArchiveFilter.linked, '직관 연결 $linkedCount'),
      (_ArchiveFilter.gallery, '갤러리 저장 $galCount'),
    ];

    return SizedBox(
      height: 46,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 7),
        itemBuilder: (_, idx) {
          final (filter, label) = chips[idx];
          final selected = _filter == filter;
          return TapBounce(
            onTap: () => setState(() => _filter = filter),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
              decoration: BoxDecoration(
                color: selected ? const Color(0xFF0E1528) : Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: selected
                      ? const Color(0xFF0E1528)
                      : const Color(0xFFE6EAF2),
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: const Color(0xFF0E1528).withValues(alpha: 0.18),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : const Color(0xFF64748B),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMasonryColumns(
    List<FourCutItem> items, {
    String? highlightId,
    required Color accentColor,
  }) {
    final leftItems = <FourCutItem>[];
    final rightItems = <FourCutItem>[];
    double leftWeight = 0;
    double rightWeight = 0;

    for (final item in items) {
      // 세로로 긴 네컷(aspectRatio가 작을수록 height 가중치 큼)의 높이 균형 분배
      final itemHeightWeight = (1.0 / item.aspectRatio).clamp(0.6, 3.2) + 0.55;
      if (leftWeight <= rightWeight) {
        leftItems.add(item);
        leftWeight += itemHeightWeight;
      } else {
        rightItems.add(item);
        rightWeight += itemHeightWeight;
      }
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            children: leftItems
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildFourCutCard(
                      item,
                      isHighlighted: item.id == highlightId,
                      accentColor: accentColor,
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            children: rightItems
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildFourCutCard(
                      item,
                      isHighlighted: item.id == highlightId,
                      accentColor: accentColor,
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildFourCutCard(
    FourCutItem item, {
    required bool isHighlighted,
    required Color accentColor,
  }) {
    final design = FourCutFrameDesign.values
        .where((e) => e.name == item.design)
        .firstOrNull;
    final bool isSharpFrame =
        design != null &&
        (design.isSimpleInningFilm ||
            design.isBaseballObjectSeries ||
            design == FourCutFrameDesign.retroFilm ||
            design == FourCutFrameDesign.newspaperHero ||
            design.isMeme);
    final double thumbRadius = isSharpFrame ? 0.0 : 14.0;
    return GestureDetector(
      onTap: () => _openDetail(item),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isHighlighted
                ? const Color(0xFF10B981)
                : const Color(0xFFE6EAF2),
            width: isHighlighted ? 1.8 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0E1528).withValues(alpha: 0.05),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(thumbRadius),
                  child: AspectRatio(
                    aspectRatio: item.aspectRatio,
                    child: Hero(
                      tag: 'fourcut_${item.id}',
                      child: Container(
                        color: const Color(0xFFF1F5F9),
                        child: CachedNetworkImage(
                          imageUrl: item.compositeUrl,
                          fit: BoxFit.contain,
                          placeholder: (_, _) => const Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                          errorWidget: (_, _, _) => const Center(
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (isHighlighted)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'NEW',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 9),
            Text(
              item.displayTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0E1528),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              item.gameDate.isNotEmpty
                  ? item.gameDate
                  : _formatShortDate(item.createdAt),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 7),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                if (item.isLinkedToRecord)
                  _statusPill(
                    label: '직관 연결됨',
                    bg: const Color(0xFFECFDF5),
                    fg: const Color(0xFF047857),
                  ),
                if (item.exportedToGallery)
                  _statusPill(
                    label: '갤러리',
                    bg: const Color(0xFFEFF6FF),
                    fg: const Color(0xFF1D4ED8),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusPill({
    required String label,
    required Color bg,
    required Color fg,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }

  Widget _buildEmptyView(Color accentColor) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1F3),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(
                Icons.photo_library_outlined,
                size: 36,
                color: Color(0xFFFB7185),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              '아직 저장된 야구 네컷이 없어요',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0E1528),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              '직관이 아닌 날에도 예쁜 프레임으로 네컷을 만들고\n원본 비율 그대로 여기에 모아둘 수 있어요.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 22),
            ElevatedButton.icon(
              onPressed: _openStudio,
              icon: const Icon(Icons.auto_awesome_rounded, size: 18),
              label: const Text(
                '첫 inning film 만들기',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoMatchFilterView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '해당 조건의 네컷이 아직 없어요',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => setState(() => _filter = _ArchiveFilter.all),
              child: const Text('전체 보기'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGuestView(Color accentColor) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.lock_outline_rounded,
              size: 42,
              color: Color(0xFF94A3B8),
            ),
            const SizedBox(height: 14),
            const Text(
              '로그인 후 나만의 네컷 보관함을 쓸 수 있어요',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0E1528),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              '비로그인 상태에서도 스튜디오에서 촬영·갤러리 저장은 바로 가능해요.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: _openStudio,
              style: ElevatedButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                '스튜디오 바로 열기',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatShortDate(DateTime? dt) {
    if (dt == null) return '오늘';
    return '${dt.year}.${dt.month.toString().padLeft(2, '0')}.${dt.day.toString().padLeft(2, '0')}';
  }
}
