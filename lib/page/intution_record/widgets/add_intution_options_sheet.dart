import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/page/intution_record/baseball_four_cut_studio_page.dart';
import 'package:lockerroom/page/intution_record/four_cut_archive_page.dart';
import 'package:lockerroom/page/intution_record/baseball_memo_book_list_page.dart';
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
    backgroundColor: context.cardColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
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
                      builder: (_) => const IntutionRecordUploadPage(),
                    ),
                  );
                },
              ),

              const SizedBox(height: 8),

              // 옵션 3: 야구 떡메 만들기
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: sheetContext.isDarkMode
                        ? const Color(0xFF78350F).withValues(alpha: 0.35)
                        : const Color(0xFFFEFCE8),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.note_alt_outlined,
                    color: sheetContext.isDarkMode
                        ? const Color(0xFFFCD34D)
                        : BLACK,
                  ),
                ),
                title: Text(
                  '야구 다이어리',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: sheetContext.textPrimary,
                  ),
                ),
                subtitle: Text(
                  '다이아몬드 북 · 스코어보드 · 선발 라인업 · 직관 일기',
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
                      builder: (_) => const BaseballMemoBookListPage(),
                    ),
                  );
                },
              ),

              const SizedBox(height: 8),

              // 옵션 4: 야구 네컷 만들기
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: sheetContext.isDarkMode
                        ? const Color(0xFF581C87).withValues(alpha: 0.35)
                        : const Color(0xFFF3E8FF),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.photo_filter_outlined,
                    color: sheetContext.isDarkMode
                        ? const Color(0xFFD8B4FE)
                        : BLACK,
                  ),
                ),
                title: Text(
                  '야구 네컷 만들기',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: sheetContext.textPrimary,
                  ),
                ),
                subtitle: Text(
                  '구단 네컷 프레임 + 어록·푸드 스티커',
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
                      builder: (_) => const BaseballFourCutStudioPage(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: sheetContext.isDarkMode
                        ? const Color(0xFF065F46).withValues(alpha: 0.35)
                        : const Color(0xFFECFDF5),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.collections_bookmark_outlined,
                    color: sheetContext.isDarkMode
                        ? const Color(0xFF6EE7B7)
                        : const Color(0xFF047857),
                  ),
                ),
                title: Text(
                  '내 네컷 보관함',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: sheetContext.textPrimary,
                  ),
                ),
                subtitle: Text(
                  '저장한 야구 네컷 모아보기 · 다시 꾸미기',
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
                  FourCutArchivePage.openEntry(context);
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}
