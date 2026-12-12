import 'package:flutter/material.dart';
import 'package:lockerroom/model/baseball_memo_book_model.dart';

/// 레퍼런스 노트 컨셉(매트 하드커버 + 2B/1B/HP/3B 다이아몬드 + 하단 미니 스코어보드 라인아트)
/// 야구 떡메북 표지 위젯
class BaseballMemoBookCoverWidget extends StatelessWidget {
  final BaseballMemoBook book;
  final bool compact;

  const BaseballMemoBookCoverWidget({
    super.key,
    required this.book,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = book.coverTheme.resolveBackground(book.teamColor);
    final ink = book.coverTheme.inkColor;
    final line = ink.withValues(alpha: 0.42);
    final baseFontSize = compact ? 11.5 : 14.5;

    return Padding(
      padding: const EdgeInsets.only(right: 4, bottom: 5),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // 하단/우측 종이 두께감(페이지 엣지)
          Positioned(
            left: 5,
            top: 5,
            right: -4,
            bottom: -5,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF5F2EB),
                border: Border.all(color: const Color(0xFFDCD6C8)),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  bottomLeft: Radius.circular(4),
                  topRight: Radius.circular(10),
                  bottomRight: Radius.circular(10),
                ),
              ),
            ),
          ),
          // 메인 하드커버
          Container(
            decoration: BoxDecoration(
              color: bg,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                bottomLeft: Radius.circular(4),
                topRight: Radius.circular(10),
                bottomRight: Radius.circular(10),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.16),
                  blurRadius: 10,
                  offset: const Offset(2, 4),
                ),
              ],
            ),
            child: Stack(
              children: [
                // 좌측 제본 스파인 접지선
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: compact ? 10 : 13,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(4),
                      ),
                      gradient: LinearGradient(
                        colors: [
                          Colors.black.withValues(alpha: 0.24),
                          Colors.white.withValues(alpha: 0.08),
                          Colors.black.withValues(alpha: 0.16),
                        ],
                      ),
                      border: Border(
                        right: BorderSide(
                          color: Colors.black.withValues(alpha: 0.16),
                          width: 0.8,
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    compact ? 16 : 22,
                    compact ? 10 : 14,
                    compact ? 10 : 14,
                    compact ? 10 : 14,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // 상단 팀 · 연도 메타
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              book.teamName.isEmpty ? 'ILU' : book.teamName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: compact ? 8.5 : 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                                color: ink.withValues(alpha: 0.82),
                              ),
                            ),
                          ),
                          Text(
                            '${book.createdAt.year}',
                            style: TextStyle(
                              fontSize: compact ? 8.5 : 10,
                              fontWeight: FontWeight.w800,
                              color: ink.withValues(alpha: 0.72),
                            ),
                          ),
                        ],
                      ),

                      // 중앙 내야 다이아몬드 + 2B / 1B / HP / 3B
                      Expanded(
                        child: Center(
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Positioned.fill(
                                  child: Padding(
                                    padding: EdgeInsets.all(compact ? 10 : 14),
                                    child: CustomPaint(
                                      painter: _DiamondCoverPainter(
                                        lineColor: ink.withValues(alpha: 0.34),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 2,
                                  child: Text(
                                    '2B',
                                    style: TextStyle(
                                      fontSize: baseFontSize,
                                      fontWeight: FontWeight.w900,
                                      color: ink,
                                      height: 1,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: 0,
                                  child: Text(
                                    '1B',
                                    style: TextStyle(
                                      fontSize: baseFontSize,
                                      fontWeight: FontWeight.w900,
                                      color: ink,
                                      height: 1,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 0,
                                  child: Text(
                                    '3B',
                                    style: TextStyle(
                                      fontSize: baseFontSize,
                                      fontWeight: FontWeight.w900,
                                      color: ink,
                                      height: 1,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: 2,
                                  child: Text(
                                    'HP',
                                    style: TextStyle(
                                      fontSize: baseFontSize,
                                      fontWeight: FontWeight.w900,
                                      color: ink,
                                      height: 1,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // 하단 미니 스코어보드 라인아트
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: line, width: 0.7),
                          borderRadius: BorderRadius.circular(2),
                        ),
                        child: Table(
                          border: TableBorder.all(color: line, width: 0.5),
                          columnWidths: const {0: FlexColumnWidth(1.8)},
                          children: [
                            TableRow(
                              children: [
                                _scoreCell('TEAM', ink, compact),
                                for (int i = 1; i <= 9; i++)
                                  _scoreCell('$i', ink, compact),
                                _scoreCell('R', ink, compact),
                              ],
                            ),
                            TableRow(
                              children: [
                                _scoreCell('AWAY', ink, compact),
                                for (int i = 0; i < 10; i++)
                                  _scoreCell('', ink, compact),
                              ],
                            ),
                            TableRow(
                              children: [
                                _scoreCell('HOME', ink, compact),
                                for (int i = 0; i < 10; i++)
                                  _scoreCell('', ink, compact),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _scoreCell(String text, Color ink, bool compact) {
    return SizedBox(
      height: compact ? 8 : 10,
      child: Center(
        child: Text(
          text,
          maxLines: 1,
          style: TextStyle(
            fontSize: compact ? 4.5 : 5.5,
            fontWeight: FontWeight.w700,
            color: ink.withValues(alpha: 0.85),
          ),
        ),
      ),
    );
  }
}

class _DiamondCoverPainter extends CustomPainter {
  final Color lineColor;
  const _DiamondCoverPainter({required this.lineColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    // 외야 아크
    final arcPath = Path()
      ..moveTo(w * 0.08, cy)
      ..quadraticBezierTo(cx, -h * 0.14, w * 0.92, cy);
    canvas.drawPath(arcPath, paint);

    // 내야 다이아몬드
    final diamond = Path()
      ..moveTo(cx, h * 0.12)
      ..lineTo(w * 0.88, cy)
      ..lineTo(cx, h * 0.88)
      ..lineTo(w * 0.12, cy)
      ..close();
    canvas.drawPath(diamond, paint);

    // 마운드 서클
    canvas.drawCircle(Offset(cx, cy), w * 0.08, paint);
    canvas.drawCircle(
      Offset(cx, cy),
      2.0,
      Paint()..color = lineColor,
    );
  }

  @override
  bool shouldRepaint(covariant _DiamondCoverPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor;
}
