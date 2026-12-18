import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lockerroom/model/dakku_layer_model.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:provider/provider.dart';

class BaseballMemoSheetWidget extends StatelessWidget {
  final BaseballMemoData data;
  final bool compact;
  final ValueChanged<int>? onRatingChanged;
  final File? localPhotoFile;
  final VoidCallback? onPolaroidTap;
  final VoidCallback? onClearPhoto;

  const BaseballMemoSheetWidget({
    super.key,
    required this.data,
    this.compact = false,
    this.onRatingChanged,
    this.localPhotoFile,
    this.onPolaroidTap,
    this.onClearPhoto,
  });

  @override
  Widget build(BuildContext context) {
    return switch (data.type) {
      BaseballMemoType.ground => _buildGroundMemo(context),
      BaseballMemoType.magazineHero => _buildMagazineHeroMemo(),
      BaseballMemoType.ticketVertical => _buildTicketVerticalMemo(),
      BaseballMemoType.polaroidTop => _buildPolaroidTopMemo(),
      BaseballMemoType.diaryFirst => _buildDiaryFirstMemo(),
      BaseballMemoType.turfDiamond => _buildTurfDiamondMemo(context),
      BaseballMemoType.bentoGrid => _buildBentoGridMemo(),
      BaseballMemoType.dualLineup => _buildDualLineupMemo(),
      _ => _buildAllInOneMemo(),
    };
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
                                style: data.font.applyTo(
                                  TextStyle(
                                    fontSize: compact ? 5.5 : fs - 0.5,
                                    fontWeight: FontWeight.w700,
                                    color: bodyTextColor,
                                    height: 1.0,
                                  ),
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
                          style: data.font.applyTo(
                            TextStyle(
                              fontSize: fs + 0.5,
                              fontWeight: FontWeight.w700,
                              color: data.memoText.isEmpty
                                  ? (isNight
                                        ? Colors.white38
                                        : Colors.grey.shade400)
                                  : bodyTextColor,
                              height: 1.35,
                            ),
                            isDiary: true,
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

  Widget _buildGroundMemo(BuildContext context) {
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
            child: _buildFieldDiamondStack(
              context,
              fs: fs,
              includeDh: true,
              scale: 1.06,
            ),
          ),
        ],
      ),
    );
  }

  /// 일반 다이어리의 타순별 포지션(`lineupPositions`)과 선수명(`lineup`)을
  /// 그라운드 포지션 코드(`CF`, `SS`, `P` 등)에 정확히 매칭한다.
  String _playerForPosition(String posCode) {
    final target = posCode.trim().toUpperCase();
    for (int i = 0; i < data.lineupPositions.length; i++) {
      if (data.lineupPositions[i].trim().toUpperCase() == target) {
        if (i < data.lineup.length) {
          return data.lineup[i];
        }
      }
    }
    if (target == 'P' && data.lineup.length > 9) {
      return data.lineup[9];
    }
    return '';
  }

  static const ({
    String asset,
    double aspect,
    double zoom,
    Alignment zoomAlignment,
    Map<String, Offset> positions,
  })
  _jamsilFieldPreset = (
    asset: 'assets/images/baseball_field_ground.png',
    aspect: 683 / 644,
    zoom: 1.0,
    zoomAlignment: Alignment.center,
    positions: {
      'CF': Offset(0.50, 0.33),
      'LF': Offset(0.26, 0.40),
      'RF': Offset(0.74, 0.40),
      'SS': Offset(0.35, 0.53),
      '2B': Offset(0.65, 0.53),
      '3B': Offset(0.28, 0.63),
      '1B': Offset(0.72, 0.63),
      'P': Offset(0.50, 0.63),
      'C': Offset(0.50, 0.76),
      'DH': Offset(0.35, 0.71),
    },
  );

  ({
    String asset,
    double aspect,
    double zoom,
    Alignment zoomAlignment,
    Map<String, Offset> positions,
  })
  _resolveTeamFieldAsset(BuildContext context) {
    final stadiumUpper = data.stadium.trim().toUpperCase();
    if (stadiumUpper.isNotEmpty) {
      final byStadium = _matchFieldPreset(stadiumUpper);
      if (byStadium != null) return byStadium;
    }

    var team = data.teamLabel.trim();
    if (team.isEmpty) {
      try {
        team = context.watch<TeamProvider>().selectedTeam?.symplename ?? '';
      } catch (_) {}
    }
    return _matchFieldPreset(team.toUpperCase()) ?? _jamsilFieldPreset;
  }

  ({
    String asset,
    double aspect,
    double zoom,
    Alignment zoomAlignment,
    Map<String, Offset> positions,
  })?
  _matchFieldPreset(String upper) {
    if (upper.contains('고척') ||
        upper.contains('스카이돔') ||
        upper.contains('키움') ||
        upper.contains('넥센') ||
        upper.contains('히어로즈')) {
      return (
        asset: 'assets/images/stadium2/Gocheok.png',
        aspect: 1894 / 2243,
        zoom: 1.45,
        zoomAlignment: const Alignment(-0.2, -0.25),
        positions: const {
          'CF': Offset(0.46, 0.30),
          'LF': Offset(0.26, 0.37),
          'RF': Offset(0.66, 0.37),
          'SS': Offset(0.35, 0.48),
          '2B': Offset(0.57, 0.48),
          '3B': Offset(0.28, 0.59),
          '1B': Offset(0.64, 0.59),
          'P': Offset(0.46, 0.59),
          'C': Offset(0.46, 0.67),
          'DH': Offset(0.33, 0.65),
        },
      );
    }
    if (upper.contains('창원') ||
        upper.contains('NC파크') ||
        upper.contains('마산') ||
        upper.contains('NC') ||
        upper.contains('다이노스')) {
      return (
        asset: 'assets/images/stadium2/dinos.png',
        aspect: 2016 / 2031,
        zoom: 1.50,
        zoomAlignment: const Alignment(0, -0.40),
        positions: const {
          'CF': Offset(0.49, 0.27),
          'LF': Offset(0.30, 0.35),
          'RF': Offset(0.68, 0.35),
          'SS': Offset(0.39, 0.47),
          '2B': Offset(0.59, 0.47),
          '3B': Offset(0.32, 0.56),
          '1B': Offset(0.66, 0.56),
          'P': Offset(0.49, 0.57),
          'C': Offset(0.49, 0.65),
          'DH': Offset(0.36, 0.62),
        },
      );
    }
    if (upper.contains('대전') ||
        upper.contains('한화생명') ||
        upper.contains('볼파크') ||
        upper.contains('이글스파크') ||
        upper.contains('한화') ||
        upper.contains('이글스')) {
      return (
        asset: 'assets/images/stadium2/hanwha.png',
        aspect: 1888 / 2152,
        zoom: 1.45,
        zoomAlignment: const Alignment(0, -0.50),
        positions: const {
          'CF': Offset(0.48, 0.23),
          'LF': Offset(0.27, 0.33),
          'RF': Offset(0.69, 0.33),
          'SS': Offset(0.37, 0.45),
          '2B': Offset(0.59, 0.45),
          '3B': Offset(0.29, 0.56),
          '1B': Offset(0.67, 0.56),
          'P': Offset(0.48, 0.56),
          'C': Offset(0.48, 0.65),
          'DH': Offset(0.34, 0.62),
        },
      );
    }
    if (upper.contains('광주') ||
        upper.contains('챔피언스필드') ||
        upper.contains('기아') ||
        upper.contains('KIA') ||
        upper.contains('타이거즈')) {
      return (
        asset: 'assets/images/stadium2/kia.png',
        aspect: 2150 / 1888,
        zoom: 1.0,
        zoomAlignment: Alignment.center,
        positions: const {
          'CF': Offset(0.50, 0.25),
          'LF': Offset(0.26, 0.35),
          'RF': Offset(0.74, 0.35),
          'SS': Offset(0.36, 0.53),
          '2B': Offset(0.64, 0.53),
          '3B': Offset(0.29, 0.68),
          '1B': Offset(0.71, 0.68),
          'P': Offset(0.50, 0.69),
          'C': Offset(0.50, 0.81),
          'DH': Offset(0.35, 0.76),
        },
      );
    }
    if (upper.contains('인천') ||
        upper.contains('문학') ||
        upper.contains('랜더스필드') ||
        upper.contains('SSG') ||
        upper.contains('SK') ||
        upper.contains('랜더스')) {
      return (
        asset: 'assets/images/stadium2/landers.png',
        aspect: 1987 / 2048,
        zoom: 1.15,
        zoomAlignment: Alignment.center,
        positions: const {
          'CF': Offset(0.49, 0.24),
          'LF': Offset(0.26, 0.34),
          'RF': Offset(0.72, 0.34),
          'SS': Offset(0.36, 0.49),
          '2B': Offset(0.62, 0.49),
          '3B': Offset(0.29, 0.64),
          '1B': Offset(0.69, 0.64),
          'P': Offset(0.49, 0.65),
          'C': Offset(0.49, 0.78),
          'DH': Offset(0.35, 0.72),
        },
      );
    }
    if (upper.contains('대구') ||
        upper.contains('라이온즈파크') ||
        upper.contains('라팍') ||
        upper.contains('삼성') ||
        upper.contains('라이온즈')) {
      return (
        asset: 'assets/images/stadium2/lions.png',
        aspect: 2142 / 1951,
        zoom: 1.0,
        zoomAlignment: Alignment.center,
        positions: const {
          'CF': Offset(0.50, 0.22),
          'LF': Offset(0.27, 0.34),
          'RF': Offset(0.73, 0.34),
          'SS': Offset(0.37, 0.53),
          '2B': Offset(0.63, 0.53),
          '3B': Offset(0.30, 0.68),
          '1B': Offset(0.70, 0.68),
          'P': Offset(0.50, 0.69),
          'C': Offset(0.50, 0.81),
          'DH': Offset(0.35, 0.76),
        },
      );
    }
    if (upper.contains('부산') ||
        upper.contains('사직') ||
        upper.contains('롯데') ||
        upper.contains('자이언츠')) {
      return (
        asset: 'assets/images/stadium2/lotte.png',
        aspect: 1752 / 2336,
        zoom: 1.25,
        zoomAlignment: Alignment.center,
        positions: const {
          'CF': Offset(0.50, 0.29),
          'LF': Offset(0.25, 0.38),
          'RF': Offset(0.75, 0.38),
          'SS': Offset(0.37, 0.53),
          '2B': Offset(0.63, 0.53),
          '3B': Offset(0.29, 0.65),
          '1B': Offset(0.71, 0.65),
          'P': Offset(0.50, 0.65),
          'C': Offset(0.50, 0.75),
          'DH': Offset(0.35, 0.72),
        },
      );
    }
    if (upper.contains('수원') ||
        upper.contains('위즈파크') ||
        upper.contains('KT') ||
        upper.contains('위즈')) {
      return (
        asset: 'assets/images/stadium2/wiz.png',
        aspect: 2189 / 1856,
        zoom: 1.38,
        zoomAlignment: const Alignment(0, -0.55),
        positions: const {
          'CF': Offset(0.50, 0.25),
          'LF': Offset(0.33, 0.33),
          'RF': Offset(0.67, 0.33),
          'SS': Offset(0.41, 0.45),
          '2B': Offset(0.59, 0.45),
          '3B': Offset(0.33, 0.55),
          '1B': Offset(0.67, 0.55),
          'P': Offset(0.50, 0.55),
          'C': Offset(0.50, 0.63),
          'DH': Offset(0.37, 0.61),
        },
      );
    }
    if (upper.contains('잠실') ||
        upper.contains('두산') ||
        upper.contains('베어스') ||
        upper.contains('LG') ||
        upper.contains('트윈스')) {
      return _jamsilFieldPreset;
    }
    return null;
  }

  Widget _buildFieldDiamondStack(
    BuildContext context, {
    required double fs,
    bool includeDh = false,
    double scale = 1.0,
  }) {
    final field = _resolveTeamFieldAsset(context);
    final posMap = field.positions;
    const baseCodes = ['CF', 'LF', 'RF', 'SS', '2B', '3B', '1B', 'P', 'C'];

    final content = AspectRatio(
      aspectRatio: field.aspect,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: Image.asset(field.asset, fit: BoxFit.fill),
              ),
              for (final code in baseCodes)
                if (posMap[code] != null)
                  _posTag(
                    posMap[code]!.dx,
                    posMap[code]!.dy,
                    code,
                    _playerForPosition(code),
                    w,
                    h,
                    fs,
                  ),
            ],
          );
        },
      ),
    );

    final totalScale = scale * field.zoom;
    final fieldWidget = Center(
      child: totalScale == 1.0
          ? content
          : Transform.scale(
              scale: totalScale,
              alignment: field.zoomAlignment,
              child: content,
            ),
    );

    if (!includeDh) return fieldWidget;

    final dhName = _playerForPosition('DH').trim();
    final teamAccent = data.teamAccentColor;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        fieldWidget,
        Positioned(
          left: 6,
          bottom: 6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: teamAccent.withValues(alpha: 0.28),
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: teamAccent,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'DH',
                    style: TextStyle(
                      fontSize: (fs - 1.5).clamp(7.0, 9.5),
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (dhName.isNotEmpty) ...[
                  const SizedBox(width: 4),
                  Text(
                    dhName,
                    style: TextStyle(
                      fontSize: (fs - 0.8).clamp(8.0, 10.5),
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _posTag(
    double nx,
    double ny,
    String pos,
    String name,
    double w,
    double h,
    double fs, {
    double angle = 0.0,
  }) {
    final trimmedName = name.trim();
    final hasName = trimmedName.isNotEmpty;
    final isRotated = angle != 0.0;
    final tagW = isRotated
        ? (hasName ? math.min(36.0, w * 0.15) : math.min(24.0, w * 0.10))
        : (hasName ? math.min(46.0, w * 0.19) : math.min(28.0, w * 0.12));
    final pill = Container(
      width: tagW,
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1.5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          hasName ? '$pos $trimmedName' : pos,
          textAlign: TextAlign.center,
          maxLines: 1,
          style: TextStyle(
            fontSize: fs - 1.1,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF1E293B),
          ),
        ),
      ),
    );
    return Positioned(
      left: (nx * w - tagW / 2).clamp(2.0, math.max(2.0, w - tagW - 2)),
      top: (ny * h - 9).clamp(2.0, math.max(2.0, h - 20)),
      child: angle == 0.0 ? pill : Transform.rotate(angle: angle, child: pill),
    );
  }

  String get _scoreDisplay {
    final a = data.awayScore?.toString() ?? '-';
    final h = data.homeScore?.toString() ?? '-';
    return '$a : $h';
  }

  String get _diaryBodyText => data.memoText.trim().isEmpty
      ? '직접 수정에서 오늘의 직관 일기를 적어보세요!'
      : data.memoText;

  /// 1. 매거진 빅스코어형: 상단 빅 스코어 히어로 + 3x3 라인업 칩 + 하단 와이드 일기
  Widget _buildMagazineHeroMemo() {
    final accent = data.accentColor;
    final paper = data.paperColor;
    final fs = compact ? 7.0 : 8.5;
    return Container(
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accent.withValues(alpha: 0.25),
          width: 1.5,
        ),
      ),
      padding: EdgeInsets.all(compact ? 6 : 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: EdgeInsets.only(bottom: compact ? 2 : 4),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFFCBD5E1))),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  data.date,
                  style: TextStyle(
                    fontSize: fs - 0.5,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF64748B),
                  ),
                ),
                Flexible(
                  child: Text(
                    data.stadium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: fs - 0.5,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: compact ? 3 : 7),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 8 : 12,
              vertical: compact ? 4 : 9,
            ),
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AWAY',
                        style: TextStyle(
                          fontSize: fs - 2,
                          fontWeight: FontWeight.w700,
                          color: Colors.white70,
                        ),
                      ),
                      Text(
                        data.awayTeam,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: fs + 2,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  _scoreDisplay,
                  style: TextStyle(
                    fontSize: compact ? 14 : 18,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'HOME',
                        style: TextStyle(
                          fontSize: fs - 2,
                          fontWeight: FontWeight.w700,
                          color: Colors.white70,
                        ),
                      ),
                      Text(
                        data.homeTeam,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: fs + 2,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: compact ? 5 : 7),
          // 3x3 라인업 칩 그리드 (1..9)
          for (int row = 0; row < 3; row++) ...[
            Row(
              children: [
                for (int col = 0; col < 3; col++) ...[
                  Expanded(
                    child: _miniLineupChip(
                      row * 3 + col,
                      accent,
                      fs,
                      compact: compact,
                    ),
                  ),
                  if (col < 2) SizedBox(width: compact ? 3 : 4),
                ],
              ],
            ),
            if (row < 2) SizedBox(height: compact ? 2.5 : 3.5),
          ],
          SizedBox(height: compact ? 2.5 : 3.5),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 5 : 8,
              vertical: compact ? 2 : 3.5,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: accent.withValues(alpha: 0.28)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 0.5,
                  ),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(3.5),
                  ),
                  child: Text(
                    '선발 P',
                    style: TextStyle(
                      fontSize: fs - 1.8,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    data.lineup.length > 9 && data.lineup[9].trim().isNotEmpty
                        ? data.lineup[9].trim()
                        : '선발 투수',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: data.font.applyTo(
                      TextStyle(
                        fontSize: fs - 0.8,
                        fontWeight: FontWeight.w800,
                        color:
                            data.lineup.length > 9 &&
                                data.lineup[9].trim().isNotEmpty
                            ? const Color(0xFF1E293B)
                            : const Color(0xFF94A3B8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: compact ? 4 : 7),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 58,
                  child: Container(
                    padding: EdgeInsets.all(compact ? 3 : 9),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'GAME NOTE · 오늘의 직관 일기',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: compact ? 5.5 : fs,
                            fontWeight: FontWeight.w900,
                            color: accent,
                          ),
                        ),
                        SizedBox(height: compact ? 0.5 : 4),
                        Expanded(
                          child: Text(
                            _diaryBodyText,
                            maxLines: compact ? 1 : null,
                            overflow: TextOverflow.ellipsis,
                            style: data.font.applyTo(
                              TextStyle(
                                fontSize: compact ? 5.5 : fs,
                                height: compact ? 1.1 : 1.3,
                                color: const Color(0xFF334155),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: compact ? 4 : 7),
                Expanded(
                  flex: 42,
                  child: Container(
                    padding: EdgeInsets.fromLTRB(
                      compact ? 2.5 : 5,
                      compact ? 2.5 : 5,
                      compact ? 2.5 : 5,
                      compact ? 4 : 9,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: onPolaroidTap,
                            child: Container(
                              width: double.infinity,
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: _buildPolaroidPhotoSlot(accent, fs),
                            ),
                          ),
                        ),
                        if (!compact) ...[
                          const SizedBox(height: 4),
                          Text(
                            data.date,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: fs - 1.5,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniLineupChip(
    int idx,
    Color accent,
    double fs, {
    bool compact = false,
  }) {
    final pos = idx < data.lineupPositions.length
        ? data.lineupPositions[idx]
        : '';
    final name = idx < data.lineup.length ? data.lineup[idx] : '';
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 3 : 5,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          if (pos.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 0.5),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(3),
              ),
              child: Text(
                pos,
                style: TextStyle(
                  fontSize: fs - 1.8,
                  fontWeight: FontWeight.w900,
                  color: accent,
                ),
              ),
            ),
            const SizedBox(width: 3),
          ],
          Expanded(
            child: Text(
              name.isEmpty ? '${idx + 1}번' : name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: data.font.applyTo(
                TextStyle(
                  fontSize: fs - 1,
                  fontWeight: FontWeight.w700,
                  color: name.isEmpty
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF1E293B),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 2. 티켓 세로 스트립형: 좌측 세로 이닝표·바코드(36%) + 우측 라인업 & 일기(64%)
  Widget _buildTicketVerticalMemo() {
    final accent = data.accentColor;
    final paper = data.paperColor;
    final fs = compact ? 6.8 : 8.2;
    return Container(
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accent.withValues(alpha: 0.28),
          width: 1.4,
        ),
      ),
      padding: EdgeInsets.all(compact ? 7 : 10),
      child: Row(
        children: [
          // 좌측 세로 티켓 스트립
          Expanded(
            flex: 36,
            child: Container(
              padding: EdgeInsets.all(compact ? 5 : 7),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data.date,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: fs - 1,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${data.awayTeam} $_scoreDisplay ${data.homeTeam}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: fs + 0.8,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      Text(
                        data.stadium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: fs - 1.2,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: Container(
                      margin: EdgeInsets.symmetric(vertical: compact ? 4 : 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.22),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: compact ? 4 : 6,
                              vertical: compact ? 2 : 3.5,
                            ),
                            color: accent.withValues(alpha: 0.12),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 12,
                                  child: Text(
                                    'INN',
                                    style: TextStyle(
                                      fontSize: fs - 1.8,
                                      fontWeight: FontWeight.w900,
                                      color: accent,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 11,
                                  child: Text(
                                    data.awayTeam,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: fs - 1.8,
                                      fontWeight: FontWeight.w900,
                                      color: accent,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 11,
                                  child: Text(
                                    data.homeTeam,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: fs - 1.8,
                                      fontWeight: FontWeight.w900,
                                      color: accent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          for (int i = 0; i < 9; i++)
                            Expanded(
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: compact ? 4 : 6,
                                ),
                                decoration: BoxDecoration(
                                  color: i.isOdd
                                      ? const Color(0xFFF8FAFC)
                                      : Colors.white,
                                  border: const Border(
                                    top: BorderSide(
                                      color: Color(0xFFF1F5F9),
                                      width: 0.7,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 12,
                                      child: Text(
                                        '${i + 1}회',
                                        style: TextStyle(
                                          fontSize: fs - 1.6,
                                          fontWeight: FontWeight.w800,
                                          color: const Color(0xFF64748B),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 11,
                                      child: Text(
                                        i < data.awayInnings.length &&
                                                data.awayInnings[i].isNotEmpty
                                            ? data.awayInnings[i]
                                            : '-',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: fs - 1.3,
                                          fontWeight: FontWeight.w800,
                                          color: const Color(0xFF0F172A),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 11,
                                      child: Text(
                                        i < data.homeInnings.length &&
                                                data.homeInnings[i].isNotEmpty
                                            ? data.homeInnings[i]
                                            : '-',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: fs - 1.3,
                                          fontWeight: FontWeight.w800,
                                          color: const Color(0xFF0F172A),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: compact ? 4 : 6,
                              vertical: compact ? 2 : 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.08),
                              border: Border(
                                top: BorderSide(
                                  color: accent.withValues(alpha: 0.22),
                                  width: 0.8,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 12,
                                  child: Text(
                                    'R',
                                    style: TextStyle(
                                      fontSize: fs - 1.4,
                                      fontWeight: FontWeight.w900,
                                      color: accent,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 11,
                                  child: Text(
                                    data.awayScore?.toString() ?? '-',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: fs - 1.2,
                                      fontWeight: FontWeight.w900,
                                      color: accent,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 11,
                                  child: Text(
                                    data.homeScore?.toString() ?? '-',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: fs - 1.2,
                                      fontWeight: FontWeight.w900,
                                      color: accent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    height: compact ? 8 : 11,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(2),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'ADMIT ONE · ILU',
                      style: TextStyle(
                        fontSize: compact ? 4.5 : 5.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(width: compact ? 6 : 8),
          // 우측 라인업 + 일기
          Expanded(
            flex: 64,
            child: Column(
              children: [
                Container(
                  padding: EdgeInsets.all(compact ? 5 : 7),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'LINEUP',
                        style: TextStyle(
                          fontSize: fs - 0.5,
                          fontWeight: FontWeight.w900,
                          color: accent,
                        ),
                      ),
                      const SizedBox(height: 3),
                      for (int r = 0; r < 5; r++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 1.5),
                          child: Row(
                            children: [
                              Expanded(child: _compactLineupText(r, fs)),
                              const SizedBox(width: 4),
                              Expanded(child: _compactLineupText(r + 5, fs)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox(height: compact ? 5 : 7),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(compact ? 6 : 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '직관 메모',
                          style: TextStyle(
                            fontSize: fs,
                            fontWeight: FontWeight.w900,
                            color: accent,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Expanded(
                          child: Text(
                            _diaryBodyText,
                            overflow: TextOverflow.fade,
                            style: data.font.applyTo(
                              TextStyle(
                                fontSize: fs,
                                height: 1.4,
                                color: const Color(0xFF334155),
                              ),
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
      ),
    );
  }

  Widget _compactLineupText(int idx, double fs) {
    final isPitcher = idx == 9;
    final prefix = isPitcher ? 'P' : '${idx + 1}';
    final pos = (!isPitcher && idx < data.lineupPositions.length)
        ? data.lineupPositions[idx].trim()
        : '';
    final name = idx < data.lineup.length ? data.lineup[idx].trim() : '';
    return Text(
      '$prefix.${pos.isNotEmpty ? ' $pos' : ''} ${name.isEmpty ? '-' : name}',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: data.font.applyTo(
        TextStyle(
          fontSize: fs - 1.2,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF334155),
        ),
      ),
    );
  }

  /// 3. 폴라로이드 포토 믹스형: 좌상단 폴라로이드 + 우상단 스코어 → 하단 라인업 바 & 일기
  Widget _buildPolaroidTopMemo() {
    final accent = data.accentColor;
    final paper = data.paperColor;
    final fs = compact ? 7.0 : 8.5;
    return Container(
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accent.withValues(alpha: 0.25),
          width: 1.5,
        ),
      ),
      padding: EdgeInsets.all(compact ? 8 : 11),
      child: Column(
        children: [
          Expanded(
            flex: 46,
            child: Row(
              children: [
                Expanded(
                  flex: 45,
                  child: Container(
                    padding: EdgeInsets.fromLTRB(
                      compact ? 4 : 6,
                      compact ? 4 : 6,
                      compact ? 4 : 6,
                      compact ? 6 : 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: onPolaroidTap,
                            child: Container(
                              width: double.infinity,
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: _buildPolaroidPhotoSlot(accent, fs),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          data.date,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: fs - 1.2,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: compact ? 6 : 8),
                Expanded(
                  flex: 58,
                  child: Container(
                    padding: EdgeInsets.all(compact ? 5 : 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  data.stadium,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: fs - 1.7,
                                    fontWeight: FontWeight.w800,
                                    color: accent,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${data.awayTeam} $_scoreDisplay ${data.homeTeam}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: fs - 0.6,
                                fontWeight: FontWeight.w900,
                                color: accent,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: compact ? 3 : 5),
                        const Divider(height: 1, color: Color(0xFFF1F5F9)),
                        SizedBox(height: compact ? 3 : 5),
                        Expanded(
                          child: Column(
                            children: [
                              for (int r = 0; r < 5; r++)
                                Expanded(
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: _compactLineupText(r, fs - 0.3),
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: _compactLineupText(
                                          r + 5,
                                          fs - 0.3,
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
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: compact ? 5 : 7),
          SizedBox(
            height: compact ? 42 : 56,
            width: double.infinity,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: _bentoFullScoreTable(accent: accent, fs: fs),
            ),
          ),
          SizedBox(height: compact ? 5 : 7),
          Expanded(
            flex: 34,
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.all(compact ? 6 : 9),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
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
                  const SizedBox(height: 3),
                  Expanded(
                    child: Text(
                      _diaryBodyText,
                      overflow: TextOverflow.fade,
                      style: data.font.applyTo(
                        TextStyle(
                          fontSize: fs,
                          height: 1.4,
                          color: const Color(0xFF334155),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPolaroidPhotoSlot(Color accent, double fs) {
    final placeholder = Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.photo_camera_outlined,
              size: compact ? 14 : 24,
              color: accent,
            ),
            if (onPolaroidTap != null && !compact) ...[
              const SizedBox(height: 4),
              Text(
                '탭해서 사진 넣기',
                style: TextStyle(
                  fontSize: fs - 0.8,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ],
          ],
        ),
      ),
    );

    final hasLocal = localPhotoFile != null;
    final url = data.photoUrl?.trim() ?? '';
    final hasRemote = url.isNotEmpty;
    if (!hasLocal && !hasRemote) return placeholder;

    final image = hasLocal
        ? Image.file(localPhotoFile!, fit: BoxFit.cover)
        : Image.network(
            url,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => placeholder,
          );

    if (onClearPhoto == null || compact) {
      return SizedBox.expand(child: image);
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        image,
        Positioned(
          top: 4,
          right: 4,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onClearPhoto,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A).withValues(alpha: 0.78),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.2),
              ),
              child: const Icon(
                Icons.close_rounded,
                size: 12,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// 4. 일기 중심 상하 반전형: 상단 대형 일기장(60%) + 하단 스코어 & 라인업(40%)
  Widget _buildDiaryFirstMemo() {
    final accent = data.accentColor;
    final paper = data.paperColor;
    final fs = compact ? 7.0 : 8.5;
    return Container(
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accent.withValues(alpha: 0.28),
          width: 1.5,
        ),
      ),
      padding: EdgeInsets.all(compact ? 8 : 11),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${data.date} · ${data.stadium}',
                style: TextStyle(
                  fontSize: fs - 0.5,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${data.awayTeam} vs ${data.homeTeam}',
                  style: TextStyle(
                    fontSize: fs - 1.2,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 5 : 7),
          Expanded(
            flex: 58,
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.all(compact ? 7 : 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: accent.withValues(alpha: 0.35)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '오늘의 직관 일기',
                    style: TextStyle(
                      fontSize: fs + 0.5,
                      fontWeight: FontWeight.w900,
                      color: accent,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: Text(
                      _diaryBodyText,
                      overflow: TextOverflow.fade,
                      style: data.font.applyTo(
                        TextStyle(
                          fontSize: fs,
                          height: 1.45,
                          color: const Color(0xFF334155),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: compact ? 5 : 7),
          Expanded(
            flex: 40,
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: EdgeInsets.all(compact ? 5 : 7),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFF9A8D4)),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'FINAL SCORE',
                            style: TextStyle(
                              fontSize: fs - 1.5,
                              fontWeight: FontWeight.w900,
                              color: accent,
                            ),
                          ),
                          Text(
                            _scoreDisplay,
                            style: TextStyle(
                              fontSize: compact ? 13 : 16,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            '${data.awayTeam} vs ${data.homeTeam}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: fs - 1.5,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(width: compact ? 5 : 7),
                Expanded(
                  child: Container(
                    padding: EdgeInsets.all(compact ? 5 : 7),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (int r = 0; r < 5; r++)
                          Expanded(
                            child: Row(
                              children: [
                                Expanded(
                                  child: _compactLineupText(r, fs - 0.3),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: _compactLineupText(r + 5, fs - 0.3),
                                ),
                              ],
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
      ),
    );
  }

  /// 5. 외야 다이아몬드: 상단 대형 그라운드 + 하단 스코어 & 일기 바
  Widget _buildTurfDiamondMemo(BuildContext context) {
    final fs = compact ? 7.0 : 8.2;
    final accent = data.accentColor;
    final paper = data.paperColor;
    return Container(
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accent.withValues(alpha: 0.28),
          width: 1.5,
        ),
      ),
      padding: EdgeInsets.all(compact ? 7 : 10),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 8 : 10,
              vertical: compact ? 4 : 5,
            ),
            decoration: BoxDecoration(
              color: accent,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(999),
                bottom: Radius.circular(6),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  data.date,
                  style: TextStyle(
                    fontSize: fs - 0.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                Text(
                  data.stadium,
                  style: TextStyle(
                    fontSize: fs - 0.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: compact ? 6 : 8),
          // 상단 대형 그라운드 (74%)
          Expanded(
            flex: 74,
            child: Container(
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: accent.withValues(alpha: 0.35)),
              ),
              child: _buildFieldDiamondStack(
                context,
                fs: fs,
                includeDh: true,
                scale: 1.05,
              ),
            ),
          ),
          SizedBox(height: compact ? 5 : 6),
          // 하단 스코어 + 직관 일기 바 (22%)
          Expanded(
            flex: 22,
            child: Row(
              children: [
                Expanded(
                  flex: 42,
                  child: Container(
                    padding: EdgeInsets.all(compact ? 4 : 7),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: accent.withValues(alpha: 0.35)),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'FINAL',
                            style: TextStyle(
                              fontSize: fs - 1.5,
                              fontWeight: FontWeight.w800,
                              color: accent,
                            ),
                          ),
                          Text(
                            _scoreDisplay,
                            style: TextStyle(
                              fontSize: compact ? 11.5 : 16,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF0F172A),
                              height: 1.1,
                            ),
                          ),
                          Text(
                            '${data.awayTeam} vs ${data.homeTeam}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: fs - 1.2,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(width: compact ? 5 : 7),
                Expanded(
                  flex: 58,
                  child: Container(
                    padding: EdgeInsets.all(compact ? 4 : 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: accent.withValues(alpha: 0.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '직관 일기',
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: compact ? fs - 1.0 : fs,
                            fontWeight: FontWeight.w900,
                            color: accent,
                          ),
                        ),
                        SizedBox(height: compact ? 1 : 3),
                        Expanded(
                          child: Text(
                            _diaryBodyText,
                            maxLines: compact ? 1 : null,
                            overflow: compact
                                ? TextOverflow.ellipsis
                                : TextOverflow.fade,
                            style: data.font.applyTo(
                              TextStyle(
                                fontSize: compact ? fs - 1.0 : fs,
                                height: compact ? 1.15 : 1.4,
                                color: const Color(0xFF334155),
                              ),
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
      ),
    );
  }

  /// 6. 4분할 벤토 카드형: 2x2 독립 카드 그리드
  Widget _buildBentoGridMemo() {
    final accent = data.accentColor;
    final paper = data.paperColor;
    final fs = compact ? 6.8 : 8.2;
    return Container(
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accent.withValues(alpha: 0.25),
          width: 1.4,
        ),
      ),
      padding: EdgeInsets.all(compact ? 7 : 10),
      child: Column(
        children: [
          Expanded(
            flex: 42,
            child: Row(
              children: [
                // 좌상: 매치 & 빅스코어 (34%)
                Expanded(
                  flex: 34,
                  child: Container(
                    padding: EdgeInsets.all(compact ? 5 : 8),
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${data.date}\n${data.stadium}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: fs - 1.2,
                              color: Colors.white70,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            _scoreDisplay,
                            style: TextStyle(
                              fontSize: compact ? 14 : 17,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            '${data.awayTeam} vs ${data.homeTeam}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: fs - 0.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(width: compact ? 5 : 7),
                // 우상: 이닝 요약 (66%, 1~9회 + R 한 줄 스코어보드)
                Expanded(
                  flex: 66,
                  child: Container(
                    padding: EdgeInsets.all(compact ? 5 : 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'INNING SCORE',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: fs - 0.8,
                                  fontWeight: FontWeight.w900,
                                  color: accent,
                                ),
                              ),
                            ),
                            if (!compact)
                              Text(
                                '1-9 INN',
                                style: TextStyle(
                                  fontSize: fs - 2.0,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF94A3B8),
                                ),
                              ),
                          ],
                        ),
                        SizedBox(height: compact ? 4 : 8),
                        Expanded(
                          child: _bentoFullScoreTable(
                            accent: accent,
                            fs: fs,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: compact ? 5 : 7),
          Expanded(
            flex: 58,
            child: Row(
              children: [
                // 좌하: 라인업
                Expanded(
                  child: Container(
                    padding: EdgeInsets.all(compact ? 6 : 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'LINEUP',
                          style: TextStyle(
                            fontSize: fs - 0.8,
                            fontWeight: FontWeight.w900,
                            color: accent,
                          ),
                        ),
                        const SizedBox(height: 2),
                        for (int i = 0; i < 10; i++)
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: _compactLineupText(i, fs - 0.2),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: compact ? 5 : 7),
                // 우하: 직관 일기
                Expanded(
                  child: Container(
                    padding: EdgeInsets.all(compact ? 6 : 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'DIARY',
                          style: TextStyle(
                            fontSize: fs - 0.8,
                            fontWeight: FontWeight.w900,
                            color: accent,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Expanded(
                          child: Text(
                            _diaryBodyText,
                            overflow: TextOverflow.fade,
                            style: data.font.applyTo(
                              TextStyle(
                                fontSize: fs,
                                height: 1.4,
                                color: const Color(0xFF334155),
                              ),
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
      ),
    );
  }

  Widget _bentoFullScoreTable({
    required Color accent,
    required double fs,
  }) {
    final headers = ['T', '1', '2', '3', '4', '5', '6', '7', '8', '9', 'R'];
    final awayValues = [
      data.awayTeam,
      for (int i = 0; i < 9; i++)
        data.awayInnings[i].isEmpty ? '-' : data.awayInnings[i],
      data.awayScore?.toString() ?? '-',
    ];
    final homeValues = [
      data.homeTeam,
      for (int i = 0; i < 9; i++)
        data.homeInnings[i].isEmpty ? '-' : data.homeInnings[i],
      data.homeScore?.toString() ?? '-',
    ];

    Widget cell(
      String text, {
      bool isHeader = false,
      bool isTeam = false,
      bool isTotal = false,
    }) {
      return Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 0.5),
            child: Text(
              text,
              maxLines: 1,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: fs - 1.5,
                fontWeight: (isHeader || isTeam || isTotal)
                    ? FontWeight.w900
                    : FontWeight.w700,
                color: (isHeader || isTotal)
                    ? accent
                    : const Color(0xFF1E293B),
              ),
            ),
          ),
        ),
      );
    }

    Widget row(
      List<String> values, {
      bool isHeader = false,
      Color? bg,
    }) {
      return Expanded(
        child: Container(
          decoration: BoxDecoration(
            color: bg,
            border: isHeader
                ? null
                : const Border(
                    top: BorderSide(color: Color(0xFFF1F5F9), width: 0.8),
                  ),
          ),
          child: Row(
            children: [
              for (int i = 0; i < values.length; i++)
                Expanded(
                  flex: i == 0 ? 18 : (i == 10 ? 12 : 9),
                  child: cell(
                    values[i],
                    isHeader: isHeader,
                    isTeam: !isHeader && i == 0,
                    isTotal: !isHeader && i == 10,
                  ),
                ),
            ],
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          row(
            headers,
            isHeader: true,
            bg: accent.withValues(alpha: 0.10),
          ),
          row(awayValues),
          row(homeValues),
        ],
      ),
    );
  }

  /// 7. 양팀 라인업: 상단 스코어보드 + 홈/원정 라인업 2단 + 하단 리뷰
  Widget _buildDualLineupMemo() {
    final accent = data.accentColor;
    final paper = data.paperColor;
    final fs = compact ? 6.4 : 7.8;

    Widget buildTeamLineupCard({
      required String badge,
      required String teamName,
      required List<String> names,
      required List<String> positions,
    }) {
      return Container(
        padding: EdgeInsets.all(compact ? 4 : 7),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: accent.withValues(alpha: 0.22)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: EdgeInsets.only(bottom: compact ? 2 : 3),
              margin: EdgeInsets.only(bottom: compact ? 2 : 3),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: accent.withValues(alpha: 0.16)),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    badge,
                    style: TextStyle(
                      fontSize: fs,
                      fontWeight: FontWeight.w900,
                      color: accent,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      teamName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: fs - 0.8,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            for (int i = 0; i < 9; i++)
              Expanded(
                child: Row(
                  children: [
                    SizedBox(
                      width: compact ? 9 : 12,
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                          fontSize: fs - 0.8,
                          fontWeight: FontWeight.w900,
                          color: accent,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        names[i].trim().isEmpty ? '-' : names[i].trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: data.font.applyTo(
                          TextStyle(
                            fontSize: fs - 0.5,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF1E293B),
                          ),
                        ),
                      ),
                    ),
                    if (positions[i].trim().isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: Text(
                          positions[i].trim(),
                          style: TextStyle(
                            fontSize: fs - 1.4,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            Container(
              padding: EdgeInsets.only(top: compact ? 2 : 3),
              margin: EdgeInsets.only(top: compact ? 1 : 2),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 0.5,
                    ),
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'SP',
                      style: TextStyle(
                        fontSize: fs - 1.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      names[9].trim().isEmpty ? '-' : names[9].trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: data.font.applyTo(
                        TextStyle(
                          fontSize: fs - 0.4,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    Widget scoreCell(String text, {bool header = false, bool bold = false, Color? color}) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: compact ? 2 : 3, horizontal: 1),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: fs - 0.9,
            fontWeight: header || bold ? FontWeight.w900 : FontWeight.w700,
            color: color ?? (header ? accent : const Color(0xFF1E293B)),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accent.withValues(alpha: 0.28),
          width: 1.5,
        ),
      ),
      padding: EdgeInsets.all(compact ? 6 : 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 5 : 7,
                  vertical: compact ? 2 : 3,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  data.date,
                  style: TextStyle(
                    fontSize: fs - 0.5,
                    fontWeight: FontWeight.w900,
                    color: accent,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 5 : 7,
                    vertical: compact ? 2 : 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    data.stadium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: fs - 0.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 5 : 7,
                  vertical: compact ? 1.5 : 2.5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (int s = 1; s <= 5; s++)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onRatingChanged != null
                            ? () => onRatingChanged!(s)
                            : null,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: compact ? 0.3 : 0.8,
                          ),
                          child: Text(
                            s <= data.rating ? '★' : '☆',
                            style: TextStyle(
                              fontSize: fs - 0.5,
                              fontWeight: FontWeight.w900,
                              color: s <= data.rating
                                  ? const Color(0xFFF59E0B)
                                  : const Color(0xFFD97706).withValues(
                                      alpha: 0.38,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    SizedBox(width: compact ? 3 : 4),
                    Text(
                      '${data.rating}/5',
                      style: TextStyle(
                        fontSize: fs - 1.0,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFFB45309),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 4 : 6),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: accent.withValues(alpha: 0.22)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Table(
              columnWidths: const {0: FlexColumnWidth(2.1), 10: FlexColumnWidth(1.2)},
              border: TableBorder(
                horizontalInside: BorderSide(
                  color: const Color(0xFFF1F5F9),
                  width: 0.8,
                ),
              ),
              children: [
                TableRow(
                  decoration: BoxDecoration(color: accent.withValues(alpha: 0.10)),
                  children: [
                    scoreCell('TEAM', header: true),
                    for (int i = 1; i <= 9; i++) scoreCell('$i', header: true),
                    scoreCell('R', header: true),
                  ],
                ),
                TableRow(
                  children: [
                    scoreCell(data.awayTeam, bold: true),
                    for (int i = 0; i < 9; i++)
                      scoreCell(data.awayInnings[i].isEmpty ? '-' : data.awayInnings[i]),
                    scoreCell(
                      data.awayScore?.toString() ?? '-',
                      bold: true,
                      color: accent,
                    ),
                  ],
                ),
                TableRow(
                  children: [
                    scoreCell(data.homeTeam, bold: true),
                    for (int i = 0; i < 9; i++)
                      scoreCell(data.homeInnings[i].isEmpty ? '-' : data.homeInnings[i]),
                    scoreCell(
                      data.homeScore?.toString() ?? '-',
                      bold: true,
                      color: accent,
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: compact ? 4 : 6),
          Expanded(
            flex: 54,
            child: Row(
              children: [
                Expanded(
                  child: buildTeamLineupCard(
                    badge: 'HOME',
                    teamName: data.homeTeam,
                    names: data.lineup,
                    positions: data.lineupPositions,
                  ),
                ),
                SizedBox(width: compact ? 4 : 6),
                Expanded(
                  child: buildTeamLineupCard(
                    badge: 'AWAY',
                    teamName: data.awayTeam,
                    names: data.awayLineup,
                    positions: data.awayLineupPositions,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: compact ? 4 : 6),
          Expanded(
            flex: 24,
            child: Container(
              padding: EdgeInsets.all(compact ? 3 : 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: accent.withValues(alpha: 0.22)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Review · 오늘의 직관 일기',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: compact ? fs - 0.8 : fs,
                      fontWeight: FontWeight.w900,
                      color: accent,
                    ),
                  ),
                  SizedBox(height: compact ? 0.5 : 2),
                  Expanded(
                    child: Text(
                      _diaryBodyText,
                      maxLines: compact ? 1 : null,
                      overflow: compact
                          ? TextOverflow.ellipsis
                          : TextOverflow.fade,
                      style: data.font.applyTo(
                        TextStyle(
                          fontSize: compact ? fs - 0.8 : fs,
                          height: compact ? 1.1 : 1.38,
                          color: const Color(0xFF334155),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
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
