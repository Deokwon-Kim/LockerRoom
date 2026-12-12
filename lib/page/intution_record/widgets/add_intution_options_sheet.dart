import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/page/intution_record/baseball_four_cut_studio_page.dart';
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

  showModalBottomSheet(
    context: context,
    backgroundColor: WHITE,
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
                  color: GRAYSCALE_LABEL_300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                '직관 기록 추가',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: BLACK,
                ),
              ),
              const SizedBox(height: 16),

              // 옵션 1: 스마트 티켓 스캔
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: teamColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.document_scanner_outlined,
                    color: teamColor,
                  ),
                ),
                title: const Text(
                  '스마트 티켓 스캔',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  '티켓 사진으로 날짜, 경기, 좌석, 가격 자동 입력',
                  style: TextStyle(fontSize: 12, color: GRAYSCALE_LABEL_600),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  color: GRAYSCALE_LABEL_400,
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
                  decoration: const BoxDecoration(
                    color: GRAYSCALE_LABEL_200,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.edit_note_outlined, color: BLACK),
                ),
                title: const Text(
                  '직접 입력하기',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  '경기 일정과 직관 내용을 직접 입력',
                  style: TextStyle(fontSize: 12, color: GRAYSCALE_LABEL_600),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  color: GRAYSCALE_LABEL_400,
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
                  decoration: const BoxDecoration(
                    color: Color(0xFFFEFCE8),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.note_alt_outlined, color: BLACK),
                ),
                title: const Text(
                  '야구 다이어리',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  '다이아몬드 북 · 스코어보드 · 선발 라인업 · 직관 일기',
                  style: TextStyle(fontSize: 12, color: GRAYSCALE_LABEL_600),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  color: GRAYSCALE_LABEL_400,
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
                  decoration: const BoxDecoration(
                    color: Color(0xFFF3E8FF),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.photo_filter_outlined, color: BLACK),
                ),
                title: const Text(
                  '야구 네컷 만들기',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  '구단 네컷 프레임 + 어록·푸드 스티커',
                  style: TextStyle(fontSize: 12, color: GRAYSCALE_LABEL_600),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  color: GRAYSCALE_LABEL_400,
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
            ],
          ),
        ),
      );
    },
  );
}
