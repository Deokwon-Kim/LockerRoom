import 'package:flutter/material.dart';
import 'package:lockerroom/model/dakku_layer_model.dart';

class BaseballMemoSheetWidget extends StatelessWidget {
  final BaseballMemoData data;
  final bool compact;

  const BaseballMemoSheetWidget({
    super.key,
    required this.data,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    if (data.type == BaseballMemoType.ground) {
      return _buildGroundMemo();
    }
    return _buildAllInOneMemo();
  }

  Widget _buildAllInOneMemo() {
    final accent = data.accentColor;
    final paper = data.paperColor;
    final teamAccent = data.teamAccentColor;
    final fs = compact ? 7.5 : 9.0;
    final isNight = data.type == BaseballMemoType.nightBoard;
    final isTicket = data.type == BaseballMemoType.ticket;
    final isGridTape = data.type == BaseballMemoType.gridTape;
    final isPinstripe = data.type == BaseballMemoType.pinstripe;
    final isGingham = data.type == BaseballMemoType.gingham;

    final boxBg = isNight ? const Color(0xCC0F172A) : Colors.white;
    final headerTextColor = isTicket || isNight ? Colors.white : accent;
    final scoreHeaderBg = isNight
        ? accent.withValues(alpha: 0.82)
        : isPinstripe
        ? accent
        : paper;
    final scoreHeaderText = isNight || isPinstripe ? Colors.white : accent;
    final bodyTextColor = isNight
        ? const Color(0xFFF1F5F9)
        : const Color(0xFF1E293B);
    final subTextColor = isNight ? const Color(0xFFCBD5E1) : Colors.black54;

    final borderRadius = BorderRadius.circular(isGingham ? 18 : 14);
    final boxBorderColor = isNight
        ? accent.withValues(alpha: 0.78)
        : accent.withValues(alpha: isTicket ? 0.65 : 0.95);

    Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: isTicket
              ? const EdgeInsets.symmetric(horizontal: 10, vertical: 6)
              : isGingham || isPinstripe
              ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4)
              : EdgeInsets.zero,
          decoration: isTicket
              ? BoxDecoration(
                  color: accent,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                )
              : isGingham
              ? BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.35),
                    width: 1,
                  ),
                )
              : isPinstripe
              ? BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    left: BorderSide(color: teamAccent, width: 4),
                    top: BorderSide(color: accent, width: 1.2),
                    right: BorderSide(color: accent, width: 1.2),
                    bottom: BorderSide(color: accent, width: 1.2),
                  ),
                )
              : null,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'DATE ${data.date}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: fs,
                    fontWeight: FontWeight.w800,
                    color: headerTextColor,
                  ),
                ),
              ),
              if (data.teamLabel.isNotEmpty) ...[
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: isTicket
                        ? Colors.white.withValues(alpha: 0.24)
                        : teamAccent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    data.teamLabel,
                    style: TextStyle(
                      fontSize: fs - 1.5,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  'STADIUM ${data.stadium}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: fs,
                    fontWeight: FontWeight.w800,
                    color: headerTextColor,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!isTicket && !isGingham && !isPinstripe)
          Divider(color: accent, thickness: 1.2, height: 8)
        else
          const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: isNight ? const Color(0xFF0B1220) : Colors.white,
            border: Border.all(color: boxBorderColor, width: 1),
            borderRadius: BorderRadius.circular(isGingham ? 8 : 2),
          ),
          child: Table(
            border: TableBorder.all(
              color: isNight
                  ? Colors.white.withValues(alpha: 0.14)
                  : accent.withValues(alpha: 0.6),
              width: 0.7,
            ),
            columnWidths: const {0: FlexColumnWidth(1.6)},
            children: [
              TableRow(
                decoration: BoxDecoration(color: scoreHeaderBg),
                children: [
                  _cell('TEAM', fs, scoreHeaderText, bold: true),
                  for (int i = 1; i <= 9; i++)
                    _cell('$i', fs, scoreHeaderText, bold: true),
                  _cell('R', fs, scoreHeaderText, bold: true),
                ],
              ),
              TableRow(
                children: [
                  _cell(data.awayTeam, fs, bodyTextColor, bold: true),
                  for (int i = 0; i < 9; i++)
                    _cell(
                      i < data.awayInnings.length ? data.awayInnings[i] : '',
                      fs,
                      subTextColor,
                    ),
                  _cell(
                    data.awayScore != null ? '${data.awayScore}' : '',
                    fs,
                    teamAccent,
                    bold: true,
                  ),
                ],
              ),
              TableRow(
                children: [
                  _cell(data.homeTeam, fs, teamAccent, bold: true),
                  for (int i = 0; i < 9; i++)
                    _cell(
                      i < data.homeInnings.length ? data.homeInnings[i] : '',
                      fs,
                      subTextColor,
                    ),
                  _cell(
                    data.homeScore != null ? '${data.homeScore}' : '',
                    fs,
                    teamAccent,
                    bold: true,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 4,
                child: Container(
                  decoration: BoxDecoration(
                    color: boxBg,
                    border: Border.all(color: boxBorderColor, width: 1),
                    borderRadius: BorderRadius.circular(isGingham ? 10 : 4),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 3,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(10, (idx) {
                      final label = idx == 9 ? 'P' : '${idx + 1}';
                      final pos = idx < 9 && idx < data.lineupPositions.length
                          ? data.lineupPositions[idx]
                          : '';
                      final name = idx < data.lineup.length
                          ? data.lineup[idx]
                          : '';
                      return Expanded(
                        child: Row(
                          children: [
                            SizedBox(
                              width: compact ? 10 : 14,
                              child: Text(
                                label,
                                style: TextStyle(
                                  fontSize: compact ? 5.5 : fs - 0.5,
                                  fontWeight: FontWeight.w900,
                                  color: accent,
                                  height: 1.0,
                                ),
                              ),
                            ),
                            if (pos.isNotEmpty) ...[
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: compact ? 2 : 3,
                                  vertical: compact ? 0 : 0.5,
                                ),
                                margin: EdgeInsets.only(right: compact ? 2 : 3),
                                decoration: BoxDecoration(
                                  color: isNight
                                      ? teamAccent
                                      : teamAccent.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: Text(
                                  pos,
                                  style: TextStyle(
                                    fontSize: compact ? 4.8 : fs - 1.5,
                                    fontWeight: FontWeight.w900,
                                    color: isNight ? Colors.white : teamAccent,
                                    height: 1.05,
                                  ),
                                ),
                              ),
                            ],
                            Expanded(
                              child: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: compact ? 5.5 : fs - 0.5,
                                  fontWeight: FontWeight.w700,
                                  color: bodyTextColor,
                                  height: 1.0,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 5,
                child: Container(
                  decoration: BoxDecoration(
                    color: boxBg,
                    border: Border.all(color: boxBorderColor, width: 1),
                    borderRadius: BorderRadius.circular(isGingham ? 10 : 4),
                  ),
                  padding: const EdgeInsets.all(6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '오늘의 직관 일기',
                        style: TextStyle(
                          fontSize: fs,
                          fontWeight: FontWeight.w900,
                          color: accent,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Expanded(
                        child: Text(
                          data.memoText.isEmpty
                              ? '직접 수정에서 일기를 적어보세요'
                              : data.memoText,
                          style: TextStyle(
                            fontSize: fs + 0.5,
                            fontWeight: FontWeight.w700,
                            color: data.memoText.isEmpty
                                ? (isNight
                                      ? Colors.white38
                                      : Colors.grey.shade400)
                                : bodyTextColor,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final baseBgColor = isNight
        ? const Color(0xFF0F172A)
        : isGingham || isPinstripe
        ? Colors.white
        : isGridTape
        ? const Color(0xFFFFFDF8)
        : paper;

    return ClipRRect(
      borderRadius: borderRadius,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _MemoBackgroundPainter(
                type: data.type,
                accent: accent,
                teamAccent: teamAccent,
                baseBg: baseBgColor,
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
              compact ? 8 : 12,
              isGridTape ? (compact ? 14 : 18) : (compact ? 8 : 12),
              compact ? 8 : 12,
              compact ? 8 : 12,
            ),
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              border: Border.all(
                color: isNight
                    ? accent
                    : accent.withValues(alpha: isPinstripe ? 0.9 : 0.4),
                width: isPinstripe || isNight ? 2.0 : 1.2,
              ),
            ),
            child: content,
          ),
          if (isGridTape)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Center(
                child: Transform.rotate(
                  angle: -0.03,
                  child: Container(
                    width: compact ? 64 : 94,
                    height: compact ? 10 : 14,
                    decoration: BoxDecoration(
                      color: teamAccent.withValues(alpha: 0.42),
                      border: Border.symmetric(
                        vertical: BorderSide(
                          color: Colors.white.withValues(alpha: 0.8),
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _cell(String text, double fs, Color color, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text(
        text,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: fs - 0.8,
          fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _buildGroundMemo() {
    final bg = data.paperColorValue == 0xFFFFF5F7
        ? const Color(0xFFD9E85B)
        : data.paperColor;
    final fs = compact ? 7.5 : 9.0;

    return Container(
      padding: EdgeInsets.all(compact ? 8 : 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'DATE ${data.date}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: fs,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF334155),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  'STADIUM ${data.stadium}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: fs,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF334155),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final h = constraints.maxHeight;
                return Stack(
                  children: [
                    CustomPaint(
                      size: Size(w, h),
                      painter: _BaseballDiamondPainter(),
                    ),
                    _posTag(0.5, 0.14, 'CF', data.lineup[1], w, h, fs),
                    _posTag(0.18, 0.28, 'LF', data.lineup[4], w, h, fs),
                    _posTag(0.82, 0.28, 'RF', data.lineup[0], w, h, fs),
                    _posTag(0.32, 0.45, 'SS', data.lineup[5], w, h, fs),
                    _posTag(0.68, 0.45, '2B', data.lineup[8], w, h, fs),
                    _posTag(0.18, 0.62, '3B', data.lineup[3], w, h, fs),
                    _posTag(0.82, 0.62, '1B', data.lineup[2], w, h, fs),
                    _posTag(0.50, 0.62, 'P', data.lineup[9], w, h, fs),
                    _posTag(0.50, 0.84, 'C', data.lineup[6], w, h, fs),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _posTag(
    double nx,
    double ny,
    String pos,
    String name,
    double w,
    double h,
    double fs,
  ) {
    return Positioned(
      left: nx * w - 28,
      top: ny * h - 10,
      child: Container(
        width: 56,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Text(
          name.trim().isEmpty ? pos : '$pos $name',
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: fs - 0.8,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF1E293B),
          ),
        ),
      ),
    );
  }
}

class _BaseballDiamondPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final homeY = size.height * 0.86;
    final r = size.height * 0.68;

    final dirtPaint = Paint()..color = const Color(0xFFFDEFE0);
    final path = Path()
      ..moveTo(cx, homeY)
      ..lineTo(cx - r * 0.82, homeY - r * 0.72)
      ..quadraticBezierTo(cx, homeY - r * 1.15, cx + r * 0.82, homeY - r * 0.72)
      ..close();
    canvas.drawPath(path, dirtPaint);

    final grassPaint = Paint()..color = const Color(0xFFB6D97A);
    final diamond = Path()
      ..moveTo(cx, homeY - r * 0.08)
      ..lineTo(cx - r * 0.34, homeY - r * 0.38)
      ..lineTo(cx, homeY - r * 0.68)
      ..lineTo(cx + r * 0.34, homeY - r * 0.38)
      ..close();
    canvas.drawPath(diamond, grassPaint);

    canvas.drawCircle(
      Offset(cx, homeY - r * 0.38),
      size.width * 0.035,
      dirtPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MemoBackgroundPainter extends CustomPainter {
  final BaseballMemoType type;
  final Color accent;
  final Color teamAccent;
  final Color baseBg;

  const _MemoBackgroundPainter({
    required this.type,
    required this.accent,
    required this.teamAccent,
    required this.baseBg,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = baseBg);

    if (type == BaseballMemoType.gingham) {
      final p = Paint()..color = accent.withValues(alpha: 0.11);
      const step = 18.0;
      for (double x = 0; x < size.width; x += step * 2) {
        canvas.drawRect(Rect.fromLTWH(x, 0, step, size.height), p);
      }
      for (double y = 0; y < size.height; y += step * 2) {
        canvas.drawRect(Rect.fromLTWH(0, y, size.width, step), p);
      }
    } else if (type == BaseballMemoType.pinstripe) {
      final p = Paint()
        ..color = accent.withValues(alpha: 0.14)
        ..strokeWidth = 1.4;
      const step = 12.0;
      for (double x = 6; x < size.width; x += step) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
      }
    } else if (type == BaseballMemoType.gridTape) {
      final p = Paint()
        ..color = accent.withValues(alpha: 0.12)
        ..strokeWidth = 0.8;
      const step = 14.0;
      for (double x = 0; x < size.width; x += step) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
      }
      for (double y = 0; y < size.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
      }
    } else if (type == BaseballMemoType.nightBoard) {
      final gradient = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
        ).createShader(Offset.zero & size);
      canvas.drawRect(Offset.zero & size, gradient);
    } else if (type == BaseballMemoType.ticket) {
      // 좌우 반원 펀칭 느낌의 소프트 노치
      final notchPaint = Paint()..color = const Color(0xFFF9FAFC);
      const y = 34.0;
      canvas.drawCircle(const Offset(0, y), 7, notchPaint);
      canvas.drawCircle(Offset(size.width, y), 7, notchPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _MemoBackgroundPainter oldDelegate) =>
      oldDelegate.type != type ||
      oldDelegate.accent != accent ||
      oldDelegate.teamAccent != teamAccent ||
      oldDelegate.baseBg != baseBg;
}
