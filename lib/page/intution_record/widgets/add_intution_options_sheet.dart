import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/page/intution_record/intution_record_upload_page.dart';
import 'package:lockerroom/page/intution_record/ticker_camera_scan_page.dart';
import 'package:lockerroom/provider/schdule_Provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/provider/ticket_scan_provider.dart';
import 'package:provider/provider.dart';

/// 직관 기록 추가 옵션 바텀시트 (스마트 티켓 스캔 / 직접 입력하기)
void showAddIntutionOptionsSheet(BuildContext context) {
  final teamColor = context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
  final readableTeam = context.readableColor(teamColor);

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.cardColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 상단 드래그 핸들
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: sheetContext.borderColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                '직관 기록 추가',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: sheetContext.textPrimary,
                ),
              ),
              const SizedBox(height: 16),

              // 옵션 1: 스마트 티켓 스캔
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: teamColor.withValues(
                      alpha: sheetContext.isDarkMode ? 0.24 : 0.1,
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.document_scanner_outlined,
                    color: readableTeam,
                  ),
                ),
                title: Text(
                  '스마트 티켓 스캔',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: sheetContext.textPrimary,
                  ),
                ),
                subtitle: Text(
                  '티켓 사진으로 날짜, 경기, 좌석, 가격 자동 입력',
                  style: TextStyle(
                    fontSize: 12,
                    color: sheetContext.textSecondary,
                  ),
                ),
                trailing: Icon(
                  Icons.chevron_right,
                  color: sheetContext.textMuted,
                ),
                onTap: () {
                  Navigator.pop(sheetContext);

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      settings: const RouteSettings(name: '티켓스캔_카메라'),
                      builder: (_) => ChangeNotifierProvider(
                        create: (ctx) => TicketScanProvider(
                          scheduleProvider: ctx.read<ScheduleProvider>(),
                        ),
                        child: const TickerCameraScanPage(),
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 8),

              // 옵션 2: 직접 입력하기
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: sheetContext.surfaceAltColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.edit_note_outlined,
                    color: sheetContext.textPrimary,
                  ),
                ),
                title: Text(
                  '직접 입력하기',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: sheetContext.textPrimary,
                  ),
                ),
                subtitle: Text(
                  '경기 일정과 직관 내용을 직접 입력',
                  style: TextStyle(
                    fontSize: 12,
                    color: sheetContext.textSecondary,
                  ),
                ),
                trailing: Icon(
                  Icons.chevron_right,
                  color: sheetContext.textMuted,
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      settings: const RouteSettings(name: '직관기록_등록'),
                      builder: (_) => const IntutionRecordUploadPage(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}
