import 'package:flutter/material.dart';
import 'package:lockerroom/model/dakku_layer_model.dart';
import 'package:lockerroom/page/intution_record/widgets/baseball_memo_sheet_widget.dart';

/// 13종의 속지 디자인을 실제 축소 미리보기로 보고 고를 수 있는 비주얼 갤러리 바텀시트.
Future<BaseballMemoType?> showBaseballMemoTypePickerSheet(
  BuildContext context, {
  required BaseballMemoData baseData,
  required Color accentColor,
}) {
  return showModalBottomSheet<BaseballMemoType>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _BaseballMemoTypePickerSheet(
      baseData: baseData,
      accentColor: accentColor,
    ),
  );
}

enum _MemoCategory { all, layout, classic }

class _MemoOptionMeta {
  final BaseballMemoType type;
  final String tag;
  final _MemoCategory category;

  const _MemoOptionMeta({
    required this.type,
    required this.tag,
    required this.category,
  });
}

class _BaseballMemoTypePickerSheet extends StatefulWidget {
  final BaseballMemoData baseData;
  final Color accentColor;

  const _BaseballMemoTypePickerSheet({
    required this.baseData,
    required this.accentColor,
  });

  @override
  State<_BaseballMemoTypePickerSheet> createState() =>
      _BaseballMemoTypePickerSheetState();
}

class _BaseballMemoTypePickerSheetState
    extends State<_BaseballMemoTypePickerSheet> {
  _MemoCategory _category = _MemoCategory.all;

  static const List<_MemoOptionMeta> _options = [
    _MemoOptionMeta(
      type: BaseballMemoType.magazineHero,
      tag: '빅스코어 · 3×3 라인업',
      category: _MemoCategory.layout,
    ),
    _MemoOptionMeta(
      type: BaseballMemoType.ticketVertical,
      tag: '세로 이닝 · 티켓 2단',
      category: _MemoCategory.layout,
    ),
    _MemoOptionMeta(
      type: BaseballMemoType.polaroidTop,
      tag: '포토 프레임 · 스코어',
      category: _MemoCategory.layout,
    ),
    _MemoOptionMeta(
      type: BaseballMemoType.diaryFirst,
      tag: '대형 일기장 60%',
      category: _MemoCategory.layout,
    ),
    _MemoOptionMeta(
      type: BaseballMemoType.turfDiamond,
      tag: '대형 그라운드 70%',
      category: _MemoCategory.layout,
    ),
    _MemoOptionMeta(
      type: BaseballMemoType.bentoGrid,
      tag: '2×2 카드 모듈',
      category: _MemoCategory.layout,
    ),
    _MemoOptionMeta(
      type: BaseballMemoType.dualLineup,
      tag: '홈·원정 + 리뷰',
      category: _MemoCategory.layout,
    ),
    _MemoOptionMeta(
      type: BaseballMemoType.gingham,
      tag: '파스텔 다꾸 감성',
      category: _MemoCategory.classic,
    ),
    _MemoOptionMeta(
      type: BaseballMemoType.ticket,
      tag: '티켓 스텁 스타일',
      category: _MemoCategory.classic,
    ),
    _MemoOptionMeta(
      type: BaseballMemoType.pinstripe,
      tag: '유니폼 스트라이프',
      category: _MemoCategory.classic,
    ),
    _MemoOptionMeta(
      type: BaseballMemoType.nightBoard,
      tag: '다크 네온 전광판',
      category: _MemoCategory.classic,
    ),
    _MemoOptionMeta(
      type: BaseballMemoType.gridTape,
      tag: '모눈 그리드 노트',
      category: _MemoCategory.classic,
    ),
    _MemoOptionMeta(
      type: BaseballMemoType.allInOne,
      tag: '정갈한 올인원 기록',
      category: _MemoCategory.classic,
    ),
    _MemoOptionMeta(
      type: BaseballMemoType.ground,
      tag: '야구장 포지션 맵',
      category: _MemoCategory.classic,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final filtered = _category == _MemoCategory.all
        ? _options
        : _options.where((o) => o.category == _category).toList();

    // 미리보기용 샘플 데이터 (유저 데이터가 비어있을 때도 보기 좋게 채움)
    final previewBase = widget.baseData.copyWith(
      awayTeam: widget.baseData.awayTeam.trim().isEmpty
          ? '원정'
          : widget.baseData.awayTeam,
      homeTeam: widget.baseData.homeTeam.trim().isEmpty
          ? '홈'
          : widget.baseData.homeTeam,
      awayScore: widget.baseData.awayScore ?? 1,
      homeScore: widget.baseData.homeScore ?? 6,
      memoText: widget.baseData.memoText.trim().isEmpty
          ? '오늘의 직관 기록이 이 스타일로 담겨요!'
          : widget.baseData.memoText,
    );

    return Material(
      color: const Color(0xFFF9FAFC),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.84,
          child: Column(
            children: [
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 6, 16, 10),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '속지 디자인 고르기',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.3,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            '직관 기록 스타일에 맞는 레이아웃을 직접 보고 골라보세요',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Color(0xFFEEF2F6)),
                  ),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _catChip('전체 (13)', _MemoCategory.all),
                      const SizedBox(width: 6),
                      _catChip('레이아웃 특화 (6)', _MemoCategory.layout),
                      const SizedBox(width: 6),
                      _catChip('클래식 올인원 (7)', _MemoCategory.classic),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.67,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (_, idx) {
                    final item = filtered[idx];
                    final selected = widget.baseData.type == item.type;
                    return GestureDetector(
                      onTap: () => Navigator.pop(context, item.type),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected
                                ? widget.accentColor
                                : const Color(0xFFE2E8F0),
                            width: selected ? 2 : 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: selected
                                  ? widget.accentColor.withValues(alpha: 0.14)
                                  : const Color(0xFF0F172A).withValues(alpha: 0.03),
                              blurRadius: selected ? 14 : 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Stack(
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Center(
                                    child: AspectRatio(
                                      aspectRatio: 0.86,
                                      child: IgnorePointer(
                                        child: BaseballMemoSheetWidget(
                                          data: previewBase.copyWith(
                                            type: item.type,
                                          ),
                                          compact: true,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  item.type.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  item.tag,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                            if (selected)
                              Positioned(
                                top: 2,
                                right: 2,
                                child: Container(
                                  width: 20,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    color: widget.accentColor,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.check_rounded,
                                    size: 13,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _catChip(String label, _MemoCategory cat) {
    final sel = _category == cat;
    return GestureDetector(
      onTap: () => setState(() => _category = cat),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: sel ? widget.accentColor : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: sel ? widget.accentColor : const Color(0xFFE2E8F0),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: sel ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }
}
