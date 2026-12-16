import 'package:flutter/material.dart';
import 'package:lockerroom/model/dakku_layer_model.dart';
import 'package:lockerroom/page/intution_record/widgets/baseball_memo_type_picker_sheet.dart';
import 'package:lockerroom/page/intution_record/widgets/game_schedule_picker_sheet.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:provider/provider.dart';

/// 풀화면 야구 다이어리 직접 수정 페이지
/// - 선택된 다이어리 테마/컬러를 그대로 반영한 풀화면 캔버스
/// - 스코어보드 1~9회 입력 시 R(총점) 자동 합산
/// - 라인업 포지션 선택 칩(CF(중견수) -> CF) + 선수명 입력
/// - 필기체 포함 5종 폰트 실시간 선택
class BaseballMemoEditorPage extends StatefulWidget {
  final BaseballMemoData initialData;

  const BaseballMemoEditorPage({super.key, required this.initialData});

  @override
  State<BaseballMemoEditorPage> createState() => _BaseballMemoEditorPageState();
}

class _BaseballMemoEditorPageState extends State<BaseballMemoEditorPage> {
  late BaseballMemoType _type;
  late BaseballMemoFont _font;
  late int _paperColorValue;
  late int _accentColorValue;
  late int _teamAccentColorValue;
  late String _teamLabel;

  late final TextEditingController _dateCtrl;
  late final TextEditingController _stadiumCtrl;
  late final TextEditingController _awayNameCtrl;
  late final TextEditingController _homeNameCtrl;
  late final List<TextEditingController> _awayInningCtrls;
  late final List<TextEditingController> _homeInningCtrls;
  late final List<TextEditingController> _lineupCtrls;
  late final TextEditingController _memoCtrl;
  late List<String> _positions;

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
    final d = widget.initialData;
    _type = d.type == BaseballMemoType.none ? BaseballMemoType.gingham : d.type;
    _font = d.font;
    _paperColorValue = d.paperColorValue;
    _accentColorValue = d.accentColorValue;
    _teamAccentColorValue = d.teamAccentColorValue;
    _teamLabel = d.teamLabel;

    _dateCtrl = TextEditingController(text: d.date);
    _stadiumCtrl = TextEditingController(text: d.stadium);
    _awayNameCtrl = TextEditingController(text: d.awayTeam);
    _homeNameCtrl = TextEditingController(text: d.homeTeam);
    _awayInningCtrls = List.generate(
      9,
      (i) => TextEditingController(
        text: i < d.awayInnings.length ? d.awayInnings[i] : '',
      ),
    );
    _homeInningCtrls = List.generate(
      9,
      (i) => TextEditingController(
        text: i < d.homeInnings.length ? d.homeInnings[i] : '',
      ),
    );
    _lineupCtrls = List.generate(
      10,
      (i) => TextEditingController(
        text: i < d.lineup.length ? d.lineup[i] : '',
      ),
    );
    _memoCtrl = TextEditingController(text: d.memoText);
    _positions = List<String>.from(d.lineupPositions);
    while (_positions.length < 10) {
      _positions.add('');
    }
  }

  @override
  void dispose() {
    _dateCtrl.dispose();
    _stadiumCtrl.dispose();
    _awayNameCtrl.dispose();
    _homeNameCtrl.dispose();
    for (final c in _awayInningCtrls) {
      c.dispose();
    }
    for (final c in _homeInningCtrls) {
      c.dispose();
    }
    for (final c in _lineupCtrls) {
      c.dispose();
    }
    _memoCtrl.dispose();
    super.dispose();
  }

  int? _sumInningsOrNull(List<TextEditingController> ctrls) {
    var hasAny = false;
    var sum = 0;
    for (final c in ctrls) {
      final v = int.tryParse(c.text.trim());
      if (v != null) {
        hasAny = true;
        sum += v;
      }
    }
    return hasAny ? sum : null;
  }

  Future<void> _pickSchedule(Color teamColor) async {
    final picked = await showGameSchedulePickerSheet(
      context,
      accentColor: teamColor,
      subtitle: '오늘 다이어리에 담을 경기를 골라주세요',
    );

    if (picked != null && mounted) {
      final dt = picked.dateTimeKst;
      setState(() {
        _dateCtrl.text =
            '${dt.year}.${dt.month.toString().padLeft(2, '0')}.${dt.day.toString().padLeft(2, '0')}';
        _stadiumCtrl.text = picked.stadium;
        _awayNameCtrl.text = picked.awayTeam;
        _homeNameCtrl.text = picked.homeTeam;
      });
    }
  }

  Future<void> _pickPosition(int idx, Color teamColor) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${idx + 1}번 타자 포지션 선택',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: BaseballMemoData.positionOptions.map((opt) {
                    final sel = _positions[idx] == opt.code;
                    return GestureDetector(
                      onTap: () => Navigator.pop(ctx, opt.code),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: sel
                              ? teamColor.withValues(alpha: 0.14)
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: sel ? teamColor : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Text(
                          opt.label,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: sel ? teamColor : const Color(0xFF334155),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (selected != null && mounted) {
      setState(() => _positions[idx] = selected);
    }
  }

  void _finishEditing() {
    final awayR = _sumInningsOrNull(_awayInningCtrls);
    final homeR = _sumInningsOrNull(_homeInningCtrls);
    Navigator.pop(
      context,
      widget.initialData.copyWith(
        type: _type,
        font: _font,
        paperColorValue: _paperColorValue,
        accentColorValue: _accentColorValue,
        teamAccentColorValue: _teamAccentColorValue,
        teamLabel: _teamLabel,
        date: _dateCtrl.text.trim(),
        stadium: _stadiumCtrl.text.trim(),
        awayTeam: _awayNameCtrl.text.trim(),
        homeTeam: _homeNameCtrl.text.trim(),
        awayInnings: _awayInningCtrls.map((c) => c.text.trim()).toList(),
        homeInnings: _homeInningCtrls.map((c) => c.text.trim()).toList(),
        awayScore: awayR,
        homeScore: homeR,
        clearScores: awayR == null && homeR == null,
        lineup: _lineupCtrls.map((c) => c.text.trim()).toList(),
        lineupPositions: _positions,
        memoText: _memoCtrl.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final team = context.watch<TeamProvider>().selectedTeam;
    final teamColor = team?.color ?? Color(_teamAccentColorValue);
    final accent = Color(_accentColorValue);
    final paper = Color(_paperColorValue);
    final isNight = _type == BaseballMemoType.nightBoard;

    final awayR = _sumInningsOrNull(_awayInningCtrls);
    final homeR = _sumInningsOrNull(_homeInningCtrls);

    final boxBg = isNight ? const Color(0xCC0F172A) : Colors.white;
    final textColor = isNight ? const Color(0xFFF8FAFC) : const Color(0xFF1E293B);
    final Color cardBg = switch (_type) {
      BaseballMemoType.nightBoard => const Color(0xFF0F172A),
      BaseballMemoType.ticket => paper,
      BaseballMemoType.gridTape => const Color(0xFFFFFDF8),
      BaseballMemoType.magazineHero => const Color(0xFFFAF8F5),
      BaseballMemoType.ticketVertical => const Color(0xFFFCFCFA),
      BaseballMemoType.polaroidTop => const Color(0xFFFFFDF9),
      BaseballMemoType.diaryFirst => const Color(0xFFFFF9FB),
      BaseballMemoType.turfDiamond ||
      BaseballMemoType.ground => const Color(0xFFEDF7F1),
      BaseballMemoType.bentoGrid => const Color(0xFFF1F5F9),
      _ => Colors.white,
    };
    final Color cardBorder = switch (_type) {
      BaseballMemoType.nightBoard => accent,
      BaseballMemoType.magazineHero => const Color(0xFFE7E2D8),
      BaseballMemoType.ticketVertical ||
      BaseballMemoType.bentoGrid => const Color(0xFFCBD5E1),
      BaseballMemoType.polaroidTop => const Color(0xFFECE7DF),
      BaseballMemoType.diaryFirst => const Color(0xFFFBCFE8),
      BaseballMemoType.turfDiamond ||
      BaseballMemoType.ground => const Color(0xFFA7F3D0),
      _ => accent.withValues(alpha: 0.65),
    };

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leadingWidth: 64,
        leading: TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            '취소',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF64748B),
            ),
          ),
        ),
        centerTitle: true,
        title: const Text(
          '다이어리 작성',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: '경기 일정 불러오기',
            onPressed: () => _pickSchedule(teamColor),
            icon: const Icon(Icons.calendar_month_outlined, size: 21),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ElevatedButton(
              onPressed: _finishEditing,
              style: ElevatedButton.styleFrom(
                backgroundColor: teamColor,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              child: const Text(
                '완료',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '칸을 탭해 바로 수정 · R 점수 자동 합산',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        Text(
                          _font.label,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: teamColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // 풀사이즈 다이어리 에디터 시트
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: cardBorder,
                        width: 1.6,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: _buildEditorBodyForType(
                        teamColor: teamColor,
                        accent: accent,
                        paper: paper,
                        boxBg: boxBg,
                        textColor: textColor,
                        isNight: isNight,
                        awayR: awayR,
                        homeR: homeR,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      // 하단 폰트 · 디자인 · 컬러 툴바
          _buildBottomToolbar(teamColor),
        ],
      ),
    );
  }

  List<Widget> _buildEditorBodyForType({
    required Color teamColor,
    required Color accent,
    required Color paper,
    required Color boxBg,
    required Color textColor,
    required bool isNight,
    required int? awayR,
    required int? homeR,
  }) {
    final header = _buildHeaderSection(
      teamColor: teamColor,
      accent: accent,
      boxBg: boxBg,
      isNight: isNight,
    );
    final scoreboard = _buildScoreboardSection(
      teamColor: teamColor,
      accent: accent,
      paper: paper,
      textColor: textColor,
      isNight: isNight,
      awayR: awayR,
      homeR: homeR,
    );
    final lineup = _buildLineupSection(
      teamColor: teamColor,
      accent: accent,
      boxBg: boxBg,
      textColor: textColor,
      isNight: isNight,
    );

    if (_type == BaseballMemoType.magazineHero ||
        _type == BaseballMemoType.polaroidTop ||
        _type == BaseballMemoType.turfDiamond ||
        _type == BaseballMemoType.ground) {
      return [
        header,
        const SizedBox(height: 10),
        _buildHeroScoreBanner(
          teamColor: teamColor,
          awayR: awayR,
          homeR: homeR,
        ),
        const SizedBox(height: 8),
        scoreboard,
        const SizedBox(height: 10),
        _buildLineupGrid3x3(
          teamColor: teamColor,
          textColor: textColor,
          isNight: isNight,
        ),
        const SizedBox(height: 10),
        _buildDiarySection(
          accent: _type == BaseballMemoType.turfDiamond
              ? const Color(0xFF047857)
              : teamColor,
          boxBg: boxBg,
          textColor: textColor,
          isNight: isNight,
          title: _type == BaseballMemoType.magazineHero
              ? 'GAME NOTE · 오늘의 직관 일기'
              : '오늘의 직관 일기',
          minHeight: 165,
        ),
      ];
    }

    if (_type == BaseballMemoType.diaryFirst) {
      return [
        header,
        const SizedBox(height: 10),
        _buildDiarySection(
          accent: accent,
          boxBg: boxBg,
          textColor: textColor,
          isNight: isNight,
          minHeight: 185,
        ),
        const SizedBox(height: 10),
        scoreboard,
        const SizedBox(height: 10),
        lineup,
      ];
    }

    if (_type == BaseballMemoType.bentoGrid) {
      return [
        header,
        const SizedBox(height: 10),
        _buildHeroScoreBanner(
          teamColor: teamColor,
          awayR: awayR,
          homeR: homeR,
        ),
        const SizedBox(height: 8),
        scoreboard,
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 4, child: lineup),
              const SizedBox(width: 8),
              Expanded(
                flex: 5,
                child: _buildDiarySection(
                  accent: teamColor,
                  boxBg: boxBg,
                  textColor: textColor,
                  isNight: isNight,
                  title: 'DIARY',
                  minHeight: 180,
                ),
              ),
            ],
          ),
        ),
      ];
    }

    // 기본 올인원 / 깅엄 / 티켓 / 핀스트라이프 / 야간전광판 / 모눈 / 티켓 세로
    return [
      header,
      const SizedBox(height: 10),
      scoreboard,
      const SizedBox(height: 10),
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 4, child: lineup),
            const SizedBox(width: 8),
            Expanded(
              flex: 5,
              child: _buildDiarySection(
                accent: accent,
                boxBg: boxBg,
                textColor: textColor,
                isNight: isNight,
                minHeight: 200,
              ),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _buildHeaderSection({
    required Color teamColor,
    required Color accent,
    required Color boxBg,
    required bool isNight,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: boxBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _dateCtrl,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: isNight ? Colors.white : accent,
              ),
              decoration: const InputDecoration(
                isDense: true,
                prefixText: 'DATE ',
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (_teamLabel.isNotEmpty)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 6),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: teamColor,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                _teamLabel,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          Expanded(
            child: TextField(
              controller: _stadiumCtrl,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: isNight ? Colors.white : accent,
              ),
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroScoreBanner({
    required Color teamColor,
    required int? awayR,
    required int? homeR,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: teamColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AWAY',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: Colors.white70,
                  ),
                ),
                TextField(
                  controller: _awayNameCtrl,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                  decoration: const InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${awayR?.toString() ?? '-'} : ${homeR?.toString() ?? '-'}',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  'HOME',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: Colors.white70,
                  ),
                ),
                TextField(
                  controller: _homeNameCtrl,
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                  decoration: const InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScoreboardSection({
    required Color teamColor,
    required Color accent,
    required Color paper,
    required Color textColor,
    required bool isNight,
    required int? awayR,
    required int? homeR,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isNight ? const Color(0xFF0B1220) : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent, width: 1.2),
      ),
      child: Table(
        border: TableBorder.all(
          color: isNight
              ? Colors.white.withValues(alpha: 0.14)
              : accent.withValues(alpha: 0.45),
          width: 0.7,
        ),
        columnWidths: const {0: FlexColumnWidth(1.8)},
        children: [
          TableRow(
            decoration: BoxDecoration(
              color: isNight ? accent.withValues(alpha: 0.85) : paper,
            ),
            children: [
              _tableHead('TEAM', isNight ? Colors.white : accent),
              for (int i = 1; i <= 9; i++)
                _tableHead('$i', isNight ? Colors.white : accent),
              _tableHead('R', isNight ? Colors.white : accent),
            ],
          ),
          _scoreRow(
            nameCtrl: _awayNameCtrl,
            inningCtrls: _awayInningCtrls,
            total: awayR,
            textColor: textColor,
            teamColor: teamColor,
          ),
          _scoreRow(
            nameCtrl: _homeNameCtrl,
            inningCtrls: _homeInningCtrls,
            total: homeR,
            textColor: teamColor,
            teamColor: teamColor,
          ),
        ],
      ),
    );
  }

  Widget _buildLineupGrid3x3({
    required Color teamColor,
    required Color textColor,
    required bool isNight,
  }) {
    return Column(
      children: [
        for (int row = 0; row < 3; row++) ...[
          Row(
            children: [
              for (int col = 0; col < 3; col++) ...[
                Expanded(
                  child: _buildLineupChipInput(
                    row * 3 + col,
                    teamColor: teamColor,
                    textColor: textColor,
                    isNight: isNight,
                  ),
                ),
                if (col < 2) const SizedBox(width: 6),
              ],
            ],
          ),
          if (row < 2) const SizedBox(height: 6),
        ],
        const SizedBox(height: 6),
        _buildLineupChipInput(
          9,
          teamColor: teamColor,
          textColor: textColor,
          isNight: isNight,
        ),
      ],
    );
  }

  Widget _buildLineupChipInput(
    int idx, {
    required Color teamColor,
    required Color textColor,
    required bool isNight,
  }) {
    final pos = idx < 9 ? _positions[idx] : 'P';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      decoration: BoxDecoration(
        color: isNight ? const Color(0xFF0F172A) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: idx < 9 ? () => _pickPosition(idx, teamColor) : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              margin: const EdgeInsets.only(right: 5),
              decoration: BoxDecoration(
                color: teamColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                pos.isEmpty ? '${idx + 1}' : pos,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  color: teamColor,
                ),
              ),
            ),
          ),
          Expanded(
            child: TextField(
              controller: _lineupCtrls[idx],
              style: _font.applyTo(
                TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
              decoration: InputDecoration(
                isDense: true,
                hintText: idx == 9 ? '선발 투수' : '${idx + 1}번',
                hintStyle: TextStyle(
                  fontSize: 10.5,
                  color: Colors.grey.shade400,
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLineupSection({
    required Color teamColor,
    required Color accent,
    required Color boxBg,
    required Color textColor,
    required bool isNight,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: boxBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent, width: 1.1),
      ),
      child: Column(
        children: List.generate(10, (idx) {
          final label = idx == 9 ? 'P' : '${idx + 1}';
          final pos = idx < 9 ? _positions[idx] : '';
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                SizedBox(
                  width: 15,
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      color: accent,
                    ),
                  ),
                ),
                if (idx < 9)
                  GestureDetector(
                    onTap: () => _pickPosition(idx, teamColor),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      margin: const EdgeInsets.only(right: 4),
                      decoration: BoxDecoration(
                        color: isNight
                            ? teamColor
                            : teamColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        pos.isEmpty ? '+' : pos,
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          color: isNight ? Colors.white : teamColor,
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: TextField(
                    controller: _lineupCtrls[idx],
                    style: _font.applyTo(
                      TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: idx == 9 ? '선발 투수' : '선수명',
                      hintStyle: TextStyle(
                        fontSize: 10.5,
                        color: isNight ? Colors.white30 : Colors.grey.shade400,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 2),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildDiarySection({
    required Color accent,
    required Color boxBg,
    required Color textColor,
    required bool isNight,
    String title = '오늘의 직관 일기',
    double minHeight = 160,
  }) {
    return Container(
      constraints: BoxConstraints(minHeight: minHeight),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: boxBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent, width: 1.1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: accent,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _memoCtrl,
            maxLines: null,
            minLines: 5,
            textAlignVertical: TextAlignVertical.top,
            style: _font.applyTo(
              TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: textColor,
                height: 1.5,
              ),
              isDiary: true,
            ),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: '오늘 직관의 순간을 기록해보세요...',
              hintStyle: TextStyle(
                fontSize: 12,
                color: isNight ? Colors.white30 : Colors.grey.shade400,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tableHead(String text, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w900,
          color: color,
        ),
      ),
    );
  }

  TableRow _scoreRow({
    required TextEditingController nameCtrl,
    required List<TextEditingController> inningCtrls,
    required int? total,
    required Color textColor,
    required Color teamColor,
  }) {
    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: TextField(
            controller: nameCtrl,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              color: textColor,
            ),
            decoration: const InputDecoration(
              isDense: true,
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 6),
            ),
          ),
        ),
        for (int i = 0; i < 9; i++)
          TextField(
            controller: inningCtrls[i],
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
            decoration: const InputDecoration(
              isDense: true,
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 6),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(
            total != null ? '$total' : '',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: teamColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomToolbar(Color teamColor) {
    final designs = BaseballMemoType.values
        .where((t) => t != BaseballMemoType.none)
        .toList();
    final teamPaperVal = Color.lerp(
      Colors.white,
      teamColor,
      0.08,
    )!.toARGB32();
    final isTeamSelected = _accentColorValue == teamColor.toARGB32();

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 폰트 선택 바
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    const Text(
                      '폰트',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ...BaseballMemoFont.values.map((f) {
                      final sel = _font == f;
                      return GestureDetector(
                        onTap: () => setState(() => _font = f),
                        child: Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: sel
                                ? teamColor.withValues(alpha: 0.12)
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: sel ? teamColor : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Text(
                            f.label,
                            style: f.applyTo(
                              TextStyle(
                                fontSize: 11.5,
                                fontWeight: sel ? FontWeight.w900 : FontWeight.w700,
                                color: sel ? teamColor : const Color(0xFF334155),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // 디자인 & 컬러 바
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () async {
                        final picked = await showBaseballMemoTypePickerSheet(
                          context,
                          baseData: BaseballMemoData(
                            type: _type,
                            date: _dateCtrl.text,
                            stadium: _stadiumCtrl.text,
                            awayTeam: _awayNameCtrl.text,
                            homeTeam: _homeNameCtrl.text,
                            memoText: _memoCtrl.text,
                            paperColorValue: _paperColorValue,
                            accentColorValue: _accentColorValue,
                            teamAccentColorValue: _teamAccentColorValue,
                            teamLabel: _teamLabel,
                          ),
                          accentColor: teamColor,
                        );
                        if (picked != null && mounted) {
                          setState(() => _type = picked);
                        }
                      },
                      child: Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: teamColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: teamColor),
                        ),
                        child: Text(
                          '미리보기 선택',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: teamColor,
                          ),
                        ),
                      ),
                    ),
                    ...designs.map((d) {
                      final sel = _type == d;
                      return GestureDetector(
                        onTap: () => setState(() => _type = d),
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
                            d.label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: sel ? Colors.white : const Color(0xFF334155),
                            ),
                          ),
                        ),
                      );
                    }),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => setState(() {
                        _paperColorValue = teamPaperVal;
                        _accentColorValue = teamColor.toARGB32();
                      }),
                      child: Container(
                        width: 22,
                        height: 22,
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          color: teamColor,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isTeamSelected ? Colors.black87 : Colors.black12,
                            width: isTeamSelected ? 2.2 : 1,
                          ),
                        ),
                      ),
                    ),
                    ..._colorPresets.map((c) {
                      final sel =
                          !isTeamSelected && _accentColorValue == c.accent;
                      return GestureDetector(
                        onTap: () => setState(() {
                          _paperColorValue = c.paper;
                          _accentColorValue = c.accent;
                        }),
                        child: Container(
                          width: 22,
                          height: 22,
                          margin: const EdgeInsets.only(right: 6),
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
      ),
    );
  }
}
