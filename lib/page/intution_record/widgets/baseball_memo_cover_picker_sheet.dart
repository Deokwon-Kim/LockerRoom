import 'package:flutter/material.dart';
import 'package:lockerroom/model/baseball_memo_book_model.dart';
import 'package:lockerroom/page/intution_record/widgets/baseball_memo_book_cover_widget.dart';

/// 6종의 다이어리 표지 디자인을 실제 미리보기로 보고 고를 수 있는 바텀시트.
Future<BaseballMemoCoverStyle?> showBaseballMemoCoverPickerSheet(
  BuildContext context, {
  required BaseballMemoBook previewBook,
  required Color accentColor,
}) {
  return showModalBottomSheet<BaseballMemoCoverStyle>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _BaseballMemoCoverPickerSheet(
      previewBook: previewBook,
      accentColor: accentColor,
    ),
  );
}

class _BaseballMemoCoverPickerSheet extends StatelessWidget {
  final BaseballMemoBook previewBook;
  final Color accentColor;

  const _BaseballMemoCoverPickerSheet({
    required this.previewBook,
    required this.accentColor,
  });

  static const Map<BaseballMemoCoverStyle, String> _descriptions = {
    BaseballMemoCoverStyle.classicDiamond: '매트 하드커버 · 중앙 구장 메달리온',
    BaseballMemoCoverStyle.varsityPatch: '크림 코튼 · 구장 와펜 패치',
    BaseballMemoCoverStyle.polaroidWindow: '마스킹 테이프 · 폴라로이드 구장 컷',
    BaseballMemoCoverStyle.editorialMag: '세리프 타이포 · 매거진 아카이브',
    BaseballMemoCoverStyle.ticketStub: '구장 배지 · VIP 티켓 스텁',
    BaseballMemoCoverStyle.softGingham: '파스텔 깅엄 · 오벌 라벨 & 리본',
    BaseballMemoCoverStyle.baseballPattern: '몽글한 손그림 야구공 · 실밥 패턴',
    BaseballMemoCoverStyle.luckyCharm: '승요 부적 프레임 · 제발 이기자 배지',
  };

  @override
  Widget build(BuildContext context) {
    final styles = BaseballMemoCoverStyle.values;
    return Material(
      color: const Color(0xFFF9FAFC),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.80,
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
                            '표지 디자인 고르기',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.3,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            '응원팀 구장이 담긴 다이어리 표지를 직접 보고 골라보세요',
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
              const Divider(height: 1, color: Color(0xFFEEF2F6)),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.68,
                  ),
                  itemCount: styles.length,
                  itemBuilder: (_, idx) {
                    final style = styles[idx];
                    final selected = previewBook.coverStyle == style;
                    return GestureDetector(
                      onTap: () => Navigator.pop(context, style),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: selected
                                ? accentColor
                                : const Color(0xFFE2E8F0),
                            width: selected ? 2 : 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: selected
                                  ? accentColor.withValues(alpha: 0.14)
                                  : const Color(0xFF0F172A)
                                      .withValues(alpha: 0.03),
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
                                      aspectRatio: 0.74,
                                      child: BaseballMemoBookCoverWidget(
                                        book: previewBook.copyWith(
                                          coverStyle: style,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  style.label,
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
                                  _descriptions[style] ?? '',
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
                                    color: accentColor,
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
}
