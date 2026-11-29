import 'dart:io';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/attendance_model.dart';
import 'package:lockerroom/model/ticket_book_model.dart';
import 'package:lockerroom/model/ticket_book_theme_config.dart';
import 'package:lockerroom/page/intution_record/intution_record_detail_page.dart';
import 'package:lockerroom/page/intution_record/intution_record_upload_page.dart';
import 'package:lockerroom/page/intution_record/ticket_book_camera_page.dart';
import 'package:lockerroom/page/intution_record/ticket_book_customize_page.dart';
import 'package:lockerroom/page/intution_record/widgets/ticket_book_stage_background.dart';
import 'package:lockerroom/provider/intution_record_list_provider.dart';
import 'package:lockerroom/provider/schdule_Provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/provider/ticket_book_provider.dart';
import 'package:lockerroom/provider/ticket_scan_provider.dart';
import 'package:lockerroom/widgets/ilu_share_card.dart';
import 'package:provider/provider.dart';
import 'package:toastification/toastification.dart';

class TicketBookPage extends StatefulWidget {
  const TicketBookPage({super.key});

  @override
  State<TicketBookPage> createState() => _TicketBookPageState();
}

class _TicketBookPageState extends State<TicketBookPage>
    with TickerProviderStateMixin {
  late final AnimationController _coverController;
  late final AnimationController _flipController;

  bool _isBookOpen = false;
  int _spreadIdx = 0;
  bool _isFlippingForward = true;
  bool _isFlipping = false;

  TicketBookModel? _flipFrontTicket;
  TicketBookModel? _flipBackTicket;
  int _flipFrontNum = 1;
  int _flipBackNum = 2;

  @override
  void initState() {
    super.initState();
    _coverController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    );
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 580),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<TicketBookProvider>().subscribe();
      final recordListProvider = context.read<IntutionRecordListProvider>();
      if (recordListProvider.records.isEmpty) {
        recordListProvider.subscribe(autoSetYear: false);
      }
    });
  }

  @override
  void dispose() {
    _coverController.dispose();
    _flipController.dispose();
    super.dispose();
  }

  int _totalSpreads(int ticketCount) {
    // 티켓 + 마지막 빈 스캔 슬롯 1개 포함
    final totalSlots = ticketCount + 1;
    return math.max(1, (totalSlots / 2).ceil());
  }

  void _openBook() {
    if (_isBookOpen || _isFlipping) return;
    setState(() => _isBookOpen = true);
    _coverController.forward();
  }

  void _closeBook() {
    if (!_isBookOpen || _isFlipping) return;
    _coverController.reverse().then((_) {
      if (mounted) {
        setState(() {
          _isBookOpen = false;
          _spreadIdx = 0;
        });
      }
    });
  }

  void _turnNext(List<TicketBookModel> tickets) {
    if (!_isBookOpen) {
      _openBook();
      return;
    }
    final maxSpread = _totalSpreads(tickets.length) - 1;
    if (_isFlipping || _spreadIdx >= maxSpread) return;

    final currentRightIdx = _spreadIdx * 2 + 1;
    final nextLeftIdx = (_spreadIdx + 1) * 2;

    setState(() {
      _isFlipping = true;
      _isFlippingForward = true;
      _flipFrontTicket = currentRightIdx < tickets.length
          ? tickets[currentRightIdx]
          : null;
      _flipBackTicket = nextLeftIdx < tickets.length
          ? tickets[nextLeftIdx]
          : null;
      _flipFrontNum = currentRightIdx + 1;
      _flipBackNum = nextLeftIdx + 1;
    });

    _flipController.forward(from: 0.0).then((_) {
      if (!mounted) return;
      setState(() {
        _spreadIdx += 1;
        _isFlipping = false;
      });
    });
  }

  void _turnPrev(List<TicketBookModel> tickets) {
    if (!_isBookOpen || _isFlipping) return;
    if (_spreadIdx == 0) {
      _closeBook();
      return;
    }

    final prevRightIdx = (_spreadIdx - 1) * 2 + 1;
    final currentLeftIdx = _spreadIdx * 2;

    setState(() {
      _isFlipping = true;
      _isFlippingForward = false;
      _flipFrontTicket = prevRightIdx < tickets.length
          ? tickets[prevRightIdx]
          : null;
      _flipBackTicket = currentLeftIdx < tickets.length
          ? tickets[currentLeftIdx]
          : null;
      _flipFrontNum = prevRightIdx + 1;
      _flipBackNum = currentLeftIdx + 1;
    });

    _flipController.reverse(from: 1.0).then((_) {
      if (!mounted) return;
      setState(() {
        _spreadIdx -= 1;
        _isFlipping = false;
      });
    });
  }

  Map<String, dynamic>? _findMatchingRecord(
    TicketBookModel ticket,
    List<Map<String, dynamic>> records,
  ) {
    if (ticket.gameId != null && ticket.gameId!.isNotEmpty) {
      for (final rec in records) {
        if (rec['gameId']?.toString() == ticket.gameId) return rec;
      }
    }
    if (ticket.date.isNotEmpty) {
      for (final rec in records) {
        if (rec['date']?.toString() == ticket.date) return rec;
      }
    }
    return null;
  }

  String _resolveResultTag(
    TicketBookModel? ticket,
    List<Map<String, dynamic>> records,
  ) {
    if (ticket == null) return '';
    if (ticket.result != null && ticket.result!.isNotEmpty) {
      return ticket.result!;
    }
    final rec = _findMatchingRecord(ticket, records);
    if (rec != null) {
      final myScore = int.tryParse('${rec['myScore']}') ?? 0;
      final oppScore = int.tryParse('${rec['opponentScore']}') ?? 0;
      if (myScore > oppScore) return 'WIN';
      if (myScore < oppScore) return 'LOSE';
      return 'DRAW';
    }
    return '';
  }

  Future<void> _startTicketScanFlow() async {
    final scheduleProvider = context.read<ScheduleProvider>();
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider(
          create: (_) => TicketScanProvider(scheduleProvider: scheduleProvider),
          child: const TicketBookCameraPage(),
        ),
      ),
    );

    if (!mounted || result == null) return;
    final imageFile = result['imageFile'] as File?;
    if (imageFile == null) return;

    await _showSaveTicketSheet(
      imageFile: imageFile,
      initialDate:
          result['date'] as String? ??
          DateFormat('yyyy.MM.dd').format(DateTime.now()),
      initialStadium: result['stadium'] as String? ?? '',
      initialHomeTeam: result['homeTeam'] as String? ?? '',
      initialAwayTeam: result['awayTeam'] as String? ?? '',
      initialSeat: result['seat'] as String? ?? '',
      initialGameId: result['gameId'] as String?,
    );
  }

  Future<void> _showSaveTicketSheet({
    required File imageFile,
    required String initialDate,
    required String initialStadium,
    required String initialHomeTeam,
    required String initialAwayTeam,
    required String initialSeat,
    String? initialGameId,
  }) async {
    final dateCtrl = TextEditingController(text: initialDate);
    final stadiumCtrl = TextEditingController(text: initialStadium);
    final seatCtrl = TextEditingController(text: initialSeat);
    final memoCtrl = TextEditingController();
    final teamColor =
        context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        bool isSaving = false;
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.viewInsetsOf(ctx).bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade400,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      '티켓북에 보관하기',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.file(
                        imageFile,
                        height: 180,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: dateCtrl,
                      decoration: const InputDecoration(
                        labelText: '경기 날짜 (yyyy.MM.dd)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: stadiumCtrl,
                            decoration: const InputDecoration(
                              labelText: '구장',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: seatCtrl,
                            decoration: const InputDecoration(
                              labelText: '좌석',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: memoCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: '메모 (선택)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: teamColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: isSaving
                          ? null
                          : () async {
                              setModalState(() => isSaving = true);
                              final ok = await context
                                  .read<TicketBookProvider>()
                                  .addTicket(
                                    imageFile: imageFile,
                                    date: dateCtrl.text.trim(),
                                    stadium: stadiumCtrl.text.trim(),
                                    homeTeam: initialHomeTeam,
                                    awayTeam: initialAwayTeam,
                                    seat: seatCtrl.text.trim(),
                                    memo: memoCtrl.text.trim(),
                                    gameId: initialGameId,
                                  );
                              if (ctx.mounted) {
                                Navigator.pop(ctx, ok);
                              }
                            },
                      child: isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              '티켓북 포켓에 넣기',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    dateCtrl.dispose();
    stadiumCtrl.dispose();
    seatCtrl.dispose();
    memoCtrl.dispose();

    if (saved == true && mounted) {
      toastification.show(
        context: context,
        type: ToastificationType.success,
        title: const Text('티켓북에 티켓이 보관되었습니다!'),
        autoCloseDuration: const Duration(seconds: 2),
      );
      if (!_isBookOpen) _openBook();
    }
  }

  void _openTicketDetail(
    TicketBookModel ticket,
    List<Map<String, dynamic>> records,
  ) {
    final matchedRecord = _findMatchingRecord(ticket, records);
    final teamColor =
        context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.88,
          minChildSize: 0.6,
          maxChildSize: 0.96,
          expand: false,
          builder: (ctx, scrollCtrl) {
            return SingleChildScrollView(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${ticket.date} · ${ticket.stadium.isNotEmpty ? ticket.stadium : ticket.matchLabel}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        tooltip: '티켓 인증 카드 공유',
                        icon: Icon(
                          Icons.ios_share_rounded,
                          color: teamColor,
                        ),
                        onPressed: () => _shareSingleTicket(
                          ticket: ticket,
                          matchedRecord: matchedRecord,
                          teamColor: teamColor,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.redAccent,
                        ),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: ctx,
                            builder: (dCtx) => AlertDialog(
                              title: const Text('티켓 삭제'),
                              content: const Text('이 실물 티켓을 티켓북에서 삭제할까요?'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(dCtx, false),
                                  child: const Text('취소'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(dCtx, true),
                                  child: const Text(
                                    '삭제',
                                    style: TextStyle(color: Colors.red),
                                  ),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true && mounted) {
                            await context
                                .read<TicketBookProvider>()
                                .deleteTicket(ticket);
                            if (ctx.mounted) Navigator.pop(ctx);
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 360,
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.04),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.grey.withOpacity(0.22)),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: InteractiveViewer(
                        minScale: 1.0,
                        maxScale: 4.0,
                        child: CachedNetworkImage(
                          imageUrl: ticket.imageUrl,
                          fit: BoxFit.contain,
                          placeholder: (_, __) =>
                              const Center(child: CircularProgressIndicator()),
                          errorWidget: (_, __, ___) => const Center(
                            child: Icon(Icons.broken_image_outlined, size: 42),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Center(
                    child: Text(
                      '🔍 두 손가락으로 확대/축소해 실물 티켓을 감상하세요',
                      style: TextStyle(fontSize: 11.5, color: Colors.grey),
                    ),
                  ),
                  if (ticket.seat.isNotEmpty ||
                      (ticket.memo?.isNotEmpty ?? false)) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: teamColor.withOpacity(0.07),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (ticket.seat.isNotEmpty)
                            Text(
                              '좌석: ${ticket.seat}',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: teamColor,
                                fontSize: 13,
                              ),
                            ),
                          if (ticket.memo?.isNotEmpty ?? false) ...[
                            const SizedBox(height: 4),
                            Text(
                              ticket.memo!,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  _LinkedAttendanceCard(
                    ticket: ticket,
                    matchedRecord: matchedRecord,
                    teamColor: teamColor,
                    onOpenRecord: (model) {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => IntutionRecordDetailPage(
                            gameId: model.gameId,
                            attendanceModel: model,
                          ),
                        ),
                      );
                    },
                    onCreateRecord: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const IntutionRecordUploadPage(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _shareSingleTicket({
    required TicketBookModel ticket,
    required Map<String, dynamic>? matchedRecord,
    required Color teamColor,
  }) async {
    final myScore = matchedRecord != null
        ? int.tryParse('${matchedRecord['myScore']}') ?? 0
        : 0;
    final oppScore = matchedRecord != null
        ? int.tryParse('${matchedRecord['opponentScore']}') ?? 0
        : 0;
    final resultTag = matchedRecord != null
        ? (myScore > oppScore ? 'WIN' : (myScore < oppScore ? 'LOSE' : 'DRAW'))
        : (ticket.result ?? '');

    await showIluWatermarkShareSheet(
      context: context,
      watermarkSubtitle:
          '${ticket.date} ${ticket.stadium.isNotEmpty ? ticket.stadium : ''} · ILU',
      shareText:
          '🎫 ${ticket.date} ${ticket.stadium.isNotEmpty ? ticket.stadium : ticket.matchLabel} 직관 티켓 #ILU',
      shareContent: Container(
        color: Colors.white,
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 280,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.blueGrey.withValues(alpha: 0.25)),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: CachedNetworkImage(
                  imageUrl: ticket.imageUrl,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${ticket.date} · ${ticket.stadium.isNotEmpty ? ticket.stadium : ticket.matchLabel}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: Color(0xFF0F172A),
              ),
            ),
            if (ticket.seat.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                ticket.seat,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
            if (matchedRecord != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: teamColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${matchedRecord['myTeam'] ?? ''} $myScore : $oppScore ${matchedRecord['oppTeam'] ?? ''}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        color: teamColor,
                      ),
                    ),
                    if (resultTag.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: resultTag == 'WIN'
                              ? const Color(0xFF10B981)
                              : (resultTag == 'LOSE'
                                  ? const Color(0xFFEF4444)
                                  : Colors.grey),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          resultTag,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _shareTicketBookOverview({
    required List<TicketBookModel> tickets,
    required List<Map<String, dynamic>> records,
    required TicketBookThemeConfig themeConfig,
    required Color teamColor,
    required Color coverColor,
    required String? logoPath,
    required String teamName,
    required int stadiumCount,
    required String winRateLabel,
  }) async {
    final leftIdx = _spreadIdx * 2;
    final rightIdx = _spreadIdx * 2 + 1;
    final leftTicket = leftIdx < tickets.length ? tickets[leftIdx] : null;
    final rightTicket = rightIdx < tickets.length ? tickets[rightIdx] : null;

    await showIluWatermarkShareSheet(
      context: context,
      watermarkSubtitle: '1루부터 홈까지 · ILU 직관 티켓북',
      shareText: '📖 나의 $teamName 직관 티켓북 (${tickets.length}장 수집) #ILU',
      shareContent: SizedBox(
        height: 360,
        child: TicketBookStageBackground(
          config: themeConfig,
          teamColor: teamColor,
          logoPath: logoPath,
          child: Column(
            children: [
              if (themeConfig.showSummaryBar)
                TicketBookSummaryBar(
                  ticketCount: tickets.length,
                  stadiumCount: stadiumCount,
                  winRateLabel: winRateLabel,
                  teamColor: teamColor,
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
                  child: !_isBookOpen
                      ? Center(
                          child: SizedBox(
                            width: 170,
                            child: _ClosedBinderCover(
                              teamColor: coverColor,
                              logoPath: logoPath,
                              teamName: teamName,
                              ticketCount: tickets.length,
                            ),
                          ),
                        )
                      : Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE5EAF2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _PageLeaf(
                                  ticket: leftTicket,
                                  pageNum: leftIdx + 1,
                                  resultTag:
                                      _resolveResultTag(leftTicket, records),
                                  teamColor: teamColor,
                                  isLeft: true,
                                  showTapHint: false,
                                ),
                              ),
                              const _BinderSpine(),
                              Expanded(
                                child: _PageLeaf(
                                  ticket: rightTicket,
                                  pageNum: rightIdx + 1,
                                  resultTag:
                                      _resolveResultTag(rightTicket, records),
                                  teamColor: teamColor,
                                  isLeft: false,
                                  showTapHint: false,
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ticketProvider = context.watch<TicketBookProvider>();
    final recordListProvider = context.watch<IntutionRecordListProvider>();
    final teamProvider = context.watch<TeamProvider>();

    final tickets = ticketProvider.tickets;
    final records = recordListProvider.records;
    final themeConfig = ticketProvider.themeConfig;
    final selectedTeam = teamProvider.selectedTeam;
    final teamColor = selectedTeam?.color ?? const Color(0xFF074CA1);
    final coverColor = themeConfig.resolveCoverColor(teamColor);
    final totalSpreads = _totalSpreads(tickets.length);

    final stadiumCount = tickets
        .map((t) => t.stadium.trim())
        .where((s) => s.isNotEmpty)
        .toSet()
        .length;
    int winCount = 0;
    int decidedCount = 0;
    for (final t in tickets) {
      final tag = _resolveResultTag(t, records);
      if (tag == 'WIN' || tag == 'LOSE' || tag == 'DRAW') {
        decidedCount++;
        if (tag == 'WIN') winCount++;
      }
    }
    final winRateLabel = decidedCount == 0
        ? '-'
        : '${((winCount / decidedCount) * 100).round()}%';

    if (_spreadIdx >= totalSpreads) {
      _spreadIdx = totalSpreads - 1;
    }

    final leftIdx = _spreadIdx * 2;
    final rightIdx = _spreadIdx * 2 + 1;
    final leftTicket = leftIdx < tickets.length ? tickets[leftIdx] : null;
    final rightTicket = rightIdx < tickets.length ? tickets[rightIdx] : null;

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: context.bgColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        title: Text(
          '직관 티켓북',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: context.textPrimary,
          ),
        ),
        actions: [
          IconButton(
            tooltip: '티켓북 공유',
            onPressed: () => _shareTicketBookOverview(
              tickets: tickets,
              records: records,
              themeConfig: themeConfig,
              teamColor: teamColor,
              coverColor: coverColor,
              logoPath: selectedTeam?.logoPath,
              teamName: selectedTeam?.symplename ?? 'ILU',
              stadiumCount: stadiumCount,
              winRateLabel: winRateLabel,
            ),
            icon: Icon(
              Icons.ios_share_rounded,
              size: 21,
              color: context.textPrimary,
            ),
          ),
          IconButton(
            tooltip: '티켓북 꾸미기',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TicketBookCustomizePage(
                    ticketCount: tickets.length,
                    stadiumCount: stadiumCount,
                    winRateLabel: winRateLabel,
                  ),
                ),
              );
            },
            icon: Icon(
              Icons.palette_outlined,
              size: 22,
              color: context.textPrimary,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: TextButton.icon(
              onPressed: _startTicketScanFlow,
              style: TextButton.styleFrom(
                backgroundColor: teamColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              icon: const Icon(Icons.add_a_photo_outlined, size: 15),
              label: const Text(
                '티켓 스캔',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
      body: ticketProvider.isLoading
          ? Center(child: CircularProgressIndicator(color: teamColor))
          : TicketBookStageBackground(
              config: themeConfig,
              teamColor: teamColor,
              logoPath: selectedTeam?.logoPath,
              child: Column(
                children: [
                  if (themeConfig.showSummaryBar)
                    TicketBookSummaryBar(
                      ticketCount: tickets.length,
                      stadiumCount: stadiumCount,
                      winRateLabel: winRateLabel,
                      teamColor: teamColor,
                    )
                  else
                    const SizedBox(height: 12),
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: AspectRatio(
                        aspectRatio: 1.08,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final bookWidth = constraints.maxWidth;
                            final bookHeight = constraints.maxHeight;
                            return AnimatedBuilder(
                              animation: _coverController,
                              builder: (context, _) {
                                final coverT = Curves.easeInOutCubic.transform(
                                  _coverController.value,
                                );
                                final shiftX = -bookWidth * 0.25 * (1 - coverT);

                                return Transform.translate(
                                  offset: Offset(shiftX, 0),
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      // 펼쳐진 2페이지 스프레드
                                      Opacity(
                                        opacity: coverT.clamp(0.0, 1.0),
                                        child: Transform.scale(
                                          scale: 0.96 + 0.04 * coverT,
                                          child: GestureDetector(
                                            onHorizontalDragEnd: (details) {
                                              final vx =
                                                  details.primaryVelocity ?? 0;
                                              if (vx < -250) {
                                                _turnNext(tickets);
                                              } else if (vx > 250) {
                                                _turnPrev(tickets);
                                              }
                                            },
                                            child: _buildSpread(
                                              bookWidth: bookWidth,
                                              bookHeight: bookHeight,
                                              tickets: tickets,
                                              records: records,
                                              teamColor: teamColor,
                                              leftTicket: leftTicket,
                                              rightTicket: rightTicket,
                                              leftNum: leftIdx + 1,
                                              rightNum: rightIdx + 1,
                                              totalSpreads: totalSpreads,
                                            ),
                                          ),
                                        ),
                                      ),

                                      // 닫힌 바인더 표지 (3D 회전 오프닝)
                                      if (coverT < 0.98)
                                        Positioned(
                                          top: 0,
                                          bottom: 0,
                                          right: 0,
                                          width: bookWidth * 0.5,
                                          child: IgnorePointer(
                                            ignoring: _isBookOpen,
                                            child: Opacity(
                                              opacity: (1 - coverT * 1.1).clamp(
                                                0.0,
                                                1.0,
                                              ),
                                              child: Transform(
                                                alignment: Alignment.centerLeft,
                                                transform: Matrix4.identity()
                                                  ..setEntry(3, 2, 0.0012)
                                                  ..rotateY(
                                                    -math.pi * 0.96 * coverT,
                                                  ),
                                                child: GestureDetector(
                                                  onTap: _openBook,
                                                  child: _ClosedBinderCover(
                                                    teamColor: coverColor,
                                                    logoPath:
                                                        selectedTeam?.logoPath,
                                                    teamName:
                                                        selectedTeam
                                                            ?.symplename ??
                                                        'ILU',
                                                    ticketCount: tickets.length,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),

                // 하단 안내 및 펼침 표시
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 280),
                  opacity: _isBookOpen ? 1 : 0,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 24, top: 8),
                    child: Column(
                      children: [
                        Text(
                          '${_spreadIdx + 1} / $totalSpreads 펼침',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: context.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: teamColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            _spreadIdx == 0
                                ? '👆 오른쪽 페이지 탭: 다음 · 왼쪽 페이지 탭: 표지 덮기'
                                : '👆 좌·우 페이지를 탭해 책장을 넘겨보세요',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: teamColor,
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
    );
  }

  Widget _buildSpread({
    required double bookWidth,
    required double bookHeight,
    required List<TicketBookModel> tickets,
    required List<Map<String, dynamic>> records,
    required Color teamColor,
    required TicketBookModel? leftTicket,
    required TicketBookModel? rightTicket,
    required int leftNum,
    required int rightNum,
    required int totalSpreads,
  }) {
    final isLastSpread = _spreadIdx >= totalSpreads - 1;
    final displayedLeft = _isFlipping && !_isFlippingForward
        ? ((_spreadIdx - 1) * 2 < tickets.length
              ? tickets[(_spreadIdx - 1) * 2]
              : null)
        : leftTicket;
    final displayedLeftNum = _isFlipping && !_isFlippingForward
        ? (_spreadIdx - 1) * 2 + 1
        : leftNum;

    final displayedRight = _isFlipping && _isFlippingForward
        ? ((_spreadIdx + 1) * 2 + 1 < tickets.length
              ? tickets[(_spreadIdx + 1) * 2 + 1]
              : null)
        : rightTicket;
    final displayedRightNum = _isFlipping && _isFlippingForward
        ? (_spreadIdx + 1) * 2 + 2
        : rightNum;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF1E293B)
            : const Color(0xFFE5EAF2),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.16),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Row(
            children: [
              Expanded(
                child: _PageLeaf(
                  ticket: displayedLeft,
                  pageNum: displayedLeftNum,
                  resultTag: _resolveResultTag(displayedLeft, records),
                  teamColor: teamColor,
                  tapHint: _spreadIdx == 0 ? '‹ 표지 덮기' : '‹ 이전 페이지',
                  isLeft: true,
                  showTapHint: !_isFlipping,
                  onPageTap: () => _turnPrev(tickets),
                  onTicketTap: displayedLeft != null
                      ? () => _openTicketDetail(displayedLeft, records)
                      : _startTicketScanFlow,
                ),
              ),
              const _BinderSpine(),
              Expanded(
                child: _PageLeaf(
                  ticket: displayedRight,
                  pageNum: displayedRightNum,
                  resultTag: _resolveResultTag(displayedRight, records),
                  teamColor: teamColor,
                  tapHint: !isLastSpread ? '탭해서 다음 ›' : null,
                  isLeft: false,
                  showTapHint: !_isFlipping && !isLastSpread,
                  onPageTap: !isLastSpread ? () => _turnNext(tickets) : null,
                  onTicketTap: displayedRight != null
                      ? () => _openTicketDetail(displayedRight, records)
                      : _startTicketScanFlow,
                ),
              ),
            ],
          ),

          // 3D 페이지 넘김 오버레이
          if (_isFlipping)
            AnimatedBuilder(
              animation: _flipController,
              builder: (context, _) {
                final t = Curves.easeInOutCubic.transform(
                  _flipController.value,
                );
                final angle = -math.pi * t;
                final showBack = t > 0.5;
                final leafWidth = (bookWidth - 16 - 14) / 2;

                return Positioned(
                  top: 0,
                  bottom: 0,
                  right: 0,
                  width: leafWidth,
                  child: IgnorePointer(
                    child: Transform(
                      alignment: Alignment.centerLeft,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0014)
                        ..rotateY(angle),
                      child: showBack
                          ? Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.identity()..rotateY(math.pi),
                              child: _PageLeaf(
                                ticket: _flipBackTicket,
                                pageNum: _flipBackNum,
                                resultTag: _resolveResultTag(
                                  _flipBackTicket,
                                  records,
                                ),
                                teamColor: teamColor,
                                isLeft: true,
                                showTapHint: false,
                              ),
                            )
                          : _PageLeaf(
                              ticket: _flipFrontTicket,
                              pageNum: _flipFrontNum,
                              resultTag: _resolveResultTag(
                                _flipFrontTicket,
                                records,
                              ),
                              teamColor: teamColor,
                              isLeft: false,
                              showTapHint: false,
                            ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _ClosedBinderCover extends StatelessWidget {
  final Color teamColor;
  final String? logoPath;
  final String teamName;
  final int ticketCount;

  const _ClosedBinderCover({
    required this.teamColor,
    required this.logoPath,
    required this.teamName,
    required this.ticketCount,
  });

  @override
  Widget build(BuildContext context) {
    final darkShade = Color.lerp(teamColor, Colors.black, 0.45) ?? teamColor;
    return Container(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.horizontal(
          left: Radius.circular(6),
          right: Radius.circular(18),
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [teamColor, darkShade],
        ),
        boxShadow: [
          BoxShadow(
            color: darkShade.withOpacity(0.45),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          // 스티치 테두리
          Positioned.fill(
            child: Container(
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(3),
                  right: Radius.circular(12),
                ),
                border: Border.all(
                  color: Colors.white.withOpacity(0.28),
                  width: 1.2,
                ),
              ),
            ),
          ),
          // 좌측 바인더 접힘 음영
          Positioned(
            top: 0,
            bottom: 0,
            left: 0,
            width: 14,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(6),
                ),
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withOpacity(0.22),
                    Colors.black.withOpacity(0.32),
                  ],
                ),
              ),
            ),
          ),
          // 중앙 엠블럼 & 타이틀
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white.withOpacity(0.28)),
                  ),
                  child: const Text(
                    'TICKET BINDER',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.3,
                    ),
                  ),
                ),
                Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.95),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFD4AF37),
                          width: 2.5,
                        ),
                      ),
                      child: logoPath != null && logoPath!.isNotEmpty
                          ? Image.asset(logoPath!, fit: BoxFit.contain)
                          : Icon(
                              Icons.confirmation_number_outlined,
                              color: teamColor,
                              size: 30,
                            ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      '직관 티켓북',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$teamName · $ticketCount TICKETS',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.78),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const Text(
                  '👆 탭하여 책 펼치기',
                  style: TextStyle(
                    color: Color(0xFFFFE49E),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BinderSpine extends StatelessWidget {
  const _BinderSpine();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 14,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.black.withOpacity(0.14),
            Colors.white.withOpacity(0.25),
            Colors.black.withOpacity(0.16),
          ],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(
          4,
          (_) => Container(
            width: 12,
            height: 5.5,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(99),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFE2E8F0), Color(0xFF64748B)],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PageLeaf extends StatelessWidget {
  final TicketBookModel? ticket;
  final int pageNum;
  final String resultTag;
  final Color teamColor;
  final String? tapHint;
  final bool isLeft;
  final bool showTapHint;
  final VoidCallback? onPageTap;
  final VoidCallback? onTicketTap;

  const _PageLeaf({
    required this.ticket,
    required this.pageNum,
    required this.resultTag,
    required this.teamColor,
    required this.isLeft,
    required this.showTapHint,
    this.tapHint,
    this.onPageTap,
    this.onTicketTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onPageTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(7, 8, 7, 7),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F172A) : Colors.white,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: onTicketTap,
                child: ticket == null
                    ? Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: teamColor.withOpacity(0.7),
                            width: 1.4,
                          ),
                          color: teamColor.withOpacity(0.05),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_a_photo_outlined,
                              color: teamColor,
                              size: 26,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '실물 티켓\n스캔해서 보관하기',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: teamColor,
                              ),
                            ),
                          ],
                        ),
                      )
                    : Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.blueGrey.withOpacity(0.32),
                            width: 1.2,
                          ),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: isDark
                                ? [
                                    const Color(0xFF1E293B),
                                    const Color(0xFF0F172A),
                                  ]
                                : [
                                    Colors.white.withOpacity(0.85),
                                    const Color(0xFFF1F5F9),
                                  ],
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(7),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              CachedNetworkImage(
                                imageUrl: ticket!.imageUrl,
                                fit: BoxFit.cover,
                                placeholder: (_, __) => const Center(
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                                errorWidget: (_, __, ___) => const Center(
                                  child: Icon(
                                    Icons.confirmation_number_outlined,
                                  ),
                                ),
                              ),
                              // 투명 PVC 포켓 광택
                              IgnorePointer(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Colors.white.withOpacity(0.24),
                                        Colors.transparent,
                                        Colors.white.withOpacity(0.1),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 6),
            // 하단 포켓 라벨 (P.N · 구장 / WIN·LOSE)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    ticket == null
                        ? 'P.$pageNum · 빈 슬롯'
                        : 'P.$pageNum · ${ticket!.stadium.isNotEmpty ? ticket!.stadium : ticket!.date}',
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.grey,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (resultTag.isNotEmpty) ...[
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: resultTag == 'WIN'
                          ? const Color(0xFF10B981)
                          : (resultTag == 'LOSE'
                                ? const Color(0xFFEF4444)
                                : Colors.grey),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      resultTag,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            // 탭 유도 배지 (포켓 라벨과 겹치지 않게 별도 줄에 배치)
            if (showTapHint && tapHint != null) ...[
              const SizedBox(height: 5),
              Align(
                alignment: isLeft
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isLeft
                        ? const Color(0xFF0F172A).withOpacity(0.75)
                        : teamColor.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    tapHint!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LinkedAttendanceCard extends StatelessWidget {
  final TicketBookModel ticket;
  final Map<String, dynamic>? matchedRecord;
  final Color teamColor;
  final ValueChanged<AttendanceModel> onOpenRecord;
  final VoidCallback onCreateRecord;

  const _LinkedAttendanceCard({
    required this.ticket,
    required this.matchedRecord,
    required this.teamColor,
    required this.onOpenRecord,
    required this.onCreateRecord,
  });

  AttendanceModel _toAttendance(Map<String, dynamic> data) {
    DateTime? toDt(dynamic v) => v is Timestamp ? v.toDate() : null;
    List<String> parseImages(Map<String, dynamic> d) {
      if (d['imageUrls'] is List) {
        return List<dynamic>.from(
          d['imageUrls'],
        ).map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
      }
      if (d['imageUrl'] != null && d['imageUrl'].toString().trim().isNotEmpty) {
        return [d['imageUrl'].toString().trim()];
      }
      return const [];
    }

    return AttendanceModel(
      gameId: (data['gameId'] ?? '').toString(),
      season: data['season'] is int
          ? data['season'] as int
          : int.tryParse('${data['season']}') ?? DateTime.now().year,
      date: (data['date'] ?? '').toString(),
      time: (data['time'] ?? '').toString(),
      stadium: (data['stadium'] ?? '').toString(),
      homeTeam: (data['homeTeam'] ?? '').toString(),
      awayTeam: (data['awayTeam'] ?? '').toString(),
      myTeam: (data['myTeam'] ?? '').toString(),
      oppTeam: data['oppTeam']?.toString(),
      myScore: int.tryParse('${data['myScore']}') ?? 0,
      opponentScore: int.tryParse('${data['opponentScore']}') ?? 0,
      imageUrls: parseImages(data),
      memo: data['memo']?.toString(),
      createdAt: toDt(data['createdAt']),
      updatedAt: toDt(data['updatedAt']),
      ticketPrice: int.tryParse('${data['ticketPrice']}'),
      seat: data['seat']?.toString(),
      seatType: data['seatType']?.toString(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.withOpacity(0.22)),
      ),
      child: matchedRecord == null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '📒 이 날의 직관기록',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: teamColor,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${ticket.date}에 작성된 직관기록이 아직 없어요.',
                  style: const TextStyle(fontSize: 12.5, color: Colors.grey),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: teamColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: onCreateRecord,
                  child: const Text(
                    '+ 이 날의 직관기록 작성하기',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                ),
              ],
            )
          : Builder(
              builder: (_) {
                final model = _toAttendance(matchedRecord!);
                final result = model.myScore > model.opponentScore
                    ? 'WIN'
                    : (model.myScore < model.opponentScore ? 'LOSE' : 'DRAW');
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '📒 이 날의 직관기록 연동됨',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: teamColor,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: result == 'WIN'
                                ? const Color(0xFF10B981)
                                : (result == 'LOSE'
                                      ? const Color(0xFFEF4444)
                                      : Colors.grey),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            result,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${model.myTeam} ${model.myScore} : ${model.opponentScore} ${model.oppTeam ?? ''}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        if ((model.seat ?? '').isNotEmpty)
                          Text(
                            model.seat!,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Colors.grey,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                    if ((model.memo ?? '').isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.grey.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          model.memo!,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5, height: 1.4),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: teamColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => onOpenRecord(model),
                      child: const Text(
                        '직관기록 상세 보기 ›',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}
