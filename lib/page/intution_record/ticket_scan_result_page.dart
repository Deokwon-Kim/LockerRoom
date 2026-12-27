import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/provider/ticket_scan_provider.dart';
import 'package:lockerroom/widgets/ilu_date_picker_sheet.dart';
import 'package:provider/provider.dart';

class TicketScanResultPage extends StatelessWidget {
  const TicketScanResultPage({super.key});

  Future<void> _changePhoto(
    BuildContext context,
    TicketScanProvider provider,
  ) async {
    final picker = ImagePicker();
    final isDark = context.isDarkMode;
    final sheetBg = isDark ? const Color(0xFF162138) : Colors.white;
    final fg = isDark ? Colors.white : const Color(0xFF0D1526);
    final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final handleColor = isDark
        ? const Color(0xFF334155)
        : const Color(0xFFCBD5E1);

    final picked = await showModalBottomSheet<XFile?>(
      context: context,
      backgroundColor: sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: handleColor,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: Icon(Icons.camera_alt_outlined, color: fg),
                title: Text(
                  '카메라로 다시 촬영',
                  style: TextStyle(fontWeight: FontWeight.w700, color: fg),
                ),
                onTap: () async {
                  final file = await picker.pickImage(
                    source: ImageSource.camera,
                    imageQuality: 100,
                  );
                  if (ctx.mounted) Navigator.pop(ctx, file);
                },
              ),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: Icon(Icons.photo_library_outlined, color: fg),
                title: Text(
                  '갤러리에서 선택',
                  style: TextStyle(fontWeight: FontWeight.w700, color: fg),
                ),
                subtitle: Text(
                  '저장된 티켓 사진으로 다시 인식해요',
                  style: TextStyle(fontSize: 11.5, color: muted),
                ),
                onTap: () async {
                  final file = await picker.pickImage(
                    source: ImageSource.gallery,
                    imageQuality: 100,
                  );
                  if (ctx.mounted) Navigator.pop(ctx, file);
                },
              ),
            ],
          ),
        ),
      ),
    );

    if (picked != null) {
      provider.updateTicketImage(File(picked.path));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TicketScanProvider>();
    final teamProvider = context.read<TeamProvider>();
    final teamColor = teamProvider.selectedTeam?.color ?? BUTTON;
    final game = provider.selectedMatchedGame;

    final isDark = context.isDarkMode;
    final bgColor = isDark ? const Color(0xFF0D1526) : const Color(0xFFF4F6FA);
    final cardBg = isDark ? const Color(0xFF162138) : Colors.white;
    final fieldBg = isDark ? const Color(0xFF0D1526) : const Color(0xFFF4F6FA);
    final ruleColor = isDark
        ? const Color(0xFF24324F)
        : const Color(0xFFE2E8F0);
    final dashColor = isDark
        ? const Color(0xFF334155)
        : const Color(0xFFCBD5E1);
    final fg = isDark ? Colors.white : const Color(0xFF0D1526);
    final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final okBg = isDark
        ? const Color(0xFF22C55E).withValues(alpha: 0.16)
        : const Color(0xFFEEF7F1);
    final okFg = isDark ? const Color(0xFF86EFAC) : const Color(0xFF1F7A4C);
    final bottomInset = MediaQuery.of(context).padding.bottom;

    final awayTeamModel = game != null
        ? teamProvider.findTeamByName(game.awayTeam)
        : null;
    final homeTeamModel = game != null
        ? teamProvider.findTeamByName(game.homeTeam)
        : null;

    final dateStr = provider.selectedDate != null
        ? DateFormat('yyyy년 M월 d일 (E)', 'ko_KR').format(provider.selectedDate!)
        : '날짜 미인식';
    final timeStr = provider.selectedTime != null
        ? ' · ${provider.selectedTime}'
        : '';

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text(
          '티켓 편집',
          style: TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.3,
            color: fg,
          ),
        ),
        backgroundColor: bgColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: fg, size: 19),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: InkWell(
                onTap: () => _changePhoto(context, provider),
                borderRadius: BorderRadius.circular(99),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: ruleColor),
                  ),
                  child: Text(
                    '다시 스캔',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: muted,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 일체형 MATCH TICKET 스텁 카드 (그라데이션 제거 · 절취선 노치)
              Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: ruleColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 상단 4px 솔리드 응원팀 컬러 바
                    Container(height: 4, color: teamColor),

                    // 헤더: MATCH TICKET + 매칭 완료 배지
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'MATCH TICKET',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                              color: muted,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: okBg,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_rounded,
                                  color: okFg,
                                  size: 13,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  game != null ? '티켓 정보 매칭 완료' : '직접 확인 필요',
                                  style: TextStyle(
                                    color: okFg,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // 매치업 영역
                    if (game != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
                        child: Row(
                          children: [
                            Expanded(
                              child: _TeamColumn(
                                logoAsset:
                                    awayTeamModel?.calenderLogo ??
                                    context.appLogoAsset,
                                name: game.awayTeam,
                                role: '원정',
                                ruleColor: ruleColor,
                                fg: fg,
                                muted: muted,
                              ),
                            ),
                            Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: fieldBg,
                                    borderRadius: BorderRadius.circular(99),
                                    border: Border.all(color: ruleColor),
                                  ),
                                  child: Text(
                                    'VS',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                      color: muted,
                                      letterSpacing: 1.0,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  game.stadium,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: fg,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${game.season} KBO',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: muted,
                                  ),
                                ),
                              ],
                            ),
                            Expanded(
                              child: _TeamColumn(
                                logoAsset:
                                    homeTeamModel?.calenderLogo ??
                                    context.appLogoAsset,
                                name: game.homeTeam,
                                role: '홈',
                                ruleColor: ruleColor,
                                fg: fg,
                                muted: muted,
                              ),
                            ),
                          ],
                        ),
                      ),

                    // 절취선 노치 디바이더 (좌/우 반원 + 연한 점선)
                    _PerforatedDivider(
                      notchColor: bgColor,
                      borderColor: ruleColor,
                      dashColor: dashColor,
                    ),

                    // 편집 필드 영역
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 복수 매칭 경기 선택
                          if (provider.matchedGames.length > 1) ...[
                            Text(
                              '일치하는 경기 선택',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: muted,
                              ),
                            ),
                            const SizedBox(height: 6),
                            ...provider.matchedGames.map((g) {
                              final isSelected = game?.gameId == g.gameId;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 7),
                                child: InkWell(
                                  onTap: () => provider.selectGame(g),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 13,
                                      vertical: 11,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? teamColor.withValues(alpha: 0.08)
                                          : fieldBg,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: isSelected
                                            ? teamColor
                                            : ruleColor,
                                        width: isSelected ? 1.2 : 1.0,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '${g.awayTeam} vs ${g.homeTeam} (${g.stadium}) · ${DateFormat('HH:mm').format(g.dateTimeKst)}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: isSelected
                                                  ? FontWeight.w800
                                                  : FontWeight.w600,
                                              color: isSelected
                                                  ? (isDark
                                                        ? Colors.white
                                                        : teamColor)
                                                  : fg,
                                            ),
                                          ),
                                        ),
                                        if (isSelected)
                                          Icon(
                                            Icons.check_circle_rounded,
                                            color: isDark
                                                ? Colors.white
                                                : teamColor,
                                            size: 17,
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }),
                            const SizedBox(height: 10),
                          ],

                          // 경기 일시
                          _FieldHeader(
                            label: '경기 일시',
                            hint: '변경 가능',
                            muted: muted,
                          ),
                          const SizedBox(height: 5),
                          InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () async {
                              final picked = await showIluDatePickerSheet(
                                context: context,
                                initialDate:
                                    provider.selectedDate ?? DateTime.now(),
                                firstDate: DateTime(2010),
                                lastDate: DateTime(2030),
                              );
                              if (picked != null) {
                                await provider.updateDate(picked);
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 13,
                              ),
                              decoration: BoxDecoration(
                                color: fieldBg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: ruleColor),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '$dateStr$timeStr',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                        color: fg,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    Icons.calendar_today_outlined,
                                    size: 16,
                                    color: muted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 13),

                          // 좌석 정보
                          _FieldHeader(
                            label: '좌석 정보',
                            hint: '오타가 있으면 눌러서 수정',
                            muted: muted,
                          ),
                          const SizedBox(height: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: fieldBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: ruleColor),
                            ),
                            child: TextField(
                              controller: provider.seatController,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) =>
                                  FocusScope.of(context).unfocus(),
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: fg,
                              ),
                              decoration: InputDecoration(
                                hintText: '예: 1루 오렌지석 205블록 12열',
                                hintStyle: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: muted,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                          ),
                          const SizedBox(height: 13),

                          // 티켓 금액 (천단위 콤마 자동 표시)
                          _FieldHeader(
                            label: '티켓 금액',
                            muted: muted,
                          ),
                          const SizedBox(height: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: fieldBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: ruleColor),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: provider.priceController,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      _ThousandsSeparatorFormatter(),
                                    ],
                                    textInputAction: TextInputAction.done,
                                    onSubmitted: (_) =>
                                        FocusScope.of(context).unfocus(),
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: fg,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                    decoration: InputDecoration(
                                      hintText: '예: 18,000',
                                      hintStyle: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: muted,
                                      ),
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '원',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // 스텁 하단 푸터
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        border: Border(top: BorderSide(color: ruleColor)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'ilu TICKET ARCHIVE',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                              color: muted,
                            ),
                          ),
                          Text(
                            game != null ? '${game.season} KBO' : 'TICKET',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                '인식된 정보를 탭해서 자유롭게 수정할 수 있어요',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: muted,
                ),
              ),
            ],
          ),
        ),
      ),
      // 하단 고정 CTA 바
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: bgColor,
          border: Border(top: BorderSide(color: ruleColor)),
        ),
        padding: EdgeInsets.fromLTRB(18, 12, 18, bottomInset + 14),
        child: SizedBox(
          height: 52,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: teamColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              elevation: 0,
            ),
            onPressed: () {
              FocusScope.of(context).unfocus();
              // 콤마를 제거한 순수 숫자 문자열로 정규화 후 기존 로직 실행
              final rawDigits = provider.priceController.text.replaceAll(
                RegExp(r'[^0-9]'),
                '',
              );
              if (provider.priceController.text != rawDigits) {
                provider.priceController.text = rawDigits;
              }
              provider.applyToRecord(context);
            },
            child: const Text(
              '직관 기록에 적용하기',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TeamColumn extends StatelessWidget {
  final String logoAsset;
  final String name;
  final String role;
  final Color ruleColor;
  final Color fg;
  final Color muted;

  const _TeamColumn({
    required this.logoAsset,
    required this.name,
    required this.role,
    required this.ruleColor,
    required this.fg,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 62,
          height: 62,
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: ruleColor, width: 1.5),
          ),
          child: Image.asset(logoAsset, fit: BoxFit.contain),
        ),
        const SizedBox(height: 8),
        Text(
          name,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: fg,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          role,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: muted,
          ),
        ),
      ],
    );
  }
}

class _FieldHeader extends StatelessWidget {
  final String label;
  final String? hint;
  final Color muted;

  const _FieldHeader({
    required this.label,
    this.hint,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            color: muted,
          ),
        ),
        if (hint != null)
          Text(
            hint!,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: muted.withValues(alpha: 0.8),
            ),
          ),
      ],
    );
  }
}

class _PerforatedDivider extends StatelessWidget {
  final Color notchColor;
  final Color borderColor;
  final Color dashColor;

  const _PerforatedDivider({
    required this.notchColor,
    required this.borderColor,
    required this.dashColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 22,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: CustomPaint(
              size: const Size(double.infinity, 1.5),
              painter: _DashedLinePainter(color: dashColor),
            ),
          ),
          Positioned(
            left: -11,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: notchColor,
                shape: BoxShape.circle,
                border: Border.all(color: borderColor),
              ),
            ),
          ),
          Positioned(
            right: -11,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: notchColor,
                shape: BoxShape.circle,
                border: Border.all(color: borderColor),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  final Color color;

  const _DashedLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    const dashWidth = 6.0;
    const dashSpace = 5.0;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset((x + dashWidth).clamp(0, size.width), size.height / 2),
        paint,
      );
      x += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _ThousandsSeparatorFormatter extends TextInputFormatter {
  final NumberFormat _fmt = NumberFormat('#,###');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(text: '');
    }
    final parsed = int.tryParse(digits);
    if (parsed == null) return oldValue;
    final formatted = _fmt.format(parsed);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
