import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/attendance_model.dart';
import 'package:lockerroom/model/ticket_book_model.dart';
import 'package:lockerroom/model/ticket_book_theme_config.dart';
import 'package:lockerroom/page/intution_record/_ticket_stub_tile.dart';
import 'package:lockerroom/page/intution_record/intution_record_detail_page.dart';
import 'package:lockerroom/page/intution_record/intution_record_upload_page.dart';
import 'package:lockerroom/page/intution_record/ticket_book_camera_page.dart';
import 'package:lockerroom/page/intution_record/ticket_book_customize_page.dart';
import 'package:lockerroom/page/intution_record/widgets/baseball_memo_sheet_widget.dart';
import 'package:lockerroom/page/intution_record/widgets/binder_cover_artwork.dart';
import 'package:lockerroom/page/intution_record/widgets/dakku_sticker_widget.dart';
import 'package:lockerroom/page/intution_record/widgets/ticket_book_stage_background.dart';
import 'package:lockerroom/provider/intution_record_list_provider.dart';
import 'package:lockerroom/provider/schdule_Provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/provider/ticket_book_provider.dart';
import 'package:lockerroom/provider/ticket_scan_provider.dart';
import 'package:lockerroom/widgets/ilu_share_card.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toastification/toastification.dart';

class TicketBookPage extends StatefulWidget {
  final bool initialIsPhotoBook;

  const TicketBookPage({super.key, this.initialIsPhotoBook = false});

  @override
  State<TicketBookPage> createState() => _TicketBookPageState();
}

class _TicketBookPageState extends State<TicketBookPage>
    with TickerProviderStateMixin {
  late final AnimationController _coverController;
  late final AnimationController _flipController;

  bool _isPhotoBook = false;
  bool _isBookOpen = false;
  bool _showFlipGuideHint = false;
  int _spreadIdx = 0;
  bool _isFlippingForward = true;
  bool _isFlipping = false;
  String? _lastPhotoDate;
  bool _shownAutoProTicket = false;
  bool _shownAutoProPhoto = false;
  bool _isProSheetOpen = false;
  bool _isMultiUploading = false;
  bool _cancelMultiUpload = false;
  int _uploadTotalCount = 0;
  int _uploadDoneCount = 0;
  int? _uploadingSlotIndex;

  TicketBookModel? _flipFrontTicket;
  TicketBookModel? _flipBackTicket;
  int _flipFrontNum = 1;
  int _flipBackNum = 2;

  @override
  void initState() {
    super.initState();
    _isPhotoBook = widget.initialIsPhotoBook;
    FirebaseAnalytics.instance.logScreenView(
      screenName: _isPhotoBook ? '직관기록_포토북' : '직관기록_티켓북',
      screenClass: 'TicketBookPage',
    );
    FirebaseAnalytics.instance.logEvent(
      name: 'ticket_book_view',
      parameters: {'initial_mode': _isPhotoBook ? 'photobook' : 'ticketbook'},
    );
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

  int _slotsPerPage(TicketBookThemeConfig themeConfig) {
    if (!_isPhotoBook) return 1;
    return switch (themeConfig.photoPageLayout) {
      PhotoPageLayout.single => 1,
      PhotoPageLayout.grid2x2 => 4,
      PhotoPageLayout.collage1plus2 => 3,
      PhotoPageLayout.timeline3 => 3,
    };
  }

  int _totalSpreads(
    int ticketCount, {
    required bool canAdd,
    int slotsPerPage = 1,
  }) {
    // 추가 가능할 때만 마지막 빈 슬롯 1개 포함
    final perSpread = math.max(1, slotsPerPage * 2);
    final totalSlots = canAdd ? ticketCount + 1 : ticketCount;
    return math.max(1, (totalSlots / perSpread).ceil());
  }

  void _openBook() {
    if (_isBookOpen || _isFlipping) return;
    FirebaseAnalytics.instance.logEvent(
      name: 'ticket_book_open',
      parameters: {'mode': _isPhotoBook ? 'photobook' : 'ticketbook'},
    );
    setState(() => _isBookOpen = true);
    _coverController.forward();
    _maybeShowFirstFlipGuide();
  }

  Future<void> _maybeShowFirstFlipGuide() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('ticket_book_flip_guide_seen') == true) return;
    await prefs.setBool('ticket_book_flip_guide_seen', true);
    if (!mounted) return;
    setState(() => _showFlipGuideHint = true);
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _showFlipGuideHint = false);
    });
  }

  void _showFlipGuideDialog(Color teamColor) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          '📖 책장 넘기기 안내',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: ctx.textPrimary,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildGuideRow(
              ctx,
              teamColor,
              Icons.touch_app_rounded,
              '좌·우 페이지 빈 여백 탭',
              '왼쪽 탭: 이전(첫 페이지는 표지 덮기)\n오른쪽 탭: 다음 페이지',
            ),
            const SizedBox(height: 12),
            _buildGuideRow(
              ctx,
              teamColor,
              Icons.swipe_rounded,
              '좌·우 스와이프',
              '책장 위에서 좌·우로 밀어 페이지를 넘겨요',
            ),
            const SizedBox(height: 12),
            _buildGuideRow(
              ctx,
              teamColor,
              Icons.photo_library_outlined,
              '티켓·사진 카드 탭',
              '등록된 기록 상세 보기 또는 빈 슬롯 추가',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              '확인',
              style: TextStyle(color: teamColor, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuideRow(
    BuildContext ctx,
    Color teamColor,
    IconData icon,
    String title,
    String desc,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: teamColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: teamColor),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: ctx.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: TextStyle(
                  fontSize: 11.5,
                  color: ctx.textSecondary,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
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

  void _turnNext(List<TicketBookModel> tickets, {required bool canAdd}) {
    if (!_isBookOpen) {
      _openBook();
      return;
    }
    final themeConfig = _isPhotoBook
        ? context.read<TicketBookProvider>().activePhotoThemeConfig
        : context.read<TicketBookProvider>().themeConfig;
    final slotsPerPage = _slotsPerPage(themeConfig);
    final maxSpread =
        _totalSpreads(
          tickets.length,
          canAdd: canAdd,
          slotsPerPage: slotsPerPage,
        ) -
        1;
    if (_isFlipping || _spreadIdx >= maxSpread) return;

    final currentRightIdx = _spreadIdx * (slotsPerPage * 2) + slotsPerPage;
    final nextLeftIdx = (_spreadIdx + 1) * (slotsPerPage * 2);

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
    final ticketProvider = context.read<TicketBookProvider>();
    if (!ticketProvider.canAddTicket) {
      await _showProLimitSheet(isPhotoMode: false);
      return;
    }
    FirebaseAnalytics.instance.logEvent(
      name: 'ticket_book_add_start',
      parameters: {'mode': 'ticketbook'},
    );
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

  void _switchBookMode(bool toPhotoBook) {
    if (_isPhotoBook == toPhotoBook || _isFlipping) return;
    FirebaseAnalytics.instance.logScreenView(
      screenName: toPhotoBook ? '직관기록_포토북' : '직관기록_티켓북',
      screenClass: 'TicketBookPage',
    );
    FirebaseAnalytics.instance.logEvent(
      name: 'ticket_book_mode_switch',
      parameters: {'mode': toPhotoBook ? 'photobook' : 'ticketbook'},
    );
    setState(() {
      _isPhotoBook = toPhotoBook;
      _spreadIdx = 0;
    });
  }

  Future<void> _startPhotoAddFlow() async {
    final ticketProvider = context.read<TicketBookProvider>();
    if (!ticketProvider.canAddPhoto) {
      await _showProLimitSheet(isPhotoMode: true);
      return;
    }
    FirebaseAnalytics.instance.logEvent(
      name: 'ticket_book_add_start',
      parameters: {'mode': 'photobook'},
    );

    final nextSlot = ticketProvider.nextEmptyPhotoSlotIndex;
    final teamColor =
        context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
    final dateCtrl = TextEditingController(
      text: _lastPhotoDate ?? DateFormat('yyyy.MM.dd').format(DateTime.now()),
    );
    final stadiumCtrl = TextEditingController();
    final memoCtrl = TextEditingController();

    final pickedSource = await showModalBottomSheet<ImageSource>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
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
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: teamColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '첫 번째 빈 포켓 P.${nextSlot + 1} 채우기',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: teamColor,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  '언제 찍은 직관 사진인가요?',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: dateCtrl,
                  readOnly: true,
                  onTap: () async {
                    final initial =
                        DateTime.tryParse(dateCtrl.text.replaceAll('.', '-')) ??
                        DateTime.now();
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: initial,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      dateCtrl.text = DateFormat('yyyy.MM.dd').format(picked);
                    }
                  },
                  decoration: const InputDecoration(
                    labelText: '직관 날짜 (탭해서 선택)',
                    suffixIcon: Icon(Icons.calendar_today_rounded, size: 18),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: stadiumCtrl,
                  decoration: const InputDecoration(
                    labelText: '구장 (선택)',
                    hintText: '예: 잠실야구장',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: memoCtrl,
                  maxLength: 40,
                  decoration: const InputDecoration(
                    labelText: '한줄 메모 (선택)',
                    hintText: '예: 끝내기 홈런 직관 순간!',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            Navigator.pop(ctx, ImageSource.gallery),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: teamColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(
                          Icons.photo_library_outlined,
                          size: 18,
                        ),
                        label: const Text(
                          '사진 고르기 (여러 장)',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.pop(ctx, ImageSource.camera),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1E293B),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.camera_alt_outlined, size: 18),
                        label: const Text(
                          '촬영',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted || pickedSource == null) return;

    final picker = ImagePicker();
    final List<XFile> pickedFiles;
    if (pickedSource == ImageSource.gallery) {
      pickedFiles = await picker.pickMultiImage(
        maxWidth: 1600,
        imageQuality: 84,
      );
    } else {
      final one = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
        imageQuality: 84,
      );
      pickedFiles = one != null ? [one] : [];
    }
    if (!mounted || pickedFiles.isEmpty) return;

    final int? remainingFree = ticketProvider.isPro
        ? null
        : math.max(
            0,
            TicketBookProvider.freePhotoLimit -
                ticketProvider.photoItems.length,
          );
    final filesToSave = remainingFree != null
        ? pickedFiles.take(remainingFree).toList()
        : pickedFiles;
    final wasTruncatedByLimit =
        remainingFree != null && pickedFiles.length > remainingFree;

    final dateStr = dateCtrl.text.trim().isNotEmpty
        ? dateCtrl.text.trim()
        : DateFormat('yyyy.MM.dd').format(DateTime.now());
    _lastPhotoDate = dateStr;

    final usedSlots = ticketProvider.photoItems
        .map((e) => e.slotIndex)
        .whereType<int>()
        .toSet();

    int savedCount = 0;
    int failedCount = 0;
    int lastSavedSlot = nextSlot;

    setState(() {
      _isMultiUploading = true;
      _cancelMultiUpload = false;
      _uploadTotalCount = filesToSave.length;
      _uploadDoneCount = 0;
      _uploadingSlotIndex = null;
    });

    try {
      for (final xFile in filesToSave) {
        if (!mounted || _cancelMultiUpload) break;

        int targetSlot = 0;
        while (usedSlots.contains(targetSlot)) {
          targetSlot++;
        }
        usedSlots.add(targetSlot);
        final targetSpread = targetSlot ~/ 2;

        await _animateToPhotoSpread(targetSpread, ticketProvider);
        if (!mounted || _cancelMultiUpload) break;

        setState(() {
          _uploadingSlotIndex = targetSlot;
        });

        final file = File(xFile.path);
        double? aspectRatio;
        try {
          final bytes = await file.readAsBytes();
          final decoded = await decodeImageFromList(bytes);
          if (decoded.height > 0) {
            aspectRatio = decoded.width / decoded.height;
          }
        } catch (_) {}

        final ok = await ticketProvider.addTicket(
          imageFile: file,
          date: dateStr,
          stadium: stadiumCtrl.text.trim(),
          memo: memoCtrl.text.trim(),
          bookType: 'photo',
          slotIndex: targetSlot,
          aspectRatio: aspectRatio,
        );
        if (!mounted) return;
        if (ok) {
          savedCount++;
          lastSavedSlot = targetSlot;
        } else {
          failedCount++;
        }
        setState(() {
          _uploadDoneCount++;
          _uploadingSlotIndex = null;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isMultiUploading = false;
          _uploadingSlotIndex = null;
        });
      }
    }

    if (!mounted) return;
    final wasCancelled = _cancelMultiUpload;
    _cancelMultiUpload = false;

    if (wasCancelled) {
      toastification.show(
        context: context,
        type: savedCount > 0
            ? ToastificationType.info
            : ToastificationType.warning,
        alignment: Alignment.bottomCenter,
        autoCloseDuration: const Duration(seconds: 2),
        title: Text(
          savedCount > 0 ? '$savedCount장 저장 후 중단되었습니다.' : '사진 불러오기가 중단되었습니다.',
        ),
      );
    } else if (savedCount > 0) {
      toastification.show(
        context: context,
        type: ToastificationType.success,
        alignment: Alignment.bottomCenter,
        autoCloseDuration: const Duration(seconds: 2),
        title: Text(
          savedCount == 1
              ? '포토북 P.${lastSavedSlot + 1} 슬롯에 저장되었습니다!'
              : wasTruncatedByLimit
              ? '무료 남은 슬롯 ${savedCount}장이 저장되었습니다! (20장 도달)'
              : failedCount > 0
              ? '$savedCount장 저장 완료 ($failedCount장 실패)'
              : '포토북에 $savedCount장의 사진이 저장되었습니다!',
        ),
      );
    } else {
      toastification.show(
        context: context,
        type: ToastificationType.error,
        alignment: Alignment.bottomCenter,
        autoCloseDuration: const Duration(seconds: 2),
        title: Text(ticketProvider.errorMessage ?? '사진 저장에 실패했습니다'),
      );
    }
  }

  Future<void> _animateToPhotoSpread(
    int targetSpread,
    TicketBookProvider ticketProvider,
  ) async {
    if (!mounted) return;
    if (!_isBookOpen) {
      setState(() {
        _isBookOpen = true;
        _spreadIdx = targetSpread;
      });
      await _coverController.forward();
      return;
    }

    if (targetSpread == _spreadIdx) return;

    if (targetSpread > _spreadIdx) {
      final items = ticketProvider.photoItems;
      final currentRightIdx = _spreadIdx * 2 + 1;
      final nextLeftIdx = targetSpread * 2;
      setState(() {
        _isFlipping = true;
        _isFlippingForward = true;
        _flipFrontTicket = currentRightIdx < items.length
            ? items[currentRightIdx]
            : null;
        _flipBackTicket = nextLeftIdx < items.length
            ? items[nextLeftIdx]
            : null;
        _flipFrontNum = currentRightIdx + 1;
        _flipBackNum = nextLeftIdx + 1;
      });
      await _flipController.forward(from: 0.0);
      if (!mounted) return;
      setState(() {
        _spreadIdx = targetSpread;
        _isFlipping = false;
      });
    } else {
      setState(() {
        _spreadIdx = targetSpread;
      });
    }
  }

  Widget _buildPhotoUploadBanner(Color teamColor) {
    final total = math.max(1, _uploadTotalCount);
    final currentStep = math.min(total, _uploadDoneCount + 1);
    final progress = (_uploadDoneCount / total).clamp(0.0, 1.0);
    final slotLabel = _uploadingSlotIndex != null
        ? ' · P.${_uploadingSlotIndex! + 1}'
        : '';

    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A).withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '사진 불러오는 중 · $currentStep / $total장$slotLabel',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    if (_cancelMultiUpload) return;
                    setState(() {
                      _cancelMultiUpload = true;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _cancelMultiUpload ? '중단 중...' : '중단',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress > 0 ? progress : null,
                minHeight: 4,
                backgroundColor: Colors.white.withValues(alpha: 0.18),
                valueColor: AlwaysStoppedAnimation<Color>(
                  Color.lerp(teamColor, Colors.white, 0.35) ?? Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _maybeShowAutoProSheet(TicketBookProvider ticketProvider) {
    if (ticketProvider.isLoading || _isProSheetOpen) return;
    final isPhoto = _isPhotoBook;
    final canAdd = isPhoto
        ? ticketProvider.canAddPhoto
        : ticketProvider.canAddTicket;
    if (canAdd) return;

    final alreadyShown = isPhoto ? _shownAutoProPhoto : _shownAutoProTicket;
    if (alreadyShown) return;

    if (isPhoto) {
      _shownAutoProPhoto = true;
    } else {
      _shownAutoProTicket = true;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _isProSheetOpen) return;
      _showProLimitSheet(isPhotoMode: isPhoto);
    });
  }

  Future<void> _showProLimitSheet({required bool isPhotoMode}) async {
    if (_isProSheetOpen) return;
    _isProSheetOpen = true;
    final teamColor =
        context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
    final bookTitle = isPhotoMode ? '직관 포토북' : '직관 티켓북';
    final limit = isPhotoMode
        ? TicketBookProvider.freePhotoLimit
        : TicketBookProvider.freeTicketLimit;

    try {
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (ctx) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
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
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: teamColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'ILU PRO · 무제한 바인더',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: teamColor,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '기본 $bookTitle($limit장)이 가득 찼어요!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'ILU PRO로 업그레이드하면 티켓북과 포토북을 장수 제한 없이 무제한으로 채우고, PRO 네컷 프레임과 프리미엄 꾸미기 테마까지 모두 사용할 수 있어요.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: context.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: teamColor.withOpacity(0.4)),
                    color: teamColor.withOpacity(0.06),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '✓ 티켓북 & 포토북 무제한 수납 (N / ∞)',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        '✓ 전광판 라이브·유니폼 등 PRO 네컷 프레임 해금',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        '✓ 시즌 패스 연 19,900원 · 월간 2,900원 (출시 예정)',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    toastification.show(
                      context: context,
                      type: ToastificationType.info,
                      alignment: Alignment.bottomCenter,
                      autoCloseDuration: const Duration(seconds: 2),
                      title: const Text('ILU PRO 인앱결제는 곧 오픈될 예정입니다!'),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: teamColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'ILU PRO 무제한 열기 (준비 중)',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          );
        },
      );
    } finally {
      _isProSheetOpen = false;
    }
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
                        tooltip: ticket.isPhoto ? '사진 인증 카드 공유' : '티켓 인증 카드 공유',
                        icon: Icon(Icons.ios_share_rounded, color: teamColor),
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
                          final confirm = await showDeleteConfirmDialog(
                            ctx,
                            title: ticket.isPhoto ? '사진 삭제' : '티켓 삭제',
                            message: ticket.isPhoto
                                ? '이 직관 사진을 포토북에서 삭제할까요?\n삭제한 사진은 복구할 수 없습니다.'
                                : '이 실물 티켓을 티켓북에서 삭제할까요?\n삭제한 티켓은 복구할 수 없습니다.',
                          );
                          if (confirm && mounted) {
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
                  if (ticket.isPhoto)
                    Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: MediaQuery.sizeOf(ctx).height * 0.62,
                        ),
                        child: AspectRatio(
                          aspectRatio:
                              (ticket.aspectRatio != null &&
                                  ticket.aspectRatio! > 0)
                              ? ticket.aspectRatio!
                              : (ticket.isLandscape ? 4 / 3 : 3 / 4),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.04),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: Colors.grey.withOpacity(0.22),
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: InteractiveViewer(
                                minScale: 1.0,
                                maxScale: 4.0,
                                child: CachedNetworkImage(
                                  imageUrl: ticket.imageUrl,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                  placeholder: (_, __) => const Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                  errorWidget: (_, __, ___) => const Center(
                                    child: Icon(
                                      Icons.broken_image_outlined,
                                      size: 42,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    Container(
                      height: 360,
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.04),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: Colors.grey.withOpacity(0.22),
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: InteractiveViewer(
                          minScale: 1.0,
                          maxScale: 4.0,
                          child: CachedNetworkImage(
                            imageUrl: ticket.imageUrl,
                            fit: BoxFit.contain,
                            placeholder: (_, __) => const Center(
                              child: CircularProgressIndicator(),
                            ),
                            errorWidget: (_, __, ___) => const Center(
                              child: Icon(
                                Icons.broken_image_outlined,
                                size: 42,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 6),
                  Center(
                    child: Text(
                      ticket.isPhoto
                          ? '🔍 두 손가락으로 확대/축소해 직관 사진을 감상하세요'
                          : '🔍 두 손가락으로 확대/축소해 실물 티켓을 감상하세요',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Colors.grey,
                      ),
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

    FirebaseAnalytics.instance.logEvent(
      name: 'ticket_book_share',
      parameters: {
        'mode': _isPhotoBook ? 'photobook' : 'ticketbook',
        'scope': 'single',
      },
    );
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
                border: Border.all(
                  color: Colors.blueGrey.withValues(alpha: 0.25),
                ),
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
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
    final slotsPerPage = _slotsPerPage(themeConfig);
    final leftIdx = _spreadIdx * (slotsPerPage * 2);
    final rightIdx = leftIdx + slotsPerPage;
    final leftTicket = leftIdx < tickets.length ? tickets[leftIdx] : null;
    final rightTicket = rightIdx < tickets.length ? tickets[rightIdx] : null;

    FirebaseAnalytics.instance.logEvent(
      name: 'ticket_book_share',
      parameters: {
        'mode': _isPhotoBook ? 'photobook' : 'ticketbook',
        'scope': 'overview',
        'item_count': tickets.length,
      },
    );
    await showIluWatermarkShareSheet(
      context: context,
      watermarkSubtitle: _isPhotoBook
          ? '1루부터 홈까지 · ILU 직관 포토북'
          : '1루부터 홈까지 · ILU 직관 티켓북',
      shareText: _isPhotoBook
          ? '📸 나의 $teamName 직관 포토북 (${tickets.length}장 수집) #ILU'
          : '📖 나의 $teamName 직관 티켓북 (${tickets.length}장 수집) #ILU',
      shareContent: SizedBox(
        height: themeConfig.isJerseyTheme ? 400 : 360,
        child: TicketBookStageBackground(
          config: themeConfig,
          teamColor: teamColor,
          teamName: teamName,
          logoPath: logoPath,
          child: Column(
            children: [
              if (themeConfig.showSummaryBar && !themeConfig.isJerseyTheme)
                TicketBookSummaryBar(
                  ticketCount: tickets.length,
                  stadiumCount: stadiumCount,
                  winRateLabel: winRateLabel,
                  teamColor: teamColor,
                  isPhotoMode: _isPhotoBook,
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                  child: Align(
                    alignment: themeConfig.isJerseyTheme
                        ? Alignment.bottomCenter
                        : Alignment.center,
                    child: Transform.scale(
                      scale: themeConfig.isJerseyTheme
                          ? (_isBookOpen ? 0.68 : 0.64)
                          : 1.0,
                      alignment: Alignment.bottomCenter,
                      child: !_isBookOpen
                          ? SizedBox(
                              width: 170,
                              child: _ClosedBinderCover(
                                teamColor: coverColor,
                                logoPath: logoPath,
                                teamName: teamName,
                                ticketCount: tickets.length,
                                isPhotoMode: _isPhotoBook,
                                themeConfig: themeConfig,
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
                                      resultTag: _resolveResultTag(
                                        leftTicket,
                                        records,
                                      ),
                                      teamColor: teamColor,
                                      isLeft: true,
                                      isPhotoMode: _isPhotoBook,
                                      showTapHint: false,
                                    ),
                                  ),
                                  const _BinderSpine(),
                                  Expanded(
                                    child: _PageLeaf(
                                      ticket: rightTicket,
                                      pageNum: rightIdx + 1,
                                      resultTag: _resolveResultTag(
                                        rightTicket,
                                        records,
                                      ),
                                      teamColor: teamColor,
                                      isLeft: false,
                                      isPhotoMode: _isPhotoBook,
                                      showTapHint: false,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),
                ),
              ),
              if (themeConfig.showSummaryBar && themeConfig.isJerseyTheme) ...[
                TicketBookSummaryBar(
                  ticketCount: tickets.length,
                  stadiumCount: stadiumCount,
                  winRateLabel: winRateLabel,
                  teamColor: teamColor,
                  isPhotoMode: _isPhotoBook,
                  compact: true,
                ),
                const SizedBox(height: 6),
              ],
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

    final tickets = _isPhotoBook
        ? ticketProvider.photoItems
        : ticketProvider.ticketItems;
    final canAdd = _isPhotoBook
        ? ticketProvider.canAddPhoto
        : ticketProvider.canAddTicket;
    final maxLimit = _isPhotoBook
        ? TicketBookProvider.freePhotoLimit
        : TicketBookProvider.freeTicketLimit;
    final records = recordListProvider.records;
    final themeConfig = _isPhotoBook
        ? context.read<TicketBookProvider>().activePhotoThemeConfig
        : context.read<TicketBookProvider>().themeConfig;
    final selectedTeam = teamProvider.selectedTeam;
    final teamColor = selectedTeam?.color ?? const Color(0xFF074CA1);
    final coverColor = themeConfig.resolveCoverColor(teamColor);
    final slotsPerPage = _slotsPerPage(themeConfig);
    final totalSpreads = _totalSpreads(
      tickets.length,
      canAdd: canAdd,
      slotsPerPage: slotsPerPage,
    );

    _maybeShowAutoProSheet(ticketProvider);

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

    final leftIdx = _spreadIdx * (slotsPerPage * 2);
    final rightIdx = leftIdx + slotsPerPage;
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
          _isPhotoBook ? '직관 포토북' : '직관 티켓북',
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
            tooltip: _isPhotoBook ? '포토북 꾸미기' : '티켓북 꾸미기',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TicketBookCustomizePage(
                    ticketCount: tickets.length,
                    stadiumCount: stadiumCount,
                    winRateLabel: winRateLabel,
                    initialPhotoMode: _isPhotoBook,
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
          const SizedBox(width: 4),
        ],
      ),
      body: ticketProvider.isLoading
          ? Center(child: CircularProgressIndicator(color: teamColor))
          : TicketBookStageBackground(
              config: themeConfig,
              teamColor: teamColor,
              teamName: selectedTeam?.symplename,
              logoPath: selectedTeam?.logoPath,
              stadiumName: selectedTeam?.stadium,
              child: Column(
                children: [
                  if (themeConfig.showSummaryBar && !themeConfig.isJerseyTheme)
                    TicketBookSummaryBar(
                      ticketCount: tickets.length,
                      stadiumCount: stadiumCount,
                      winRateLabel: winRateLabel,
                      teamColor: teamColor,
                      maxLimit: maxLimit,
                      isPhotoMode: _isPhotoBook,
                      isPro: ticketProvider.isPro,
                    )
                  else
                    const SizedBox(height: 12),
                  _buildBookModeSegment(teamColor),
                  if (_isPhotoBook)
                    _buildPhotoBookSwitcherChip(ticketProvider, teamColor),
                  Expanded(
                    child: Stack(
                      children: [
                        AbsorbPointer(
                          absorbing: _isMultiUploading,
                          child: Align(
                            alignment: themeConfig.isJerseyTheme
                                ? Alignment.bottomCenter
                                : Alignment.center,
                            child: Transform.scale(
                              scale: themeConfig.isJerseyTheme
                                  ? (_isBookOpen ? 0.86 : 0.82)
                                  : 1.0,
                              alignment: Alignment.bottomCenter,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                    ),
                                    child: TweenAnimationBuilder<double>(
                                      duration: const Duration(
                                        milliseconds: 280,
                                      ),
                                      curve: Curves.easeOutCubic,
                                      tween: Tween<double>(
                                        end: _isPhotoBook ? 1.28 : 1.08,
                                      ),
                                      builder: (context, ratio, child) =>
                                          AspectRatio(
                                            aspectRatio: ratio,
                                            child: child,
                                          ),
                                      child: LayoutBuilder(
                                        builder: (context, constraints) {
                                          final bookWidth =
                                              constraints.maxWidth;
                                          final bookHeight =
                                              constraints.maxHeight;
                                          return AnimatedBuilder(
                                            animation: _coverController,
                                            builder: (context, _) {
                                              final coverT = Curves
                                                  .easeInOutCubic
                                                  .transform(
                                                    _coverController.value,
                                                  );
                                              final shiftX =
                                                  -bookWidth *
                                                  0.25 *
                                                  (1 - coverT);

                                              return Transform.translate(
                                                offset: Offset(shiftX, 0),
                                                child: Stack(
                                                  clipBehavior: Clip.none,
                                                  children: [
                                                    // 펼쳐진 2페이지 스프레드
                                                    Opacity(
                                                      opacity: coverT.clamp(
                                                        0.0,
                                                        1.0,
                                                      ),
                                                      child: Transform.scale(
                                                        scale:
                                                            0.96 +
                                                            0.04 * coverT,
                                                        child: GestureDetector(
                                                          onHorizontalDragEnd:
                                                              (details) {
                                                                final vx =
                                                                    details
                                                                        .primaryVelocity ??
                                                                    0;
                                                                if (vx < -250) {
                                                                  _turnNext(
                                                                    tickets,
                                                                    canAdd:
                                                                        canAdd,
                                                                  );
                                                                } else if (vx >
                                                                    250) {
                                                                  _turnPrev(
                                                                    tickets,
                                                                  );
                                                                }
                                                              },
                                                          child: _buildSpread(
                                                            bookWidth:
                                                                bookWidth,
                                                            bookHeight:
                                                                bookHeight,
                                                            tickets: tickets,
                                                            records: records,
                                                            teamColor:
                                                                teamColor,
                                                            leftTicket:
                                                                leftTicket,
                                                            rightTicket:
                                                                rightTicket,
                                                            leftNum:
                                                                leftIdx + 1,
                                                            rightNum:
                                                                rightIdx + 1,
                                                            totalSpreads:
                                                                totalSpreads,
                                                            canAdd: canAdd,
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
                                                            opacity:
                                                                (1 -
                                                                        coverT *
                                                                            1.1)
                                                                    .clamp(
                                                                      0.0,
                                                                      1.0,
                                                                    ),
                                                            child: Transform(
                                                              alignment: Alignment
                                                                  .centerLeft,
                                                              transform:
                                                                  Matrix4.identity()
                                                                    ..setEntry(
                                                                      3,
                                                                      2,
                                                                      0.0012,
                                                                    )
                                                                    ..rotateY(
                                                                      -math.pi *
                                                                          0.96 *
                                                                          coverT,
                                                                    ),
                                                              child: GestureDetector(
                                                                onTap:
                                                                    _openBook,
                                                                child: _ClosedBinderCover(
                                                                  teamColor:
                                                                      coverColor,
                                                                  logoPath:
                                                                      selectedTeam
                                                                          ?.logoPath,
                                                                  teamName:
                                                                      selectedTeam
                                                                          ?.symplename ??
                                                                      'ILU',
                                                                  ticketCount:
                                                                      tickets
                                                                          .length,
                                                                  isPhotoMode:
                                                                      _isPhotoBook,
                                                                  themeConfig:
                                                                      themeConfig,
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
                                  const SizedBox(height: 12),
                                  // 하단 통합 슬림 페이지네이션 바
                                  AnimatedOpacity(
                                    duration: const Duration(milliseconds: 280),
                                    opacity: _isBookOpen ? 1 : 0,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? const Color(
                                                0xFF151E2E,
                                              ).withValues(alpha: 0.9)
                                            : Colors.white.withValues(
                                                alpha: 0.9,
                                              ),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        border: Border.all(
                                          color: Colors.blueGrey.withValues(
                                            alpha: 0.2,
                                          ),
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: 0.06,
                                            ),
                                            blurRadius: 10,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          InkWell(
                                            onTap: _isBookOpen
                                                ? () => _turnPrev(tickets)
                                                : null,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                              child: Icon(
                                                Icons.chevron_left_rounded,
                                                size: 18,
                                                color: context.textPrimary,
                                              ),
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                            ),
                                            child: Text(
                                              '${_spreadIdx + 1} / $totalSpreads 펼침',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w800,
                                                color: context.textPrimary,
                                              ),
                                            ),
                                          ),
                                          InkWell(
                                            onTap: _isBookOpen
                                                ? () => _showFlipGuideDialog(
                                                    teamColor,
                                                  )
                                                : null,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 4,
                                                    vertical: 2,
                                                  ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    '· 탭/스와이프',
                                                    style: TextStyle(
                                                      fontSize: 10.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color:
                                                          context.textSecondary,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 3),
                                                  Icon(
                                                    Icons.help_outline_rounded,
                                                    size: 13,
                                                    color:
                                                        context.textSecondary,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          InkWell(
                                            onTap:
                                                _isBookOpen &&
                                                    _spreadIdx <
                                                        totalSpreads - 1
                                                ? () => _turnNext(
                                                    tickets,
                                                    canAdd: canAdd,
                                                  )
                                                : null,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                              child: Icon(
                                                Icons.chevron_right_rounded,
                                                size: 18,
                                                color:
                                                    _spreadIdx <
                                                        totalSpreads - 1
                                                    ? context.textPrimary
                                                    : context.textSecondary
                                                          .withValues(
                                                            alpha: 0.35,
                                                          ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  if (_isBookOpen && _showFlipGuideHint) ...[
                                    const SizedBox(height: 6),
                                    IgnorePointer(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(
                                            0xFF0F172A,
                                          ).withValues(alpha: 0.82),
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: const Text(
                                          '👈 왼쪽 여백 탭/스와이프: 이전  ·  오른쪽: 다음 👉',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (_isMultiUploading)
                          Positioned(
                            top: 8,
                            left: 16,
                            right: 16,
                            child: _buildPhotoUploadBanner(teamColor),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(height: themeConfig.isJerseyTheme ? 10 : 20),
                  if (themeConfig.showSummaryBar &&
                      themeConfig.isJerseyTheme) ...[
                    TicketBookSummaryBar(
                      ticketCount: tickets.length,
                      stadiumCount: stadiumCount,
                      winRateLabel: winRateLabel,
                      teamColor: teamColor,
                      maxLimit: maxLimit,
                      isPhotoMode: _isPhotoBook,
                      isPro: ticketProvider.isPro,
                      compact: true,
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (canAdd)
                    _buildBottomAddCta(
                      teamColor: teamColor,
                      ticketProvider: ticketProvider,
                      currentCount: tickets.length,
                      maxLimit: maxLimit,
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildBottomAddCta({
    required Color teamColor,
    required TicketBookProvider ticketProvider,
    required int currentCount,
    required int maxLimit,
  }) {
    final deeperTeam = Color.lerp(teamColor, Colors.black, 0.24) ?? teamColor;
    final remaining = math.max(0, maxLimit - currentCount);
    final subtitle = _isPhotoBook
        ? (ticketProvider.isPro
              ? 'P.${ticketProvider.nextEmptyPhotoSlotIndex + 1} 슬롯에 바로 채우기'
              : 'P.${ticketProvider.nextEmptyPhotoSlotIndex + 1} · 무료 $remaining장 남음')
        : (ticketProvider.isPro
              ? 'OCR 날짜·구장 인식'
              : 'OCR 스캔 · 무료 $remaining장 남음');

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 272),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [teamColor, deeperTeam],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.26),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: teamColor.withValues(alpha: 0.34),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: _isPhotoBook
                      ? _startPhotoAddFlow
                      : _startTicketScanFlow,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.24),
                            ),
                          ),
                          child: Icon(
                            _isPhotoBook
                                ? Icons.add_photo_alternate_rounded
                                : Icons.document_scanner_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _isPhotoBook ? '직관 사진 추가하기' : '실물 티켓 스캔하기',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                subtitle,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.82),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBookModeSegment(Color teamColor) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(top: 6, bottom: 4),
      padding: const EdgeInsets.all(4),
      width: 224,
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1E293B).withValues(alpha: 0.92)
            : Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: Colors.blueGrey.withValues(alpha: isDark ? 0.3 : 0.2),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => _switchBookMode(false),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: BoxDecoration(
                  color: !_isPhotoBook ? teamColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '티켓북',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: !_isPhotoBook ? Colors.white : context.textSecondary,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => _switchBookMode(true),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: BoxDecoration(
                  color: _isPhotoBook ? teamColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '포토북',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: _isPhotoBook ? Colors.white : context.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoBookSwitcherChip(
    TicketBookProvider provider,
    Color teamColor,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeBook = provider.activePhotoBook;
    final bookColor = activeBook.themeConfig.resolveCoverColor(teamColor);
    final bookCount = provider.photoBooks.length;
    final photoCount = provider.photoCountForBook(activeBook.id);

    return GestureDetector(
      onTap: () => _showPhotoBookShelfSheet(teamColor),
      child: Container(
        margin: const EdgeInsets.only(top: 2, bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF1E293B).withValues(alpha: 0.92)
              : Colors.white.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: Colors.blueGrey.withValues(alpha: isDark ? 0.35 : 0.22),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: bookColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 165),
              child: Text(
                activeBook.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: context.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 5),
            Text(
              '· $photoCount장 · 서재 ($bookCount)',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: context.textSecondary,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: context.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showPhotoBookShelfSheet(Color teamColor) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Consumer<TicketBookProvider>(
          builder: (sheetCtx, provider, _) {
            final books = provider.photoBooks;
            final activeId = provider.activePhotoBookId;
            return Container(
              height: MediaQuery.of(sheetCtx).size.height * 0.78,
              decoration: const BoxDecoration(
                color: Color(0xFFF9FAFC),
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          bottom: BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Text(
                            '내 포토북 서재',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: teamColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              provider.isPro
                                  ? '${books.length}권'
                                  : '${books.length}/${TicketBookProvider.freePhotoBookLimit}권',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: teamColor,
                              ),
                            ),
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: () async {
                              if (!provider.canCreatePhotoBook) {
                                Navigator.pop(sheetCtx);
                                await _showProLimitSheet(isPhotoMode: true);
                                return;
                              }
                              await _showCreatePhotoBookSheet(
                                sheetCtx,
                                teamColor: teamColor,
                                provider: provider,
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: teamColor,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                provider.canCreatePhotoBook
                                    ? '+ 새 포토북'
                                    : '🔒 + 새 포토북',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: GridView.builder(
                        padding: const EdgeInsets.all(14),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 11,
                              mainAxisSpacing: 11,
                              childAspectRatio: 0.72,
                            ),
                        itemCount: books.length,
                        itemBuilder: (_, idx) {
                          final book = books[idx];
                          final isActive = book.id == activeId;
                          final coverCol = book.themeConfig.resolveCoverColor(
                            teamColor,
                          );
                          final darkCol =
                              Color.lerp(coverCol, Colors.black, 0.24) ??
                              coverCol;
                          final isLight = book.themeConfig.isLightCover(
                            coverCol,
                          );
                          final fg = isLight
                              ? const Color(0xFF0F172A)
                              : Colors.white;
                          final count = provider.photoCountForBook(book.id);

                          return GestureDetector(
                            onTap: () async {
                              await provider.selectPhotoBook(book.id);
                              if (!mounted) return;
                              setState(() {
                                _spreadIdx = 0;
                                _isBookOpen = false;
                              });
                              if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isActive
                                      ? teamColor
                                      : const Color(0xFFE2E8F0),
                                  width: isActive ? 2 : 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Container(
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEEF2F6),
                                        borderRadius: BorderRadius.circular(11),
                                      ),
                                      alignment: Alignment.center,
                                      child: Container(
                                        width: 86,
                                        height: 134,
                                        clipBehavior: Clip.antiAlias,
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              const BorderRadius.horizontal(
                                                left: Radius.circular(5),
                                                right: Radius.circular(11),
                                              ),
                                          gradient: LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: [coverCol, darkCol],
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: 0.22,
                                              ),
                                              blurRadius: 10,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Stack(
                                          children: [
                                            BinderCoverArtworkOverlay(
                                              texture:
                                                  book.themeConfig.coverTexture,
                                              deco: book.themeConfig.coverDeco,
                                              isLightCover: isLight,
                                            ),
                                            Row(
                                              children: [
                                                Container(
                                                  width: 12,
                                                  decoration: BoxDecoration(
                                                    color: Colors.black
                                                        .withValues(alpha: 0.2),
                                                    border: Border(
                                                      right: BorderSide(
                                                        color: Colors.white
                                                            .withValues(
                                                              alpha: 0.2,
                                                            ),
                                                      ),
                                                    ),
                                                  ),
                                                  child: Column(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .spaceEvenly,
                                                    children: List.generate(
                                                      3,
                                                      (_) => Container(
                                                        width: 4,
                                                        height: 4,
                                                        decoration:
                                                            const BoxDecoration(
                                                              shape: BoxShape
                                                                  .circle,
                                                              color: Color(
                                                                0xFFE2E8F0,
                                                              ),
                                                            ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                Expanded(
                                                  child: Padding(
                                                    padding:
                                                        const EdgeInsets.all(7),
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .spaceBetween,
                                                      children: [
                                                        Text(
                                                          'PHOTO BOOK',
                                                          style: TextStyle(
                                                            fontSize: 7,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            color: fg
                                                                .withValues(
                                                                  alpha: 0.85,
                                                                ),
                                                          ),
                                                        ),
                                                        Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            Text(
                                                              book.title,
                                                              maxLines: 2,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                              style: TextStyle(
                                                                fontSize: 10.5,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w900,
                                                                color: fg,
                                                                height: 1.2,
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                              height: 2,
                                                            ),
                                                            Text(
                                                              '${book.themeConfig.photoSlotStyle.label} · $count장',
                                                              maxLines: 1,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                              style: TextStyle(
                                                                fontSize: 8,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700,
                                                                color: fg
                                                                    .withValues(
                                                                      alpha:
                                                                          0.88,
                                                                    ),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          book.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF111827),
                                          ),
                                        ),
                                      ),
                                      PopupMenuButton<String>(
                                        padding: EdgeInsets.zero,
                                        icon: const Icon(
                                          Icons.more_horiz_rounded,
                                          size: 18,
                                          color: Color(0xFF64748B),
                                        ),
                                        onSelected: (val) async {
                                          if (val == 'rename') {
                                            await _showCreateOrRenamePhotoBookDialog(
                                              sheetCtx,
                                              teamColor: teamColor,
                                              provider: provider,
                                              editingBook: book,
                                            );
                                          } else if (val == 'delete') {
                                            final ok =
                                                await showDeleteConfirmDialog(
                                                  sheetCtx,
                                                  title: '포토북 삭제',
                                                  message:
                                                      '[${book.title}] 포토북을 삭제할까요?\n포함된 사진은 기본 포토북으로 이동됩니다.',
                                                );
                                            if (ok) {
                                              await provider.deletePhotoBook(
                                                book.id,
                                              );
                                            }
                                          }
                                        },
                                        itemBuilder: (_) => [
                                          const PopupMenuItem(
                                            value: 'rename',
                                            child: Text('이름 변경'),
                                          ),
                                          if (!book.isDefault)
                                            const PopupMenuItem(
                                              value: 'delete',
                                              child: Text(
                                                '삭제',
                                                style: TextStyle(
                                                  color: Colors.redAccent,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  if (isActive)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: teamColor.withValues(
                                          alpha: 0.12,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        '열람 중',
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w800,
                                          color: teamColor,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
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
  }

  Future<void> _showCreatePhotoBookSheet(
    BuildContext parentCtx, {
    required Color teamColor,
    required TicketBookProvider provider,
  }) async {
    final selectedTeam = context.read<TeamProvider>().selectedTeam;
    final teamName = selectedTeam?.symplename ?? 'ILU';
    final logoPath = selectedTeam?.logoPath;
    final ctrl = TextEditingController();
    TicketBookThemeConfig draft = const TicketBookThemeConfig(
      coverTitle: '새 직관 포토북',
    );
    const colorChoices = <(int?, String)>[
      (null, '내 구단'),
      (0xFFDB2777, '로즈 핑크'),
      (0xFF047857, '포레스트'),
      (0xFF6D28D9, '라벤더'),
      (0xFFF8FAFC, '화이트'),
      (0xFF1E293B, '네이비'),
      (0xFF18181B, '차콜'),
      (0xFFB45309, '골드'),
    ];
    const titlePresets = [
      '최애 포카 탑꾸북 🎀',
      '2026 가을야구북 💙',
      '잠실 먹방·치맥북 🍗',
      '원정 투어 기록북 ✈️',
    ];
    const texLabels = <BinderCoverTexture, String>{
      BinderCoverTexture.classic: '클래식',
      BinderCoverTexture.pinstripe: '핀스트라이프',
      BinderCoverTexture.quilted: '퀼팅',
      BinderCoverTexture.metallic: '메탈릭',
    };
    const decoLabels = <BinderCoverDeco, String>{
      BinderCoverDeco.none: '없음',
      BinderCoverDeco.goldBracket: '골드 브래킷',
      BinderCoverDeco.stitch: '스티치',
      BinderCoverDeco.stamp: '스탬프',
    };
    const starterSlots = [
      PhotoSlotStyle.polaroid,
      PhotoSlotStyle.toploader,
      PhotoSlotStyle.diary,
      PhotoSlotStyle.film,
    ];

    final created = await showModalBottomSheet<bool>(
      context: parentCtx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            final coverCol = draft.resolveCoverColor(teamColor);
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
              ),
              child: Container(
                height: MediaQuery.of(sheetCtx).size.height * 0.88,
                decoration: const BoxDecoration(
                  color: Color(0xFFF9FAFC),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          border: Border(
                            bottom: BorderSide(color: Color(0xFFE2E8F0)),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Text(
                              '새 포토북 만들기',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF111827),
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: () => Navigator.pop(sheetCtx, false),
                              icon: const Icon(Icons.close_rounded, size: 20),
                            ),
                          ],
                        ),
                      ),
                      // 상단 실시간 3D 표지 프리뷰 (실제 포토북 표지 비율 0.64 동일 적용)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFE2E8F0), Color(0xFFCBD5E1)],
                          ),
                        ),
                        alignment: Alignment.center,
                        child: SizedBox(
                          height: 230,
                          child: AspectRatio(
                            aspectRatio: 0.64,
                            child: _ClosedBinderCover(
                              teamColor: coverCol,
                              teamName: teamName,
                              logoPath: logoPath,
                              ticketCount: 0,
                              isPhotoMode: true,
                              themeConfig: draft,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '포토북 이름',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: ctrl,
                                maxLength: 18,
                                onChanged: (v) => setSheetState(
                                  () => draft = draft.copyWith(
                                    coverTitle: v.trim().isEmpty
                                        ? '새 직관 포토북'
                                        : v,
                                  ),
                                ),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                                decoration: InputDecoration(
                                  hintText: '예: 최애 포카 탑꾸북 🎀',
                                  counterText: '',
                                  isDense: true,
                                  filled: true,
                                  fillColor: Colors.white,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(11),
                                    borderSide: const BorderSide(
                                      color: Color(0xFFE2E8F0),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              SizedBox(
                                height: 28,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: titlePresets.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(width: 6),
                                  itemBuilder: (_, idx) {
                                    final t = titlePresets[idx];
                                    return GestureDetector(
                                      onTap: () => setSheetState(() {
                                        ctrl.text = t;
                                        draft = draft.copyWith(coverTitle: t);
                                      }),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFFE2E8F0),
                                          ),
                                        ),
                                        child: Text(
                                          t,
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF334155),
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                '표지 컬러',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(height: 7),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: colorChoices.map((c) {
                                  final col = c.$1 == null
                                      ? teamColor
                                      : Color(c.$1!);
                                  final sel = draft.coverColorValue == c.$1;
                                  final isLightDot = col.computeLuminance() > 0.7;
                                  return GestureDetector(
                                    onTap: () => setSheetState(
                                      () => draft = c.$1 == null
                                          ? draft.copyWith(clearCoverColor: true)
                                          : draft.copyWith(
                                              coverColorValue: c.$1,
                                            ),
                                    ),
                                    child: Container(
                                      width: 30,
                                      height: 30,
                                      decoration: BoxDecoration(
                                        color: col,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: sel
                                              ? const Color(0xFF111827)
                                              : const Color(0xFFE2E8F0),
                                          width: sel ? 2.5 : 1.2,
                                        ),
                                      ),
                                      child: sel
                                          ? Icon(
                                              Icons.check_rounded,
                                              size: 16,
                                              color: isLightDot
                                                  ? Colors.black87
                                                  : Colors.white,
                                            )
                                          : null,
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                '표지 텍스처',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: BinderCoverTexture.values.map((tex) {
                                  final sel = draft.coverTexture == tex;
                                  return Expanded(
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        right: tex != BinderCoverTexture.metallic
                                            ? 5
                                            : 0,
                                      ),
                                      child: GestureDetector(
                                        onTap: () => setSheetState(
                                          () => draft = draft.copyWith(
                                            coverTexture: tex,
                                          ),
                                        ),
                                        child: Container(
                                          height: 30,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: sel ? teamColor : Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              9,
                                            ),
                                            border: Border.all(
                                              color: sel
                                                  ? teamColor
                                                  : const Color(0xFFE2E8F0),
                                            ),
                                          ),
                                          child: Text(
                                            texLabels[tex]!,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800,
                                              color: sel
                                                  ? Colors.white
                                                  : const Color(0xFF334155),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                '표지 데코',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: BinderCoverDeco.values.map((deco) {
                                  final sel = draft.coverDeco == deco;
                                  return Expanded(
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        right: deco != BinderCoverDeco.stamp
                                            ? 5
                                            : 0,
                                      ),
                                      child: GestureDetector(
                                        onTap: () => setSheetState(
                                          () => draft = draft.copyWith(
                                            coverDeco: deco,
                                          ),
                                        ),
                                        child: Container(
                                          height: 30,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: sel ? teamColor : Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              9,
                                            ),
                                            border: Border.all(
                                              color: sel
                                                  ? teamColor
                                                  : const Color(0xFFE2E8F0),
                                            ),
                                          ),
                                          child: Text(
                                            decoLabels[deco]!,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800,
                                              color: sel
                                                  ? Colors.white
                                                  : const Color(0xFF334155),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                '시작 속지 무드',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: starterSlots.map((st) {
                                  final sel = draft.photoSlotStyle == st;
                                  return Expanded(
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        right: st != starterSlots.last ? 5 : 0,
                                      ),
                                      child: GestureDetector(
                                        onTap: () => setSheetState(
                                          () => draft = draft.copyWith(
                                            photoSlotStyle: st,
                                          ),
                                        ),
                                        child: Container(
                                          height: 30,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: sel ? teamColor : Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              9,
                                            ),
                                            border: Border.all(
                                              color: sel
                                                  ? teamColor
                                                  : const Color(0xFFE2E8F0),
                                            ),
                                          ),
                                          child: Text(
                                            st.label,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800,
                                              color: sel
                                                  ? Colors.white
                                                  : const Color(0xFF334155),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          border: Border(
                            top: BorderSide(color: Color(0xFFE2E8F0)),
                          ),
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () => Navigator.pop(sheetCtx, true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: teamColor,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              '이 표지로 포토북 만들기',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (created == true) {
      await provider.createPhotoBook(
        title: ctrl.text,
        initialTheme: draft,
      );
      if (mounted) {
        setState(() {
          _spreadIdx = 0;
          _isBookOpen = false;
        });
      }
    }
    ctrl.dispose();
  }

  Future<void> _showCreateOrRenamePhotoBookDialog(
    BuildContext parentCtx, {
    required Color teamColor,
    required TicketBookProvider provider,
    PhotoBookAlbum? editingBook,
  }) async {
    final ctrl = TextEditingController(text: editingBook?.title ?? '');
    int? pickedColorVal = editingBook?.themeConfig.coverColorValue;
    const colorChoices = <(int?, String)>[
      (null, '내 구단'),
      (0xFFDB2777, '핑크'),
      (0xFF047857, '포레스트'),
      (0xFF1E293B, '네이비'),
      (0xFFB45309, '골드'),
    ];

    final confirmed = await showDialog<bool>(
      context: parentCtx,
      builder: (dCtx) {
        return StatefulBuilder(
          builder: (dCtx, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: Text(
                editingBook == null ? '새 포토북 만들기' : '포토북 이름 변경',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: ctrl,
                    maxLength: 18,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: '예: 최애 포카 탑꾸북 🎀',
                      counterText: '',
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  if (editingBook == null) ...[
                    const SizedBox(height: 12),
                    const Text(
                      '표지 컬러',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: colorChoices.map((c) {
                        final col = c.$1 == null ? teamColor : Color(c.$1!);
                        final sel = pickedColorVal == c.$1;
                        return GestureDetector(
                          onTap: () =>
                              setDialogState(() => pickedColorVal = c.$1),
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: col,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: sel ? Colors.black : Colors.white,
                                width: sel ? 2.5 : 1.5,
                              ),
                            ),
                            child: sel
                                ? const Icon(
                                    Icons.check_rounded,
                                    size: 15,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dCtx, false),
                  child: const Text('취소'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(dCtx, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: teamColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(editingBook == null ? '만들기' : '저장'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed == true) {
      if (editingBook != null) {
        await provider.renamePhotoBook(editingBook.id, ctrl.text);
      } else {
        await provider.createPhotoBook(
          title: ctrl.text,
          initialTheme: TicketBookThemeConfig(coverColorValue: pickedColorVal),
        );
        if (mounted) {
          setState(() {
            _spreadIdx = 0;
            _isBookOpen = false;
          });
        }
      }
    }
    ctrl.dispose();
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
    required bool canAdd,
  }) {
    final themeConfig = _isPhotoBook
        ? context.watch<TicketBookProvider>().activePhotoThemeConfig
        : context.watch<TicketBookProvider>().themeConfig;
    final slotsPerPage = _slotsPerPage(themeConfig);
    final int leftStart = _spreadIdx * (slotsPerPage * 2);
    final int rightStart = leftStart + slotsPerPage;
    List<TicketBookModel?> slicePhotos(int start) => List.generate(
      slotsPerPage,
      (i) => (start + i) < tickets.length ? tickets[start + i] : null,
    );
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
                  isPhotoMode: _isPhotoBook,
                  pagePhotos: _isPhotoBook ? slicePhotos(leftStart) : null,
                  onPhotoItemTap: _isPhotoBook
                      ? (item) => item != null
                            ? _openTicketDetail(item, records)
                            : _startPhotoAddFlow()
                      : null,
                  isUploading:
                      _isPhotoBook &&
                      _isMultiUploading &&
                      _uploadingSlotIndex == displayedLeftNum - 1,
                  showTapHint: !_isFlipping,
                  onPageTap: () => _turnPrev(tickets),
                  onTicketTap: displayedLeft != null
                      ? () => _openTicketDetail(displayedLeft, records)
                      : (_isPhotoBook
                            ? _startPhotoAddFlow
                            : _startTicketScanFlow),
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
                  isPhotoMode: _isPhotoBook,
                  pagePhotos: _isPhotoBook ? slicePhotos(rightStart) : null,
                  onPhotoItemTap: _isPhotoBook
                      ? (item) => item != null
                            ? _openTicketDetail(item, records)
                            : _startPhotoAddFlow()
                      : null,
                  isUploading:
                      _isPhotoBook &&
                      _isMultiUploading &&
                      _uploadingSlotIndex == displayedRightNum - 1,
                  showTapHint: !_isFlipping && !isLastSpread,
                  onPageTap: !isLastSpread
                      ? () => _turnNext(tickets, canAdd: canAdd)
                      : null,
                  onTicketTap: displayedRight != null
                      ? () => _openTicketDetail(displayedRight, records)
                      : (_isPhotoBook
                            ? _startPhotoAddFlow
                            : _startTicketScanFlow),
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
                                isPhotoMode: _isPhotoBook,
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
                              isPhotoMode: _isPhotoBook,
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
  final bool isPhotoMode;
  final TicketBookThemeConfig themeConfig;

  const _ClosedBinderCover({
    required this.teamColor,
    required this.logoPath,
    required this.teamName,
    required this.ticketCount,
    this.isPhotoMode = false,
    this.themeConfig = const TicketBookThemeConfig(),
  });

  @override
  Widget build(BuildContext context) {
    final isLightCover = themeConfig.isLightCover(teamColor);
    final darkShade = isLightCover
        ? const Color(0xFFE2E8F0)
        : (Color.lerp(teamColor, Colors.black, 0.45) ?? teamColor);
    final fg = isLightCover ? const Color(0xFF0F172A) : Colors.white;
    final subFg = isLightCover
        ? const Color(0xFF475569)
        : Colors.white.withValues(alpha: 0.78);
    final customTitle = themeConfig.coverTitle?.trim() ?? '';
    final displayTitle = customTitle.isNotEmpty
        ? customTitle
        : (isPhotoMode ? '직관 포토북' : '직관 티켓북');
    return ClipRRect(
      borderRadius: const BorderRadius.horizontal(
        left: Radius.circular(6),
        right: Radius.circular(18),
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [teamColor, darkShade],
          ),
          boxShadow: [
            BoxShadow(
              color: darkShade.withValues(alpha: 0.45),
              blurRadius: 22,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Stack(
          children: [
            BinderCoverArtworkOverlay(
              texture: themeConfig.coverTexture,
              deco: themeConfig.coverDeco,
              isLightCover: isLightCover,
            ),
            if (themeConfig.coverDeco == BinderCoverDeco.none)
              Positioned.fill(
                child: Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(3),
                      right: Radius.circular(12),
                    ),
                    border: Border.all(
                      color: isLightCover
                          ? const Color(0xFF131D36).withValues(alpha: 0.14)
                          : Colors.white.withValues(alpha: 0.28),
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
                      Colors.white.withValues(
                        alpha: isLightCover ? 0.35 : 0.22,
                      ),
                      Colors.black.withValues(
                        alpha: isLightCover ? 0.12 : 0.32,
                      ),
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
                      color: isLightCover
                          ? const Color(0xFF131D36).withValues(alpha: 0.08)
                          : Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: isLightCover
                            ? const Color(0xFF131D36).withValues(alpha: 0.2)
                            : Colors.white.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Text(
                      isPhotoMode ? 'PHOTO BINDER' : 'TICKET BINDER',
                      style: TextStyle(
                        color: fg,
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
                          color: Colors.white.withValues(alpha: 0.95),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFFD4AF37),
                            width: 2.5,
                          ),
                        ),
                        child: logoPath != null && logoPath!.isNotEmpty
                            ? Image.asset(logoPath!, fit: BoxFit.contain)
                            : Icon(
                                isPhotoMode
                                    ? Icons.photo_library_outlined
                                    : Icons.confirmation_number_outlined,
                                color: teamColor,
                                size: 30,
                              ),
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          displayTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: fg,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isPhotoMode
                            ? '$teamName · $ticketCount PHOTOS'
                            : '$teamName · $ticketCount TICKETS',
                        style: TextStyle(
                          color: subFg,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '👆 탭하여 책 펼치기',
                    style: TextStyle(
                      color: isLightCover
                          ? const Color(0xFFB45309)
                          : const Color(0xFFFFE49E),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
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
            width: 14,
            height: 6.5,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(99),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFF8FAFC),
                  Color(0xFF94A3B8),
                  Color(0xFF475569),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.34),
                  blurRadius: 2.5,
                  offset: const Offset(0, 1.2),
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
  final bool isPhotoMode;
  final List<TicketBookModel?>? pagePhotos;
  final ValueChanged<TicketBookModel?>? onPhotoItemTap;
  final bool isUploading;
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
    this.isPhotoMode = false,
    this.pagePhotos,
    this.onPhotoItemTap,
    this.isUploading = false,
    this.tapHint,
    this.onPageTap,
    this.onTicketTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeConfig = isPhotoMode
        ? context.watch<TicketBookProvider>().activePhotoThemeConfig
        : context.watch<TicketBookProvider>().themeConfig;
    final photoStyle = themeConfig.photoSlotStyle;
    final bool isPhotoFilm = isPhotoMode && photoStyle == PhotoSlotStyle.film;
    final bool isPhotoDiyDark =
        isPhotoMode &&
        photoStyle == PhotoSlotStyle.diyPhoto &&
        (themeConfig.photoDiyTint == PhotoDiyTint.dark ||
            themeConfig.photoDiyTint == PhotoDiyTint.team);
    final Color leafBgColor = !isPhotoMode
        ? (isDark ? const Color(0xFF0F172A) : Colors.white)
        : switch (photoStyle) {
            PhotoSlotStyle.toploader => const Color(0xFFFDF2F8),
            PhotoSlotStyle.diary => const Color(0xFFFFFDF7),
            PhotoSlotStyle.film => const Color(0xFF111827),
            _ => isDark ? const Color(0xFF0F172A) : Colors.white,
          };
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onPageTap,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: leafBgColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Stack(
          children: [
            if (isPhotoMode && photoStyle == PhotoSlotStyle.diyPhoto) ...[
              Positioned.fill(
                child: ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(
                    sigmaX: themeConfig.photoDiyBlur,
                    sigmaY: themeConfig.photoDiyBlur,
                  ),
                  child:
                      (themeConfig.photoDiyBgPath != null &&
                          File(themeConfig.photoDiyBgPath!).existsSync())
                      ? Image.file(
                          File(themeConfig.photoDiyBgPath!),
                          fit: BoxFit.cover,
                        )
                      : const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFFFDE68A),
                                Color(0xFFFCA5A5),
                                Color(0xFF93C5FD),
                              ],
                            ),
                          ),
                        ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: switch (themeConfig.photoDiyTint) {
                      PhotoDiyTint.glass => Colors.white.withValues(
                        alpha: themeConfig.photoDiyTintOpacity,
                      ),
                      PhotoDiyTint.cream => const Color(
                        0xFFFDF6E8,
                      ).withValues(alpha: themeConfig.photoDiyTintOpacity),
                      PhotoDiyTint.team => teamColor.withValues(
                        alpha: themeConfig.photoDiyTintOpacity,
                      ),
                      PhotoDiyTint.dark => const Color(
                        0xFF0F172A,
                      ).withValues(alpha: themeConfig.photoDiyTintOpacity),
                      PhotoDiyTint.none => Colors.transparent,
                    },
                  ),
                ),
              ),
            ],
            if (isPhotoMode && photoStyle == PhotoSlotStyle.stadium) ...[
              Positioned.fill(
                child: ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: 2.5, sigmaY: 2.5),
                  child: Image.asset(
                    TicketBookThemeConfig.resolveStadiumAsset(
                          ticket?.stadium,
                        ) ??
                        'assets/images/stadium/jamsil.jpg',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.62),
                  ),
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(7, 8, 7, 7),
              child: Column(
                children: [
                  Expanded(
                    child:
                        (isPhotoMode &&
                            themeConfig.photoPageLayout !=
                                PhotoPageLayout.single)
                        ? _buildMultiPhotoPocket(
                            isDark,
                            themeConfig,
                            pagePhotos ?? [ticket],
                          )
                        : GestureDetector(
                            onTap: onTicketTap,
                            child: ticket == null
                                ? Container(
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: isUploading
                                            ? teamColor
                                            : teamColor.withOpacity(0.7),
                                        width: isUploading ? 1.8 : 1.4,
                                      ),
                                      color: isUploading
                                          ? teamColor.withOpacity(0.10)
                                          : teamColor.withOpacity(0.05),
                                    ),
                                    child: isUploading
                                        ? Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              SizedBox(
                                                width: 24,
                                                height: 24,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2.6,
                                                      color: teamColor,
                                                    ),
                                              ),
                                              const SizedBox(height: 8),
                                              Text(
                                                '불러오는 중...',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w800,
                                                  color: teamColor,
                                                ),
                                              ),
                                            ],
                                          )
                                        : Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                isPhotoMode
                                                    ? Icons
                                                          .add_photo_alternate_outlined
                                                    : Icons
                                                          .add_a_photo_outlined,
                                                color: teamColor,
                                                size: 26,
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                isPhotoMode
                                                    ? '첫 번째 빈 포켓\n날짜 입력 후 사진 추가'
                                                    : '실물 티켓\n스캔해서 보관하기',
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
                                : isPhotoMode
                                ? _buildPolaroidPocket(isDark, themeConfig)
                                : Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: Colors.blueGrey.withOpacity(
                                          0.32,
                                        ),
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
                                            placeholder: (_, __) =>
                                                const Center(
                                                  child:
                                                      CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                      ),
                                                ),
                                            errorWidget: (_, __, ___) =>
                                                const Center(
                                                  child: Icon(
                                                    Icons
                                                        .confirmation_number_outlined,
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
                                                    Colors.white.withOpacity(
                                                      0.24,
                                                    ),
                                                    Colors.transparent,
                                                    Colors.white.withOpacity(
                                                      0.1,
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
                              ? 'P.${pageNum.toString().padLeft(2, '0')} · 빈 슬롯'
                              : (ticket!.stadium.isNotEmpty
                                    ? 'P.${pageNum.toString().padLeft(2, '0')} · ${ticket!.stadium}'
                                    : 'P.${pageNum.toString().padLeft(2, '0')}'),
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: (isPhotoFilm || isPhotoDiyDark)
                                ? Colors.white70
                                : Colors.grey,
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
                      if (isPhotoMode &&
                          (themeConfig.baseballMemo?.isEnabled ?? false)) ...[
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () {
                            showDialog<void>(
                              context: context,
                              builder: (ctx) => Dialog(
                                backgroundColor: Colors.transparent,
                                child: SizedBox(
                                  height: 360,
                                  child: BaseballMemoSheetWidget(
                                    data: themeConfig.baseballMemo!,
                                  ),
                                ),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: teamColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              '📋 다이어리',
                              style: TextStyle(
                                color: teamColor,
                                fontSize: 8,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (isPhotoMode && themeConfig.photoDakkuLayers.isNotEmpty)
              Positioned.fill(
                child: IgnorePointer(
                  child: DakkuCanvasOverlay(
                    layers: themeConfig.photoDakkuLayers,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMultiPhotoPocket(
    bool isDark,
    TicketBookThemeConfig themeConfig,
    List<TicketBookModel?> slots,
  ) {
    final style = themeConfig.photoSlotStyle;
    final layout = themeConfig.photoPageLayout;
    final bool isFilm = style == PhotoSlotStyle.film;
    final Color cardBg = switch (style) {
      PhotoSlotStyle.toploader => const Color(0xFFFDF2F8),
      PhotoSlotStyle.diary => const Color(0xFFFFFDF7),
      PhotoSlotStyle.film => const Color(0xFF1E293B),
      _ => isDark ? const Color(0xFF1E293B) : Colors.white,
    };
    final Color borderColor = switch (style) {
      PhotoSlotStyle.toploader => const Color(
        0xFFF472B6,
      ).withValues(alpha: 0.75),
      PhotoSlotStyle.diary => teamColor.withValues(alpha: 0.35),
      PhotoSlotStyle.film => Colors.white.withValues(alpha: 0.24),
      _ => Colors.blueGrey.withValues(alpha: isDark ? 0.35 : 0.22),
    };

    Widget slotTile(int idx) {
      final item = idx < slots.length ? slots[idx] : null;
      return GestureDetector(
        onTap: () => onPhotoItemTap?.call(item),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(isFilm ? 3 : 6),
            color: item == null
                ? teamColor.withValues(alpha: 0.06)
                : Colors.transparent,
            border: Border.all(
              color: item == null
                  ? teamColor.withValues(alpha: 0.32)
                  : (style == PhotoSlotStyle.toploader
                        ? const Color(0xFFF472B6).withValues(alpha: 0.6)
                        : Colors.white),
              width: item == null ? 1 : 1.2,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: item == null
              ? Center(
                  child: Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 16,
                    color: teamColor.withValues(alpha: 0.75),
                  ),
                )
              : CachedNetworkImage(
                  imageUrl: item.imageUrl,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => const Center(
                    child: CircularProgressIndicator(strokeWidth: 1.5),
                  ),
                  errorWidget: (_, __, ___) =>
                      const Center(child: Icon(Icons.photo_outlined, size: 16)),
                ),
        ),
      );
    }

    Widget gridBody;
    switch (layout) {
      case PhotoPageLayout.grid2x2:
        gridBody = Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(child: slotTile(0)),
                  const SizedBox(width: 4),
                  Expanded(child: slotTile(1)),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: Row(
                children: [
                  Expanded(child: slotTile(2)),
                  const SizedBox(width: 4),
                  Expanded(child: slotTile(3)),
                ],
              ),
            ),
          ],
        );
        break;
      case PhotoPageLayout.collage1plus2:
        gridBody = Row(
          children: [
            Expanded(flex: 3, child: slotTile(0)),
            const SizedBox(width: 4),
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  Expanded(child: slotTile(1)),
                  const SizedBox(height: 4),
                  Expanded(child: slotTile(2)),
                ],
              ),
            ),
          ],
        );
        break;
      case PhotoPageLayout.timeline3:
      case PhotoPageLayout.single:
        gridBody = Column(
          children: [
            Expanded(child: slotTile(0)),
            const SizedBox(height: 4),
            Expanded(child: slotTile(1)),
            const SizedBox(height: 4),
            Expanded(child: slotTile(2)),
          ],
        );
        break;
    }

    final firstFilled = slots.whereType<TicketBookModel>().firstOrNull;
    final caption = themeConfig.photoCaption.trim().isNotEmpty
        ? themeConfig.photoCaption.trim()
        : (firstFilled?.date ?? layout.label);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(5, 6, 5, 7),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(isFilm ? 6 : 10),
            border: Border.all(
              color: borderColor,
              width: style == PhotoSlotStyle.toploader ? 1.8 : 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            children: [
              Expanded(child: gridBody),
              const SizedBox(height: 5),
              Text(
                caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: isFilm
                      ? Colors.white
                      : (isDark ? Colors.white70 : const Color(0xFF334155)),
                ),
              ),
            ],
          ),
        ),
        if (style == PhotoSlotStyle.diary)
          Positioned(
            top: -5,
            left: 18,
            right: 18,
            child: Container(
              height: 10,
              decoration: BoxDecoration(
                color: teamColor.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(2),
              ),
              alignment: Alignment.center,
              child: const Text(
                'ILU DIARY TAPE',
                style: TextStyle(
                  fontSize: 6,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),
        if (style == PhotoSlotStyle.toploader) ...[
          const Positioned(
            top: 2,
            left: 4,
            child: Text('🎀', style: TextStyle(fontSize: 10)),
          ),
          const Positioned(
            bottom: 18,
            right: 4,
            child: Text('✨', style: TextStyle(fontSize: 10)),
          ),
        ],
        if (themeConfig.photoSticker.isNotEmpty)
          Positioned(
            top: 4,
            right: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                themeConfig.photoSticker,
                style: const TextStyle(
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111827),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPolaroidPocket(bool isDark, TicketBookThemeConfig themeConfig) {
    final item = ticket!;
    final style = themeConfig.photoSlotStyle;
    final isLandscape = item.isLandscape;
    final caption = themeConfig.photoCaption.trim().isNotEmpty
        ? themeConfig.photoCaption.trim()
        : ((item.memo != null && item.memo!.trim().isNotEmpty)
              ? item.memo!.trim()
              : item.date);

    final photoWidget = ClipRRect(
      borderRadius: BorderRadius.circular(style == PhotoSlotStyle.film ? 3 : 6),
      child: CachedNetworkImage(
        imageUrl: item.imageUrl,
        fit: BoxFit.cover,
        placeholder: (_, __) =>
            const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        errorWidget: (_, __, ___) =>
            const Center(child: Icon(Icons.photo_outlined)),
      ),
    );

    final bool isFilm = style == PhotoSlotStyle.film;
    final Color cardBg = switch (style) {
      PhotoSlotStyle.toploader => const Color(0xFFFDF2F8),
      PhotoSlotStyle.diary => const Color(0xFFFFFDF7),
      PhotoSlotStyle.film => const Color(0xFF1E293B),
      _ => isDark ? const Color(0xFF1E293B) : Colors.white,
    };
    final Color borderColor = switch (style) {
      PhotoSlotStyle.toploader => const Color(
        0xFFF472B6,
      ).withValues(alpha: 0.75),
      PhotoSlotStyle.diary => teamColor.withValues(alpha: 0.35),
      PhotoSlotStyle.film => Colors.white.withValues(alpha: 0.24),
      _ => Colors.blueGrey.withValues(alpha: isDark ? 0.35 : 0.22),
    };

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(isFilm ? 6 : 10),
            border: Border.all(
              color: borderColor,
              width: style == PhotoSlotStyle.toploader ? 1.8 : 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLandscape)
                AspectRatio(aspectRatio: 4 / 3, child: photoWidget)
              else
                Expanded(
                  child: Center(
                    child: AspectRatio(
                      aspectRatio:
                          (item.aspectRatio != null && item.aspectRatio! < 0.9)
                          ? 3 / 4
                          : 1.0,
                      child: photoWidget,
                    ),
                  ),
                ),
              const SizedBox(height: 6),
              Text(
                caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  color: isFilm
                      ? Colors.white
                      : (isDark ? Colors.white70 : const Color(0xFF334155)),
                ),
              ),
            ],
          ),
        ),
        if (style == PhotoSlotStyle.diary)
          Positioned(
            top: -5,
            left: 18,
            right: 18,
            child: Container(
              height: 11,
              decoration: BoxDecoration(
                color: teamColor.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(2),
              ),
              alignment: Alignment.center,
              child: const Text(
                'ILU DIARY TAPE',
                style: TextStyle(
                  fontSize: 6.5,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),
        if (style == PhotoSlotStyle.toploader) ...[
          const Positioned(
            top: 2,
            left: 4,
            child: Text('🎀', style: TextStyle(fontSize: 10)),
          ),
          const Positioned(
            bottom: 18,
            right: 4,
            child: Text('✨', style: TextStyle(fontSize: 10)),
          ),
        ],
        if (themeConfig.photoSticker.isNotEmpty)
          Positioned(
            top: 4,
            right: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Text(
                themeConfig.photoSticker,
                style: const TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111827),
                ),
              ),
            ),
          ),
      ],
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
