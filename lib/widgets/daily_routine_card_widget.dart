import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/page/intution_record/baseball_memo_book_list_page.dart';
import 'package:lockerroom/page/quiz/quiz_loby_page.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/services/daily_routine_service.dart';
import 'package:provider/provider.dart';

/// 홈 화면 상단 '오늘의 ILU 1분 루틴' 카드
class DailyRoutineCardWidget extends StatefulWidget {
  final VoidCallback? onOpenFeed;

  const DailyRoutineCardWidget({super.key, this.onOpenFeed});

  @override
  State<DailyRoutineCardWidget> createState() => _DailyRoutineCardWidgetState();
}

class _DailyRoutineCardWidgetState extends State<DailyRoutineCardWidget> {
  final _service = DailyRoutineService.instance;

  @override
  void initState() {
    super.initState();
    _service.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    final teamColor =
        context.watch<TeamProvider>().selectedTeam?.color ?? BUTTON;

    return ListenableBuilder(
      listenable: _service,
      builder: (context, _) {
        final doneCount = _service.completedCount;
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: context.borderColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '✨ 오늘의 ILU 1분 루틴',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                  ),
                  Row(
                    children: [
                      if (_service.specialPassCount > 0)
                        Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'SPECIAL 프리패스 ${_service.specialPassCount}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFFB45309),
                            ),
                          ),
                        ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: teamColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$doneCount / 3 완료',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: teamColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _routineRow(
                title: '오늘의 야구 퀴즈 1판 풀기',
                sub: '월간 시즌 포인트 적립',
                done: _service.quizDone,
                teamColor: teamColor,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(settings: const RouteSettings(name: '퀴즈_로비'), builder: (_) => const QuizLobyPage()),
                ),
              ),
              const SizedBox(height: 8),
              _routineRow(
                title: '라운지 투표 · 좋아요 남기기',
                sub: '오늘의 떡밥 참여하기',
                done: _service.loungeDone,
                teamColor: teamColor,
                onTap: widget.onOpenFeed,
              ),
              const SizedBox(height: 8),
              _routineRow(
                title: '야구 다이어리 1장 남기기',
                sub: '3개 모두 완료 시 SPECIAL 프리패스 지급',
                done: _service.studioDone,
                teamColor: teamColor,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    settings: const RouteSettings(name: '야구메모북_목록'),
                    builder: (_) => const BaseballMemoBookListPage(),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _routineRow({
    required String title,
    required String sub,
    required bool done,
    required Color teamColor,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: done
              ? teamColor.withValues(alpha: 0.08)
              : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: done
                ? teamColor.withValues(alpha: 0.35)
                : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? teamColor : Colors.transparent,
                border: Border.all(
                  color: done ? teamColor : const Color(0xFFCBD5E1),
                  width: 2,
                ),
              ),
              child: done
                  ? const Icon(Icons.check, size: 13, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    sub,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              done ? '완료' : '하기 →',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: teamColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
