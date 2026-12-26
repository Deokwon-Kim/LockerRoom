import 'package:flutter/material.dart';
import 'package:lockerroom/model/team_model.dart';

/// `inning film` 야구 오브제 · 그라운드 에디션 5종
/// (`lineScore`, `ticketStub`, `infieldDiamond`, `dugoutLineup`, `lockerRoom`)
///
/// 원칙:
/// - 그라데이션 0% (솔리드 컬러 · 미세 보더 · 소프트 섀도만 사용)
/// - OS 이모지 0% (순수 벡터 `CustomPainter` 및 타이포그래피)
/// - `infieldDiamond`는 다이어리에서 사용하는 구단별 실제 그라운드 PNG 재사용
class InningFilmBaseballFrame extends StatelessWidget {
  static const Set<String> supportedKeys = {
    'lineScore',
    'ticketStub',
    'infieldDiamond',
    'dugoutLineup',
    'lockerRoom',
  };

  final String designKey;
  final double frameWidth;
  final Widget cuts;
  final TeamModel? team;
  final String dateLabel;
  final String? opponentName;
  final String? myScore;
  final String? oppScore;
  final bool isStrip;
  final bool isThumbnail;
  final List<({String name, String pos})>? customLineupRows;
  final String? customLockerName;
  final String? customLockerNumber;
  final Color? customLockerPlateColor;

  const InningFilmBaseballFrame({
    super.key,
    required this.designKey,
    required this.frameWidth,
    required this.cuts,
    required this.team,
    required this.dateLabel,
    this.opponentName,
    this.myScore,
    this.oppScore,
    this.isStrip = false,
    this.isThumbnail = false,
    this.customLineupRows,
    this.customLockerName,
    this.customLockerNumber,
    this.customLockerPlateColor,
  });

  Color get _accent => team?.color ?? const Color(0xFF131D36);

  String get _teamEng => _resolveTeamEng(team?.symplename);
  String get _stadiumEng => _resolveStadiumEng(team?.symplename, team?.stadium);
  String get _matchLabel {
    final opp = opponentName?.trim() ?? '';
    return opp.isNotEmpty ? 'vs $opp' : 'GAME DAY';
  }

  String get _shortDate {
    final d = dateLabel.trim();
    if (d.length >= 10) return d.substring(5);
    return d;
  }

  @override
  Widget build(BuildContext context) {
    final frame = switch (designKey) {
      'lineScore' => _buildLineScore(),
      'ticketStub' => _buildTicketStub(),
      'infieldDiamond' => _buildInfieldDiamond(),
      'dugoutLineup' => _buildDugoutLineup(),
      'lockerRoom' => _buildLockerRoom(),
      _ => _buildTicketStub(),
    };
    return SizedBox(width: frameWidth, child: frame);
  }

  // ---------------------------------------------------------------------------
  // 1. 레트로 전광판 (lineScore)
  // ---------------------------------------------------------------------------
  Widget _buildLineScore() {
    final padH = isStrip ? 8.0 : 12.0;
    final padV = isStrip ? 10.0 : 13.0;
    final awayTag = _shortTeamTag(opponentName, fallback: 'AWY');
    final homeTag = _shortTeamTag(_teamEng, fallback: 'HME');
    final awayR = (oppScore?.trim().isNotEmpty ?? false)
        ? oppScore!.trim()
        : '-';
    final homeR = (myScore?.trim().isNotEmpty ?? false) ? myScore!.trim() : '-';

    return Container(
      padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
      decoration: BoxDecoration(
        color: const Color(0xFF1D4233),
        border: Border.all(color: const Color(0xFF2C5947), width: 2),
        boxShadow: isThumbnail
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.28),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.only(bottom: 6),
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: const Color(0xFFF3F0E4).withValues(alpha: 0.22),
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'inning film',
                  style: TextStyle(
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w900,
                    fontSize: isStrip ? 10 : 12,
                    color: const Color(0xFFF3F0E4),
                    letterSpacing: -0.3,
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _bsoGroup('B', 3, const Color(0xFF46B579)),
                    const SizedBox(height: 2),
                    _bsoGroup('S', 2, const Color(0xFFE5B942)),
                    const SizedBox(height: 2),
                    _bsoGroup('O', 2, const Color(0xFFDC5448)),
                  ],
                ),
              ],
            ),
          ),
          cuts,
          SizedBox(height: isStrip ? 7 : 9),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: isStrip ? 5 : 7,
              vertical: isStrip ? 5 : 6,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFF163327),
              border: Border.all(
                color: const Color(0xFFF3F0E4).withValues(alpha: 0.2),
              ),
            ),
            child: Column(
              children: [
                _scoreboardRow(const [
                  'TEAM',
                  '1',
                  '2',
                  '3',
                  '4',
                  '5',
                  '6',
                  '7',
                  '8',
                  '9',
                  'R',
                ], isHeader: true),
                const SizedBox(height: 2),
                _scoreboardRow([
                  awayTag,
                  '•',
                  '•',
                  '•',
                  '•',
                  '•',
                  '•',
                  '•',
                  '•',
                  '•',
                  awayR,
                ]),
                const SizedBox(height: 2),
                _scoreboardRow([
                  homeTag,
                  '•',
                  '•',
                  '•',
                  '•',
                  '•',
                  '•',
                  '•',
                  '•',
                  '•',
                  homeR,
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bsoGroup(String label, int count, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 7.5,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 6.0,
              fontWeight: FontWeight.w800,
              height: 1.0,
              color: Color(0xFFF3F0E4),
            ),
          ),
        ),
        const SizedBox(width: 2),
        for (int i = 0; i < count; i++)
          Container(
            width: 4.5,
            height: 4.5,
            margin: const EdgeInsets.only(right: 2),
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
      ],
    );
  }

  Widget _scoreboardRow(List<String> cells, {bool isHeader = false}) {
    final textColor = isHeader
        ? const Color(0xFFF3F0E4).withValues(alpha: 0.65)
        : const Color(0xFFF3F0E4);
    return Row(
      children: [
        SizedBox(
          width: isStrip ? 22 : 28,
          child: Text(
            cells[0],
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: isStrip ? 5.2 : 6.2,
              fontWeight: isHeader ? FontWeight.w700 : FontWeight.w800,
              color: textColor,
            ),
          ),
        ),
        for (int i = 1; i < cells.length - 1; i++)
          Expanded(
            child: Text(
              cells[i],
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: isStrip ? 5.0 : 6.2,
                fontWeight: FontWeight.w700,
                color: isHeader
                    ? const Color(0xFFF3F0E4).withValues(alpha: 0.62)
                    : const Color(0xFFF3F0E4).withValues(alpha: 0.85),
              ),
            ),
          ),
        SizedBox(
          width: isStrip ? 12 : 16,
          child: Text(
            cells.last,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: isStrip ? 5.6 : 6.8,
              fontWeight: FontWeight.w900,
              color: isHeader
                  ? const Color(0xFFF3F0E4).withValues(alpha: 0.72)
                  : const Color(0xFFF2C14E),
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 2. 종이 직관 티켓 (ticketStub)
  // ---------------------------------------------------------------------------
  Widget _buildTicketStub() {
    final padH = isStrip ? 9.0 : 13.0;
    final padV = isStrip ? 10.0 : 13.0;
    final ticketNo = _shortDate.replaceAll('.', '').replaceAll('-', '');

    return Container(
      padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF7F0),
        border: Border.all(color: const Color(0xFFDFD9C9)),
        boxShadow: isThumbnail
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.16),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ADMIT ONE · $_stadiumEng',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isStrip ? 6.0 : 7.0,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                        color: _accent,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'inning film',
                      style: TextStyle(
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w900,
                        fontSize: isStrip ? 11 : 13,
                        color: const Color(0xFF1B2432),
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                'NO. ${ticketNo.isNotEmpty ? ticketNo : '0814'}',
                style: TextStyle(
                  fontSize: isStrip ? 6.5 : 7.5,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF7D7669),
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
          SizedBox(height: isStrip ? 7 : 9),
          cuts,
          SizedBox(
            height: 18,
            child: CustomPaint(
              size: const Size(double.infinity, 18),
              painter: _TicketPerforationPainter(
                padH: padH,
                dashColor: const Color(0xFFC7BFA9),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Row(
                  children: [
                    _ticketMetaCol(
                      'DATE',
                      _shortDate.isNotEmpty ? _shortDate : '-',
                    ),
                    SizedBox(width: isStrip ? 6 : 9),
                    Expanded(child: _ticketMetaCol('MATCH', _matchLabel)),
                    if (!isStrip) ...[
                      const SizedBox(width: 9),
                      _ticketMetaCol('SEAT', '109-4'),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: isStrip ? 32 : 44,
                height: isStrip ? 18 : 22,
                child: const CustomPaint(painter: _TicketBarcodePainter()),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _ticketMetaCol(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isStrip ? 5.2 : 6.0,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
            color: const Color(0xFF8B8376),
          ),
        ),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: isStrip ? 7.2 : 8.5,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF1B2432),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 3. 그라운드 다이아몬드 (infieldDiamond) — 다이어리 구단별 그라운드 에셋 재사용
  // ---------------------------------------------------------------------------
  Widget _buildInfieldDiamond() {
    final padH = isStrip ? 8.0 : 12.0;
    final padV = isStrip ? 10.0 : 13.0;
    final groundSpec = _resolveGroundAsset(team?.symplename);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF3EC),
        border: Border.all(color: const Color(0xFFCED9CA)),
        boxShadow: isThumbnail
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'FIELD DIAGRAM · $_stadiumEng',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: isStrip ? 6.2 : 7.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                    color: const Color(0xFF3B604C),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                'inning film',
                style: TextStyle(
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w900,
                  fontSize: isStrip ? 9.5 : 11.5,
                  color: const Color(0xFF243C30),
                ),
              ),
            ],
          ),
          SizedBox(height: isStrip ? 6 : 8),
          cuts,
          SizedBox(height: isStrip ? 7 : 9),
          Container(
            padding: const EdgeInsets.only(top: 6),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0xFFCED9CA))),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$_stadiumEng STADIUM',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: isStrip ? 6.5 : 7.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: const Color(0xFF3B604C),
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        dateLabel.trim().isNotEmpty
                            ? '${groundSpec.dims} · $dateLabel'
                            : groundSpec.dims,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: isStrip ? 5.6 : 6.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF6B7F74),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  width: isStrip ? 38 : 48,
                  height: isStrip ? 38 : 48,
                  child: ClipRect(
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Transform.translate(
                        offset: Offset(groundSpec.tx, groundSpec.ty),
                        child: Transform.scale(
                          scale: groundSpec.scale,
                          child: Image.asset(
                            groundSpec.asset,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.medium,
                          ),
                        ),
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

  // ---------------------------------------------------------------------------
  // 4. 선발 라인업 클립보드 (dugoutLineup)
  // ---------------------------------------------------------------------------
  Widget _buildDugoutLineup() {
    final padH = isStrip ? 8.0 : 12.0;
    final scoreText =
        (oppScore?.trim().isNotEmpty ?? false) &&
            (myScore?.trim().isNotEmpty ?? false)
        ? '$oppScore:$myScore'
        : 'P';

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 6),
          padding: EdgeInsets.fromLTRB(padH, 16, padH, isStrip ? 9 : 12),
          decoration: BoxDecoration(
            color: const Color(0xFFFBF9F5),
            border: Border.all(color: const Color(0xFF967754), width: 2),
            boxShadow: isThumbnail
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.only(bottom: 4),
                margin: const EdgeInsets.only(bottom: 8),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Color(0xFF20242C), width: 1.5),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      'STARTING LINEUP',
                      style: TextStyle(
                        fontSize: isStrip ? 7.2 : 9.0,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                        color: const Color(0xFF20242C),
                      ),
                    ),
                    Text(
                      dateLabel,
                      style: TextStyle(
                        fontSize: isStrip ? 6.0 : 7.0,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF69707D),
                      ),
                    ),
                  ],
                ),
              ),
              cuts,
              SizedBox(height: isStrip ? 6 : 8),
              Container(
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: Color(0xFFDCD6CB))),
                ),
                child: Column(
                  children: [
                    _lineupRow(
                      '01',
                      _resolveLineupName(0, '$_teamEng · $_matchLabel'),
                      _resolveLineupPos(0, 'CF'),
                    ),
                    _lineupRow(
                      '02',
                      _resolveLineupName(1, '$_stadiumEng BALLPARK'),
                      _resolveLineupPos(1, 'SS'),
                    ),
                    _lineupRow(
                      '03',
                      _resolveLineupName(2, 'INNING FILM EDITION'),
                      _resolveLineupPos(2, scoreText),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // 메탈 클립보드 집게 (솔리드 컬러)
        Positioned(
          top: 0,
          child: Container(
            width: isStrip ? 52 : 68,
            height: 14,
            decoration: BoxDecoration(
              color: const Color(0xFF8B929E),
              border: Border.all(color: const Color(0xFF6D737E)),
              borderRadius: BorderRadius.circular(4),
            ),
            alignment: Alignment.center,
            child: Container(
              width: isStrip ? 18 : 22,
              height: 3,
              decoration: BoxDecoration(
                color: const Color(0xFFC7CDD6),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _resolveLineupName(int index, String fallback) {
    final rows = customLineupRows;
    if (rows == null || index >= rows.length) return fallback;
    final val = rows[index].name.trim();
    return val.isNotEmpty ? val : fallback;
  }

  String _resolveLineupPos(int index, String fallback) {
    final rows = customLineupRows;
    if (rows == null || index >= rows.length) return fallback;
    final val = rows[index].pos.trim().toUpperCase();
    return val.isNotEmpty ? val : fallback;
  }

  Widget _lineupRow(String idx, String title, String pos) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 2, vertical: isStrip ? 2 : 2.5),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFEAE5DC))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: RichText(
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              text: TextSpan(
                style: TextStyle(
                  fontSize: isStrip ? 6.2 : 7.0,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF363C47),
                ),
                children: [
                  TextSpan(
                    text: '$idx  ',
                    style: TextStyle(
                      color: _accent,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  TextSpan(text: title),
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            pos,
            style: TextStyle(
              fontSize: isStrip ? 5.8 : 6.5,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF7C828D),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 5. 라커룸 네임플레이트 (lockerRoom)
  // ---------------------------------------------------------------------------
  Widget _buildLockerRoom() {
    final padH = isStrip ? 8.0 : 12.0;
    final padV = isStrip ? 10.0 : 12.0;

    return Container(
      padding: EdgeInsets.fromLTRB(padH, padV, padH, padV + 1),
      decoration: BoxDecoration(
        color: const Color(0xFFECEFF3),
        border: Border.all(color: const Color(0xFFD3D9E2)),
        boxShadow: isThumbnail
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 라커 통풍구 슬릿 4줄
          Padding(
            padding: EdgeInsets.symmetric(horizontal: isStrip ? 14 : 20),
            child: Column(
              children: List.generate(
                4,
                (_) => Container(
                  height: 2.5,
                  margin: const EdgeInsets.only(bottom: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFC4CCD7),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          // 구단 컬러 네임플레이트
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: isStrip ? 7 : 10,
              vertical: isStrip ? 4 : 5,
            ),
            margin: const EdgeInsets.only(bottom: 9),
            color: customLockerPlateColor ?? _accent,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    (customLockerName?.trim().isNotEmpty ?? false)
                        ? customLockerName!.trim().toUpperCase()
                        : '$_teamEng LOCKER',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: isStrip ? 7.0 : 8.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                      color: Colors.white,
                    ),
                  ),
                ),
                Text(
                  'NO. ${(customLockerNumber?.trim().isNotEmpty ?? false) ? customLockerNumber!.trim().toUpperCase() : '01'}',
                  style: TextStyle(
                    fontSize: isStrip ? 7.2 : 9.0,
                    fontWeight: FontWeight.w900,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
          cuts,
          SizedBox(height: isStrip ? 7 : 9),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  dateLabel.trim().isNotEmpty
                      ? '$dateLabel · $_stadiumEng'
                      : _stadiumEng,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: isStrip ? 6.2 : 7.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: const Color(0xFF5C6573),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                'inning film',
                style: TextStyle(
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w900,
                  fontSize: isStrip ? 9.0 : 10.5,
                  color: const Color(0xFF20242C),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TicketPerforationPainter extends CustomPainter {
  final double padH;
  final Color dashColor;

  const _TicketPerforationPainter({
    required this.padH,
    required this.dashColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final p = Paint()
      ..color = dashColor
      ..strokeWidth = 1.25;
    const dashW = 4.0;
    const gap = 3.0;
    double x = -padH + 8;
    final endX = size.width + padH - 8;
    while (x < endX) {
      canvas.drawLine(Offset(x, y), Offset((x + dashW).clamp(x, endX), y), p);
      x += dashW + gap;
    }

    // 좌우 반원 펀칭 노치 (스튜디오 배경 톤에 자연스럽게 어울리는 뉴트럴 컷)
    final notchFill = Paint()..color = const Color(0xFF0B1120);
    canvas.drawCircle(Offset(-padH, y), 5.5, notchFill);
    canvas.drawCircle(Offset(size.width + padH, y), 5.5, notchFill);
  }

  @override
  bool shouldRepaint(covariant _TicketPerforationPainter oldDelegate) =>
      oldDelegate.padH != padH || oldDelegate.dashColor != dashColor;
}

class _TicketBarcodePainter extends CustomPainter {
  const _TicketBarcodePainter();

  @override
  void paint(Canvas canvas, Size size) {
    const bars = [2, 1, 3, 1, 1, 2, 1, 2, 3, 1, 1, 2, 1, 3, 1, 2];
    final totalUnits = bars.fold<int>(0, (sum, w) => sum + w + 1);
    final unit = size.width / totalUnits;
    final paint = Paint()..color = const Color(0xFF1B2432);
    double x = 0;
    for (int i = 0; i < bars.length; i++) {
      final w = bars[i] * unit;
      if (i.isEven) {
        canvas.drawRect(Rect.fromLTWH(x, 0, w, size.height), paint);
      }
      x += w + unit;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

String _resolveTeamEng(String? name) {
  final s = (name ?? '').toUpperCase();
  if (s.contains('두산')) return 'BEARS';
  if (s.contains('LG')) return 'TWINS';
  if (s.contains('삼성')) return 'LIONS';
  if (s.contains('기아') || s.contains('KIA')) return 'TIGERS';
  if (s.contains('SSG')) return 'LANDERS';
  if (s.contains('한화')) return 'EAGLES';
  if (s.contains('롯데')) return 'GIANTS';
  if (s.contains('NC')) return 'DINOS';
  if (s.contains('KT')) return 'WIZ';
  if (s.contains('키움')) return 'HEROES';
  return 'ilu';
}

String _resolveStadiumEng(String? teamName, String? stadium) {
  final s = '${teamName ?? ''} ${stadium ?? ''}'.toUpperCase();
  if (s.contains('삼성') || s.contains('대구') || s.contains('라이온즈')) {
    return 'DAEGU';
  }
  if (s.contains('한화') || s.contains('대전') || s.contains('이글스')) {
    return 'DAEJEON';
  }
  if (s.contains('기아') || s.contains('KIA') || s.contains('광주')) {
    return 'GWANGJU';
  }
  if (s.contains('SSG') || s.contains('인천') || s.contains('문학')) {
    return 'INCHEON';
  }
  if (s.contains('롯데') || s.contains('사직') || s.contains('부산')) {
    return 'SAJIK';
  }
  if (s.contains('NC') || s.contains('창원')) {
    return 'CHANGWON';
  }
  if (s.contains('KT') || s.contains('수원')) {
    return 'SUWON';
  }
  if (s.contains('키움') || s.contains('고척')) {
    return 'GOCHEOK';
  }
  return 'JAMSIL';
}

String _shortTeamTag(String? raw, {required String fallback}) {
  final s = (raw ?? '').trim().toUpperCase();
  if (s.isEmpty) return fallback;
  if (s.contains('두산')) return 'DOO';
  if (s.contains('LG')) return 'LGT';
  if (s.contains('삼성')) return 'SAM';
  if (s.contains('기아') || s.contains('KIA')) return 'KIA';
  if (s.contains('SSG')) return 'SSG';
  if (s.contains('한화')) return 'HAN';
  if (s.contains('롯데')) return 'LOT';
  if (s.contains('NC')) return 'NCD';
  if (s.contains('KT')) return 'KTW';
  if (s.contains('키움')) return 'KIW';
  return s.length <= 3 ? s : s.substring(0, 3);
}

({String asset, double scale, double tx, double ty, String dims})
_resolveGroundAsset(String? teamName) {
  final s = (teamName ?? '').trim().toUpperCase();
  if (s.contains('삼성') || s.contains('라이온즈')) {
    return (
      asset: 'assets/images/stadium2/lions.png',
      scale: 1.22,
      tx: 1.0,
      ty: 0.0,
      dims: '99.5 · 122.5 · 99.5m',
    );
  }
  if (s.contains('한화') || s.contains('이글스')) {
    return (
      asset: 'assets/images/stadium2/hanwha.png',
      scale: 1.0,
      tx: 0.0,
      ty: 1.0,
      dims: '99 · 122 · 95m',
    );
  }
  if (s.contains('기아') || s.contains('KIA') || s.contains('타이거즈')) {
    return (
      asset: 'assets/images/stadium2/kia.png',
      scale: 1.15,
      tx: 0.0,
      ty: 0.0,
      dims: '99 · 121 · 99m',
    );
  }
  if (s.contains('SSG') || s.contains('SK') || s.contains('랜더스')) {
    return (
      asset: 'assets/images/stadium2/landers.png',
      scale: 1.15,
      tx: 0.0,
      ty: 0.0,
      dims: '95 · 120 · 95m',
    );
  }
  if (s.contains('롯데') || s.contains('자이언츠')) {
    return (
      asset: 'assets/images/stadium2/lotte.png',
      scale: 1.22,
      tx: 0.0,
      ty: 0.0,
      dims: '95.8 · 121 · 95.8m',
    );
  }
  if (s.contains('NC') || s.contains('다이노스')) {
    return (
      asset: 'assets/images/stadium2/dinos.png',
      scale: 1.05,
      tx: 0.0,
      ty: 1.0,
      dims: '101 · 122 · 101m',
    );
  }
  if (s.contains('키움') || s.contains('넥센') || s.contains('히어로즈')) {
    return (
      asset: 'assets/images/stadium2/Gocheok.png',
      scale: 1.1,
      tx: 1.0,
      ty: 1.0,
      dims: '99 · 122 · 99m',
    );
  }
  if (s.contains('KT') || s.contains('위즈')) {
    return (
      asset: 'assets/images/stadium2/wiz.png',
      scale: 1.15,
      tx: 0.0,
      ty: 2.0,
      dims: '98 · 120 · 98m',
    );
  }
  return (
    asset: 'assets/images/baseball_field_ground.png',
    scale: 1.0,
    tx: 0.0,
    ty: 0.0,
    dims: '100 · 125 · 100m',
  );
}
