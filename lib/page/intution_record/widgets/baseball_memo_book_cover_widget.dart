import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lockerroom/model/baseball_memo_book_model.dart';

/// 레퍼런스 노트 컨셉(매트 하드커버 + 2B/1B/HP/3B 다이아몬드 + 하단 미니 스코어보드 라인아트)
/// 야구 떡메북 표지 위젯
class BaseballMemoBookCoverWidget extends StatelessWidget {
  final BaseballMemoBook book;
  final bool compact;
  final File? localCoverImage;
  final VoidCallback? onPolaroidTap;

  const BaseballMemoBookCoverWidget({
    super.key,
    required this.book,
    this.compact = false,
    this.localCoverImage,
    this.onPolaroidTap,
  });

  @override
  Widget build(BuildContext context) {
    final baseBg = book.coverTheme.resolveBackground(book.teamColor);
    final ink = book.coverTheme.inkColor;
    final style = book.coverStyle;
    final Color accent = book.coverTheme == BaseballMemoCoverTheme.teamMatte
        ? book.teamColor
        : (ink.computeLuminance() < 0.5 &&
                  book.coverTheme != BaseballMemoCoverTheme.cream
              ? ink
              : baseBg);

    final Color bg = switch (style) {
      BaseballMemoCoverStyle.classicDiamond => baseBg,
      BaseballMemoCoverStyle.varsityPatch =>
        book.coverTheme == BaseballMemoCoverTheme.teamMatte
            ? const Color(0xFFFAF7F2)
            : Color.lerp(const Color(0xFFFAF7F2), baseBg, 0.26)!,
      BaseballMemoCoverStyle.polaroidWindow =>
        book.coverTheme == BaseballMemoCoverTheme.teamMatte
            ? const Color(0xFFFFFDF9)
            : Color.lerp(const Color(0xFFFFFDF9), baseBg, 0.30)!,
      BaseballMemoCoverStyle.editorialMag =>
        book.coverTheme == BaseballMemoCoverTheme.teamMatte
            ? const Color(0xFFFAF8F5)
            : Color.lerp(const Color(0xFFFAF8F5), baseBg, 0.26)!,
      BaseballMemoCoverStyle.ticketStub => baseBg,
      BaseballMemoCoverStyle.softGingham => Colors.white,
      BaseballMemoCoverStyle.baseballPattern => baseBg,
      BaseballMemoCoverStyle.luckyCharm => const Color(0xFFFFFDF8),
    };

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
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                if (style == BaseballMemoCoverStyle.softGingham)
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _GinghamCoverPainter(
                        color:
                            (baseBg.computeLuminance() > 0.85
                                    ? accent
                                    : baseBg)
                                .withValues(
                                  alpha: baseBg.computeLuminance() > 0.5
                                      ? 0.45
                                      : 0.14,
                                ),
                      ),
                    ),
                  ),
                if (style == BaseballMemoCoverStyle.baseballPattern)
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _BaseballPatternCoverPainter(
                        outlineColor: accent.withValues(alpha: 0.55),
                        stitchColor: const Color(0xFFE86A5D),
                      ),
                    ),
                  ),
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
                    compact ? 15 : 20,
                    compact ? 9 : 13,
                    compact ? 9 : 13,
                    compact ? 9 : 13,
                  ),
                  child: _buildCoverContent(style, baseBg, ink, accent),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoverContent(
    BaseballMemoCoverStyle style,
    Color baseBg,
    Color ink,
    Color accent,
  ) {
    switch (style) {
      case BaseballMemoCoverStyle.varsityPatch:
        return Container(
          padding: EdgeInsets.all(compact ? 6 : 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: accent.withValues(alpha: 0.55),
              width: 1.2,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'BASEBALL\nDIARY',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: compact ? 8 : 11,
                    fontWeight: FontWeight.w900,
                    height: 1.12,
                    letterSpacing: 0.6,
                    color: accent,
                  ),
                ),
              ),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '26',
                    style: TextStyle(
                      fontSize: compact ? 20 : 30,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                      color: accent,
                    ),
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    book.teamName.isEmpty ? 'ILU' : book.teamName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: compact ? 7 : 9,
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                  SizedBox(height: compact ? 2 : 5),
                  Container(
                    height: compact ? 4 : 7,
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

      case BaseballMemoCoverStyle.polaroidWindow:
        return Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: compact ? 28 : 38,
              height: compact ? 7 : 10,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: Container(
                margin: EdgeInsets.symmetric(vertical: compact ? 3 : 6),
                padding: EdgeInsets.fromLTRB(
                  compact ? 4 : 6,
                  compact ? 4 : 6,
                  compact ? 4 : 6,
                  compact ? 10 : 14,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: GestureDetector(
                  onTap: onPolaroidTap,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    width: double.infinity,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: _buildPolaroidPhotoContent(accent),
                  ),
                ),
              ),
            ),
            Text(
              book.title.isEmpty ? '직관 다이어리' : book.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: compact ? 7.5 : 9.5,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF334155),
              ),
            ),
          ],
        );

      case BaseballMemoCoverStyle.editorialMag:
        return Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.only(bottom: 4),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Color(0xFF0F172A), width: 1.2),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'VOL.${book.createdAt.year}',
                    style: TextStyle(
                      fontSize: compact ? 7.5 : 9.5,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  Text(
                    'ILU',
                    style: TextStyle(
                      fontSize: compact ? 7.5 : 9.5,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'THE\nGAME\nDAY.',
                    style: TextStyle(
                      fontSize: compact ? 20 : 28,
                      fontWeight: FontWeight.w900,
                      height: 1.02,
                      letterSpacing: -0.6,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 6 : 8,
                vertical: compact ? 4 : 6,
              ),
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      book.teamName.isEmpty ? 'BASEBALL' : book.teamName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 8.5 : 10.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: compact ? 9 : 11,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ],
        );

      case BaseballMemoCoverStyle.ticketStub:
        return Container(
          padding: EdgeInsets.all(compact ? 6 : 9),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: ink.withValues(alpha: 0.28)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ADMIT ONE · ${book.createdAt.year}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 5.5 : 7.5,
                        fontWeight: FontWeight.w700,
                        color: ink.withValues(alpha: 0.72),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      book.teamName.isEmpty ? '직관북' : '${book.teamName} 직관북',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 8 : 11.5,
                        fontWeight: FontWeight.w900,
                        color: ink,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.only(top: compact ? 3 : 5),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: ink.withValues(alpha: 0.3),
                      width: 0.8,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        'SEC 101',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: compact ? 6 : 8,
                          fontWeight: FontWeight.w800,
                          color: ink.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Text(
                      'VIP',
                      style: TextStyle(
                        fontSize: compact ? 6 : 8,
                        fontWeight: FontWeight.w800,
                        color: ink.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: compact ? 8 : 14,
                width: double.infinity,
                child: CustomPaint(
                  painter: _BarcodeCoverPainter(
                    color: ink.withValues(alpha: 0.8),
                  ),
                ),
              ),
            ],
          ),
        );

      case BaseballMemoCoverStyle.softGingham:
        return Center(
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 7 : 10,
              vertical: compact ? 10 : 14,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: accent, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.sports_baseball_outlined,
                  size: compact ? 12 : 16,
                  color: accent,
                ),
                SizedBox(height: compact ? 3 : 5),
                Text(
                  '오늘의 직관',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: compact ? 7.5 : 9.5,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                Text(
                  book.teamName.isEmpty ? 'ILU' : book.teamName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 6.5 : 8,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ],
            ),
          ),
        );

      case BaseballMemoCoverStyle.classicDiamond:
        final line = ink.withValues(alpha: 0.42);
        final stadium = _resolveClassicCoverStadium(book.teamName);
        final isLightInk = ink.computeLuminance() > 0.5;
        final c = isLightInk ? 1.85 : 1.15;
        final b = isLightInk ? -70.0 : -15.0;
        final a = isLightInk ? 0.72 : 0.36;
        return Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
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
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(compact ? 4 : 6),
                child: Center(
                  child: Transform.translate(
                    offset: compact ? stadium.offset * 0.7 : stadium.offset,
                    child: Transform.scale(
                      scale: stadium.scale,
                      child: ColorFiltered(
                        colorFilter: ColorFilter.matrix([
                          0.65 * c,
                          0.20 * c,
                          0.15 * c,
                          0,
                          b,
                          0.65 * c,
                          0.20 * c,
                          0.15 * c,
                          0,
                          b,
                          0.65 * c,
                          0.20 * c,
                          0.15 * c,
                          0,
                          b,
                          0,
                          0,
                          0,
                          a,
                          0,
                        ]),
                        child: Image.asset(stadium.asset, fit: BoxFit.contain),
                      ),
                    ),
                  ),
                ),
              ),
            ),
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
                      for (int i = 0; i < 10; i++) _scoreCell('', ink, compact),
                    ],
                  ),
                  TableRow(
                    children: [
                      _scoreCell('HOME', ink, compact),
                      for (int i = 0; i < 10; i++) _scoreCell('', ink, compact),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      case BaseballMemoCoverStyle.baseballPattern:
        return Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 6 : 10,
                vertical: compact ? 5 : 8,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFDF8).withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(compact ? 8 : 11),
                border: Border.all(
                  color: accent.withValues(alpha: 0.50),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    book.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: compact ? 9.5 : 12.5,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    'BASEBALL LOG',
                    style: TextStyle(
                      fontSize: compact ? 6.5 : 8.5,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFE86A5D),
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      case BaseballMemoCoverStyle.luckyCharm:
        final frameColor = baseBg == const Color(0xFFF7F3EA)
            ? accent.withValues(alpha: 0.65)
            : baseBg.withValues(alpha: 0.85);
        const coral = Color(0xFFE86A5D);
        return SizedBox.expand(
          child: CustomPaint(
            painter: _LuckyCharmFramePainter(frameColor: frameColor),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 8 : 14,
                vertical: compact ? 8 : 12,
              ),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 8),
                      const Text(
                        '✦ ✦ ✦',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: coral,
                          letterSpacing: 4,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        '행운의',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          color: coral,
                          height: 1.05,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFDF8),
                          shape: BoxShape.circle,
                          border: Border.all(color: coral, width: 2),
                        ),
                        child: const Icon(
                          Icons.sports_baseball_outlined,
                          size: 14,
                          color: coral,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        '부  적',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          color: coral,
                          height: 1.05,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: coral,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          '제발 이기자',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: 110,
                        child: Text(
                          book.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
    }
  }

  /// 클래식 다이아몬드 표지용 구단별 홈구장 에셋, 크기 배율(scale), 위치 이동(offset)
  ({String asset, double scale, Offset offset}) _resolveClassicCoverStadium(
    String teamName,
  ) {
    final upper = teamName.trim().toUpperCase();
    if (upper.contains('삼성') || upper.contains('라이온즈')) {
      return (
        asset: 'assets/images/stadium2/lions.png',
        scale: 1.25,
        offset: Offset(3, 0),
      );
    }
    if (upper.contains('한화') || upper.contains('이글스')) {
      return (
        asset: 'assets/images/stadium2/hanwha.png',
        scale: 1.46,
        offset: Offset(5, 20),
      );
    }
    if (upper.contains('기아') ||
        upper.contains('KIA') ||
        upper.contains('타이거즈')) {
      return (
        asset: 'assets/images/stadium2/kia.png',
        scale: 1.18,
        offset: Offset.zero,
      );
    }
    if (upper.contains('SSG') ||
        upper.contains('SK') ||
        upper.contains('랜더스')) {
      return (
        asset: 'assets/images/stadium2/landers.png',
        scale: 1.18,
        offset: Offset.zero,
      );
    }
    if (upper.contains('롯데') || upper.contains('자이언츠')) {
      return (
        asset: 'assets/images/stadium2/lotte.png',
        scale: 1.28,
        offset: Offset.zero,
      );
    }
    if (upper.contains('NC') || upper.contains('다이노스')) {
      return (
        asset: 'assets/images/stadium2/dinos.png',
        scale: 1.72,
        offset: Offset(5, 16),
      );
    }
    if (upper.contains('키움') ||
        upper.contains('넥센') ||
        upper.contains('히어로즈')) {
      return (
        asset: 'assets/images/stadium2/Gocheok.png',
        scale: 1.60,
        offset: Offset(10, 5),
      );
    }
    if (upper.contains('KT') || upper.contains('위즈')) {
      return (
        asset: 'assets/images/stadium2/wiz.png',
        scale: 1.99,
        offset: Offset(-1, 16),
      );
    }
    return (
      asset: 'assets/images/baseball_field_ground.png',
      scale: 1.0,
      offset: Offset.zero,
    );
  }

  Widget _buildPolaroidPhotoContent(Color accent) {
    final placeholder = Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.photo_camera_outlined,
            size: compact ? 16 : 22,
            color: accent,
          ),
          if (onPolaroidTap != null && !compact) ...[
            const SizedBox(height: 4),
            Text(
              '탭해서 사진 넣기',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
          ],
        ],
      ),
    );
    if (localCoverImage != null) {
      return Image.file(localCoverImage!, fit: BoxFit.cover);
    }
    final url = book.coverImageUrl?.trim() ?? '';
    if (url.isNotEmpty) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      );
    }
    return placeholder;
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

class _GinghamCoverPainter extends CustomPainter {
  final Color color;
  const _GinghamCoverPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    const step = 18.0;
    for (double x = 0; x < size.width; x += step * 2) {
      canvas.drawRect(Rect.fromLTWH(x, 0, step, size.height), p);
    }
    for (double y = 0; y < size.height; y += step * 2) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, step), p);
    }
  }

  @override
  bool shouldRepaint(covariant _GinghamCoverPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _BarcodeCoverPainter extends CustomPainter {
  final Color color;
  const _BarcodeCoverPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    const widths = [2.0, 1.0, 3.0, 1.5, 2.5, 1.0, 2.0, 3.0, 1.5, 2.0];
    double x = 0;
    int i = 0;
    while (x < size.width) {
      final w = widths[i % widths.length];
      canvas.drawRect(Rect.fromLTWH(x, 0, w, size.height), p);
      x += w + 2.2;
      i++;
    }
  }

  @override
  bool shouldRepaint(covariant _BarcodeCoverPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _BaseballPatternCoverPainter extends CustomPainter {
  final Color outlineColor;
  final Color stitchColor;

  const _BaseballPatternCoverPainter({
    required this.outlineColor,
    required this.stitchColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final fillPaint = Paint()..color = const Color(0xFFFFFDF8);
    final softFillPaint = Paint()
      ..color = const Color(0xFFFFFDF8).withValues(alpha: 0.85);
    final strokePaint = Paint()
      ..color = outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.016).clamp(1.4, 3.0);
    final stitchPaint = Paint()
      ..color = stitchColor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = (w * 0.009).clamp(0.8, 1.4);

    final balls = [
      (Offset(w * 0.08, h * 0.16), w * 0.21, true, -0.35),
      (Offset(w * 0.42, h * 0.24), w * 0.23, false, 0.22),
      (Offset(w * 0.86, h * 0.13), w * 0.22, false, -0.48),
      (Offset(w * 0.72, h * 0.46), w * 0.22, true, 0.30),
      (Offset(w * 0.34, h * 0.54), w * 0.23, false, -0.20),
      (Offset(w * 0.08, h * 0.78), w * 0.20, true, 0.42),
      (Offset(w * 0.82, h * 0.80), w * 0.24, false, -0.28),
      (Offset(w * 0.36, h * 0.88), w * 0.23, false, 0.18),
    ];

    for (final (center, radius, isSoft, angle) in balls) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angle);

      final ballRect = Rect.fromCircle(center: Offset.zero, radius: radius);
      canvas.drawCircle(
        Offset.zero,
        radius,
        isSoft ? softFillPaint : fillPaint,
      );

      // 야구공 내부에 클리핑하여 테두리 끝까지 자연스럽게 이어지는 )( 실밥 그리기
      canvas.save();
      canvas.clipPath(Path()..addOval(ballRect));

      for (final dir in [-1.0, 1.0]) {
        final seam = Path()
          ..moveTo(dir * radius * 0.50, -radius * 0.92)
          ..quadraticBezierTo(
            dir * radius * 0.05,
            0,
            dir * radius * 0.50,
            radius * 0.92,
          );
        // 얇은 연결선 + 실밥 스티치 틱
        canvas.drawPath(
          seam,
          Paint()
            ..color = stitchColor.withValues(alpha: 0.25)
            ..style = PaintingStyle.stroke
            ..strokeWidth = (stitchPaint.strokeWidth * 0.5),
        );
        for (final metric in seam.computeMetrics()) {
          const stitchCount = 12;
          final tickHalf = radius * 0.06;
          for (int i = 1; i < stitchCount; i++) {
            final dist = metric.length * (i / stitchCount);
            final tangent = metric.getTangentForOffset(dist);
            if (tangent == null) continue;
            final p = tangent.position;
            final tAngle = math.atan2(tangent.vector.dy, tangent.vector.dx);
            final perp = tAngle + math.pi / 2 + dir * 0.38;
            final dx = math.cos(perp) * tickHalf;
            final dy = math.sin(perp) * tickHalf;
            canvas.drawLine(
              Offset(p.dx - dx, p.dy - dy),
              Offset(p.dx + dx, p.dy + dy),
              stitchPaint,
            );
          }
        }
      }

      canvas.restore();
      canvas.drawCircle(Offset.zero, radius, strokePaint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _BaseballPatternCoverPainter oldDelegate) =>
      oldDelegate.outlineColor != outlineColor ||
      oldDelegate.stitchColor != stitchColor;
}

class _LuckyCharmFramePainter extends CustomPainter {
  final Color frameColor;
  const _LuckyCharmFramePainter({required this.frameColor});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = frameColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(2, 10, size.width - 4, size.height - 14),
      const Radius.circular(14),
    );
    canvas.drawRRect(rect, p);

    // 상단 리본 매듭
    final cx = size.width / 2;
    final ribbon = Path()
      ..moveTo(cx - 12, 10)
      ..cubicTo(cx - 20, 0, cx - 5, -2, cx, 9)
      ..cubicTo(cx + 5, -2, cx + 20, 0, cx + 12, 10)
      ..moveTo(cx, 9)
      ..lineTo(cx - 8, 17)
      ..moveTo(cx, 9)
      ..lineTo(cx + 8, 17);
    canvas.drawPath(ribbon, p);

    // 좌우 X 스티치
    for (int i = 0; i < 4; i++) {
      final y = size.height * (0.34 + i * 0.09);
      for (final x in [10.0, size.width - 14.0]) {
        canvas.drawLine(Offset(x, y), Offset(x + 4, y + 4), p);
        canvas.drawLine(Offset(x + 4, y), Offset(x, y + 4), p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LuckyCharmFramePainter oldDelegate) =>
      oldDelegate.frameColor != frameColor;
}
