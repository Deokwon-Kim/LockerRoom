import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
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
import 'package:lockerroom/services/rewarded_ad_service.dart';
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
  bool _gridProUnlocked = false;
  bool get _isGridUnlocked =>
      _gridProUnlocked || context.read<TicketBookProvider>().gridProUnlocked;

  TicketBookModel? _flipFrontTicket;
  TicketBookModel? _flipBackTicket;
  int _flipFrontNum = 1;
  int _flipBackNum = 2;

  @override
  void initState() {
    super.initState();
    _isPhotoBook = widget.initialIsPhotoBook;
    _loadGridProUnlock();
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
    if (!_isPhotoBook) {
      return 8;
    }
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

  Future<void> _turnNext(
    List<TicketBookModel> tickets, {
    required bool canAdd,
  }) async {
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
    if (!_isPhotoBook &&
        themeConfig.ticketGridMode == TicketGridMode.grid4x4 &&
        (_spreadIdx + 1) * 8 >= 16 &&
        !_isGridUnlocked) {
      final ok = await _ensureGridProUnlocked('4×4 포켓 17장 이상 무제한 확장');
      if (!ok || !mounted) return;
    }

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
      await _showRefillTicketPageSheet();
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
    final isGrid4x4 = !_isPhotoBook;
    final myTeamName =
        context.read<TeamProvider>().selectedTeam?.symplename ?? '내 팀';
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
                              child: ClosedBinderCover(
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
    final isGrid4x4 = !_isPhotoBook;
    final myTeamName =
        context.read<TeamProvider>().selectedTeam?.symplename ?? '내 팀';
    final slotsPerPage = _slotsPerPage(themeConfig);
    final totalSpreads = isGrid4x4
        ? math.max(1, ((tickets.length + (canAdd ? 1 : 0)) / 8).ceil())
        : _totalSpreads(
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
                    child: !_isPhotoBook
                        ? _buildWide4x2BinderBook(
                            tickets: tickets,
                            records: records,
                            themeConfig: themeConfig,
                            teamColor: teamColor,
                            teamName: selectedTeam?.symplename ?? '내 팀',
                            logoPath: selectedTeam?.logoPath,
                            canAdd: ticketProvider.canAddTicket,
                            yearLabel: '${DateTime.now().year}',
                          )
                        : Stack(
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
                                                          _coverController
                                                              .value,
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
                                                            opacity: coverT
                                                                .clamp(
                                                                  0.0,
                                                                  1.0,
                                                                ),
                                                            child: Transform.scale(
                                                              scale:
                                                                  0.96 +
                                                                  0.04 * coverT,
                                                              child: GestureDetector(
                                                                onHorizontalDragEnd: (details) {
                                                                  final vx =
                                                                      details
                                                                          .primaryVelocity ??
                                                                      0;
                                                                  if (vx <
                                                                      -250) {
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
                                                                  tickets:
                                                                      tickets,
                                                                  records:
                                                                      records,
                                                                  teamColor:
                                                                      teamColor,
                                                                  leftTicket:
                                                                      leftTicket,
                                                                  rightTicket:
                                                                      rightTicket,
                                                                  leftNum:
                                                                      leftIdx +
                                                                      1,
                                                                  rightNum:
                                                                      rightIdx +
                                                                      1,
                                                                  totalSpreads:
                                                                      totalSpreads,
                                                                  canAdd:
                                                                      canAdd,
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
                                                              width:
                                                                  bookWidth *
                                                                  0.5,
                                                              child: IgnorePointer(
                                                                ignoring:
                                                                    _isBookOpen,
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
                                                                    alignment:
                                                                        Alignment
                                                                            .centerLeft,
                                                                    transform: Matrix4.identity()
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
                                                                      child: ClosedBinderCover(
                                                                        teamColor:
                                                                            coverColor,
                                                                        logoPath:
                                                                            selectedTeam?.logoPath,
                                                                        teamName:
                                                                            selectedTeam?.symplename ??
                                                                            'ILU',
                                                                        ticketCount:
                                                                            tickets.length,
                                                                        isPhotoMode:
                                                                            _isPhotoBook,
                                                                        themeConfig:
                                                                            themeConfig,
                                                                        yearLabel:
                                                                            '${DateTime.now().year}',
                                                                        heroImageUrl:
                                                                            tickets.isNotEmpty
                                                                            ? tickets.first.imageUrl
                                                                            : null,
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
                                          duration: const Duration(
                                            milliseconds: 280,
                                          ),
                                          opacity: _isBookOpen ? 1 : 0,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color:
                                                  Theme.of(
                                                        context,
                                                      ).brightness ==
                                                      Brightness.dark
                                                  ? const Color(
                                                      0xFF151E2E,
                                                    ).withValues(alpha: 0.9)
                                                  : Colors.white.withValues(
                                                      alpha: 0.9,
                                                    ),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: Colors.blueGrey
                                                    .withValues(alpha: 0.2),
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.06),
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
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        999,
                                                      ),
                                                  child: Padding(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 6,
                                                          vertical: 2,
                                                        ),
                                                    child: Icon(
                                                      Icons
                                                          .chevron_left_rounded,
                                                      size: 18,
                                                      color:
                                                          context.textPrimary,
                                                    ),
                                                  ),
                                                ),
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 4,
                                                      ),
                                                  child: Text(
                                                    '${_spreadIdx + 1} / $totalSpreads 펼침',
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color:
                                                          context.textPrimary,
                                                    ),
                                                  ),
                                                ),
                                                InkWell(
                                                  onTap: _isBookOpen
                                                      ? () =>
                                                            _showFlipGuideDialog(
                                                              teamColor,
                                                            )
                                                      : null,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        999,
                                                      ),
                                                  child: Padding(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 4,
                                                          vertical: 2,
                                                        ),
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Text(
                                                          '· 탭/스와이프',
                                                          style: TextStyle(
                                                            fontSize: 10.5,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: context
                                                                .textSecondary,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          width: 3,
                                                        ),
                                                        Icon(
                                                          Icons
                                                              .help_outline_rounded,
                                                          size: 13,
                                                          color: context
                                                              .textSecondary,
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
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        999,
                                                      ),
                                                  child: Padding(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 6,
                                                          vertical: 2,
                                                        ),
                                                    child: Icon(
                                                      Icons
                                                          .chevron_right_rounded,
                                                      size: 18,
                                                      color:
                                                          _spreadIdx <
                                                              totalSpreads - 1
                                                          ? context.textPrimary
                                                          : context
                                                                .textSecondary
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
                                        if (_isBookOpen &&
                                            _showFlipGuideHint) ...[
                                          const SizedBox(height: 6),
                                          IgnorePointer(
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 5,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: const Color(
                                                  0xFF0F172A,
                                                ).withValues(alpha: 0.82),
                                                borderRadius:
                                                    BorderRadius.circular(999),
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

  Future<void> _loadGridProUnlock() async {
    final providerUnlocked = context.read<TicketBookProvider>().gridProUnlocked;
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _gridProUnlocked =
          providerUnlocked ||
          (prefs.getBool('ilu_ticket_grid_pro_unlocked') ?? false);
    });
  }

  Future<void> _showRefillTicketPageSheet() async {
    final ticketProvider = context.read<TicketBookProvider>();
    final teamColor =
        context.read<TeamProvider>().selectedTeam?.color ??
        const Color(0xFF131230);
    final nextPage = ticketProvider.unlockedTicketPages + 1;
    final nextCap = nextPage * TicketBookProvider.pocketsPerPage;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: ctx.cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ctx.borderColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'REFILL SHEET',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFB45309),
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '티켓북 속지가 모두 찼어요!',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: ctx.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '짧은 광고 1편을 시청하면 새 클리어 속지 1장(+8포켓)을 바로 끼워 드려요.\n해금 후 PAGE ${nextPage.toString().padLeft(2, '0')} (최대 $nextCap장)까지 보관할 수 있습니다.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: ctx.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: ctx.surfaceAltColor,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: ctx.borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '🎬 광고 보고 속지 리필',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                              color: ctx.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '1회 시청 시 +1페이지(8포켓)\n필요할 때마다 무료 확장',
                            style: TextStyle(
                              fontSize: 11,
                              height: 1.4,
                              color: ctx.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: teamColor.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: teamColor.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '👑 ILU PRO (예정)',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                              color: ctx.readableColor(teamColor),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '광고 없이 속지·티켓 무제한\n프리미엄 테마 모두 포함',
                            style: TextStyle(
                              fontSize: 11,
                              height: 1.4,
                              color: ctx.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: FilledButton.styleFrom(
                    backgroundColor: teamColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    '🎬 광고 보고 속지 1장(+8포켓) 추가하기',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true || !mounted) return;
    final rewarded = await RewardedAdService.instance.showRewardedAd();
    if (!mounted) return;
    if (!rewarded) {
      toastification.show(
        context: context,
        type: ToastificationType.info,
        title: const Text('광고를 불러오지 못했습니다'),
        description: const Text('잠시 후 다시 시도해주세요.'),
        autoCloseDuration: const Duration(seconds: 2),
      );
      return;
    }

    await ticketProvider.unlockOneExtraTicketPage();
    if (!mounted) return;
    setState(() {
      _spreadIdx = ticketProvider.unlockedTicketPages - 1;
    });
    toastification.show(
      context: context,
      type: ToastificationType.success,
      title: Text(
        '새 속지 PAGE ${ticketProvider.unlockedTicketPages.toString().padLeft(2, '0')} (+8포켓)이 추가되었습니다!',
      ),
      autoCloseDuration: const Duration(seconds: 2),
    );
  }

  Future<bool> _ensureGridProUnlocked(String featureName) async {
    if (_isGridUnlocked) return true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          '✨ 스페셜 컬렉션 무료 열기',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
        ),
        content: Text(
          '$featureName 기능은 짧은 보상형 광고 1편만 보시면 결제 없이 무료로 영구 해금됩니다!',
          style: const TextStyle(fontSize: 13.5, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('취소'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('🎬 광고 보고 무료 해금'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return false;
    final rewarded = await RewardedAdService.instance.showRewardedAd();
    if (!mounted) return false;
    if (!rewarded) {
      toastification.show(
        context: context,
        type: ToastificationType.info,
        title: const Text('광고를 불러오지 못했습니다'),
        description: const Text('잠시 후 다시 시도해주세요.'),
        autoCloseDuration: const Duration(seconds: 2),
      );
      return false;
    }
    await context.read<TicketBookProvider>().unlockGridPro();
    if (mounted) {
      setState(() => _gridProUnlocked = true);
      toastification.show(
        context: context,
        type: ToastificationType.success,
        title: const Text('스페셜 컬렉션 기능이 해금되었습니다!'),
        autoCloseDuration: const Duration(seconds: 2),
      );
    }
    return true;
  }

  Widget _buildWide4x2BinderBook({
    required List<TicketBookModel> tickets,
    required List<Map<String, dynamic>> records,
    required TicketBookThemeConfig themeConfig,
    required Color teamColor,
    required String teamName,
    required String? logoPath,
    required bool canAdd,
    String yearLabel = 'ALL',
  }) {
    const capacity = 8; // 윗줄 4개 + 아랫줄 4개 = 한 페이지 8포켓
    final pageCount = math.max(
      1,
      ((tickets.length + (canAdd ? 1 : 0)) / capacity).ceil(),
    );
    final safePage = _spreadIdx.clamp(0, pageCount - 1);
    final coverColor = themeConfig.resolveCoverColor(teamColor);

    Future<void> turnNext4x2() async {
      if (_isFlipping || safePage >= pageCount - 1) return;
      setState(() {
        _isFlipping = true;
        _isFlippingForward = true;
      });
      await _flipController.forward(from: 0.0);
      if (!mounted) return;
      setState(() {
        _spreadIdx = safePage + 1;
        _isFlipping = false;
      });
    }

    Future<void> turnPrev4x2() async {
      if (_isFlipping) return;
      if (safePage == 0) {
        _closeBook();
        return;
      }
      setState(() {
        _isFlipping = true;
        _isFlippingForward = false;
      });
      await _flipController.reverse(from: 1.0);
      if (!mounted) return;
      setState(() {
        _spreadIdx = safePage - 1;
        _isFlipping = false;
      });
    }

    Widget buildPageCard(int pageIdx) {
      final startIdx = pageIdx * capacity;
      return Container(
        key: ValueKey('wide_4x2_page_$pageIdx'),
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(8),
            bottomLeft: Radius.circular(8),
            topRight: Radius.circular(14),
            bottomRight: Radius.circular(14),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 6,
              offset: const Offset(-2, 0),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: teamColor.withValues(
                      alpha: context.isDarkMode ? 0.24 : 0.1,
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'PAGE ${(pageIdx + 1).toString().padLeft(2, '0')}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: context.readableColor(teamColor),
                    ),
                  ),
                ),
                Text(
                  '${pageIdx + 1} / $pageCount 페이지',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: context.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: capacity,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 6,
                mainAxisSpacing: 6,
                childAspectRatio: 0.72,
              ),
              itemBuilder: (context, idx) {
                final itemIdx = startIdx + idx;
                if (itemIdx < tickets.length) {
                  final ticket = tickets[itemIdx];
                  final rec = _findRecordForTicket(ticket, records);
                  final isWin = _isWinTicket(ticket, rec);
                  final oppLabel = _resolveOpponentLabel(ticket, teamName, rec);
                  final shortDate = ticket.date.length >= 10
                      ? ticket.date.substring(5).replaceAll('-', '.')
                      : ticket.date;
                  return GestureDetector(
                    onTap: () => _showTicketGridDetailModal(
                      ticket: ticket,
                      record: rec,
                      teamColor: teamColor,
                      oppLabel: oppLabel,
                      isWin: isWin,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(7),
                        color: context.isDarkMode
                            ? Colors.white.withValues(alpha: 0.06)
                            : const Color(0xFFF1F5F9),
                        border: Border.all(
                          color: context.isDarkMode
                              ? Colors.white.withValues(alpha: 0.22)
                              : const Color(0xFFCBD5E1),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.12),
                            blurRadius: 5,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: _ClearFilePocketOverlay(
                        borderRadius: 7,
                        notchWidth: 18,
                        notchHeight: 5,
                        isDark: context.isDarkMode,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(2, 4, 2, 2),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(5),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (ticket.imageUrl.isNotEmpty)
                                  CachedNetworkImage(
                                    imageUrl: ticket.imageUrl,
                                    fit: BoxFit.cover,
                                    errorWidget: (_, _, _) =>
                                        Container(color: teamColor),
                                  )
                                else
                                  Container(color: teamColor),
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.black.withValues(alpha: 0.52),
                                        Colors.transparent,
                                        Colors.black.withValues(alpha: 0.80),
                                      ],
                                      stops: const [0.0, 0.45, 1.0],
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              shortDate,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 7.5,
                                                fontWeight: FontWeight.w800,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                          if (isWin != null)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 4,
                                                    vertical: 1,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: isWin
                                                    ? const Color(0xFFFDE047)
                                                    : Colors.white.withValues(
                                                        alpha: 0.3,
                                                      ),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                isWin ? 'W' : 'L',
                                                style: TextStyle(
                                                  fontSize: 7,
                                                  fontWeight: FontWeight.w900,
                                                  color: isWin
                                                      ? const Color(0xFF131230)
                                                      : Colors.white,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      Text(
                                        oppLabel,
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 9,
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
                        ),
                      ),
                    ),
                  );
                }

                final isAddSlot = itemIdx == tickets.length && canAdd;
                return GestureDetector(
                  onTap: isAddSlot ? _startTicketScanFlow : null,
                  child: Container(
                    width: double.infinity,
                    height: double.infinity,
                    decoration: BoxDecoration(
                      color: isAddSlot
                          ? teamColor.withValues(alpha: 0.08)
                          : (context.isDarkMode
                                ? Colors.white.withValues(alpha: 0.04)
                                : const Color(
                                    0xFFF1F5F9,
                                  ).withValues(alpha: 0.72)),
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(
                        color: isAddSlot
                            ? context
                                  .readableColor(teamColor)
                                  .withValues(alpha: 0.65)
                            : (context.isDarkMode
                                  ? Colors.white.withValues(alpha: 0.16)
                                  : const Color(
                                      0xFFCBD5E1,
                                    ).withValues(alpha: 0.85)),
                        width: 1.0,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _ClearFilePocketOverlay(
                      borderRadius: 7,
                      notchWidth: 18,
                      notchHeight: 5,
                      isEmpty: true,
                      isDark: context.isDarkMode,
                      child: isAddSlot
                          ? Center(
                              child: Icon(
                                Icons.add_rounded,
                                size: 18,
                                color: context.readableColor(teamColor),
                              ),
                            )
                          : const SizedBox.expand(),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      );
    }

    final int basePage = _isFlipping
        ? (_isFlippingForward
              ? (safePage + 1).clamp(0, pageCount - 1)
              : (safePage > 0 ? safePage - 1 : 0))
        : safePage;
    final int flippingPage = safePage;

    return AnimatedBuilder(
      animation: _coverController,
      builder: (context, _) {
        final coverT = Curves.easeInOutCubic.transform(_coverController.value);
        final openBookWidget = Container(
          margin: const EdgeInsets.fromLTRB(14, 4, 14, 8),
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          decoration: BoxDecoration(
            color: Color.lerp(coverColor, const Color(0xFF0F172A), 0.32),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(14),
              bottomLeft: Radius.circular(14),
              topRight: Radius.circular(20),
              bottomRight: Radius.circular(20),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              buildPageCard(basePage),
              if (_isFlipping)
                AnimatedBuilder(
                  animation: _flipController,
                  builder: (context, _) {
                    final t = Curves.easeInOutCubic.transform(
                      _flipController.value,
                    );
                    final angle = -math.pi * t;
                    return IgnorePointer(
                      child: Opacity(
                        opacity: (1.0 - t * 0.6).clamp(0.0, 1.0),
                        child: Transform(
                          alignment: Alignment.centerLeft,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.0012)
                            ..rotateY(angle * 0.55),
                          child: buildPageCard(flippingPage),
                        ),
                      ),
                    );
                  },
                ),
              // 좌측 6공 메탈 바인더 링
              Positioned(
                left: -12,
                top: 22,
                bottom: 22,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(
                    6,
                    (_) => Container(
                      width: 20,
                      height: 10,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xFFF8FAFC),
                            Color(0xFF94A3B8),
                            Color(0xFFCBD5E1),
                          ],
                        ),
                        border: Border.all(
                          color: const Color(0xFF64748B),
                          width: 0.8,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.35),
                            blurRadius: 3,
                            offset: const Offset(0, 1.5),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );

        return Column(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: GestureDetector(
                  onHorizontalDragEnd: !_isBookOpen
                      ? null
                      : (details) {
                          final v = details.primaryVelocity ?? 0;
                          if (v < -250) {
                            turnNext4x2();
                          } else if (v > 250) {
                            turnPrev4x2();
                          }
                        },
                  child: Stack(
                    children: [
                      Opacity(
                        opacity: coverT.clamp(0.0, 1.0),
                        child: openBookWidget,
                      ),
                      if (coverT < 0.98)
                        Positioned.fill(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
                            child: IgnorePointer(
                              ignoring: _isBookOpen,
                              child: Opacity(
                                opacity: (1 - coverT * 1.1).clamp(0.0, 1.0),
                                child: Transform(
                                  alignment: Alignment.centerLeft,
                                  transform: Matrix4.identity()
                                    ..setEntry(3, 2, 0.0012)
                                    ..rotateY(-math.pi * 0.96 * coverT),
                                  child: GestureDetector(
                                    onTap: _openBook,
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        ClosedBinderCover(
                                          teamColor: coverColor,
                                          logoPath: logoPath,
                                          teamName: teamName,
                                          ticketCount: tickets.length,
                                          isPhotoMode: false,
                                          themeConfig: themeConfig,
                                          yearLabel: yearLabel,
                                          heroImageUrl: tickets.isNotEmpty
                                              ? tickets.first.imageUrl
                                              : null,
                                        ),
                                        if (!_isBookOpen)
                                          const _CoverTapHintOverlay(),
                                      ],
                                    ),
                                  ),
                                ),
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
            if (_isBookOpen)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        OutlinedButton(
                          onPressed: turnPrev4x2,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 6,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          child: Text(
                            safePage == 0 ? '‹ 표지 덮기' : '‹ 이전',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (pageCount > 1 && safePage < pageCount - 1) ...[
                          const SizedBox(width: 6),
                          OutlinedButton(
                            onPressed: turnNext4x2,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            child: const Text(
                              '다음 ›',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ] else if (!canAdd && safePage == pageCount - 1) ...[
                          const SizedBox(width: 6),
                          OutlinedButton(
                            onPressed: _showRefillTicketPageSheet,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            child: const Text(
                              '+ 속지 추가',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    FilledButton.icon(
                      onPressed: () async {
                        if (!_isGridUnlocked) {
                          final ok = await _ensureGridProUnlocked(
                            '4×2 티켓북 한 장 저장',
                          );
                          if (!ok || !mounted) return;
                        }
                        await showIluWatermarkShareSheet(
                          context: context,
                          watermarkSubtitle: '1루부터 홈까지 · ILU 티켓북',
                          shareText:
                              '🎟️ 나의 $teamName 티켓북 (${tickets.length}장 수집) #ILU',
                          shareContent: buildPageCard(safePage),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: teamColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 8,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      icon: Icon(
                        _isGridUnlocked
                            ? Icons.download_rounded
                            : Icons.play_circle_outline_rounded,
                        size: 15,
                      ),
                      label: const Text(
                        '한 장 저장',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _CoverTapHintText(color: context.textSecondary),
              ),
          ],
        );
      },
    );
  }

  Widget _buildFourByFourBinderBook({
    required List<TicketBookModel> tickets,
    required List<Map<String, dynamic>> records,
    required TicketBookThemeConfig themeConfig,
    required Color teamColor,
    required String teamName,
    required bool canAdd,
  }) {
    const capacity = 16; // 위 4칸 × 아래 4줄 = 16포켓 한 페이지
    final pageCount = math.max(
      1,
      ((tickets.length + (canAdd ? 1 : 0)) / capacity).ceil(),
    );
    final safePage = _spreadIdx.clamp(0, pageCount - 1);
    final startIdx = safePage * capacity;
    final coverColor = themeConfig.resolveCoverColor(teamColor);

    Widget buildSheet({bool forShare = false}) {
      return Container(
        margin: forShare
            ? EdgeInsets.zero
            : const EdgeInsets.fromLTRB(14, 4, 14, 8),
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        decoration: BoxDecoration(
          color: Color.lerp(coverColor, const Color(0xFF0F172A), 0.32),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(14),
            bottomLeft: Radius.circular(14),
            topRight: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.22),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // 속지 종이
            Container(
              padding: const EdgeInsets.fromLTRB(14, 11, 10, 11),
              decoration: BoxDecoration(
                color: context.cardColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(8),
                  bottomLeft: Radius.circular(8),
                  topRight: Radius.circular(14),
                  bottomRight: Radius.circular(14),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 6,
                    offset: const Offset(-2, 0),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: teamColor.withValues(
                            alpha: context.isDarkMode ? 0.24 : 0.1,
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'SHEET ${(safePage + 1).toString().padLeft(2, '0')} · 16 POCKET',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: context.readableColor(teamColor),
                          ),
                        ),
                      ),
                      Text(
                        '${safePage + 1} / $pageCount 페이지',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: context.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: capacity,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          crossAxisSpacing: 6,
                          mainAxisSpacing: 6,
                          childAspectRatio: 0.73,
                        ),
                    itemBuilder: (context, idx) {
                      final itemIdx = startIdx + idx;
                      if (itemIdx < tickets.length) {
                        final ticket = tickets[itemIdx];
                        final rec = _findRecordForTicket(ticket, records);
                        final isWin = _isWinTicket(ticket, rec);
                        final oppLabel = _resolveOpponentLabel(
                          ticket,
                          teamName,
                          rec,
                        );
                        final shortDate = ticket.date.length >= 10
                            ? ticket.date.substring(5).replaceAll('-', '.')
                            : ticket.date;
                        return GestureDetector(
                          onTap: () => _showTicketGridDetailModal(
                            ticket: ticket,
                            record: rec,
                            teamColor: teamColor,
                            oppLabel: oppLabel,
                            isWin: isWin,
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.85),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.14),
                                  blurRadius: 5,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (ticket.imageUrl.isNotEmpty)
                                  CachedNetworkImage(
                                    imageUrl: ticket.imageUrl,
                                    fit: BoxFit.cover,
                                    errorWidget: (_, _, _) =>
                                        Container(color: teamColor),
                                  )
                                else
                                  Container(color: teamColor),
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.black.withValues(alpha: 0.52),
                                        Colors.transparent,
                                        Colors.black.withValues(alpha: 0.80),
                                      ],
                                      stops: const [0.0, 0.45, 1.0],
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              shortDate,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 7.5,
                                                fontWeight: FontWeight.w800,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                          if (isWin != null)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 4,
                                                    vertical: 1,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: isWin
                                                    ? const Color(0xFFFDE047)
                                                    : Colors.white.withValues(
                                                        alpha: 0.3,
                                                      ),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                isWin ? 'W' : 'L',
                                                style: TextStyle(
                                                  fontSize: 7,
                                                  fontWeight: FontWeight.w900,
                                                  color: isWin
                                                      ? const Color(0xFF131230)
                                                      : Colors.white,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      Text(
                                        oppLabel,
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 9,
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
                        );
                      }

                      final isAddSlot = itemIdx == tickets.length && canAdd;
                      return GestureDetector(
                        onTap: isAddSlot ? _startTicketScanFlow : null,
                        child: Container(
                          decoration: BoxDecoration(
                            color: isAddSlot
                                ? teamColor.withValues(alpha: 0.1)
                                : context.surfaceAltColor.withValues(
                                    alpha: 0.7,
                                  ),
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(
                              color: isAddSlot
                                  ? context.readableColor(teamColor)
                                  : context.borderColor,
                              width: 1.1,
                            ),
                          ),
                          child: isAddSlot
                              ? Icon(
                                  Icons.add_rounded,
                                  size: 18,
                                  color: context.readableColor(teamColor),
                                )
                              : null,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            // 좌측 6공 메탈 바인더 링
            Positioned(
              left: -12,
              top: 22,
              bottom: 22,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(
                  6,
                  (_) => Container(
                    width: 20,
                    height: 10,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFFF8FAFC),
                          Color(0xFF94A3B8),
                          Color(0xFFCBD5E1),
                        ],
                      ),
                      border: Border.all(
                        color: const Color(0xFF64748B),
                        width: 0.8,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 3,
                          offset: const Offset(0, 1.5),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 6),
              child: buildSheet(),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  OutlinedButton(
                    onPressed: () {
                      if (safePage == 0) {
                        _closeBook();
                      } else {
                        setState(() => _spreadIdx = safePage - 1);
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: Text(
                      safePage == 0 ? '‹ 표지 덮기' : '‹ 이전',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (pageCount > 1 && safePage < pageCount - 1) ...[
                    const SizedBox(width: 6),
                    OutlinedButton(
                      onPressed: () async {
                        if (!_isGridUnlocked && safePage == 0) {
                          final ok = await _ensureGridProUnlocked(
                            '4×4 포켓 17장 이상 무제한 확장',
                          );
                          if (!ok || !mounted) return;
                        }
                        setState(() => _spreadIdx = safePage + 1);
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      child: Text(
                        !_isGridUnlocked && safePage == 0
                            ? '다음 시트 🔓'
                            : '다음 ›',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              FilledButton.icon(
                onPressed: () async {
                  if (!_isGridUnlocked) {
                    final ok = await _ensureGridProUnlocked('4×4 티켓북 한 장 저장');
                    if (!ok || !mounted) return;
                  }
                  await showIluWatermarkShareSheet(
                    context: context,
                    watermarkSubtitle: '1루부터 홈까지 · ILU 4×4 티켓북',
                    shareText:
                        '🎟️ 나의 $teamName 티켓북 (${tickets.length}장 수집) #ILU',
                    shareContent: buildSheet(forShare: true),
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: teamColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                icon: Icon(
                  _isGridUnlocked
                      ? Icons.download_rounded
                      : Icons.play_circle_outline_rounded,
                  size: 15,
                ),
                label: const Text(
                  '한 장 저장',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Map<String, dynamic>? _findRecordForTicket(
    TicketBookModel ticket,
    List<Map<String, dynamic>> records,
  ) {
    if (records.isEmpty) return null;
    if (ticket.gameId != null && ticket.gameId!.isNotEmpty) {
      for (final r in records) {
        if (r['gameId']?.toString() == ticket.gameId) return r;
      }
    }
    final cleanDate = ticket.date.replaceAll('.', '-');
    for (final r in records) {
      final rd = (r['date'] ?? '').toString().replaceAll('.', '-');
      if (rd.isNotEmpty && rd == cleanDate) return r;
    }
    return null;
  }

  String _resolveOpponentLabel(
    TicketBookModel ticket,
    String myTeamName,
    Map<String, dynamic>? record,
  ) {
    final recOpp = (record?['oppTeam'] ?? '').toString().trim();
    if (recOpp.isNotEmpty) return 'vs $recOpp';
    final cleanMy = myTeamName.replaceAll(' ', '');
    if (ticket.awayTeam.isNotEmpty &&
        !ticket.awayTeam.replaceAll(' ', '').contains(cleanMy)) {
      return 'vs ${ticket.awayTeam}';
    }
    if (ticket.homeTeam.isNotEmpty &&
        !ticket.homeTeam.replaceAll(' ', '').contains(cleanMy)) {
      return 'vs ${ticket.homeTeam}';
    }
    if (ticket.awayTeam.isNotEmpty) return 'vs ${ticket.awayTeam}';
    if (ticket.homeTeam.isNotEmpty) return 'vs ${ticket.homeTeam}';
    return ticket.stadium.isNotEmpty ? ticket.stadium : '직관';
  }

  bool? _isWinTicket(TicketBookModel ticket, Map<String, dynamic>? record) {
    if (record != null) {
      final my = int.tryParse(record['myScore']?.toString() ?? '');
      final opp = int.tryParse(record['opponentScore']?.toString() ?? '');
      if (my != null && opp != null && my != opp) {
        return my > opp;
      }
    }
    final res = (ticket.result ?? '').toUpperCase();
    if (res.contains('WIN') || res.contains('승')) return true;
    if (res.contains('LOSE') || res.contains('패')) return false;
    return null;
  }

  void _showTicketGridDetailModal({
    required TicketBookModel ticket,
    required Map<String, dynamic>? record,
    required Color teamColor,
    required String oppLabel,
    required bool? isWin,
  }) {
    final myScore = record?['myScore']?.toString();
    final oppScore = record?['opponentScore']?.toString();
    final scoreText = (myScore != null && oppScore != null)
        ? '$myScore : $oppScore'
        : '-';
    final seatText = ticket.seat.isNotEmpty
        ? ticket.seat
        : (record?['seat']?.toString() ?? '미입력');
    final priceRaw = record?['ticketPrice'];
    final priceText = priceRaw != null && '$priceRaw'.isNotEmpty
        ? '${NumberFormat('#,###').format(int.tryParse('$priceRaw') ?? 0)}원'
        : '미입력';
    final memoText = (ticket.memo?.trim().isNotEmpty ?? false)
        ? ticket.memo!.trim()
        : (record?['memo']?.toString().trim() ?? '');

    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: context.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                color: teamColor,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          ticket.date,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (isWin != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isWin
                                  ? const Color(0xFFFDE047)
                                  : Colors.white24,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              isWin ? 'WIN 🏆' : 'LOSE',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                color: isWin
                                    ? const Color(0xFF131230)
                                    : Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      oppLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (ticket.stadium.isNotEmpty)
                      Text(
                        ticket.stadium,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ),
              if (ticket.imageUrl.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      height: 200,
                      color: const Color(0xFF0F172A),
                      child: CachedNetworkImage(
                        imageUrl: ticket.imageUrl,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _modalInfoRow('최종 스코어', scoreText),
                    _modalInfoRow('좌석 정보', seatText),
                    _modalInfoRow('티켓 금액', priceText),
                    if (memoText.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: context.surfaceAltColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          memoText,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: context.textPrimary,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('닫기'),
                          ),
                        ),
                        if (record != null) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton(
                              onPressed: () {
                                final model = AttendanceModel.fromMap(record);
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
                              style: FilledButton.styleFrom(
                                backgroundColor: teamColor,
                              ),
                              child: const Text('직관 상세'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modalInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: context.textSecondary,
            ),
          ),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: context.textPrimary,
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
                            child: ClosedBinderCover(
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
                                  final isLightDot =
                                      col.computeLuminance() > 0.7;
                                  return GestureDetector(
                                    onTap: () => setSheetState(
                                      () => draft = c.$1 == null
                                          ? draft.copyWith(
                                              clearCoverColor: true,
                                            )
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
                                '표지 디자인',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: BinderCoverStyle.values.map((st) {
                                  final sel = draft.coverStyle == st;
                                  return Expanded(
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        right:
                                            st != BinderCoverStyle.momentPatch
                                            ? 5
                                            : 0,
                                      ),
                                      child: GestureDetector(
                                        onTap: () => setSheetState(
                                          () => draft = draft.copyWith(
                                            coverStyle: st,
                                          ),
                                        ),
                                        child: Container(
                                          height: 30,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: sel
                                                ? teamColor
                                                : Colors.white,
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
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 10,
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
                                        right:
                                            tex != BinderCoverTexture.metallic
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
                                            color: sel
                                                ? teamColor
                                                : Colors.white,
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
                                            color: sel
                                                ? teamColor
                                                : Colors.white,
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
                                            color: sel
                                                ? teamColor
                                                : Colors.white,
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
      await provider.createPhotoBook(title: ctrl.text, initialTheme: draft);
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
    final isGrid4x4 = !_isPhotoBook;
    final myTeamName =
        context.read<TeamProvider>().selectedTeam?.symplename ?? '내 팀';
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
                  isTicketGrid4x4: isGrid4x4,
                  pagePhotos: (_isPhotoBook || isGrid4x4)
                      ? slicePhotos(leftStart)
                      : null,
                  onPhotoItemTap: isGrid4x4
                      ? (item) {
                          if (item == null) {
                            _startTicketScanFlow();
                          } else {
                            final rec = _findRecordForTicket(item, records);
                            _showTicketGridDetailModal(
                              ticket: item,
                              record: rec,
                              teamColor: teamColor,
                              oppLabel: _resolveOpponentLabel(
                                item,
                                myTeamName,
                                rec,
                              ),
                              isWin: _isWinTicket(item, rec),
                            );
                          }
                        }
                      : _isPhotoBook
                      ? (item) => item != null
                            ? _openTicketDetail(item, records)
                            : _startPhotoAddFlow()
                      : null,
                  ticketRecords: isGrid4x4 ? records : const [],
                  myTeamName: myTeamName,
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
                  isTicketGrid4x4: isGrid4x4,
                  pagePhotos: (_isPhotoBook || isGrid4x4)
                      ? slicePhotos(rightStart)
                      : null,
                  onPhotoItemTap: isGrid4x4
                      ? (item) {
                          if (item == null) {
                            _startTicketScanFlow();
                          } else {
                            final rec = _findRecordForTicket(item, records);
                            _showTicketGridDetailModal(
                              ticket: item,
                              record: rec,
                              teamColor: teamColor,
                              oppLabel: _resolveOpponentLabel(
                                item,
                                myTeamName,
                                rec,
                              ),
                              isWin: _isWinTicket(item, rec),
                            );
                          }
                        }
                      : _isPhotoBook
                      ? (item) => item != null
                            ? _openTicketDetail(item, records)
                            : _startPhotoAddFlow()
                      : null,
                  ticketRecords: isGrid4x4 ? records : const [],
                  myTeamName: myTeamName,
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
  final String yearLabel;
  final TicketBookModel? heroTicket;

  const _ClosedBinderCover({
    required this.teamColor,
    required this.logoPath,
    required this.teamName,
    required this.ticketCount,
    this.isPhotoMode = false,
    this.themeConfig = const TicketBookThemeConfig(),
    this.yearLabel = '2026',
    this.heroTicket,
  });

  @override
  Widget build(BuildContext context) {
    if (themeConfig.coverStyle == BinderCoverStyle.linenBand) {
      return _buildLinenBandCover();
    }
    if (themeConfig.coverStyle == BinderCoverStyle.frontPocket) {
      return _buildFrontPocketCover();
    }
    if (themeConfig.coverStyle == BinderCoverStyle.momentPatch) {
      return _buildMomentPatchCover();
    }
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
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 14, 20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isLightCover
                                ? const Color(
                                    0xFF131D36,
                                  ).withValues(alpha: 0.08)
                                : Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: isLightCover
                                  ? const Color(
                                      0xFF131D36,
                                    ).withValues(alpha: 0.2)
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
                        if (logoPath != null && logoPath!.isNotEmpty)
                          Container(
                            width: 28,
                            height: 28,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.92),
                              shape: BoxShape.circle,
                            ),
                            child: Image.asset(logoPath!, fit: BoxFit.contain),
                          ),
                      ],
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    isPhotoMode ? 'PHOTO' : 'TICKET',
                                    style: GoogleFonts.archivoBlack(
                                      color: fg,
                                      fontSize: 42,
                                      height: 0.88,
                                      letterSpacing: -1.4,
                                    ),
                                  ),
                                  Text(
                                    'ALBUM',
                                    style: GoogleFonts.archivoBlack(
                                      color: fg,
                                      fontSize: 42,
                                      height: 0.92,
                                      letterSpacing: -1.4,
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 15,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: teamColor,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: fg, width: 1.8),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.28,
                                      ),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  yearLabel,
                                  style: GoogleFonts.archivoBlack(
                                    color: fg,
                                    fontSize: 13,
                                    height: 1.05,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (themeConfig.coverTitle != null &&
                              themeConfig.coverTitle!.trim().isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              displayTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: subFg,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Column(
                      children: [
                        Text(
                          isPhotoMode
                              ? '$teamName · $ticketCount PHOTOS'
                              : '$teamName · $ticketCount TICKETS',
                          style: TextStyle(
                            color: subFg,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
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
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool get _hasCustomNonLegacyTitle {
    final t = themeConfig.coverTitle?.trim() ?? '';
    if (t.isEmpty) return false;
    return t != '2026 시즌북' && t != '2025 시즌북' && t != '직관 티켓북' && t != '직관 포토북';
  }

  Widget _buildLinenBandCover() {
    final isLightCover = themeConfig.isLightCover(teamColor);
    final baseBg = isLightCover
        ? const Color(0xFF2B2A33)
        : (Color.lerp(teamColor, const Color(0xFF141418), 0.35) ?? teamColor);
    const goldColor = Color(0xFFE7CCA0);
    final mainTitle = _hasCustomNonLegacyTitle
        ? themeConfig.coverTitle!.trim()
        : (isPhotoMode ? 'Photo Book' : 'Ticket Book');

    return ClipRRect(
      borderRadius: const BorderRadius.horizontal(
        left: Radius.circular(6),
        right: Radius.circular(18),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: baseBg,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _LinenWeavePainter()),
            // 좌측 스파인 접힘선
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 14,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.16),
                      Colors.black.withValues(alpha: 0.34),
                    ],
                  ),
                ),
              ),
            ),
            // 우측 엘라스틱 고무밴드 스트랩
            Positioned(
              right: 22,
              top: 0,
              bottom: 0,
              width: 11,
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF090B10),
                      Color(0xFF1E2430),
                      Color(0xFF090B10),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.45),
                      blurRadius: 6,
                      offset: const Offset(-2, 0),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 42, 18),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'ILU · $teamName',
                        style: TextStyle(
                          color: goldColor.withValues(alpha: 0.72),
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.4,
                        ),
                      ),
                      if (logoPath != null && logoPath!.isNotEmpty)
                        Container(
                          width: 24,
                          height: 24,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.9),
                            shape: BoxShape.circle,
                          ),
                          child: Image.asset(logoPath!, fit: BoxFit.contain),
                        ),
                    ],
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        mainTitle,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.playfairDisplay(
                          color: goldColor,
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          fontStyle: FontStyle.italic,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$yearLabel · $teamName · KBO SEASON',
                        style: TextStyle(
                          color: goldColor.withValues(alpha: 0.85),
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.8,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'KEEPING TICKETS IS ONE WAY TO KEEP MEMORIES.\nEVERY INNING WITH MY TEAM.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: goldColor.withValues(alpha: 0.62),
                      fontSize: 7.5,
                      height: 1.45,
                      letterSpacing: 0.6,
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

  Widget _buildFrontPocketCover() {
    final softBg =
        Color.lerp(teamColor, Colors.white, 0.84) ?? const Color(0xFFE0F2FE);
    final softBg2 =
        Color.lerp(teamColor, Colors.white, 0.93) ?? const Color(0xFFF8FAFC);
    final titleColor =
        Color.lerp(teamColor, const Color(0xFF0F172A), 0.25) ?? teamColor;
    final subHeadline = _hasCustomNonLegacyTitle
        ? themeConfig.coverTitle!.trim()
        : (isPhotoMode ? 'your photo days' : 'your baseball days');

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
            colors: [softBg, softBg2],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.20),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 12,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.6),
                      Colors.black.withValues(alpha: 0.08),
                    ],
                  ),
                ),
              ),
            ),
            // 우측 슬림 고무밴드
            Positioned(
              right: 18,
              top: 0,
              bottom: 0,
              width: 6,
              child: Container(
                decoration: BoxDecoration(
                  color: titleColor,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 4,
                      offset: const Offset(-1, 0),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 32, 14),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: titleColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$teamName · $yearLabel',
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            color: titleColor,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subHeadline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: titleColor,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ],
                  ),
                  // 표지 전면 투명 클리어 포켓
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: AspectRatio(
                        aspectRatio: 0.72,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.9),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: _ClearFilePocketOverlay(
                            borderRadius: 8,
                            notchWidth: 20,
                            notchHeight: 5,
                            isEmpty: heroTicket == null,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(3, 5, 3, 3),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(5),
                                child:
                                    heroTicket != null &&
                                        heroTicket!.imageUrl.isNotEmpty
                                    ? CachedNetworkImage(
                                        imageUrl: heroTicket!.imageUrl,
                                        fit: BoxFit.cover,
                                        errorWidget: (_, _, _) => Container(
                                          color: teamColor,
                                          alignment: Alignment.center,
                                          child: Text(
                                            teamName,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                      )
                                    : Container(
                                        color: teamColor.withValues(
                                          alpha: 0.85,
                                        ),
                                        alignment: Alignment.center,
                                        padding: const EdgeInsets.all(6),
                                        child: Text(
                                          '$teamName\n$yearLabel',
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Text(
                    '$ticketCount TICKETS',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: titleColor.withValues(alpha: 0.68),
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

  Widget _buildMomentPatchCover() {
    final isLightCover = themeConfig.isLightCover(teamColor);
    final bg = isLightCover
        ? const Color(0xFFD5E1D8)
        : (Color.lerp(teamColor, const Color(0xFF1E1E22), 0.55) ??
              const Color(0xFF232327));
    const cream = Color(0xFFF5EFE2);
    const ink = Color(0xFF27272A);
    final patchMain = _hasCustomNonLegacyTitle
        ? themeConfig.coverTitle!.trim().toUpperCase()
        : (isPhotoMode ? 'PHOTO BOOK' : 'TICKET BOOK');

    return ClipRRect(
      borderRadius: const BorderRadius.horizontal(
        left: Radius.circular(6),
        right: Radius.circular(18),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 18,
              offset: const Offset(0, 9),
            ),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 14,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.16),
                      Colors.black.withValues(alpha: 0.24),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(26, 20, 18, 18),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (logoPath != null && logoPath!.isNotEmpty)
                        Container(
                          width: 24,
                          height: 24,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.9),
                            shape: BoxShape.circle,
                          ),
                          child: Image.asset(logoPath!, fit: BoxFit.contain),
                        ),
                    ],
                  ),
                  // 중앙 티켓 노치 라벨 패치
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: cream,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: const Color(0xFFD6CBB5),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.24),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'ILU · $teamName',
                          style: const TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.6,
                            color: Color(0xFF78716C),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          patchMain,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                            color: ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '[ $yearLabel memories ]',
                          style: GoogleFonts.playfairDisplay(
                            fontSize: 10.5,
                            fontStyle: FontStyle.italic,
                            color: const Color(0xFF57534E),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      Text(
                        '[ PIECES OF INNING ]',
                        style: TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.3,
                          color: (isLightCover ? ink : cream).withValues(
                            alpha: 0.68,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'STADIUM · CHEER · VICTORY',
                        style: TextStyle(
                          fontSize: 7.5,
                          letterSpacing: 0.9,
                          color: (isLightCover ? ink : cream).withValues(
                            alpha: 0.52,
                          ),
                        ),
                      ),
                    ],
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

class _LinenWeavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p1 = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..strokeWidth = 0.8;
    final p2 = Paint()
      ..color = Colors.black.withValues(alpha: 0.06)
      ..strokeWidth = 0.8;

    const step = 4.0;
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p1);
    }
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p2);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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

Widget _buildTicketBookDiyBackground(String? path) {
  const fallback = DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFDE68A), Color(0xFFFCA5A5), Color(0xFF93C5FD)],
      ),
    ),
  );
  final trimmed = path?.trim() ?? '';
  if (trimmed.isEmpty) return fallback;
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return CachedNetworkImage(
      imageUrl: trimmed,
      fit: BoxFit.cover,
      placeholder: (_, _) => fallback,
      errorWidget: (_, _, _) => fallback,
    );
  }
  final file = File(trimmed);
  if (file.existsSync()) {
    return Image.file(file, fit: BoxFit.cover);
  }
  return fallback;
}

class _PageLeaf extends StatelessWidget {
  final TicketBookModel? ticket;
  final int pageNum;
  final String resultTag;
  final Color teamColor;
  final String? tapHint;
  final bool isLeft;
  final bool isPhotoMode;
  final bool isTicketGrid4x4;
  final List<TicketBookModel?>? pagePhotos;
  final ValueChanged<TicketBookModel?>? onPhotoItemTap;
  final List<Map<String, dynamic>> ticketRecords;
  final String myTeamName;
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
    this.isTicketGrid4x4 = false,
    this.pagePhotos,
    this.onPhotoItemTap,
    this.ticketRecords = const [],
    this.myTeamName = '내 팀',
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
                  child: _buildTicketBookDiyBackground(themeConfig.photoDiyBgPath),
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
                        : isTicketGrid4x4
                        ? _buildTicketGrid2x4Pocket(
                            isDark,
                            pagePhotos ?? const [],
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
                                    child: _ClearFilePocketOverlay(
                                      borderRadius: 7,
                                      notchWidth: 32,
                                      notchHeight: 8,
                                      isDark: isDark,
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(7),
                                        child: CachedNetworkImage(
                                          imageUrl: ticket!.imageUrl,
                                          fit: BoxFit.cover,
                                          placeholder: (_, __) => const Center(
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          ),
                                          errorWidget: (_, __, ___) => const Center(
                                            child: Icon(
                                              Icons
                                                  .confirmation_number_outlined,
                                            ),
                                          ),
                                        ),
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
                      if (!isTicketGrid4x4 && resultTag.isNotEmpty) ...[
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

  Widget _buildTicketGrid2x4Pocket(bool isDark, List<TicketBookModel?> items) {
    Widget pocketCell(int idx) {
      final item = idx < items.length ? items[idx] : null;
      if (item == null) {
        return GestureDetector(
          onTap: () => onPhotoItemTap?.call(null),
          child: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                width: 0.9,
              ),
            ),
            child: Icon(
              Icons.add_rounded,
              size: 18,
              color: teamColor.withValues(alpha: 0.65),
            ),
          ),
        );
      }

      String shortDate = item.date;
      if (item.date.length >= 10) {
        shortDate = item.date.substring(5).replaceAll('-', '.');
      }

      String oppLabel = item.stadium;
      Map<String, dynamic>? rec;
      for (final r in ticketRecords) {
        if ((item.gameId != null &&
                item.gameId!.isNotEmpty &&
                r['gameId']?.toString() == item.gameId) ||
            (r['date'] ?? '').toString().replaceAll('.', '-') ==
                item.date.replaceAll('.', '-')) {
          rec = r;
          break;
        }
      }
      final recOpp = (rec?['oppTeam'] ?? '').toString().trim();
      if (recOpp.isNotEmpty) {
        oppLabel = 'vs $recOpp';
      } else {
        final cleanMy = myTeamName.replaceAll(' ', '');
        if (item.awayTeam.isNotEmpty &&
            !item.awayTeam.replaceAll(' ', '').contains(cleanMy)) {
          oppLabel = 'vs ${item.awayTeam}';
        } else if (item.homeTeam.isNotEmpty &&
            !item.homeTeam.replaceAll(' ', '').contains(cleanMy)) {
          oppLabel = 'vs ${item.homeTeam}';
        } else if (item.awayTeam.isNotEmpty) {
          oppLabel = 'vs ${item.awayTeam}';
        }
      }

      bool? isWin;
      if (rec != null) {
        final my = int.tryParse(rec['myScore']?.toString() ?? '');
        final opp = int.tryParse(rec['opponentScore']?.toString() ?? '');
        if (my != null && opp != null && my != opp) {
          isWin = my > opp;
        }
      } else {
        final res = (item.result ?? '').toUpperCase();
        if (res.contains('WIN') || res.contains('승')) isWin = true;
        if (res.contains('LOSE') || res.contains('패')) isWin = false;
      }

      return GestureDetector(
        onTap: () => onPhotoItemTap?.call(item),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.75),
              width: 0.9,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (item.imageUrl.isNotEmpty)
                CachedNetworkImage(
                  imageUrl: item.imageUrl,
                  fit: BoxFit.cover,
                  errorWidget: (_, _, _) => Container(color: teamColor),
                )
              else
                Container(color: teamColor),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.50),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.76),
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            shortDate,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 6.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        if (isWin != null)
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: isWin
                                  ? const Color(0xFFFDE047)
                                  : Colors.white.withValues(alpha: 0.35),
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    Text(
                      oppLabel,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 7.5,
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
      );
    }

    return Column(
      children: [
        for (int r = 0; r < 2; r++) ...[
          if (r > 0) const SizedBox(height: 5),
          Expanded(
            child: Row(
              children: [
                Expanded(child: pocketCell(r * 2)),
                const SizedBox(width: 5),
                Expanded(child: pocketCell(r * 2 + 1)),
              ],
            ),
          ),
        ],
      ],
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

/// 투명 PP/PVC 클리어 화일 포켓 질감 오버레이
/// (열접합 실링 라인 + 상단 투입구 노치/립 + 사선 비닐 반사광)
class _ClearFilePocketOverlay extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final double notchWidth;
  final double notchHeight;
  final bool isEmpty;
  final bool isDark;

  const _ClearFilePocketOverlay({
    required this.child,
    this.borderRadius = 8,
    this.notchWidth = 20,
    this.notchHeight = 6,
    this.isEmpty = false,
    this.isDark = false,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        IgnorePointer(
          child: CustomPaint(
            painter: _ClearPocketPainter(
              borderRadius: borderRadius,
              notchWidth: notchWidth,
              notchHeight: notchHeight,
              isEmpty: isEmpty,
              isDark: isDark,
            ),
          ),
        ),
      ],
    );
  }
}

class _ClearPocketPainter extends CustomPainter {
  final double borderRadius;
  final double notchWidth;
  final double notchHeight;
  final bool isEmpty;
  final bool isDark;

  const _ClearPocketPainter({
    required this.borderRadius,
    required this.notchWidth,
    required this.notchHeight,
    required this.isEmpty,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(borderRadius));

    // 1. 사선 비닐 스페큘러 광택
    canvas.save();
    canvas.clipRRect(rrect);
    final glossPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: isEmpty ? 0.22 : 0.24),
          Colors.white.withValues(alpha: 0.04),
          Colors.transparent,
          Colors.white.withValues(alpha: isEmpty ? 0.14 : 0.18),
          Colors.transparent,
        ],
        stops: const [0.0, 0.22, 0.38, 0.50, 0.72],
      ).createShader(rect);
    canvas.drawRect(rect, glossPaint);

    // 2. 상단 투입구(슬릿) 립 음영 (티켓이 포켓 안쪽에 들어간 깊이감)
    final lipY = 3.5;
    if (!isEmpty) {
      final lipShadowPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black.withValues(alpha: 0.14), Colors.transparent],
        ).createShader(Rect.fromLTWH(0, lipY, size.width, 5));
      canvas.drawRect(Rect.fromLTWH(0, lipY, size.width, 5), lipShadowPaint);
    }

    // 3. 3면(좌·우·하단) 열접합 점선 실링
    final seamAlpha = isDark ? 0.26 : 0.65;
    final seamPaint = Paint()
      ..color = Colors.white.withValues(alpha: seamAlpha)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    const inset = 2.5;
    const dashLen = 3.0;
    const gapLen = 2.2;

    void drawDashedLine(Offset start, Offset end) {
      final total = (end - start).distance;
      if (total <= 0) return;
      final dir = (end - start) / total;
      double d = 0;
      while (d < total) {
        final next = math.min(d + dashLen, total);
        canvas.drawLine(start + dir * d, start + dir * next, seamPaint);
        d += dashLen + gapLen;
      }
    }

    drawDashedLine(Offset(inset, lipY + 2), Offset(inset, size.height - inset));
    drawDashedLine(
      Offset(size.width - inset, lipY + 2),
      Offset(size.width - inset, size.height - inset),
    );
    drawDashedLine(
      Offset(inset, size.height - inset),
      Offset(size.width - inset, size.height - inset),
    );

    // 4. 상단 투입구 하이라이트 + 반원형 손가락 홈(Thumb Notch)
    final centerX = size.width / 2;
    final halfNotch = notchWidth / 2;
    final notchRect = Rect.fromLTWH(
      centerX - halfNotch,
      -notchHeight,
      notchWidth,
      notchHeight * 2,
    );

    final notchFill = Paint()
      ..color = (isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9))
          .withValues(alpha: isEmpty ? 0.55 : 0.72);
    canvas.drawArc(notchRect, 0, math.pi, true, notchFill);

    final lipPaint = Paint()
      ..color = Colors.white.withValues(alpha: isDark ? 0.38 : 0.85)
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(inset, lipY),
      Offset(centerX - halfNotch, lipY),
      lipPaint,
    );
    canvas.drawArc(notchRect, 0, math.pi, false, lipPaint);
    canvas.drawLine(
      Offset(centerX + halfNotch, lipY),
      Offset(size.width - inset, lipY),
      lipPaint,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ClearPocketPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.notchWidth != notchWidth ||
        oldDelegate.notchHeight != notchHeight ||
        oldDelegate.isEmpty != isEmpty ||
        oldDelegate.isDark != isDark;
  }
}

/// 닫힌 표지 위에 은은한 탭 리플 & 손가락 펄스 유도 애니메이션
class _CoverTapHintOverlay extends StatefulWidget {
  const _CoverTapHintOverlay();

  @override
  State<_CoverTapHintOverlay> createState() => _CoverTapHintOverlayState();
}

class _CoverTapHintOverlayState extends State<_CoverTapHintOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Align(
        alignment: Alignment.bottomRight,
        child: Padding(
          padding: const EdgeInsets.only(right: 18, bottom: 16),
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              final t = _ctrl.value;
              final rippleScale = 0.75 + Curves.easeOut.transform(t) * 0.95;
              final rippleOpacity = (1.0 - Curves.easeOut.transform(t)) * 0.55;
              final tapBounce = math.sin(t * math.pi * 2) * 2.5;
              return Stack(
                alignment: Alignment.center,
                children: [
                  Transform.scale(
                    scale: rippleScale,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: rippleOpacity),
                          width: 1.6,
                        ),
                      ),
                    ),
                  ),
                  Transform.translate(
                    offset: Offset(0, tapBounce),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.36),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.65),
                          width: 1.0,
                        ),
                      ),
                      child: const Icon(
                        Icons.touch_app_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CoverTapHintText extends StatefulWidget {
  final Color color;
  const _CoverTapHintText({required this.color});

  @override
  State<_CoverTapHintText> createState() => _CoverTapHintTextState();
}

class _CoverTapHintTextState extends State<_CoverTapHintText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(
        begin: 0.52,
        end: 1.0,
      ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut)),
      child: Text(
        '탭해서 티켓북을 열어보세요',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: widget.color,
        ),
      ),
    );
  }
}
