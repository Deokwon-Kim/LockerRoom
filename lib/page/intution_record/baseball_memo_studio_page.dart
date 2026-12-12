import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/dakku_layer_model.dart';
import 'package:lockerroom/model/schedule_model.dart';
import 'package:lockerroom/page/intution_record/widgets/baseball_memo_sheet_widget.dart';
import 'package:lockerroom/page/intution_record/widgets/dakku_sticker_widget.dart';
import 'package:lockerroom/provider/schdule_Provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/provider/ticket_book_provider.dart';
import 'package:lockerroom/services/rewarded_ad_service.dart';
import 'package:lockerroom/widgets/ilu_share_card.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:toastification/toastification.dart';

class BaseballMemoStudioResult {
  final BaseballMemoData memoData;
  final List<DakkuLayer> layers;

  const BaseballMemoStudioResult({
    required this.memoData,
    required this.layers,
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
    this.returnResultOnSave = false,
  });

  @override
  State<BaseballMemoStudioPage> createState() => _BaseballMemoStudioPageState();
}

class _BaseballMemoStudioPageState extends State<BaseballMemoStudioPage> {
  final GlobalKey _captureKey = GlobalKey();

  late BaseballMemoData _memoData;
  List<DakkuLayer> _dakkuLayers = [];
  String? _selectedLayerId;
  int _activeTab = 0; // 0: 떡메·컬러, 1: 야구어록, 2: 구장푸드, 3: 실밥마테
  String _foodStadiumFilter = '전체';
  bool _isExporting = false;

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
  }

  Future<bool> _ensureProOrRewarded() async {
    final tbProvider = context.read<TicketBookProvider>();
    if (tbProvider.isPro) return true;
    final hasPro = _dakkuLayers.any((l) => l.isPro) || _memoData.type.isPro;
    if (!hasPro) return true;

    final watchAd = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          '✨ PRO 다이어리 · 다꾸 잠금 해제',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
        ),
        content: const Text(
          '야구 다이어리 또는 PRO 스티커가 포함되어 있어요.\n짧은 광고 1편을 보시면 이번 야구 다이어리를 무료로 저장·공유할 수 있어요!',
          style: TextStyle(fontSize: 13.5, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('취소'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('🎬 광고 보고 저장하기'),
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

  Future<File?> _renderMemoToFile() async {
    setState(() => _selectedLayerId = null);
    await Future.delayed(const Duration(milliseconds: 50));
    final boundary =
        _captureKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null) return null;

    final image = await boundary.toImage(pixelRatio: 3.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) return null;

    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/ilu_baseball_memo_${DateTime.now().millisecondsSinceEpoch}.png',
    );
    await file.writeAsBytes(byteData.buffer.asUint8List());
    return file;
  }

  Future<void> _saveToGallery() async {
    if (_isExporting) return;
    if (!await _ensureProOrRewarded() || !mounted) return;

    setState(() => _isExporting = true);
    try {
      final file = await _renderMemoToFile();
      if (file == null || !mounted) return;
      await Gal.putImage(file.path);
      if (!mounted) return;
      toastification.show(
        context: context,
        type: ToastificationType.success,
        title: const Text('갤러리에 야구 다이어리를 저장했어요!'),
        autoCloseDuration: const Duration(seconds: 2),
      );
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

  Future<void> _saveToPhotobook() async {
    if (_isExporting) return;
    final tbProvider = context.read<TicketBookProvider>();
    if (!tbProvider.canAddPhoto) {
      toastification.show(
        context: context,
        type: ToastificationType.info,
        title: const Text('무료 포토북 저장 한도에 도달했습니다'),
      );
      return;
    }
    if (!await _ensureProOrRewarded() || !mounted) return;

    setState(() => _isExporting = true);
    File? file;
    try {
      file = await _renderMemoToFile();
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
    if (file == null || !mounted) return;

    final ok = await tbProvider.addTicket(
      imageFile: file,
      date: _memoData.date,
      stadium: _memoData.stadium,
      homeTeam: _memoData.homeTeam,
      awayTeam: _memoData.awayTeam,
      memo: _memoData.memoText,
      bookType: 'photo',
      slotIndex: tbProvider.nextEmptyPhotoSlotIndex,
    );
    if (!mounted) return;
    toastification.show(
      context: context,
      type: ok ? ToastificationType.success : ToastificationType.error,
      title: Text(ok ? '포토북에 야구 다이어리를 담았어요!' : '포토북 저장 실패'),
      autoCloseDuration: const Duration(seconds: 2),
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
                  : () {
                      if (widget.returnResultOnSave) {
                        Navigator.pop(
                          context,
                          BaseballMemoStudioResult(
                            memoData: _memoData,
                            layers: _dakkuLayers,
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
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned.fill(
                              child: GestureDetector(
                                onTap: () =>
                                    setState(() => _selectedLayerId = null),
                                child: BaseballMemoSheetWidget(data: _memoData),
                              ),
                            ),
                            if (_dakkuLayers.isNotEmpty)
                              Positioned.fill(
                                child: DakkuCanvasOverlay(
                                  layers: _dakkuLayers,
                                  interactive: true,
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
                          ],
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
                        icon: Icons.edit_note_rounded,
                        label: '직접 수정',
                        color: teamColor,
                        onTap: () => _openEditorSheet(teamColor),
                      ),
                      const SizedBox(width: 6),
                      _stagePill(
                        icon: Icons.auto_stories_outlined,
                        label: '포토북 담기',
                        color: const Color(0xFF334155),
                        onTap: _saveToPhotobook,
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
    const tabs = ['다이어리·컬러', '야구어록', '구장푸드', '실밥마테'];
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
                    margin: EdgeInsets.only(right: i < 3 ? 6 : 0),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: sel ? teamColor : context.bgColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      tabs[i],
                      style: TextStyle(
                        fontSize: 11.5,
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
            _buildMemoAndColorTab(teamColor)
          else
            _buildStickerTray(teamColor),
        ],
      ),
    );
  }

  Widget _buildMemoAndColorTab(Color teamColor) {
    final types = [
      BaseballMemoType.gingham,
      BaseballMemoType.ticket,
      BaseballMemoType.pinstripe,
      BaseballMemoType.nightBoard,
      BaseballMemoType.gridTape,
      BaseballMemoType.allInOne,
      BaseballMemoType.ground,
    ];
    final teamPaperVal = Color.lerp(
      Colors.white,
      teamColor,
      0.08,
    )!.toARGB32();
    final isTeamSelected = _memoData.accentColorValue == teamColor.toARGB32();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: types.map((t) {
              final sel = _memoData.type == t;
              return GestureDetector(
                onTap: () => setState(() {
                  _memoData = _memoData.copyWith(type: t);
                }),
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: sel
                        ? teamColor.withValues(alpha: 0.12)
                        : context.bgColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: sel ? teamColor : context.borderColor,
                    ),
                  ),
                  child: Text(
                    t.label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: sel ? teamColor : context.textPrimary,
                    ),
                  ),
                ),
              );
            }).toList(),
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
      1 => DakkuStickerCatalog.quotes,
      2 =>
        _foodStadiumFilter == '전체'
            ? DakkuStickerCatalog.foods
            : DakkuStickerCatalog.foods
                  .where((f) => f.stadiumTag == _foodStadiumFilter)
                  .toList(),
      _ => DakkuStickerCatalog.tapes,
    };

    return Column(
      children: [
        if (_activeTab == 2) ...[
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
                  final layer = DakkuLayer(
                    id: 'bm_${DateTime.now().microsecondsSinceEpoch}',
                    type: item.type,
                    presetId: item.id,
                    nx: 0.45 + (idx % 3) * 0.05,
                    ny: 0.42 + (idx % 2) * 0.08,
                    rotation: item.type == DakkuLayerType.tape ? -0.14 : 0.0,
                    zIndex: nextZ,
                    isPro: item.isPro,
                  );
                  setState(() {
                    _dakkuLayers = [..._dakkuLayers, layer];
                    _selectedLayerId = layer.id;
                  });
                },
                child: Container(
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
    final scheduleProvider = context.read<ScheduleProvider>();
    if (!scheduleProvider.loaded) {
      await scheduleProvider.load();
    }
    if (!mounted) return;

    final myTeamSymple =
        context.read<TeamProvider>().selectedTeam?.symplename ?? '';
    final myTeamName = context.read<TeamProvider>().selectedTeam?.name ?? '';
    final all = [...scheduleProvider.allSchedules]
      ..sort((a, b) => b.dateTimeKst.compareTo(a.dateTimeKst));

    bool onlyMyTeam = myTeamSymple.isNotEmpty || myTeamName.isNotEmpty;
    String searchQuery = '';

    final picked = await showModalBottomSheet<ScheduleModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final filtered = all
                .where((g) {
                  if (onlyMyTeam) {
                    final matchMyTeam =
                        g.homeTeam.contains(myTeamSymple) ||
                        g.awayTeam.contains(myTeamSymple) ||
                        (myTeamName.isNotEmpty &&
                            (myTeamName.contains(g.homeTeam) ||
                                myTeamName.contains(g.awayTeam)));
                    if (!matchMyTeam) return false;
                  }
                  if (searchQuery.isNotEmpty) {
                    final q = searchQuery.toLowerCase();
                    return g.homeTeam.toLowerCase().contains(q) ||
                        g.awayTeam.toLowerCase().contains(q) ||
                        g.stadium.toLowerCase().contains(q);
                  }
                  return true;
                })
                .take(60)
                .toList();

            return Material(
              color: Theme.of(ctx).cardColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              clipBehavior: Clip.antiAlias,
              child: SizedBox(
                height: MediaQuery.of(ctx).size.height * 0.72,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 16, 14, 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            '📅 경기일정 대진 불러오기',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          FilterChip(
                            label: const Text(
                              '내 구단만',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            selected: onlyMyTeam,
                            selectedColor: teamColor.withValues(alpha: 0.16),
                            checkmarkColor: teamColor,
                            onSelected: (v) =>
                                setSheetState(() => onlyMyTeam = v),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: TextField(
                        onChanged: (v) =>
                            setSheetState(() => searchQuery = v.trim()),
                        decoration: InputDecoration(
                          hintText: '구단명 또는 구장 검색 (예: 잠실, 두산)',
                          prefixIcon: const Icon(Icons.search, size: 18),
                          isDense: true,
                          filled: true,
                          fillColor: ctx.bgColor,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: filtered.isEmpty
                          ? const Center(
                              child: Text(
                                '일치하는 경기 일정이 없습니다.',
                                style: TextStyle(color: Colors.grey),
                              ),
                            )
                          : ListView.separated(
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (_, idx) {
                                final g = filtered[idx];
                                final dt = g.dateTimeKst;
                                final dateLabel =
                                    '${dt.year}.${dt.month.toString().padLeft(2, '0')}.${dt.day.toString().padLeft(2, '0')}';
                                return ListTile(
                                  dense: true,
                                  title: Text(
                                    '${g.awayTeam} vs ${g.homeTeam}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '$dateLabel · ${g.stadium}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: ctx.textSecondary,
                                    ),
                                  ),
                                  trailing: Icon(
                                    Icons.chevron_right_rounded,
                                    color: teamColor,
                                  ),
                                  onTap: () => Navigator.pop(ctx, g),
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

  Future<void> _openEditorSheet(Color teamColor) async {
    final dateCtrl = TextEditingController(text: _memoData.date);
    final stadiumCtrl = TextEditingController(text: _memoData.stadium);
    final awayNameCtrl = TextEditingController(text: _memoData.awayTeam);
    final homeNameCtrl = TextEditingController(text: _memoData.homeTeam);
    final awayInningCtrls = List.generate(
      9,
      (i) => TextEditingController(
        text: i < _memoData.awayInnings.length ? _memoData.awayInnings[i] : '',
      ),
    );
    final homeInningCtrls = List.generate(
      9,
      (i) => TextEditingController(
        text: i < _memoData.homeInnings.length ? _memoData.homeInnings[i] : '',
      ),
    );
    final lineupCtrls = List.generate(
      10,
      (i) => TextEditingController(
        text: i < _memoData.lineup.length ? _memoData.lineup[i] : '',
      ),
    );
    final positions = List.generate(
      10,
      (i) => i < _memoData.lineupPositions.length
          ? _memoData.lineupPositions[i]
          : (i == 9 ? 'P' : ''),
    );
    final memoCtrl = TextEditingController(text: _memoData.memoText);

    int? sumInningsOrNull(List<TextEditingController> ctrls) {
      bool anyNum = false;
      int total = 0;
      for (final c in ctrls) {
        final parsed = int.tryParse(c.text.trim());
        if (parsed != null) {
          anyNum = true;
          total += parsed;
        }
      }
      return anyNum ? total : null;
    }

    final paper =
        _memoData.type == BaseballMemoType.ground &&
            _memoData.paperColorValue == 0xFFFFF5F7
        ? const Color(0xFFD9E85B)
        : _memoData.paperColor;
    final accent = _memoData.accentColor;

    final saved = await showModalBottomSheet<BaseballMemoData>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final awayR = sumInningsOrNull(awayInningCtrls);
            final homeR = sumInningsOrNull(homeInningCtrls);

            Widget inlineCell(
              TextEditingController ctrl, {
              String hint = '',
              bool bold = false,
              Color? color,
              int maxLen = 2,
            }) {
              return TextField(
                controller: ctrl,
                textAlign: TextAlign.center,
                maxLength: maxLen,
                onChanged: (_) => setSheetState(() {}),
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
                  color: color ?? const Color(0xFF1E293B),
                ),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade400,
                  ),
                  counterText: '',
                  isDense: true,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 5),
                ),
              );
            }

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Material(
                color: Theme.of(ctx).cardColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                clipBehavior: Clip.antiAlias,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(ctx).size.height * 0.88,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 14, 14, 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              '📋 다이어리 위에서 바로 수정',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            ElevatedButton(
                              onPressed: () {
                                Navigator.pop(
                                  ctx,
                                  _memoData.copyWith(
                                    date: dateCtrl.text.trim(),
                                    stadium: stadiumCtrl.text.trim(),
                                    awayTeam: awayNameCtrl.text.trim(),
                                    homeTeam: homeNameCtrl.text.trim(),
                                    awayInnings: awayInningCtrls
                                        .map((c) => c.text.trim())
                                        .toList(),
                                    homeInnings: homeInningCtrls
                                        .map((c) => c.text.trim())
                                        .toList(),
                                    awayScore: sumInningsOrNull(
                                      awayInningCtrls,
                                    ),
                                    homeScore: sumInningsOrNull(
                                      homeInningCtrls,
                                    ),
                                    clearScores:
                                        sumInningsOrNull(awayInningCtrls) ==
                                            null &&
                                        sumInningsOrNull(homeInningCtrls) ==
                                            null,
                                    lineup: lineupCtrls
                                        .map((c) => c.text.trim())
                                        .toList(),
                                    lineupPositions: positions,
                                    memoText: memoCtrl.text.trim(),
                                  ),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: teamColor,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              child: const Text('적용'),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      Flexible(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(14),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: paper,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: accent.withValues(alpha: 0.4),
                                width: 1.3,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      'DATE ',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                        color: accent,
                                      ),
                                    ),
                                    Expanded(
                                      child: TextField(
                                        controller: dateCtrl,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: accent,
                                        ),
                                        decoration: const InputDecoration(
                                          isDense: true,
                                          border: InputBorder.none,
                                          contentPadding: EdgeInsets.zero,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      'STADIUM ',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                        color: accent,
                                      ),
                                    ),
                                    Expanded(
                                      child: TextField(
                                        controller: stadiumCtrl,
                                        textAlign: TextAlign.right,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: accent,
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
                                Divider(
                                  color: accent,
                                  thickness: 1.2,
                                  height: 10,
                                ),
                                if (_memoData.type == BaseballMemoType.ground)
                                  SizedBox(
                                    height: 290,
                                    child: GridView.builder(
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      gridDelegate:
                                          const SliverGridDelegateWithFixedCrossAxisCount(
                                            crossAxisCount: 2,
                                            mainAxisSpacing: 8,
                                            crossAxisSpacing: 8,
                                            childAspectRatio: 3.3,
                                          ),
                                      itemCount: 10,
                                      itemBuilder: (_, idx) {
                                        const posLabels = [
                                          '1번 RF',
                                          '2번 CF',
                                          '3번 1B',
                                          '4번 3B',
                                          '5번 LF',
                                          '6번 SS',
                                          '7번 C',
                                          '8번 DH',
                                          '9번 2B',
                                          'P 투수',
                                        ];
                                        return Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            border: Border.all(
                                              color: accent.withValues(
                                                alpha: 0.45,
                                              ),
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Text(
                                                posLabels[idx],
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w900,
                                                  color: accent,
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: TextField(
                                                  controller: lineupCtrls[idx],
                                                  style: const TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                  decoration:
                                                      const InputDecoration(
                                                        hintText: '선수명',
                                                        isDense: true,
                                                        border:
                                                            InputBorder.none,
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  )
                                else ...[
                                  Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      border: Border.all(
                                        color: accent,
                                        width: 1,
                                      ),
                                    ),
                                    child: Table(
                                      border: TableBorder.all(
                                        color: accent,
                                        width: 0.8,
                                      ),
                                      columnWidths: const {
                                        0: FlexColumnWidth(2.0),
                                      },
                                      children: [
                                        TableRow(
                                          decoration: BoxDecoration(
                                            color: paper,
                                          ),
                                          children: [
                                            _hdrCell('TEAM', accent),
                                            for (int i = 1; i <= 9; i++)
                                              _hdrCell('$i', accent),
                                            _hdrCell('R', accent),
                                          ],
                                        ),
                                        TableRow(
                                          children: [
                                            inlineCell(
                                              awayNameCtrl,
                                              bold: true,
                                              maxLen: 6,
                                            ),
                                            for (int i = 0; i < 9; i++)
                                              inlineCell(awayInningCtrls[i]),
                                            _hdrCell(
                                              awayR != null ? '$awayR' : '',
                                              Colors.black87,
                                            ),
                                          ],
                                        ),
                                        TableRow(
                                          children: [
                                            inlineCell(
                                              homeNameCtrl,
                                              bold: true,
                                              maxLen: 6,
                                            ),
                                            for (int i = 0; i < 9; i++)
                                              inlineCell(homeInningCtrls[i]),
                                            _hdrCell(
                                              homeR != null ? '$homeR' : '',
                                              accent,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        flex: 4,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            border: Border.all(
                                              color: accent,
                                              width: 1,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 4,
                                          ),
                                          child: Column(
                                            children: List.generate(10, (idx) {
                                              final lbl = idx == 9
                                                  ? 'P'
                                                  : '${idx + 1}';
                                              final pos = positions[idx];
                                              return Row(
                                                children: [
                                                  SizedBox(
                                                    width: 14,
                                                    child: Text(
                                                      lbl,
                                                      style: TextStyle(
                                                        fontSize: 10.5,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                        color: accent,
                                                      ),
                                                    ),
                                                  ),
                                                  if (idx < 9)
                                                    PopupMenuButton<String>(
                                                      padding: EdgeInsets.zero,
                                                      tooltip: '포지션 선택',
                                                      onSelected: (val) =>
                                                          setSheetState(
                                                            () =>
                                                                positions[idx] =
                                                                    val,
                                                          ),
                                                      itemBuilder: (_) =>
                                                          BaseballMemoData
                                                              .positionOptions
                                                              .map(
                                                                (opt) => PopupMenuItem<
                                                                  String
                                                                >(
                                                                  value:
                                                                      opt.code,
                                                                  height: 36,
                                                                  child: Text(
                                                                    opt.label,
                                                                    style: const TextStyle(
                                                                      fontSize:
                                                                          12.5,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w700,
                                                                    ),
                                                                  ),
                                                                ),
                                                              )
                                                              .toList(),
                                                      child: Container(
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 4,
                                                              vertical: 2,
                                                            ),
                                                        margin:
                                                            const EdgeInsets.only(
                                                              right: 4,
                                                            ),
                                                        decoration: BoxDecoration(
                                                          color: pos.isNotEmpty
                                                              ? paper
                                                              : Colors
                                                                    .grey
                                                                    .shade100,
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                4,
                                                              ),
                                                          border: Border.all(
                                                            color: pos
                                                                    .isNotEmpty
                                                                ? accent
                                                                      .withValues(
                                                                        alpha:
                                                                            0.5,
                                                                      )
                                                                : Colors
                                                                      .grey
                                                                      .shade300,
                                                          ),
                                                        ),
                                                        child: Text(
                                                          pos.isEmpty
                                                              ? '포지션'
                                                              : pos,
                                                          style: TextStyle(
                                                            fontSize: 8.5,
                                                            fontWeight:
                                                                FontWeight.w900,
                                                            color: pos.isNotEmpty
                                                                ? accent
                                                                : Colors
                                                                      .grey
                                                                      .shade500,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  Expanded(
                                                    child: TextField(
                                                      controller:
                                                          lineupCtrls[idx],
                                                      style: const TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                      decoration: InputDecoration(
                                                        hintText: idx == 9
                                                            ? '선발투수'
                                                            : '${idx + 1}번 타자',
                                                        hintStyle: TextStyle(
                                                          fontSize: 10,
                                                          color: Colors
                                                              .grey
                                                              .shade400,
                                                        ),
                                                        isDense: true,
                                                        border:
                                                            InputBorder.none,
                                                        contentPadding:
                                                            const EdgeInsets.symmetric(
                                                              vertical: 4,
                                                            ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              );
                                            }),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        flex: 5,
                                        child: Container(
                                          height: 230,
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            border: Border.all(
                                              color: accent,
                                              width: 1,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          padding: const EdgeInsets.all(8),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '오늘의 직관 일기',
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w900,
                                                  color: accent,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Expanded(
                                                child: TextField(
                                                  controller: memoCtrl,
                                                  maxLines: null,
                                                  expands: true,
                                                  style: const TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w700,
                                                    height: 1.4,
                                                  ),
                                                  decoration: InputDecoration(
                                                    hintText:
                                                        '오늘 직관 소감을 적어보세요!',
                                                    hintStyle: TextStyle(
                                                      fontSize: 11,
                                                      color:
                                                          Colors.grey.shade400,
                                                    ),
                                                    border: InputBorder.none,
                                                    contentPadding:
                                                        EdgeInsets.zero,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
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
          },
        );
      },
    );

    if (saved != null && mounted) {
      setState(() => _memoData = saved);
    }
  }

  Widget _hdrCell(String text, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w900,
          color: color,
        ),
      ),
    );
  }
}
