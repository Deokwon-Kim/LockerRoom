import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/dakku_layer_model.dart';
import 'package:lockerroom/page/intution_record/widgets/baseball_memo_sheet_widget.dart';
import 'package:lockerroom/page/intution_record/widgets/baseball_memo_type_picker_sheet.dart';
import 'package:lockerroom/page/intution_record/widgets/dakku_sticker_widget.dart';
import 'package:lockerroom/page/intution_record/widgets/game_schedule_picker_sheet.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/provider/ticket_book_provider.dart';
import 'package:lockerroom/services/baseball_memo_book_service.dart';
import 'package:lockerroom/services/daily_routine_service.dart';
import 'package:lockerroom/services/rewarded_ad_service.dart';
import 'package:lockerroom/provider/upload_provider.dart';
import 'package:lockerroom/provider/user_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:lockerroom/widgets/ilu_share_card.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:toastification/toastification.dart';

class BaseballMemoStudioResult {
  final BaseballMemoData memoData;
  final List<DakkuLayer> layers;
  final List<DakkuStroke> strokes;

  const BaseballMemoStudioResult({
    required this.memoData,
    required this.layers,
    this.strokes = const [],
  });
}

/// 독립된 야구 떡메모지 스튜디오 화면
/// - 기본 올인원 + 5종 디자인 + 그라운드 떡메 선택
/// - 날짜·구장·1~9회 스코어보드·라인업·일기 직접 입력
/// - 야구어록·구장푸드·실밥마테 스티커 자유 배치
/// - 갤러리 저장, SNS/피드 공유, 떡메북 저장 지원
class BaseballMemoStudioPage extends StatefulWidget {
  final String? initialDate;
  final String? initialStadium;
  final String? initialAwayTeam;
  final String? initialHomeTeam;
  final int? initialAwayScore;
  final int? initialHomeScore;
  final BaseballMemoData? initialMemoData;
  final List<DakkuLayer>? initialLayers;
  final List<DakkuStroke>? initialStrokes;
  final bool returnResultOnSave;

  const BaseballMemoStudioPage({
    super.key,
    this.initialDate,
    this.initialStadium,
    this.initialAwayTeam,
    this.initialHomeTeam,
    this.initialAwayScore,
    this.initialHomeScore,
    this.initialMemoData,
    this.initialLayers,
    this.initialStrokes,
    this.returnResultOnSave = false,
  });

  @override
  State<BaseballMemoStudioPage> createState() => _BaseballMemoStudioPageState();
}

class _BaseballMemoStudioPageState extends State<BaseballMemoStudioPage> {
  final GlobalKey _captureKey = GlobalKey();

  late BaseballMemoData _memoData;
  List<DakkuLayer> _dakkuLayers = [];
  List<DakkuStroke> _strokes = [];
  DakkuStroke? _activeStroke;
  String? _selectedLayerId;
  late final TextEditingController _diaryCtrl;
  int _activeTab = 0; // 0: 쓰기, 1: 속지·컬러, 2: 야구어록, 3: 구장푸드, 4: 실밥마테, 5: 그리기
  String _foodStadiumFilter = '전체';
  bool _isExporting = false;
  bool _isHighlighter = true;
  int _brushColorValue = 0xFFFDE047;
  bool _transparentExport = false;
  File? _polaroidPhotoFile;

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
    final team = context.read<TeamProvider>().selectedTeam;
    final teamColorVal = team?.color.toARGB32() ?? BUTTON.toARGB32();
    final teamLabel = team?.symplename ?? '';

    if (widget.initialMemoData != null) {
      _memoData = widget.initialMemoData!.copyWith(
        teamAccentColorValue: teamColorVal,
        teamLabel: widget.initialMemoData!.teamLabel.isEmpty
            ? teamLabel
            : widget.initialMemoData!.teamLabel,
      );
    } else {
      final now = DateTime.now();
      final today =
          '${now.year}.${now.month.toString().padLeft(2, '0')}.${now.day.toString().padLeft(2, '0')}';
      _memoData = BaseballMemoData(
        type: BaseballMemoType.gingham,
        date: widget.initialDate ?? today,
        stadium: widget.initialStadium ?? '잠실야구장',
        awayTeam: widget.initialAwayTeam ?? '원정',
        homeTeam: widget.initialHomeTeam ?? '홈',
        awayScore: widget.initialAwayScore,
        homeScore: widget.initialHomeScore,
        paperColorValue: team != null
            ? team.color.withValues(alpha: 0.08).toARGB32()
            : 0xFFFFF1F7,
        accentColorValue: teamColorVal,
        teamAccentColorValue: teamColorVal,
        teamLabel: teamLabel,
      );
    }
    if (widget.initialLayers != null) {
      _dakkuLayers = List<DakkuLayer>.from(widget.initialLayers!);
    }
    if (widget.initialStrokes != null) {
      _strokes = List<DakkuStroke>.from(widget.initialStrokes!);
    }
    _diaryCtrl = TextEditingController(text: _memoData.memoText);
  }

  @override
  void dispose() {
    _diaryCtrl.dispose();
    super.dispose();
  }

  Future<bool> _ensureProOrRewarded() async {
    final tbProvider = context.read<TicketBookProvider>();
    if (tbProvider.isPro) return true;
    final hasPro = _dakkuLayers.any((l) => l.isPro) || _memoData.type.isPro;
    if (!hasPro) return true;

    if (await DailyRoutineService.instance.consumeSpecialFreePass()) {
      if (mounted) {
        toastification.show(
          context: context,
          type: ToastificationType.success,
          title: const Text('✨ 오늘의 루틴 SPECIAL 프리패스를 사용했어요!'),
          description: const Text('광고 없이 무료로 저장·공유됩니다.'),
        );
      }
      return true;
    }

    if (!mounted) return false;
    final watchAd = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          '✨ 스페셜 아이템 무료 열기',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
        ),
        content: const Text(
          '야구 다이어리 · 스페셜 다꾸가 포함되어 있어요!\n정식 멤버십 오픈 전까지, 짧은 광고 1편만 보시면 결제 없이 무료로 저장·공유할 수 있어요.',
          style: TextStyle(fontSize: 13.5, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('취소'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('🎬 광고 보고 무료로 쓰기'),
          ),
        ],
      ),
    );
    if (watchAd != true || !mounted) return false;
    final rewarded = await RewardedAdService.instance.showRewardedAd();
    if (!rewarded && mounted) {
      toastification.show(
        context: context,
        type: ToastificationType.info,
        title: const Text('광고를 불러오지 못했습니다'),
        description: const Text('잠시 후 다시 시도해주세요.'),
      );
    }
    return rewarded;
  }

  Future<File?> _renderMemoToFile({bool transparentBg = false}) async {
    setState(() {
      _selectedLayerId = null;
      _transparentExport = transparentBg;
    });
    await Future.delayed(const Duration(milliseconds: 60));
    final boundary =
        _captureKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null) {
      if (mounted && transparentBg) setState(() => _transparentExport = false);
      return null;
    }

    final image = await boundary.toImage(pixelRatio: 3.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (mounted && transparentBg) setState(() => _transparentExport = false);
    if (byteData == null) return null;

    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/ilu_baseball_memo_${DateTime.now().millisecondsSinceEpoch}.png',
    );
    await file.writeAsBytes(byteData.buffer.asUint8List());
    return file;
  }

  Future<void> _saveGoodNotesPng() async {
    if (_isExporting) return;
    if (!await _ensureProOrRewarded() || !mounted) return;

    setState(() => _isExporting = true);
    try {
      final file = await _renderMemoToFile(transparentBg: true);
      if (file == null || !mounted) return;
      await Gal.putImage(file.path);
      if (!mounted) return;
      toastification.show(
        context: context,
        type: ToastificationType.success,
        title: const Text('굿노트용 고화질 PNG를 저장했어요!'),
        autoCloseDuration: const Duration(seconds: 2),
      );
    } catch (_) {
      if (!mounted) return;
      toastification.show(
        context: context,
        type: ToastificationType.error,
        title: const Text('PNG 저장에 실패했습니다'),
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _saveToGallery() async {
    if (_isExporting) return;
    if (!await _ensureProOrRewarded() || !mounted) return;

    setState(() => _isExporting = true);
    try {
      final file = await _renderMemoToFile();
      if (file == null || !mounted) return;
      await Gal.putImage(file.path);
      await DailyRoutineService.instance.markStudioDone();
      if (!mounted) return;
      toastification.show(
        context: context,
        type: ToastificationType.success,
        title: const Text('갤러리에 야구 다이어리를 저장했어요!'),
        autoCloseDuration: const Duration(seconds: 2),
      );
      await _showOneTapLoungeShareSheet(file);
    } catch (e) {
      if (!mounted) return;
      toastification.show(
        context: context,
        type: ToastificationType.error,
        title: const Text('저장에 실패했습니다'),
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _showOneTapLoungeShareSheet(File file) async {
    final team = context.read<TeamProvider>().selectedTeam;
    final teamColor = team?.color ?? BUTTON;
    final teamTag = (team?.symplename ?? '').replaceAll(' ', '');
    final autoTags =
        '#직관다이어리 ${teamTag.isNotEmpty ? '#$teamTag ' : ''}#${_memoData.type.label.replaceAll(' ', '')} #ILU';

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🎉', style: TextStyle(fontSize: 32)),
              const SizedBox(height: 6),
              const Text(
                '다이어리가 저장되었어요!',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              const Text(
                '방금 만든 다이어리를 라운지에 바로 자랑하면\n오늘의 루틴 스탬프도 함께 채워져요!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF64748B),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: teamColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '자동 태그 · $autoTags',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: teamColor,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    final uid = FirebaseAuth.instance.currentUser?.uid;
                    if (uid == null || uid.isEmpty) {
                      toastification.show(
                        context: context,
                        type: ToastificationType.info,
                        title: const Text('로그인 후 라운지에 공유할 수 있어요'),
                      );
                      return;
                    }
                    final userProvider = context.read<UserProvider>();
                    final uploadProvider = context.read<UploadProvider>();
                    uploadProvider.setImages([file]);
                    uploadProvider.startBackgroundPost(
                      userId: uid,
                      userNickName: userProvider.nickname ?? '야구팬',
                      name: userProvider.name ?? '',
                      text:
                          '${_memoData.date} ${_memoData.stadium} 직관 다이어리 ✨\n$autoTags',
                    );
                    DailyRoutineService.instance.markLoungeDone();
                    toastification.show(
                      context: context,
                      type: ToastificationType.success,
                      title: const Text('라운지 피드에 업로드를 시작했어요!'),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: teamColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    '✨ 라운지에 바로 자랑하기',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text(
                    '나중에 하기',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF64748B),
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

  Future<void> _shareMemo() async {
    if (_isExporting) return;
    if (!await _ensureProOrRewarded() || !mounted) return;

    setState(() => _isExporting = true);
    File? file;
    try {
      file = await _renderMemoToFile();
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
    if (file == null || !mounted) return;

    await showIluWatermarkShareSheet(
      context: context,
      watermarkSubtitle: '오늘의 직관 기록 · ILU 야구 다이어리',
      shareText: '📋 ${_memoData.date} ${_memoData.stadium} 직관 다이어리 #ILU',
      shareContent: Container(
        color: Colors.white,
        padding: const EdgeInsets.all(14),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(file, fit: BoxFit.contain),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final teamColor =
        context.watch<TeamProvider>().selectedTeam?.color ?? BUTTON;
    final selectedLayer = _dakkuLayers
        .where((l) => l.id == _selectedLayerId)
        .firstOrNull;

    return Scaffold(
      backgroundColor: const Color(0xFF0B1120),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B1120),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          '야구 다이어리 스튜디오',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
        actions: [
          IconButton(
            tooltip: '공유하기',
            onPressed: _isExporting ? null : _shareMemo,
            icon: const Icon(Icons.ios_share_rounded, color: Colors.white),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ElevatedButton(
              onPressed: _isExporting
                  ? null
                  : () async {
                      if (widget.returnResultOnSave) {
                        final nav = Navigator.of(context);
                        var finalMemo = _memoData;
                        if (_polaroidPhotoFile != null) {
                          setState(() => _isExporting = true);
                          try {
                            final url = await BaseballMemoBookService.instance
                                .uploadPagePhoto(
                                  'page_${DateTime.now().millisecondsSinceEpoch}',
                                  _polaroidPhotoFile!,
                                );
                            if (url != null) {
                              finalMemo = finalMemo.copyWith(photoUrl: url);
                            }
                          } finally {
                            if (mounted) setState(() => _isExporting = false);
                          }
                        }
                        if (!mounted) return;
                        nav.pop(
                          BaseballMemoStudioResult(
                            memoData: finalMemo,
                            layers: _dakkuLayers,
                            strokes: _strokes,
                          ),
                        );
                      } else {
                        _saveToGallery();
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: teamColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              child: _isExporting
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      widget.returnResultOnSave ? '북에 저장' : '저장',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                Center(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 52),
                    child: AspectRatio(
                      aspectRatio: 0.88,
                      child: RepaintBoundary(
                        key: _captureKey,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final stageW = constraints.maxWidth;
                            final stageH = constraints.maxHeight;
                            final isDrawing = _activeTab == 5;
                            return Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Positioned.fill(
                                  child: () {
                                    final sheetWidget = BaseballMemoSheetWidget(
                                      data: _memoData,
                                      localPhotoFile: _polaroidPhotoFile,
                                      onPolaroidTap:
                                          (_memoData.type ==
                                                  BaseballMemoType
                                                      .polaroidTop ||
                                              _memoData.type ==
                                                  BaseballMemoType.magazineHero)
                                          ? _pickPolaroidPhoto
                                          : null,
                                      onClearPhoto:
                                          (_memoData.type ==
                                                  BaseballMemoType
                                                      .polaroidTop ||
                                              _memoData.type ==
                                                  BaseballMemoType.magazineHero)
                                          ? () {
                                              setState(() {
                                                _polaroidPhotoFile = null;
                                                _memoData = _memoData.copyWith(
                                                  clearPhoto: true,
                                                );
                                              });
                                            }
                                          : null,
                                      onRatingChanged: (rating) {
                                        setState(() {
                                          _memoData = _memoData.copyWith(
                                            rating: rating,
                                          );
                                        });
                                      },
                                    );
                                    if (!_transparentExport) {
                                      return GestureDetector(
                                        onTap: () => setState(
                                          () => _selectedLayerId = null,
                                        ),
                                        child: sheetWidget,
                                      );
                                    }
                                    return sheetWidget;
                                  }(),
                                ),
                                if (_dakkuLayers.isNotEmpty)
                                  Positioned.fill(
                                    child: DakkuCanvasOverlay(
                                      layers: _dakkuLayers,
                                      interactive: !isDrawing,
                                      selectedLayerId: _selectedLayerId,
                                      onSelectLayer: (id) {
                                        setState(() => _selectedLayerId = id);
                                      },
                                      onUpdateLayer: (updated) {
                                        setState(() {
                                          _dakkuLayers = _dakkuLayers
                                              .map(
                                                (l) => l.id == updated.id
                                                    ? updated
                                                    : l,
                                              )
                                              .toList();
                                        });
                                      },
                                      onDeleteLayer: (id) {
                                        setState(() {
                                          _dakkuLayers = _dakkuLayers
                                              .where((l) => l.id != id)
                                              .toList();
                                          if (_selectedLayerId == id) {
                                            _selectedLayerId = null;
                                          }
                                        });
                                      },
                                    ),
                                  ),
                                // 형광펜 / 세필 펜 드로잉 레이어
                                Positioned.fill(
                                  child: IgnorePointer(
                                    ignoring: !isDrawing,
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onPanStart: (d) {
                                        final nx = (d.localPosition.dx / stageW)
                                            .clamp(0.0, 1.0);
                                        final ny = (d.localPosition.dy / stageH)
                                            .clamp(0.0, 1.0);
                                        setState(() {
                                          _selectedLayerId = null;
                                          _activeStroke = DakkuStroke(
                                            points: [Offset(nx, ny)],
                                            colorValue: _brushColorValue,
                                            strokeWidth:
                                                _isHighlighter ? 14.0 : 3.2,
                                            isHighlighter: _isHighlighter,
                                          );
                                          _strokes = [
                                            ..._strokes,
                                            _activeStroke!,
                                          ];
                                        });
                                      },
                                      onPanUpdate: (d) {
                                        if (_activeStroke == null) return;
                                        final nx = (d.localPosition.dx / stageW)
                                            .clamp(0.0, 1.0);
                                        final ny = (d.localPosition.dy / stageH)
                                            .clamp(0.0, 1.0);
                                        final updated = _activeStroke!
                                            .copyWith(
                                          points: [
                                            ..._activeStroke!.points,
                                            Offset(nx, ny),
                                          ],
                                        );
                                        setState(() {
                                          _activeStroke = updated;
                                          _strokes = [
                                            ..._strokes.sublist(
                                              0,
                                              _strokes.length - 1,
                                            ),
                                            updated,
                                          ];
                                        });
                                      },
                                      onPanEnd: (_) {
                                        setState(() => _activeStroke = null);
                                      },
                                      child: CustomPaint(
                                        painter: _DakkuStrokePainter(
                                          strokes: _strokes,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 10,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _stagePill(
                        icon: Icons.calendar_month_rounded,
                        label: '대진 불러오기',
                        color: const Color(0xFF1E293B),
                        onTap: () => _openSchedulePickerSheet(teamColor),
                      ),
                      const SizedBox(width: 6),
                      _stagePill(
                        icon: Icons.download_rounded,
                        label: '굿노트 PNG',
                        color: const Color(0xFF0F766E),
                        onTap: _saveGoodNotesPng,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _buildBottomDock(teamColor, selectedLayer),
        ],
      ),
    );
  }

  Widget _stagePill({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: Colors.white),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomDock(Color teamColor, DakkuLayer? selectedLayer) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    const tabs = ['✍️ 쓰기', '속지·컬러', '어록', '푸드', '마테', '그리기'];
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(14, 10, 14, math.max(bottomInset, 12)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (selectedLayer != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: teamColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Text(
                    '크기',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: teamColor,
                    ),
                  ),
                  Expanded(
                    child: Slider(
                      value: selectedLayer.scale.clamp(0.6, 1.8),
                      min: 0.6,
                      max: 1.8,
                      activeColor: teamColor,
                      onChanged: (v) => setState(() {
                        _dakkuLayers = _dakkuLayers
                            .map(
                              (l) => l.id == selectedLayer.id
                                  ? l.copyWith(scale: v)
                                  : l,
                            )
                            .toList();
                      }),
                    ),
                  ),
                  Text(
                    '회전',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: teamColor,
                    ),
                  ),
                  Expanded(
                    child: Slider(
                      value: selectedLayer.rotation.clamp(-0.6, 0.6),
                      min: -0.6,
                      max: 0.6,
                      activeColor: teamColor,
                      onChanged: (v) => setState(() {
                        _dakkuLayers = _dakkuLayers
                            .map(
                              (l) => l.id == selectedLayer.id
                                  ? l.copyWith(rotation: v)
                                  : l,
                            )
                            .toList();
                      }),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _dakkuLayers = _dakkuLayers
                            .where((l) => l.id != selectedLayer.id)
                            .toList();
                        _selectedLayerId = null;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        size: 16,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          Row(
            children: List.generate(tabs.length, (i) {
              final sel = _activeTab == i;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _activeTab = i),
                  child: Container(
                    margin: EdgeInsets.only(right: i < tabs.length - 1 ? 5 : 0),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: sel ? teamColor : context.bgColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      tabs[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: sel ? Colors.white : context.textPrimary,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 10),
          if (_activeTab == 0)
            _buildWriteTab(teamColor)
          else if (_activeTab == 1)
            _buildMemoAndColorTab(teamColor)
          else if (_activeTab == 5)
            _buildDrawingTab(teamColor)
          else
            _buildStickerTray(teamColor),
        ],
      ),
    );
  }

  Widget _buildMemoAndColorTab(Color teamColor) {
    final teamPaperVal = Color.lerp(
      Colors.white,
      teamColor,
      0.08,
    )!.toARGB32();
    final isTeamSelected = _memoData.accentColorValue == teamColor.toARGB32();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          onTap: () async {
            final picked = await showBaseballMemoTypePickerSheet(
              context,
              baseData: _memoData,
              accentColor: teamColor,
            );
            if (picked != null && mounted) {
              setState(() {
                _memoData = _memoData.copyWith(type: picked);
              });
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: teamColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: teamColor.withValues(alpha: 0.35)),
            ),
            child: Row(
              children: [
                Icon(Icons.grid_view_rounded, size: 18, color: teamColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '속지 디자인 · ${_memoData.type.label}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: context.textPrimary,
                        ),
                      ),
                      Text(
                        '실제 디자인 미리보기로 13종 속지 고르기',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: context.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: teamColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    '속지 변경',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Text(
                '다이어리 컬러',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: context.textSecondary,
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () => setState(() {
                  _memoData = _memoData.copyWith(
                    paperColorValue: teamPaperVal,
                    accentColorValue: teamColor.toARGB32(),
                  );
                }),
                child: Container(
                  height: 28,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: teamColor,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: isTeamSelected ? Colors.white : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    '응원팀',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              ..._colorPresets.map((c) {
                final sel =
                    !isTeamSelected && _memoData.accentColorValue == c.accent;
                return GestureDetector(
                  onTap: () => setState(() {
                    _memoData = _memoData.copyWith(
                      paperColorValue: c.paper,
                      accentColorValue: c.accent,
                    );
                  }),
                  child: Container(
                    width: 28,
                    height: 28,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: Color(c.accent),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: sel ? Colors.white : Colors.grey.shade400,
                        width: sel ? 2.4 : 1,
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Text(
                '폰트',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: context.textSecondary,
                ),
              ),
              const SizedBox(width: 10),
              ...BaseballMemoFont.values.map((f) {
                final sel = _memoData.font == f;
                return GestureDetector(
                  onTap: () => setState(() {
                    _memoData = _memoData.copyWith(font: f);
                  }),
                  child: Container(
                    margin: const EdgeInsets.only(right: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: sel
                          ? teamColor.withValues(alpha: 0.14)
                          : context.bgColor,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: sel ? teamColor : context.borderColor,
                      ),
                    ),
                    child: Text(
                      f.label,
                      style: f.applyTo(
                        TextStyle(
                          fontSize: 11.5,
                          fontWeight: sel ? FontWeight.w900 : FontWeight.w700,
                          color: sel ? teamColor : context.textPrimary,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStickerTray(Color teamColor) {
    const stadiumFilters = [
      '전체',
      '공통',
      '잠실',
      '문학',
      '수원',
      '고척',
      '대전',
      '대구',
      '광주',
      '사직',
      '창원',
    ];
    final items = switch (_activeTab) {
      2 => DakkuStickerCatalog.quotes,
      3 =>
        _foodStadiumFilter == '전체'
            ? DakkuStickerCatalog.foods
            : DakkuStickerCatalog.foods
                  .where((f) => f.stadiumTag == _foodStadiumFilter)
                  .toList(),
      _ => DakkuStickerCatalog.tapes,
    };

    return Column(
      children: [
        if (_activeTab == 3) ...[
          SizedBox(
            height: 26,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: stadiumFilters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 5),
              itemBuilder: (_, idx) {
                final st = stadiumFilters[idx];
                final sel = _foodStadiumFilter == st;
                return GestureDetector(
                  onTap: () => setState(() => _foodStadiumFilter = st),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: sel ? const Color(0xFF141B2D) : context.bgColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      st,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: sel ? Colors.white : context.textSecondary,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
        ],
        SizedBox(
          height: 54,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, idx) {
              final item = items[idx];
              return GestureDetector(
                onTap: () {
                  final nextZ = _dakkuLayers.isEmpty
                      ? 1
                      : (_dakkuLayers.map((e) => e.zIndex).reduce(math.max) +
                            1);
                  final randomTilt = item.type == DakkuLayerType.tape
                      ? -0.14
                      : (math.Random().nextDouble() * 0.14) - 0.07;
                  final layer = DakkuLayer(
                    id: 'bm_${DateTime.now().microsecondsSinceEpoch}',
                    type: item.type,
                    presetId: item.id,
                    nx: 0.45 + (idx % 3) * 0.05,
                    ny: 0.42 + (idx % 2) * 0.08,
                    rotation: randomTilt,
                    zIndex: nextZ,
                    isPro: item.isPro,
                  );
                  setState(() {
                    _dakkuLayers = [..._dakkuLayers, layer];
                    _selectedLayerId = layer.id;
                  });
                },
                child: item.type == DakkuLayerType.tape
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: context.borderColor),
                        ),
                        child: Transform.rotate(
                          angle: -0.05,
                          child: DakkuStickerItemWidget(
                            layer: DakkuLayer(
                              id: 'preview_${item.id}',
                              type: DakkuLayerType.tape,
                              presetId: item.id,
                              nx: 0.5,
                              ny: 0.5,
                              zIndex: 0,
                              isPro: item.isPro,
                            ),
                          ),
                        ),
                      )
                    : Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: context.bgColor,
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(color: context.borderColor),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              item.emoji != null
                                  ? '${item.emoji} ${item.label}'
                                  : item.label.replaceAll('\n', ' '),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: context.textPrimary,
                              ),
                            ),
                            if (item.stadiumTag != null)
                              Text(
                                item.stadiumTag!,
                                style: TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w800,
                                  color: teamColor,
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
    );
  }

  Future<void> _openSchedulePickerSheet(Color teamColor) async {
    final picked = await showGameSchedulePickerSheet(
      context,
      accentColor: teamColor,
      subtitle: '오늘 다이어리에 담을 경기를 골라주세요',
    );

    if (picked != null && mounted) {
      final dt = picked.dateTimeKst;
      final dateStr =
          '${dt.year}.${dt.month.toString().padLeft(2, '0')}.${dt.day.toString().padLeft(2, '0')}';
      setState(() {
        _memoData = _memoData.copyWith(
          date: dateStr,
          stadium: picked.stadium,
          awayTeam: picked.awayTeam,
          homeTeam: picked.homeTeam,
        );
      });
    }
  }

  Widget _buildWriteTab(Color teamColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _writeQuickBtn(
                icon: Icons.scoreboard_outlined,
                label: '스코어 입력',
                teamColor: teamColor,
                onTap: () => _openQuickScoreSheet(teamColor),
              ),
              const SizedBox(width: 6),
              _writeQuickBtn(
                icon: Icons.format_list_numbered_rounded,
                label: '라인업 입력',
                teamColor: teamColor,
                onTap: () => _openQuickLineupSheet(teamColor),
              ),
              const SizedBox(width: 6),
              _writeQuickBtn(
                icon: Icons.place_outlined,
                label: '날짜 · 구장',
                teamColor: teamColor,
                onTap: () => _openQuickMetaSheet(teamColor),
              ),
              if (_memoData.type == BaseballMemoType.dualLineup) ...[
                const SizedBox(width: 6),
                _writeQuickBtn(
                  icon: Icons.star_rounded,
                  label: '별점 ${_memoData.rating}/5',
                  teamColor: teamColor,
                  onTap: () => _openQuickRatingSheet(teamColor),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _diaryCtrl,
          minLines: 2,
          maxLines: 3,
          onChanged: (v) {
            setState(() {
              _memoData = _memoData.copyWith(memoText: v);
            });
          },
          style: _memoData.font.applyTo(
            TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: context.textPrimary,
            ),
            isDiary: true,
          ),
          decoration: InputDecoration(
            hintText: '오늘의 직관 일기를 입력하면 위 시트에 바로 반영돼요...',
            hintStyle: TextStyle(fontSize: 11.5, color: context.textSecondary),
            filled: true,
            fillColor: context.bgColor,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 9,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: context.borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: context.borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: teamColor, width: 1.4),
            ),
          ),
        ),
      ],
    );
  }

  Widget _writeQuickBtn({
    required IconData icon,
    required String label,
    required Color teamColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: teamColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: teamColor.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: teamColor),
            const SizedBox(width: 5),
            Text(
              label,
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

  Future<void> _pickPolaroidPhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1080,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _polaroidPhotoFile = File(picked.path);
    });
  }

  Future<void> _openQuickRatingSheet(Color teamColor) async {
    var selected = _memoData.rating;
    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '오늘 경기 별점',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Text(
                        '$selected / 5',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFFB45309),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (idx) {
                    final score = idx + 1;
                    final filled = score <= selected;
                    return GestureDetector(
                      onTap: () => setModalState(() => selected = score),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Icon(
                          filled
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 40,
                          color: filled
                              ? const Color(0xFFF59E0B)
                              : const Color(0xFFCBD5E1),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, selected),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: teamColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    '별점 적용하기',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        _memoData = _memoData.copyWith(rating: picked);
      });
    }
  }

  Future<void> _openQuickMetaSheet(Color teamColor) async {
    final dateCtrl = TextEditingController(text: _memoData.date);
    final stadiumCtrl = TextEditingController(text: _memoData.stadium);
    const stadiums = [
      '잠실야구장',
      '대구삼성라이온즈파크',
      '사직야구장',
      '광주-기아 챔피언스필드',
      '인천SSG랜더스필드',
      '고척스카이돔',
      '수원KT위즈파크',
      '한화생명 볼파크',
      '창원NC파크',
    ];

    DateTime parseInitialDate(String raw) {
      final parts = raw.trim().split('.');
      if (parts.length == 3) {
        final y = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        final d = int.tryParse(parts[2]);
        if (y != null && m != null && d != null) {
          return DateTime(y, m, d);
        }
      }
      return DateTime.now();
    }

    String formatDotDate(DateTime dt) {
      return '${dt.year}.${dt.month.toString().padLeft(2, '0')}.${dt.day.toString().padLeft(2, '0')}';
    }

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final currentStadium = stadiumCtrl.text.trim();
          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                18,
                10,
                18,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const Text(
                    '날짜 · 구장 수정',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6F8FB),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: teamColor.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            Icons.calendar_today_rounded,
                            size: 16,
                            color: teamColor,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'GAME DATE',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                              const SizedBox(height: 2),
                              TextField(
                                controller: dateCtrl,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF111827),
                                ),
                                decoration: const InputDecoration(
                                  hintText: '2026.10.06',
                                  hintStyle: TextStyle(
                                    color: Color(0xFF94A3B8),
                                    fontWeight: FontWeight.w600,
                                  ),
                                  isDense: true,
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () {
                            setModalState(() {
                              dateCtrl.text = formatDotDate(DateTime.now());
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: teamColor.withValues(alpha: 0.28),
                              ),
                            ),
                            child: Text(
                              '오늘',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: teamColor,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: parseInitialDate(dateCtrl.text),
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2030),
                              builder: (dCtx, child) => Theme(
                                data: Theme.of(dCtx).copyWith(
                                  colorScheme: ColorScheme.light(
                                    primary: teamColor,
                                  ),
                                ),
                                child: child!,
                              ),
                            );
                            if (picked != null) {
                              setModalState(() {
                                dateCtrl.text = formatDotDate(picked);
                              });
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: teamColor.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '달력',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: teamColor,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6F8FB),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: teamColor.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            Icons.stadium_outlined,
                            size: 16,
                            color: teamColor,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'STADIUM',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                              const SizedBox(height: 2),
                              TextField(
                                controller: stadiumCtrl,
                                onChanged: (_) => setModalState(() {}),
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF111827),
                                ),
                                decoration: const InputDecoration(
                                  hintText: '구장 이름 입력',
                                  hintStyle: TextStyle(
                                    color: Color(0xFF94A3B8),
                                    fontWeight: FontWeight.w600,
                                  ),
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
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: stadiums.map((s) {
                      final selected = currentStadium == s;
                      return GestureDetector(
                        onTap: () {
                          setModalState(() {
                            stadiumCtrl.text = s;
                            stadiumCtrl.selection = TextSelection.collapsed(
                              offset: s.length,
                            );
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? teamColor.withValues(alpha: 0.10)
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: selected
                                  ? teamColor
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Text(
                            s,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: selected
                                  ? FontWeight.w800
                                  : FontWeight.w700,
                              color: selected
                                  ? teamColor
                                  : const Color(0xFF475569),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: teamColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      '적용하기',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (saved == true && mounted) {
      setState(() {
        _memoData = _memoData.copyWith(
          date: dateCtrl.text.trim(),
          stadium: stadiumCtrl.text.trim(),
        );
      });
    }
    _disposeControllersAfterTransition([dateCtrl, stadiumCtrl]);
  }

  void _disposeControllersAfterTransition(List<TextEditingController> ctrls) {
    Future<void>.delayed(const Duration(milliseconds: 400), () {
      for (final c in ctrls) {
        c.dispose();
      }
    });
  }

  Future<void> _openQuickScoreSheet(Color teamColor) async {
    final awayTeamCtrl = TextEditingController(text: _memoData.awayTeam);
    final homeTeamCtrl = TextEditingController(text: _memoData.homeTeam);
    final awayInnings = List.generate(
      9,
      (i) => TextEditingController(text: _memoData.awayInnings[i]),
    );
    final homeInnings = List.generate(
      9,
      (i) => TextEditingController(text: _memoData.homeInnings[i]),
    );

    int? sumInnings(List<TextEditingController> ctrls) {
      int sum = 0;
      bool hasAny = false;
      for (final c in ctrls) {
        final v = int.tryParse(c.text.trim());
        if (v != null) {
          hasAny = true;
          sum += v;
        }
      }
      return hasAny ? sum : null;
    }

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final awayR = sumInnings(awayInnings);
          final homeR = sumInnings(homeInnings);
          return Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              18,
              16,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  '스코어 입력',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: awayTeamCtrl,
                        decoration: InputDecoration(
                          labelText: '원정팀',
                          isDense: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        'vs',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        controller: homeTeamCtrl,
                        decoration: InputDecoration(
                          labelText: '홈팀',
                          isDense: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Table(
                  border: TableBorder.all(color: const Color(0xFFE2E8F0)),
                  columnWidths: const {0: FlexColumnWidth(1.6)},
                  children: [
                    TableRow(
                      decoration: const BoxDecoration(color: Color(0xFFF8FAFC)),
                      children: [
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 5),
                          child: Text(
                            'TEAM',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        for (int i = 1; i <= 9; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Text(
                              '$i',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 5),
                          child: Text(
                            'R',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    _quickScoreRow(
                      awayTeamCtrl.text,
                      awayInnings,
                      awayR,
                      () => setModalState(() {}),
                    ),
                    _quickScoreRow(
                      homeTeamCtrl.text,
                      homeInnings,
                      homeR,
                      () => setModalState(() {}),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: teamColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    '스코어 적용하기',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (saved == true && mounted) {
      setState(() {
        _memoData = _memoData.copyWith(
          awayTeam: awayTeamCtrl.text.trim(),
          homeTeam: homeTeamCtrl.text.trim(),
          awayInnings: awayInnings.map((c) => c.text.trim()).toList(),
          homeInnings: homeInnings.map((c) => c.text.trim()).toList(),
          awayScore: sumInnings(awayInnings),
          homeScore: sumInnings(homeInnings),
        );
      });
    }
    _disposeControllersAfterTransition([
      awayTeamCtrl,
      homeTeamCtrl,
      ...awayInnings,
      ...homeInnings,
    ]);
  }

  TableRow _quickScoreRow(
    String teamLabel,
    List<TextEditingController> ctrls,
    int? total,
    VoidCallback onChanged,
  ) {
    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: Text(
            teamLabel.isEmpty ? '-' : teamLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800),
          ),
        ),
        for (int i = 0; i < 9; i++)
          TextField(
            controller: ctrls[i],
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            maxLength: 2,
            onChanged: (_) => onChanged(),
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            decoration: const InputDecoration(
              isDense: true,
              counterText: '',
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 6),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(
            total?.toString() ?? '-',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900),
          ),
        ),
      ],
    );
  }

  Future<void> _openQuickLineupSheet(Color teamColor) async {
    final isDualLineup = _memoData.type == BaseballMemoType.dualLineup;
    final homeCtrls = List.generate(
      10,
      (i) => TextEditingController(text: _memoData.lineup[i]),
    );
    final homePositions = List<String>.from(_memoData.lineupPositions);
    final awayCtrls = List.generate(
      10,
      (i) => TextEditingController(text: _memoData.awayLineup[i]),
    );
    final awayPositions = List<String>.from(_memoData.awayLineupPositions);
    var editingAway = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final activeCtrls = editingAway ? awayCtrls : homeCtrls;
          final activePositions = editingAway ? awayPositions : homePositions;
          final filledCount = activeCtrls
              .where((c) => c.text.trim().isNotEmpty)
              .length;
          return SafeArea(
            child: SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.80,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  18,
                  10,
                  18,
                  MediaQuery.of(ctx).viewInsets.bottom + 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        const Text(
                          '라인업 입력',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: teamColor.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$filledCount / 10',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: teamColor,
                            ),
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: () {
                            setModalState(() {
                              for (final c in activeCtrls) {
                                c.clear();
                              }
                              for (int i = 0; i < activePositions.length; i++) {
                                activePositions[i] = '';
                              }
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              '비우기',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (isDualLineup) ...[
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () =>
                                    setModalState(() => editingAway = false),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: !editingAway
                                        ? Colors.white
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    '홈 팀 (${_memoData.homeTeam})',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: !editingAway
                                          ? teamColor
                                          : const Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () =>
                                    setModalState(() => editingAway = true),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: editingAway
                                        ? Colors.white
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    '원정 팀 (${_memoData.awayTeam})',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: editingAway
                                          ? teamColor
                                          : const Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Expanded(
                      child: ListView.separated(
                        itemCount: 10,
                        separatorBuilder: (_, idx) => idx == 8
                            ? Padding(
                                padding: const EdgeInsets.only(
                                  top: 10,
                                  bottom: 6,
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      'STARTING PITCHER',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.6,
                                        color: teamColor,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Expanded(
                                      child: Divider(
                                        height: 1,
                                        color: Color(0xFFE2E8F0),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : const SizedBox(height: 7),
                        itemBuilder: (_, idx) {
                          final isPitcher = idx == 9;
                          final pos = activePositions[idx];
                          if (isPitcher) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: teamColor.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: teamColor.withValues(alpha: 0.28),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: teamColor,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      '선발 P',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: activeCtrls[idx],
                                      onChanged: (_) => setModalState(() {}),
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF111827),
                                      ),
                                      decoration: const InputDecoration(
                                        hintText: '선발 투수 이름 입력',
                                        hintStyle: TextStyle(
                                          color: Color(0xFF94A3B8),
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13.5,
                                        ),
                                        isDense: true,
                                        border: InputBorder.none,
                                        contentPadding: EdgeInsets.symmetric(
                                          vertical: 6,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }

                          final hasPos = pos.isNotEmpty;
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF6F8FB),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 26,
                                  height: 26,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: teamColor.withValues(alpha: 0.10),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${idx + 1}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      color: teamColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: () async {
                                    final sel =
                                        await _openLineupPositionPickerSheet(
                                          ctx,
                                          idx + 1,
                                          pos,
                                          teamColor,
                                        );
                                    if (sel != null) {
                                      setModalState(
                                        () => activePositions[idx] = sel,
                                      );
                                    }
                                  },
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      minWidth: 58,
                                    ),
                                    height: 28,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                    ),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: hasPos
                                          ? teamColor.withValues(alpha: 0.10)
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: hasPos
                                            ? teamColor.withValues(alpha: 0.28)
                                            : const Color(0xFFCBD5E1),
                                      ),
                                    ),
                                    child: Text(
                                      hasPos ? pos : '+ 포지션',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: hasPos
                                            ? teamColor
                                            : const Color(0xFF94A3B8),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: activeCtrls[idx],
                                    onChanged: (_) => setModalState(() {}),
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF111827),
                                    ),
                                    decoration: const InputDecoration(
                                      hintText: '선수명 입력',
                                      hintStyle: TextStyle(
                                        color: Color(0xFF94A3B8),
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13.5,
                                      ),
                                      isDense: true,
                                      border: InputBorder.none,
                                      contentPadding: EdgeInsets.symmetric(
                                        vertical: 6,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: teamColor,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        '라인업 적용하기',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    if (saved == true && mounted) {
      setState(() {
        _memoData = _memoData.copyWith(
          lineup: homeCtrls.map((c) => c.text.trim()).toList(),
          lineupPositions: homePositions,
          awayLineup: awayCtrls.map((c) => c.text.trim()).toList(),
          awayLineupPositions: awayPositions,
        );
      });
    }
    _disposeControllersAfterTransition([...homeCtrls, ...awayCtrls]);
  }

  Future<String?> _openLineupPositionPickerSheet(
    BuildContext ctx,
    int batterOrder,
    String currentPos,
    Color teamColor,
  ) {
    const battery = [('C', '포수'), ('DH', '지명타자'), ('P', '투수')];
    const infield = [
      ('1B', '1루수'),
      ('2B', '2루수'),
      ('3B', '3루수'),
      ('SS', '유격수'),
    ];
    const outfield = [('LF', '좌익수'), ('CF', '중견수'), ('RF', '우익수')];

    Widget buildGrid(BuildContext pCtx, List<(String, String)> items) {
      return Row(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: GestureDetector(
                onTap: () => Navigator.pop(pCtx, items[i].$1),
                child: Builder(
                  builder: (_) {
                    final selected = currentPos == items[i].$1;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 6,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? teamColor.withValues(alpha: 0.10)
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected
                              ? teamColor
                              : const Color(0xFFE2E8F0),
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            items[i].$1,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: selected
                                  ? teamColor
                                  : const Color(0xFF111827),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            items[i].$2,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ],
      );
    }

    return showModalBottomSheet<String>(
      context: ctx,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (pCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Row(
                children: [
                  Text(
                    '$batterOrder번 타자 포지션',
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Navigator.pop(pCtx, ''),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        '선택 안 함',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                '배터리 · 지명타자',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(height: 6),
              buildGrid(pCtx, battery),
              const SizedBox(height: 12),
              const Text(
                '내야수',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(height: 6),
              buildGrid(pCtx, infield),
              const SizedBox(height: 12),
              const Text(
                '외야수',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(height: 6),
              buildGrid(pCtx, outfield),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawingTab(Color teamColor) {
    final brushColors = [
      0xFFFDE047, // 레몬 형광
      0xFFF9A8D4, // 핑크
      0xFF6EE7B7, // 민트
      0xFF93C5FD, // 스카이
      teamColor.toARGB32(),
      0xFF0F172A, // 잉크 블랙
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _drawModeChip(
              label: '형광펜',
              icon: Icons.highlight_rounded,
              selected: _isHighlighter,
              teamColor: teamColor,
              onTap: () => setState(() => _isHighlighter = true),
            ),
            const SizedBox(width: 6),
            _drawModeChip(
              label: '세필 펜',
              icon: Icons.edit_rounded,
              selected: !_isHighlighter,
              teamColor: teamColor,
              onTap: () => setState(() => _isHighlighter = false),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: _strokes.isEmpty
                  ? null
                  : () => setState(() {
                      _strokes = _strokes.sublist(0, _strokes.length - 1);
                    }),
              icon: const Icon(Icons.undo_rounded, size: 16),
              label: const Text('취소', style: TextStyle(fontSize: 11.5)),
            ),
            TextButton.icon(
              onPressed: _strokes.isEmpty
                  ? null
                  : () => setState(() => _strokes = []),
              icon: const Icon(Icons.delete_outline_rounded, size: 16),
              label: const Text('지우기', style: TextStyle(fontSize: 11.5)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Text(
              '컬러',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: context.textSecondary,
              ),
            ),
            const SizedBox(width: 10),
            ...brushColors.map((cVal) {
              final sel = _brushColorValue == cVal;
              return GestureDetector(
                onTap: () => setState(() => _brushColorValue = cVal),
                child: Container(
                  width: 26,
                  height: 26,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: Color(cVal),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: sel ? teamColor : Colors.black12,
                      width: sel ? 2.4 : 1,
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          '다이어리 위를 손가락으로 문질러 밑줄·하트를 그려보세요',
          style: TextStyle(fontSize: 11, color: context.textSecondary),
        ),
      ],
    );
  }

  Widget _drawModeChip({
    required String label,
    required IconData icon,
    required bool selected,
    required Color teamColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? teamColor.withValues(alpha: 0.14) : context.bgColor,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? teamColor : context.borderColor,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: selected ? teamColor : context.textPrimary,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: selected ? teamColor : context.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DakkuStrokePainter extends CustomPainter {
  final List<DakkuStroke> strokes;
  const _DakkuStrokePainter({required this.strokes});

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in strokes) {
      if (s.points.isEmpty) continue;
      final paint = Paint()
        ..color = s.color.withValues(alpha: s.isHighlighter ? 0.42 : 0.92)
        ..strokeWidth = s.strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      final path = Path();
      final first = Offset(
        s.points.first.dx * size.width,
        s.points.first.dy * size.height,
      );
      path.moveTo(first.dx, first.dy);
      for (int i = 1; i < s.points.length; i++) {
        final pt = Offset(
          s.points[i].dx * size.width,
          s.points[i].dy * size.height,
        );
        path.lineTo(pt.dx, pt.dy);
      }
      if (s.points.length == 1) {
        path.lineTo(first.dx + 0.5, first.dy + 0.5);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DakkuStrokePainter oldDelegate) =>
      oldDelegate.strokes != strokes;
}
