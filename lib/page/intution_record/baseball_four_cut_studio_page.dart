import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/dakku_layer_model.dart';
import 'package:lockerroom/model/team_model.dart';
import 'package:lockerroom/page/intution_record/four_cut_archive_page.dart';
import 'package:lockerroom/page/intution_record/inning_film_baseball_frames.dart';
import 'package:lockerroom/page/intution_record/inning_film_vector_frames.dart';
import 'package:lockerroom/page/intution_record/four_cut_camera_guide_page.dart';
import 'package:lockerroom/page/intution_record/widgets/binder_cover_artwork.dart';
import 'package:lockerroom/page/intution_record/widgets/dakku_sticker_widget.dart';
import 'package:lockerroom/page/intution_record/widgets/four_cut_photo_editor_widgets.dart';
import 'package:lockerroom/page/intution_record/widgets/game_schedule_picker_sheet.dart';
import 'package:lockerroom/page/intution_record/widgets/jersey_back_stage_layer.dart';
import 'package:lockerroom/provider/four_cut_archive_provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/services/dev_analytics_service.dart';
import 'package:lockerroom/provider/ticket_book_provider.dart';
import 'package:lockerroom/services/rewarded_ad_service.dart';
import 'package:lockerroom/widgets/ilu_share_card.dart';
import 'package:lockerroom/widgets/team_wordmark.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';

import 'package:lockerroom/model/four_cut_studio_models.dart';
import 'package:lockerroom/provider/four_cut_studio_provider.dart';

import 'package:lockerroom/model/diy_studio_models.dart';
import 'package:lockerroom/page/intution_record/widgets/diy_studio_controls.dart';
import 'package:lockerroom/page/intution_record/widgets/four_cut_qr_share_sheet.dart';
import 'package:lockerroom/page/intution_record/widgets/inning_film_doodle_meme_frame.dart';
import 'package:lockerroom/page/intution_record/widgets/inning_film_studio_painters.dart';

export 'package:lockerroom/model/four_cut_studio_models.dart';

part 'baseball_four_cut_studio_frames.dart';

class BaseballFourCutStudioPage extends StatefulWidget {
  final TeamModel? initialTeam;
  final String? opponentName;
  final String? stadium;
  final String? dateText;
  final String? myScore;
  final String? oppScore;
  final bool returnFileOnConfirm;
  final List<File?>? initialCutPhotos;
  final List<String>? initialCutPhotoUrls;
  final bool hasLegacyCompositeOnly;
  final FourCutLayout? initialLayout;
  final FourCutFrameDesign? initialDesign;
  final FourCutTheme? initialTheme;
  final WordmarkMode? initialWordmarkMode;
  final String? initialSticker;
  final String? initialComment;
  final String? editingFourCutId;
  final Map<String, dynamic>? initialConfig;
  final bool popWithSavedId;
  final bool isEmbeddedPreview;

  const BaseballFourCutStudioPage({
    super.key,
    this.initialTeam,
    this.opponentName,
    this.stadium,
    this.dateText,
    this.myScore,
    this.oppScore,
    this.returnFileOnConfirm = false,
    this.initialCutPhotos,
    this.initialCutPhotoUrls,
    this.hasLegacyCompositeOnly = false,
    this.initialLayout,
    this.initialDesign,
    this.initialTheme,
    this.initialWordmarkMode,
    this.initialSticker,
    this.initialComment,
    this.editingFourCutId,
    this.initialConfig,
    this.popWithSavedId = false,
    this.isEmbeddedPreview = false,
  });

  @override
  State<BaseballFourCutStudioPage> createState() =>
      _BaseballFourCutStudioPageState();
}

class _BaseballFourCutStudioPageState extends State<BaseballFourCutStudioPage> {
  final GlobalKey _captureKey = GlobalKey();
  final ImagePicker _picker = ImagePicker();
  late final TextEditingController _commentController;
  late final TextEditingController _jerseyNameCtrl;
  late final TextEditingController _jerseyNumCtrl;
  late final List<TextEditingController> _lineupNameCtrls;
  late final List<TextEditingController> _lineupPosCtrls;
  late final TextEditingController _lockerNameCtrl;
  late final TextEditingController _lockerNumCtrl;
  Color? _lockerPlateColor;

  late final FourCutStudioProvider _vm;

  List<File?> get _photos => _vm.photos;
  List<FourCutSlotEdit> get _slotEdits => _vm.slotEdits;
  List<bool> get _loadingSlots => _vm.loadingSlots;
  FourCutColorFilter get _globalFilter => _vm.globalFilter;
  set _globalFilter(FourCutColorFilter v) => _vm.globalFilter = v;
  double get _globalFilterIntensity => _vm.globalFilterIntensity;
  set _globalFilterIntensity(double v) => _vm.globalFilterIntensity = v;
  bool get _applyFilterSingleCut => _vm.applyFilterSingleCut;
  set _applyFilterSingleCut(bool v) => _vm.applyFilterSingleCut = v;
  int get _selectedCutIndex => _vm.selectedCutIndex;
  set _selectedCutIndex(int v) => _vm.selectedCutIndex = v;
  bool get _swapMode => _vm.swapMode;
  set _swapMode(bool v) => _vm.swapMode = v;
  int? get _swapFirstIndex => _vm.swapFirstIndex;
  set _swapFirstIndex(int? v) => _vm.swapFirstIndex = v;
  PositionCharacter get _positionChar => _vm.positionChar;
  set _positionChar(PositionCharacter v) => _vm.positionChar = v;
  JerseyTopperMode get _jerseyTopperMode => _vm.jerseyTopperMode;
  set _jerseyTopperMode(JerseyTopperMode v) => _vm.jerseyTopperMode = v;
  bool get _loadingDialogVisible => _vm.loadingDialogVisible;
  set _loadingDialogVisible(bool v) => _vm.loadingDialogVisible = v;
  TeamModel? get _selectedTeam => _vm.selectedTeam;
  set _selectedTeam(TeamModel? v) => _vm.selectedTeam = v;
  TeamModel? get _opponentTeam => _vm.opponentTeam;
  set _opponentTeam(TeamModel? v) => _vm.opponentTeam = v;
  WordmarkMode get _wordmarkMode => _vm.wordmarkMode;
  set _wordmarkMode(WordmarkMode v) => _vm.wordmarkMode = v;
  TopBadgeStyle get _badgeStyle => _vm.badgeStyle;
  set _badgeStyle(TopBadgeStyle v) => _vm.badgeStyle = v;
  FourCutLayout get _layout => _vm.layout;
  set _layout(FourCutLayout v) => _vm.layout = v;
  FourCutFrameDesign get _design => _vm.design;
  set _design(FourCutFrameDesign v) => _vm.design = v;
  FourCutTheme get _theme => _vm.theme;
  set _theme(FourCutTheme v) => _vm.theme = v;
  bool _hasCustomMemeTheme = false;
  Color _diyBgColor = const Color(0xFF141E30);
  bool _diyUseCustomBgColor = false;
  DiyLogoPosition _diyLogoPosition = DiyLogoPosition.topLeft;
  bool _diyShowWatermark = true;
  DiyBubbleStyle _diyBubbleStyle = DiyBubbleStyle.oval;
  double _diyBubbleScale = 1.0;
  String? _selectedDiyItemId;
  double _diyDockHeight = 290.0;
  final List<DiyStickerItem> _diyStickers = [];
  final List<DiyBubbleItem> _diyBubbles = [];
  String get _awayOriginCode => _vm.awayOriginCode;
  set _awayOriginCode(String v) => _vm.awayOriginCode = v;
  String get _awayDestCode => _vm.awayDestCode;
  set _awayDestCode(String v) => _vm.awayDestCode = v;
  bool get _shownAwayTripGuide => _vm.shownAwayTripGuide;
  set _shownAwayTripGuide(bool v) => _vm.shownAwayTripGuide = v;
  String get _selectedSticker => _vm.selectedSticker;
  set _selectedSticker(String v) => _vm.selectedSticker = v;
  int get _activeTab => _vm.activeTab;
  set _activeTab(int v) => _vm.activeTab = v;
  bool get _isExporting => _vm.isExporting;
  set _isExporting(bool v) => _vm.isExporting = v;
  Set<FourCutLayout> get _unlockedProLayouts => _vm.unlockedProLayouts;
  Set<FourCutFrameDesign> get _unlockedAdFreeDesigns =>
      _vm.unlockedAdFreeDesigns;
  List<DakkuLayer> get _dakkuLayers => _vm.dakkuLayers;
  set _dakkuLayers(List<DakkuLayer> v) => _vm.dakkuLayers = v;
  String? get _selectedDakkuLayerId => _vm.selectedDakkuLayerId;
  set _selectedDakkuLayerId(String? v) => _vm.selectedDakkuLayerId = v;

  static const String _customPresetsPrefKey =
      FourCutStudioProvider.customPresetsPrefKey;
  File? get _customBgFile => _vm.customBgFile;
  set _customBgFile(File? v) => _vm.customBgFile = v;
  double get _customBgBlur => _vm.customBgBlur;
  set _customBgBlur(double v) => _vm.customBgBlur = v;
  double get _customBgZoom => _vm.customBgZoom;
  set _customBgZoom(double v) => _vm.customBgZoom = v;
  CustomPhotoTint get _customBgTint => _vm.customBgTint;
  set _customBgTint(CustomPhotoTint v) => _vm.customBgTint = v;
  double get _customBgTintOpacity => _vm.customBgTintOpacity;
  set _customBgTintOpacity(double v) => _vm.customBgTintOpacity = v;
  CustomCutBorder get _customCutBorder => _vm.customCutBorder;
  set _customCutBorder(CustomCutBorder v) => _vm.customCutBorder = v;
  List<CustomPhotoPreset> get _savedCustomPresets => _vm.savedCustomPresets;
  set _savedCustomPresets(List<CustomPhotoPreset> v) =>
      _vm.savedCustomPresets = v;
  String? get _opponentName => _vm.opponentName;
  set _opponentName(String? v) => _vm.opponentName = v;
  String? get _dateText => _vm.dateText;
  set _dateText(String? v) => _vm.dateText = v;
  String? get _myScore => _vm.myScore;
  set _myScore(String? v) => _vm.myScore = v;
  String? get _oppScore => _vm.oppScore;
  set _oppScore(String? v) => _vm.oppScore = v;

  @override
  void initState() {
    super.initState();
    if (!widget.isEmbeddedPreview) {
      FirebaseAnalytics.instance.logScreenView(
        screenName: '직관기록_야구네컷',
        screenClass: 'BaseballFourCutStudioPage',
      );
      FirebaseAnalytics.instance.logEvent(
        name: 'intuition_four_cut_view',
        parameters: {'from_upload': widget.returnFileOnConfirm ? 1 : 0},
      );
    }
    final pendingInitialDesign =
        !widget.isEmbeddedPreview &&
            widget.editingFourCutId == null &&
            widget.initialDesign != null
        ? widget.initialDesign!
        : null;
    final startWithInitialDesign =
        widget.initialDesign != null && pendingInitialDesign == null;
    _vm = FourCutStudioProvider(
      selectedTeam: widget.initialTeam,
      opponentName: widget.opponentName,
      dateText: widget.dateText,
      myScore: widget.myScore,
      oppScore: widget.oppScore,
      layout: widget.initialLayout ?? FourCutLayout.grid,
      design: startWithInitialDesign
          ? widget.initialDesign!
          : FourCutFrameDesign.classic,
      theme: widget.initialTheme ?? FourCutTheme.white,
      wordmarkMode: widget.initialWordmarkMode ?? WordmarkMode.english,
      selectedSticker: widget.initialSticker ?? '',
      initialCutPhotos: widget.initialCutPhotos,
    );
    _selectedTeam = widget.initialTeam;
    _opponentName = widget.opponentName;
    _dateText = widget.dateText;
    _myScore = widget.myScore;
    _oppScore = widget.oppScore;
    if (widget.initialLayout != null) _layout = widget.initialLayout!;
    if (startWithInitialDesign) {
      _design = widget.initialDesign!;
    }
    if (widget.initialTheme != null) _theme = widget.initialTheme!;
    if (widget.initialWordmarkMode != null) {
      _wordmarkMode = widget.initialWordmarkMode!;
      _badgeStyle = switch (_wordmarkMode) {
        WordmarkMode.english => TopBadgeStyle.english,
        WordmarkMode.korean => TopBadgeStyle.korean,
        WordmarkMode.hidden => TopBadgeStyle.hidden,
      };
    }
    if (widget.initialSticker != null) {
      _selectedSticker = widget.initialSticker!;
    }
    final initSpec = JerseyTeamSpec.resolve(
      widget.initialTeam?.name,
      widget.initialTeam?.color ?? const Color(0xFF131D36),
    );
    _jerseyNameCtrl = TextEditingController(text: initSpec.defName);
    _jerseyNumCtrl = TextEditingController(text: initSpec.defNum);
    _lineupNameCtrls = List.generate(3, (_) => TextEditingController());
    _lineupPosCtrls = List.generate(3, (_) => TextEditingController());
    _lockerNameCtrl = TextEditingController();
    _lockerNumCtrl = TextEditingController();
    final defaultCaption =
        widget.initialComment ??
        (startWithInitialDesign
            ? widget.initialDesign?.seasonalDefaultCaption
            : null) ??
        '';
    _commentController = TextEditingController(text: defaultCaption);
    _restoreExtraConfig(widget.initialConfig);
    if (widget.isEmbeddedPreview) return;
    _loadCustomPhotoPresets();
    if (widget.initialCutPhotos != null) {
      for (int i = 0; i < 6 && i < widget.initialCutPhotos!.length; i++) {
        _photos[i] = widget.initialCutPhotos![i];
      }
    }
    if (pendingInitialDesign != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final canUse = await _ensureCanUseDesign(context, pendingInitialDesign);
        if (!mounted || !canUse) return;
        setState(() {
          _design = pendingInitialDesign;
          if (widget.initialComment == null &&
              pendingInitialDesign.seasonalDefaultCaption != null) {
            _commentController.text =
                pendingInitialDesign.seasonalDefaultCaption!;
          }
        });
      });
    }
    if (widget.initialCutPhotoUrls != null &&
        widget.initialCutPhotoUrls!.isNotEmpty) {
      _preloadCutPhotoUrls(widget.initialCutPhotoUrls!);
    } else if (widget.hasLegacyCompositeOnly) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        LiquidGlassToast.show(
          context,
          '이전 기록은 개별 원본 컷이 없어 사진을 다시 선택해 주세요',
          duration: const Duration(seconds: 3),
        );
      });
    }
  }

  void _showLoadingDialog(String message) {
    if (!mounted || _loadingDialogVisible) return;
    _loadingDialogVisible = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: const Color(0xFF111827),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 30,
                  height: 30,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.8,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).then((_) {
      _loadingDialogVisible = false;
    });
  }

  void _hideLoadingDialog() {
    if (!mounted || !_loadingDialogVisible) return;
    _loadingDialogVisible = false;
    Navigator.of(context).pop();
  }

  Future<void> _preloadCutPhotoUrls(List<String> urls) async {
    final hasAnyUrl = urls.any((u) => u.trim().isNotEmpty);
    if (!hasAnyUrl) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showLoadingDialog('기존 사진을 불러오는 중...');
    });
    try {
      final dir = await getTemporaryDirectory();
      for (int i = 0; i < 6 && i < urls.length; i++) {
        if (_photos[i] != null) continue;
        final url = urls[i].trim();
        if (url.isEmpty) continue;
        if (mounted) setState(() => _loadingSlots[i] = true);
        try {
          final resp = await http.get(Uri.parse(url));
          if (resp.statusCode == 200) {
            final file = File(
              '${dir.path}/fourcut_preload_${DateTime.now().millisecondsSinceEpoch}_$i.jpg',
            );
            await file.writeAsBytes(resp.bodyBytes);
            if (mounted && _photos[i] == null) {
              setState(() => _photos[i] = file);
            }
          }
        } catch (e) {
          debugPrint('네컷 원본 컷 로드 실패 ($i): $e');
        } finally {
          if (mounted) setState(() => _loadingSlots[i] = false);
        }
      }
    } catch (e) {
      debugPrint('네컷 원본 컷 프리로드 오류: $e');
    } finally {
      _hideLoadingDialog();
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    _jerseyNameCtrl.dispose();
    _jerseyNumCtrl.dispose();
    for (final c in _lineupNameCtrls) {
      c.dispose();
    }
    for (final c in _lineupPosCtrls) {
      c.dispose();
    }
    _lockerNameCtrl.dispose();
    _lockerNumCtrl.dispose();
    _vm.dispose();
    super.dispose();
  }

  Future<void> _loadCustomPhotoPresets() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_customPresetsPrefKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as List<dynamic>;
      final valid = <CustomPhotoPreset>[];
      for (final item in decoded) {
        final preset = CustomPhotoPreset.fromJson(
          Map<String, dynamic>.from(item as Map),
        );
        if (preset.imagePath.isNotEmpty &&
            File(preset.imagePath).existsSync()) {
          valid.add(preset);
        }
      }
      if (!mounted) return;
      setState(() {
        _savedCustomPresets = valid;
        if (_customBgFile == null && valid.isNotEmpty) {
          _applyCustomPresetState(valid.first);
        }
      });
    } catch (_) {}
  }

  Future<void> _persistCustomPhotoPresets() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(
        _savedCustomPresets.map((p) => p.toJson()).toList(),
      );
      await prefs.setString(_customPresetsPrefKey, encoded);
    } catch (_) {}
  }

  void _applyCustomPresetState(CustomPhotoPreset p) {
    final file = File(p.imagePath);
    if (!file.existsSync()) return;
    _customBgFile = file;
    _customBgBlur = p.blur.clamp(0.0, 12.0);
    _customBgZoom = p.zoom.clamp(1.0, 1.6);
    _customBgTint = CustomPhotoTint
        .values[p.tintIndex.clamp(0, CustomPhotoTint.values.length - 1)];
    _customBgTintOpacity = p.tintOpacity.clamp(0.15, 0.85);
    _customCutBorder = CustomCutBorder
        .values[p.borderIndex.clamp(0, CustomCutBorder.values.length - 1)];
    _layout = FourCutLayout
        .values[p.layoutIndex.clamp(0, FourCutLayout.values.length - 1)];
  }

  Future<void> _pickCustomBgPhoto() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 92,
        maxWidth: 2048,
      );
      if (picked == null) return;
      final docsDir = await getApplicationDocumentsDirectory();
      final bgDir = Directory('${docsDir.path}/four_cut_diy_bg');
      if (!bgDir.existsSync()) {
        bgDir.createSync(recursive: true);
      }
      final savedPath =
          '${bgDir.path}/diy_bg_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final copied = await File(picked.path).copy(savedPath);
      if (!mounted) return;
      setState(() {
        _customBgFile = copied;
        _design = FourCutFrameDesign.customPhoto;
      });
    } catch (_) {}
  }

  Future<void> _saveCurrentCustomPreset() async {
    final isPro = context.read<TicketBookProvider>().isPro;
    if (!isPro && _savedCustomPresets.isNotEmpty) {
      LiquidGlassToast.show(
        context,
        '무료는 DIY 보관함 1개까지 저장할 수 있어요',
        description: 'ILU PRO에서는 무제한으로 저장할 수 있어요!',
        duration: const Duration(seconds: 3),
      );
      return;
    }
    if (_customBgFile == null || !_customBgFile!.existsSync()) {
      LiquidGlassToast.show(
        context,
        '먼저 내 갤러리에서 배경사진을 선택해 주세요',
        type: LiquidGlassToastType.warning,
        duration: const Duration(seconds: 2),
      );
      return;
    }
    final nextNum = _savedCustomPresets.length + 1;
    final preset = CustomPhotoPreset(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: '내 프레임 #$nextNum',
      imagePath: _customBgFile!.path,
      blur: _customBgBlur,
      zoom: _customBgZoom,
      tintIndex: _customBgTint.index,
      tintOpacity: _customBgTintOpacity,
      borderIndex: _customCutBorder.index,
      layoutIndex: _layout.index,
    );
    setState(() {
      _savedCustomPresets.insert(0, preset);
    });
    await _persistCustomPhotoPresets();
    if (!mounted) return;
    LiquidGlassToast.show(
      context,
      '[${preset.name}]을 보관함에 저장했어요',
      type: LiquidGlassToastType.success,
      duration: const Duration(seconds: 2),
    );
  }

  Future<void> _deleteCustomPreset(String id) async {
    setState(() {
      _savedCustomPresets.removeWhere((p) => p.id == id);
    });
    await _persistCustomPhotoPresets();
  }

  void _resetCustomPhotoSettings() {
    setState(() {
      _customBgFile = null;
      _customBgBlur = 4.0;
      _customBgZoom = 1.05;
      _customBgTint = CustomPhotoTint.glass;
      _customBgTintOpacity = 0.55;
      _customCutBorder = CustomCutBorder.white;
    });
    LiquidGlassToast.show(
      context,
      '배경 DIY 설정을 기본값으로 초기화했어요',
      duration: const Duration(seconds: 2),
    );
  }

  int get _filledPhotoCount =>
      _photos.take(_layout.cutCount).where((f) => f != null).length;

  Future<void> _pickSinglePhoto(int index) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Container(
        decoration: BoxDecoration(
          color: sheetCtx.cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 22),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: sheetCtx.borderColor,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '0${index + 1}번 컷 사진 넣기',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(sheetCtx),
                    child: const Text('닫기'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              _buildCutSheetAction(
                icon: Icons.camera_alt_outlined,
                label: '카메라로 직접 촬영 (가이드라인)',
                highlight: true,
                onTap: () => Navigator.pop(sheetCtx, ImageSource.camera),
              ),
              const SizedBox(height: 8),
              _buildCutSheetAction(
                icon: Icons.photo_library_outlined,
                label: '앨범에서 사진 선택',
                onTap: () => Navigator.pop(sheetCtx, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null || !mounted) return;
    if (source == ImageSource.camera) {
      await _openGuidedCamera(initialIndex: index);
      return;
    }
    _showLoadingDialog('사진을 불러오는 중...');
    try {
      final picked = await _picker.pickImage(source: source, imageQuality: 92);
      if (picked == null || !mounted) return;
      setState(() {
        _photos[index] = File(picked.path);
        _slotEdits[index] = const FourCutSlotEdit();
        _selectedCutIndex = index;
      });
    } finally {
      _hideLoadingDialog();
    }
  }

  double _resolveCutAspectRatio(int index) {
    return switch (_layout) {
      FourCutLayout.strip1x3 => 1.25,
      FourCutLayout.strip => 1.55,
      FourCutLayout.grid => 0.84,
      FourCutLayout.gridStaggered => 0.84,
      FourCutLayout.grid2x3 => 1.05,
      FourCutLayout.landscape2x2 => 1.45,
      FourCutLayout.landscape1plus3 => index == 0 ? 0.72 : 1.45,
    };
  }

  Future<void> _openCropScreen(int initialIndex) async {
    final accentColor =
        context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
    final updated = await Navigator.push<List<FourCutSlotEdit>>(
      context,
      MaterialPageRoute(
        settings: const RouteSettings(name: '야구네컷_크롭'),
        fullscreenDialog: true,
        builder: (_) => FourCutCropPage(
          photos: _photos,
          initialEdits: _slotEdits,
          initialIndex: initialIndex,
          cutCount: _layout.cutCount,
          aspectRatioResolver: _resolveCutAspectRatio,
          globalFilter: _globalFilter,
          globalIntensity: _globalFilterIntensity,
          accentColor: accentColor,
        ),
      ),
    );
    if (updated == null || !mounted) return;
    setState(() {
      for (int i = 0; i < _slotEdits.length && i < updated.length; i++) {
        _slotEdits[i] = updated[i];
      }
    });
  }

  void _swapCutSlots(int a, int b) {
    setState(() {
      final tmpFile = _photos[a];
      _photos[a] = _photos[b];
      _photos[b] = tmpFile;
      final tmpEdit = _slotEdits[a];
      _slotEdits[a] = _slotEdits[b];
      _slotEdits[b] = tmpEdit;
      _selectedCutIndex = b;
      _swapFirstIndex = null;
    });
    LiquidGlassToast.show(
      context,
      '0${a + 1}번 ↔ 0${b + 1}번 컷 순서를 바꿨어요',
      duration: const Duration(seconds: 2),
    );
  }

  Future<void> _showCutActionSheet(int index) async {
    setState(() => _selectedCutIndex = index);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: ctx.cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 22),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: ctx.borderColor,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '0${index + 1}번 컷 편집',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('닫기'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              _buildCutSheetAction(
                icon: Icons.crop_rounded,
                label: '구도 맞추기 (확대 · 위치 이동)',
                highlight: true,
                onTap: () {
                  Navigator.pop(ctx);
                  _openCropScreen(index);
                },
              ),
              const SizedBox(height: 7),
              _buildCutSheetAction(
                icon: Icons.swap_horiz_rounded,
                label: '다른 컷과 순서 맞바꾸기',
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() {
                    _swapMode = true;
                    _swapFirstIndex = index;
                  });
                },
              ),
              const SizedBox(height: 7),
              _buildCutSheetAction(
                icon: Icons.photo_library_outlined,
                label: '다른 사진으로 교체',
                onTap: () {
                  Navigator.pop(ctx);
                  _pickSinglePhoto(index);
                },
              ),
              const SizedBox(height: 7),
              _buildCutSheetAction(
                icon: Icons.delete_outline_rounded,
                label: '이 컷 사진 비우기',
                destructive: true,
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() {
                    _photos[index] = null;
                    _slotEdits[index] = const FourCutSlotEdit();
                  });
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCutSheetAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool highlight = false,
    bool destructive = false,
  }) {
    final fg = destructive
        ? const Color(0xFFDC2626)
        : highlight
        ? const Color(0xFF9D174D)
        : context.textPrimary;
    return Material(
      color: highlight ? const Color(0xFFFDF2F8) : context.bgColor,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: highlight ? const Color(0xFFF9A8D4) : context.borderColor,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 19, color: fg),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: fg,
                  ),
                ),
              ),
              if (!destructive)
                Icon(Icons.chevron_right_rounded, size: 18, color: fg),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openGuidedCamera({required int initialIndex}) async {
    final accentColor =
        context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
    final result = await Navigator.push<List<File?>>(
      context,
      MaterialPageRoute(
        settings: const RouteSettings(name: '야구네컷_촬영가이드'),
        builder: (_) => FourCutCameraGuidePage(
          layout: _layout,
          initialPhotos: _photos,
          initialIndex: initialIndex,
          accentColor: accentColor,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      for (int i = 0; i < _layout.cutCount && i < result.length; i++) {
        _photos[i] = result[i];
        _slotEdits[i] = const FourCutSlotEdit();
      }
    });
  }

  Future<void> _captureNextEmptySlot() async {
    final emptyIdx = _photos
        .take(_layout.cutCount)
        .toList()
        .indexWhere((f) => f == null);
    final targetIdx = emptyIdx == -1 ? 0 : emptyIdx;
    await _openGuidedCamera(initialIndex: targetIdx);
  }

  Future<void> _pickAllFourPhotos() async {
    _showLoadingDialog('사진을 불러오는 중...');
    try {
      final picked = await _picker.pickMultiImage(imageQuality: 92);
      if (picked.isEmpty || !mounted) return;
      setState(() {
        for (int i = 0; i < _layout.cutCount; i++) {
          if (i < picked.length) {
            _photos[i] = File(picked[i].path);
            _slotEdits[i] = const FourCutSlotEdit();
          }
        }
      });
    } finally {
      _hideLoadingDialog();
    }
  }

  void _clearAllPhotos() {
    setState(() {
      for (int i = 0; i < _photos.length; i++) {
        _photos[i] = null;
        _slotEdits[i] = const FourCutSlotEdit();
      }
      _swapMode = false;
      _swapFirstIndex = null;
    });
  }

  void _restoreExtraConfig(Map<String, dynamic>? cfg) {
    if (cfg == null || cfg.isEmpty) return;
    final gfName = cfg['globalFilter']?.toString();
    if (gfName != null) {
      final matched = FourCutColorFilter.values
          .where((e) => e.name == gfName)
          .firstOrNull;
      if (matched != null) _globalFilter = matched;
    }
    final gfInt = (cfg['globalFilterIntensity'] as num?)?.toDouble();
    if (gfInt != null) _globalFilterIntensity = gfInt.clamp(0.0, 1.0);

    final rawSlots = cfg['slotEdits'];
    if (rawSlots is List) {
      for (int i = 0; i < 6 && i < rawSlots.length; i++) {
        final item = rawSlots[i];
        if (item is Map) {
          _slotEdits[i] = FourCutSlotEdit.fromJson(
            Map<String, dynamic>.from(item),
          );
        }
      }
    }

    final rawDakku = cfg['dakkuLayers'];
    if (rawDakku is List) {
      _dakkuLayers = rawDakku
          .whereType<Map>()
          .map((m) => DakkuLayer.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    }

    final jName = cfg['jerseyName']?.toString();
    if (jName != null && jName.isNotEmpty) _jerseyNameCtrl.text = jName;
    final jNum = cfg['jerseyNum']?.toString();
    if (jNum != null && jNum.isNotEmpty) _jerseyNumCtrl.text = jNum;

    if ((_myScore == null || _myScore!.isEmpty) && cfg['myScore'] != null) {
      _myScore = cfg['myScore']?.toString();
    }
    if ((_oppScore == null || _oppScore!.isEmpty) && cfg['oppScore'] != null) {
      _oppScore = cfg['oppScore']?.toString();
    }

    final posName = cfg['positionChar']?.toString();
    if (posName != null) {
      final matched = PositionCharacter.values
          .where((e) => e.name == posName)
          .firstOrNull;
      if (matched != null) _positionChar = matched;
    }
    final topperName = cfg['jerseyTopperMode']?.toString();
    if (topperName != null) {
      final matched = JerseyTopperMode.values
          .where((e) => e.name == topperName)
          .firstOrNull;
      if (matched != null) _jerseyTopperMode = matched;
    }
  }

  Map<String, dynamic> _buildFullConfigMap() => {
    'layout': _layout.name,
    'design': _design.name,
    'theme': _theme.name,
    'wordmarkMode': _wordmarkMode.name,
    'sticker': _selectedSticker,
    'comment': _commentController.text,
    'globalFilter': _globalFilter.name,
    'globalFilterIntensity': _globalFilterIntensity,
    'slotEdits': _slotEdits.map((e) => e.toJson()).toList(),
    'dakkuLayers': _dakkuLayers.map((e) => e.toJson()).toList(),
    'jerseyName': _jerseyNameCtrl.text,
    'jerseyNum': _jerseyNumCtrl.text,
    'positionChar': _positionChar.name,
    'jerseyTopperMode': _jerseyTopperMode.name,
    if (_myScore != null && _myScore!.isNotEmpty) 'myScore': _myScore,
    if (_oppScore != null && _oppScore!.isNotEmpty) 'oppScore': _oppScore,
  };

  Future<({File file, double aspectRatio})?> _renderFourCutWithSize() async {
    await WidgetsBinding.instance.endOfFrame;
    final boundary =
        _captureKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null) return null;

    final image = await boundary.toImage(pixelRatio: 3.0);
    final aspectRatio = image.height > 0 ? image.width / image.height : 0.67;
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) return null;

    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/ilu_fourcut_${DateTime.now().millisecondsSinceEpoch}.png',
    );
    await file.writeAsBytes(byteData.buffer.asUint8List());
    return (file: file, aspectRatio: aspectRatio);
  }

  Future<File?> _renderFourCutToFile() async {
    final rendered = await _renderFourCutWithSize();
    return rendered?.file;
  }

  bool _ensureAllCutsFilled() {
    final requiredCount = _layout.cutCount;
    if (_filledPhotoCount >= requiredCount) return true;
    LiquidGlassToast.show(
      context,
      '사진 $requiredCount장을 모두 채워주세요!',
      description: '현재 $_filledPhotoCount/$requiredCount장 선택되었어요.',
      duration: const Duration(seconds: 2),
    );
    return false;
  }

  Future<bool> _showRewardedUnlockSheet(
    BuildContext hostContext, {
    required String badgeLabel,
    required Color badgeBg,
    required Color badgeFg,
    required String title,
    required String description,
    required VoidCallback onUnlock,
  }) async {
    final watchAd = await showModalBottomSheet<bool>(
      context: hostContext,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFDDE2EC),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: badgeFg,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0E1528),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF475569),
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: const Text(
                        '닫기',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 4,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.pop(ctx, true),
                      icon: const Icon(
                        Icons.play_circle_outline_rounded,
                        size: 18,
                      ),
                      label: const Text(
                        '광고 보고 무료 적용',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0E1528),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (watchAd != true || !mounted) return false;
    final rewarded = await RewardedAdService.instance.showRewardedAd();
    if (!mounted) return false;
    if (rewarded) {
      setState(onUnlock);
      return true;
    }
    LiquidGlassToast.show(context, '광고가 아직 준비되지 않았어요. 잠시 후 다시 시도해 주세요.');
    return false;
  }

  Future<bool> _ensureCanUseLayout(
    BuildContext hostContext,
    FourCutLayout layout,
  ) async {
    final isPro = context.read<TicketBookProvider>().isPro;
    if (isPro || !layout.isPro || _unlockedProLayouts.contains(layout)) {
      return true;
    }
    return _showRewardedUnlockSheet(
      hostContext,
      badgeLabel: 'PRO · 광고 보고 먼저 쓰기',
      badgeBg: const Color(0xFF131D36),
      badgeFg: const Color(0xFFFCD34D),
      title: '${layout.label} 그리드 잠금 해제',
      description:
          '짧은 광고 1편을 보면 이 레이아웃을 바로 적용할 수 있어요.\nILU PRO 정식 오픈 시 광고 없이 바로 사용 가능합니다.',
      onUnlock: () => _unlockedProLayouts.add(layout),
    );
  }

  Future<bool> _ensureCanUseDesign(
    BuildContext hostContext,
    FourCutFrameDesign design,
  ) async {
    final isPro = context.read<TicketBookProvider>().isPro;
    if (isPro || design.tier == FourCutTier.free) return true;
    if (_unlockedAdFreeDesigns.contains(design)) return true;

    final isProTier = design.tier == FourCutTier.pro;
    return _showRewardedUnlockSheet(
      hostContext,
      badgeLabel: isProTier ? 'PRO · 광고 보고 먼저 쓰기' : 'AD FREE · 리워드 해금',
      badgeBg: isProTier ? const Color(0xFF131D36) : const Color(0xFFEEF2FF),
      badgeFg: isProTier ? const Color(0xFFFCD34D) : const Color(0xFF4338CA),
      title: '${design.label} 프레임 잠금 해제',
      description: isProTier
          ? '짧은 광고 1편을 보면 PRO 프레임을 이번 네컷에 무료 적용할 수 있어요.\nILU PRO 정식 오픈 시 광고 없이 무제한 제공됩니다.'
          : '짧은 광고 1편을 보면 이 프레임을 바로 사용할 수 있어요.\nILU PRO에서는 광고 없이 즉시 적용됩니다.',
      onUnlock: () => _unlockedAdFreeDesigns.add(design),
    );
  }

  Future<void> _handleQrShare() async {
    if (_isExporting) return;
    if (!_ensureAllCutsFilled()) return;
    setState(() => _isExporting = true);
    File? file;
    try {
      file = await _renderFourCutToFile();
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
    if (file == null || !mounted) return;
    FirebaseAnalytics.instance.logEvent(
      name: 'intuition_four_cut_qr_share',
      parameters: {
        'layout': _layout.name,
        'theme': _theme.name,
        'design': _design.name,
      },
    );
    await FourCutQrShareSheet.showFromFile(
      context,
      file: file,
      teamName: _selectedTeam?.name,
    );
  }

  Future<void> _handleExternalShare() async {
    if (_isExporting) return;
    if (!_ensureAllCutsFilled()) return;
    setState(() => _isExporting = true);
    File? file;
    try {
      file = await _renderFourCutToFile();
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
    if (file == null || !mounted) return;
    FirebaseAnalytics.instance.logEvent(
      name: 'intuition_four_cut_share',
      parameters: {
        'layout': _layout.name,
        'theme': _theme.name,
        'design': _design.name,
        'tier': _design.tier.name,
      },
    );
    await showIluWatermarkShareSheet(
      context: context,
      watermarkSubtitle: '1루부터 홈까지 · inning film',
      shareText: '나의 inning film 직관기록 #inningfilm',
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

  Future<String?> _askOverwriteOrSaveNew() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDDE2EC),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                '수정된 네컷을 어떻게 저장할까요?',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0E1528),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, 'overwrite'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0E1528),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  '기존 네컷 덮어쓰기',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx, 'new'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0E1528),
                  side: const BorderSide(color: Color(0xFFDDE3EE)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  '새 네컷으로 따로 저장',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return choice;
  }

  Future<void> _handleConfirm() async {
    if (_isExporting) return;
    if (!_ensureAllCutsFilled()) return;
    final archiveProvider = context.read<FourCutArchiveProvider>();
    final tbProvider = context.read<TicketBookProvider>();

    String? targetExistingId = widget.editingFourCutId;
    if (!widget.returnFileOnConfirm &&
        targetExistingId != null &&
        targetExistingId.isNotEmpty) {
      final choice = await _askOverwriteOrSaveNew();
      if (choice == null || !mounted) return;
      if (choice == 'new') targetExistingId = null;
    }

    if (!widget.returnFileOnConfirm) {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        LiquidGlassToast.show(
          context,
          '네컷 보관함 저장은 로그인 후 이용 가능해요',
          description: '우측 상단 ⬇ 버튼으로 사진첩에는 바로 저장할 수 있어요.',
          duration: const Duration(seconds: 3),
        );
        return;
      }
      if (!archiveProvider.canSaveMore(
        isPro: tbProvider.isPro,
        overwritingId: targetExistingId,
      )) {
        LiquidGlassToast.show(
          context,
          '무료 네컷 보관함 한도(${FourCutArchiveProvider.freeFourCutLimit}장)에 도달했어요',
          description: '기존 네컷을 정리하거나 ⬇ 버튼으로 사진첩에 저장해 보세요.',
          duration: const Duration(seconds: 3),
        );
        return;
      }
    }

    setState(() {
      _selectedDakkuLayerId = null;
      _isExporting = true;
    });
    try {
      final rendered = await _renderFourCutWithSize();
      if (rendered == null || !mounted) return;
      final file = rendered.file;
      final fullConfig = _buildFullConfigMap();

      FirebaseAnalytics.instance.logEvent(
        name: 'intuition_four_cut_create',
        parameters: {
          'layout': _layout.name,
          'theme': _theme.name,
          'design': _design.name,
          'tier': _design.tier.name,
          'wordmark': _wordmarkMode.name,
          'sticker': _selectedSticker,
          'team': _selectedTeam?.symplename ?? 'none',
          'mode': widget.returnFileOnConfirm
              ? 'attach_to_record'
              : 'save_to_archive',
        },
      );
      DevAnalyticsService.instance.logUsage(
        category: 'four_cut',
        key: '${_layout.name}_${_theme.name}',
        label: '${_layout.label} · ${_theme.label}',
      );
      DevAnalyticsService.instance.logUsage(
        category: 'four_cut_design',
        key: _design.name,
        label: _design.label,
      );
      DevAnalyticsService.instance.logUsage(
        category: 'four_cut_layout',
        key: _layout.name,
        label: _layout.label,
      );

      if (widget.returnFileOnConfirm) {
        Navigator.pop(
          context,
          FourCutStudioResult(
            compositeFile: file,
            cutPhotos: List<File?>.from(_photos),
            layout: _layout,
            design: _design,
            theme: _theme,
            wordmarkMode: _wordmarkMode,
            sticker: _selectedSticker,
            comment: _commentController.text,
            extraConfig: fullConfig,
          ),
        );
        return;
      }

      // 단독 모드 [저장하기]: 기기 갤러리에 저장하지 않고 앱 내 별도 저장 뷰에만 보관
      final now = DateTime.now();
      final fallbackDate =
          '${now.year}.${now.month.toString().padLeft(2, '0')}.${now.day.toString().padLeft(2, '0')}';
      final dateStr = (_dateText != null && _dateText!.trim().isNotEmpty)
          ? _dateText!.trim()
          : fallbackDate;

      final saved = await archiveProvider.saveFourCut(
        existingId: targetExistingId,
        compositeFile: file,
        cutPhotos: List<File?>.from(_photos),
        layout: _layout.name,
        aspectRatio: rendered.aspectRatio,
        design: _design.name,
        theme: _theme.name,
        config: fullConfig,
        teamName: _selectedTeam?.symplename ?? '',
        opponentName: _opponentName ?? '',
        stadium: widget.stadium ?? '',
        gameDate: dateStr,
      );

      if (!mounted) return;
      if (saved == null) {
        LiquidGlassToast.show(
          context,
          '네컷 저장에 실패했습니다. 잠시 후 다시 시도해 주세요.',
          type: LiquidGlassToastType.error,
        );
        return;
      }

      if (targetExistingId != null && targetExistingId.isNotEmpty) {
        LiquidGlassToast.show(
          context,
          '수정 내용이 저장되었어요.',
          type: LiquidGlassToastType.success,
          duration: const Duration(seconds: 2),
        );
        Navigator.pop(context);
      } else if (widget.popWithSavedId) {
        Navigator.pop(context, saved.id);
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            settings: const RouteSettings(name: '야구네컷_저장뷰'),
            builder: (_) => FourCutArchivePage(highlightItemId: saved.id),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      LiquidGlassToast.show(
        context,
        '네컷 이미지 생성에 실패했습니다.',
        type: LiquidGlassToastType.error,
        duration: const Duration(seconds: 2),
      );
    } finally {
      if (mounted && _isExporting) {
        setState(() => _isExporting = false);
      }
    }
  }

  Future<void> _pickScheduleForFourCut(Color accentColor) async {
    final activeTeam =
        _selectedTeam ?? context.read<TeamProvider>().selectedTeam;
    final picked = await showGameSchedulePickerSheet(
      context,
      accentColor: accentColor,
      subtitle: '네컷 프레임에 들어갈 경기를 골라주세요',
      overrideTeam: activeTeam,
    );

    if (picked != null && mounted) {
      final dt = picked.dateTimeKst;
      final myTeamName = activeTeam?.symplename ?? '';
      final isHome =
          myTeamName.isNotEmpty && picked.homeTeam.contains(myTeamName);
      final opp = isHome ? picked.awayTeam : picked.homeTeam;
      final hasScore = picked.status == 'FINAL';
      final origCode = routeCodeForTeam(activeTeam);
      final destCode = routeCodeForStadium(picked.stadium);
      setState(() {
        _dateText =
            '${dt.year}.${dt.month.toString().padLeft(2, '0')}.${dt.day.toString().padLeft(2, '0')}';
        _opponentName = opp;
        _myScore = hasScore
            ? '${isHome ? picked.homeScore : picked.awayScore}'
            : '';
        _oppScore = hasScore
            ? '${isHome ? picked.awayScore : picked.homeScore}'
            : '';
        if (origCode != null) _awayOriginCode = origCode;
        if (destCode != null) _awayDestCode = destCode;
      });
      if (_design == FourCutFrameDesign.awayTrip &&
          origCode != null &&
          destCode != null) {
        final origLabel = routeLabel(origCode);
        final destLabel = routeLabel(destCode);
        LiquidGlassToast.show(
          context,
          '$origLabel($origCode) → $destLabel($destCode) 노선이 자동 반영됐어요.',
          type: LiquidGlassToastType.success,
        );
      }
    }
  }

  String _todayDateLabel() => '';

  bool get _hasLinkedMatchInfo {
    final hasOpp = _opponentName?.trim().isNotEmpty ?? false;
    final hasScore =
        (_myScore?.trim().isNotEmpty ?? false) &&
        (_oppScore?.trim().isNotEmpty ?? false);
    return hasOpp || hasScore;
  }

  String _buildMetaLine() {
    if (!_hasLinkedMatchInfo) return '';
    final teamName = _selectedTeam?.symplename ?? '내 팀';
    final opp = _opponentName?.trim() ?? '';
    final my = int.tryParse(_myScore?.trim() ?? '');
    final oppS = int.tryParse(_oppScore?.trim() ?? '');
    final date = (_dateText?.trim().isNotEmpty ?? false)
        ? _dateText!.trim()
        : '';
    final dateSuffix = date.isNotEmpty ? ' · $date' : '';

    if (my != null && oppS != null && opp.isNotEmpty) {
      return '$teamName $my : $oppS $opp$dateSuffix';
    }
    if (my != null && oppS != null) {
      return '$teamName $my : $oppS$dateSuffix';
    }
    if (opp.isNotEmpty) {
      return '$teamName vs $opp$dateSuffix';
    }
    return date;
  }

  String _buildResultBadge() {
    final my = int.tryParse(_myScore?.trim() ?? '');
    final opp = int.tryParse(_oppScore?.trim() ?? '');
    if (my != null && opp != null) {
      if (my > opp) return 'WIN';
      if (my < opp) return 'LOSE';
      return 'DRAW';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isEmbeddedPreview) {
      final team = _selectedTeam ?? context.read<TeamProvider>().selectedTeam;
      return FittedBox(
        fit: BoxFit.contain,
        child: IgnorePointer(
          child: _buildFourCutFrame(
            team,
            overrideLayout: widget.initialLayout ?? _layout,
            overrideDesign: widget.initialDesign ?? _design,
            isThumbnail: true,
          ),
        ),
      );
    }
    final teamProvider = context.watch<TeamProvider>();
    final team = _selectedTeam ?? teamProvider.selectedTeam;
    final accentColor = team?.color ?? BUTTON;

    final availableTeams = teamProvider
        .getTeam('team')
        .where(
          (t) => const [
            '삼성',
            'LG',
            '두산',
            '기아',
            'SSG',
            '한화',
            '롯데',
            'NC',
            'KT',
            '키움',
            '대한민국',
          ].contains(t.symplename),
        )
        .toList();

    final isDark = context.isDarkMode;
    final studioBg = isDark ? const Color(0xFF0B1120) : const Color(0xFFF4F6FA);
    final studioFg = isDark ? Colors.white : const Color(0xFF0D1526);
    final studioSub = isDark ? Colors.white70 : const Color(0xFF64748B);

    return ChangeNotifierProvider<FourCutStudioProvider>.value(
      value: _vm,
      child: Scaffold(
        backgroundColor: studioBg,
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          backgroundColor: studioBg,
          foregroundColor: studioFg,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          titleSpacing: 0,
          leading: IconButton(
            icon: const Icon(Icons.close_rounded, size: 22),
            onPressed: () => Navigator.pop(context),
          ),
          title: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // X·캘린더·저장 버튼과 title 텍스트의 수직 중심선을 정확히 맞추기 위한 대칭 여백
              Visibility(
                visible: false,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    '$_filledPhotoCount/${_layout.cutCount}',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              Text(
                'inning film',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  fontStyle: FontStyle.italic,
                  letterSpacing: -0.3,
                  color: studioFg,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$_filledPhotoCount/${_layout.cutCount}',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: _filledPhotoCount == _layout.cutCount
                      ? (isDark
                            ? const Color(0xFF6EE7B7)
                            : const Color(0xFF16A34A))
                      : studioSub,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'QR 공유',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
              onPressed: _isExporting ? null : _handleQrShare,
              icon: Icon(
                Icons.qr_code_2_rounded,
                color: studioFg,
                size: 21,
              ),
            ),
            if (_design.supportsScheduleSync)
              IconButton(
                tooltip: '경기 일정 불러오기',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                onPressed: _isExporting
                    ? null
                    : () => _pickScheduleForFourCut(accentColor),
                icon: Icon(
                  Icons.calendar_month_outlined,
                  color: studioFg,
                  size: 20,
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(right: 12, left: 2),
              child: TextButton(
                onPressed: _isExporting ? null : _handleConfirm,
                style: TextButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: isDark ? Colors.white : accentColor,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: _isExporting
                    ? SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: isDark ? Colors.white : accentColor,
                        ),
                      )
                    : Text(
                        widget.returnFileOnConfirm ? '적용' : '저장',
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            // 상단 스튜디오 스테이지 (항상 고정되어 실시간 프리뷰)
            Expanded(
              child: Stack(
                children: [
                  // 클린 솔리드 스튜디오 배경 (라이트/다크 자동 전환)
                  Positioned.fill(child: ColoredBox(color: studioBg)),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 46),
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: RepaintBoundary(
                          key: _captureKey,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              _buildFourCutFrame(team),
                              if (_dakkuLayers.isNotEmpty)
                                Positioned.fill(
                                  child: DakkuCanvasOverlay(
                                    layers: _dakkuLayers,
                                    interactive: true,
                                    selectedLayerId: _selectedDakkuLayerId,
                                    onSelectLayer: (id) {
                                      setState(
                                        () => _selectedDakkuLayerId = id,
                                      );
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
                                        if (_selectedDakkuLayerId == id) {
                                          _selectedDakkuLayerId = null;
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
                  if (_swapMode)
                    Positioned(
                      top: 10,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Text(
                            _swapFirstIndex == null
                                ? '🔀 순서 바꾸기 · 첫 번째 컷을 탭하세요'
                                : '🔀 0${_swapFirstIndex! + 1}번 선택됨 · 바꿀 컷을 탭하세요',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  // 하단 플로팅 사진 액션 바
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 10,
                    child: Center(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildStageActionPill(
                              icon: Icons.camera_alt_outlined,
                              label: '바로 촬영',
                              onTap: _captureNextEmptySlot,
                              accentColor: accentColor,
                            ),
                            const SizedBox(width: 8),
                            _buildStageActionPill(
                              icon: Icons.photo_library_outlined,
                              label: '사진 ${_layout.cutCount}장 한 번에',
                              onTap: _pickAllFourPhotos,
                              accentColor: accentColor,
                            ),
                            if (!widget.returnFileOnConfirm) ...[
                              const SizedBox(width: 8),
                              _buildStageActionPill(
                                icon: Icons.collections_bookmark_outlined,
                                label: '보관함',
                                onTap: () {
                                  if (widget.popWithSavedId) {
                                    Navigator.pop(context);
                                  } else {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        settings: const RouteSettings(
                                          name: '야구네컷_저장뷰',
                                        ),
                                        builder: (_) =>
                                            const FourCutArchivePage(),
                                      ),
                                    );
                                  }
                                },
                              ),
                            ],
                            if (_filledPhotoCount > 0) ...[
                              const SizedBox(width: 8),
                              _buildStageActionPill(
                                icon: Icons.swap_horiz_rounded,
                                label: _swapMode ? '순서 변경 중' : '순서 바꾸기',
                                isActive: _swapMode,
                                onTap: () => setState(() {
                                  _swapMode = !_swapMode;
                                  _swapFirstIndex = null;
                                }),
                                accentColor: accentColor,
                              ),
                              const SizedBox(width: 8),
                              _buildStageActionPill(
                                icon: Icons.ios_share_rounded,
                                label: '공유하기',
                                onTap: _handleExternalShare,
                              ),
                              const SizedBox(width: 8),
                              _buildStageActionPill(
                                icon: Icons.qr_code_2_rounded,
                                label: 'QR 공유',
                                onTap: _handleQrShare,
                                accentColor: accentColor,
                              ),
                              const SizedBox(width: 8),
                              _buildStageActionPill(
                                icon: Icons.refresh_rounded,
                                label: '비우기',
                                onTap: _clearAllPhotos,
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

            // 일정 연동 가능 프레임 미연동 시 인라인 유도 배너
            if (_design.supportsScheduleSync && !_hasLinkedMatchInfo)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: GestureDetector(
                  onTap: _isExporting
                      ? null
                      : () => _pickScheduleForFourCut(accentColor),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF151E33) : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.14)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_month_outlined,
                          size: 14,
                          color: isDark
                              ? const Color(0xFF93C5FD)
                              : const Color(0xFF2563EB),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            '일정을 연동하면 상대팀·스코어가 자동 입력돼요',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: studioFg,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: isDark
                              ? Colors.white54
                              : const Color(0xFF94A3B8),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // 하단 스튜디오 에디터 도크
            _buildBottomEditorDock(
              context,
              team: team,
              accentColor: accentColor,
              availableTeams: availableTeams,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStageActionPill({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? accentColor,
    bool isActive = false,
  }) {
    final isDark = context.isDarkMode;
    final fg = isActive || isDark ? Colors.white : const Color(0xFF0F172A);
    return Material(
      color: isActive
          ? (accentColor ?? BUTTON)
          : (isDark ? Colors.white.withValues(alpha: 0.12) : Colors.white),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: accentColor != null
                  ? accentColor.withValues(alpha: 0.6)
                  : (isDark
                        ? Colors.white.withValues(alpha: 0.18)
                        : const Color(0xFFE2E8F0)),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: fg),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomEditorDock(
    BuildContext context, {
    required TeamModel? team,
    required Color accentColor,
    required List<TeamModel> availableTeams,
  }) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    final isCollapsed = _vm.isDockCollapsed && !keyboardOpen;
    return Container(
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      padding: EdgeInsets.only(
        bottom: bottomInset > 0 ? math.max(bottomInset - 14, 0) : 0,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 핸들 (탭 또는 위/아래 드래그로 도크 높이 조절 / 접기·펼치기)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                if (_activeTab == 3 && !_vm.isDockCollapsed) {
                  final maxH = MediaQuery.sizeOf(context).height * 0.55;
                  _diyDockHeight = _diyDockHeight > 360 ? 250.0 : maxH;
                } else {
                  _vm.toggleDockCollapsed();
                }
              });
            },
            onVerticalDragEnd: (details) {
              final vy = details.primaryVelocity ?? 0;
              if (_activeTab == 3) {
                final maxH = MediaQuery.sizeOf(context).height * 0.58;
                if (vy < -280) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _vm.setDockCollapsed(false);
                    _diyDockHeight = maxH;
                  });
                } else if (vy > 320 && _diyDockHeight < 210) {
                  HapticFeedback.selectionClick();
                  setState(() => _vm.setDockCollapsed(true));
                }
                return;
              }
              if (vy > 120 && !_vm.isDockCollapsed) {
                HapticFeedback.selectionClick();
                setState(() => _vm.setDockCollapsed(true));
              } else if (vy < -120 && _vm.isDockCollapsed) {
                HapticFeedback.selectionClick();
                setState(() => _vm.setDockCollapsed(false));
              }
            },
            onVerticalDragUpdate: (details) {
              final dy = details.delta.dy;
              if (_activeTab == 3) {
                final maxH = MediaQuery.sizeOf(context).height * 0.58;
                setState(() {
                  if (_vm.isDockCollapsed && dy < -2) {
                    _vm.setDockCollapsed(false);
                    _diyDockHeight = 220.0;
                  } else if (!_vm.isDockCollapsed) {
                    _diyDockHeight = (_diyDockHeight - dy).clamp(150.0, maxH);
                  }
                });
                return;
              }
              if (dy > 6 && !_vm.isDockCollapsed) {
                HapticFeedback.selectionClick();
                setState(() => _vm.setDockCollapsed(true));
              } else if (dy < -6 && _vm.isDockCollapsed) {
                HapticFeedback.selectionClick();
                setState(() => _vm.setDockCollapsed(false));
              }
            },
            child: SizedBox(
              width: double.infinity,
              height: 24,
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: isCollapsed ? 44 : 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isCollapsed
                        ? accentColor.withValues(alpha: 0.55)
                        : context.borderColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: context.bgColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  _buildDockTab(
                    index: 0,
                    icon: Icons.dashboard_customize_rounded,
                    label: '프레임',
                    accentColor: accentColor,
                  ),
                  _buildDockTab(
                    index: 1,
                    icon: Icons.auto_fix_high_rounded,
                    label: '필터',
                    accentColor: accentColor,
                  ),
                  _buildDockTab(
                    index: 2,
                    icon: Icons.palette_outlined,
                    label: '컬러',
                    accentColor: accentColor,
                  ),
                  _buildDockTab(
                    index: 3,
                    icon: Icons.wallpaper_rounded,
                    label: 'DIY',
                    accentColor: accentColor,
                  ),
                ],
              ),
            ),
          ),
          // 선택된 탭 컨텐츠 (접기·펼치기 애니메이션)
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: isCollapsed
                ? const SizedBox(width: double.infinity, height: 4)
                : Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: SizedBox(
                      height: () {
                        final screenH = MediaQuery.sizeOf(context).height;
                        final kbInset = MediaQuery.of(context).viewInsets.bottom;
                        final maxAllowed = keyboardOpen
                            ? math.max(120.0, screenH - kbInset - 210.0)
                            : screenH * 0.58;
                        final desired = _activeTab == 3 ? _diyDockHeight : 186.0;
                        return desired.clamp(120.0, maxAllowed);
                      }(),
                      child: IndexedStack(
                        index: _activeTab.clamp(0, 3),
                        children: [
                          _buildLayoutTab(team, accentColor),
                          _buildFilterTab(accentColor),
                          _buildThemeAndTeamTab(
                            team,
                            availableTeams,
                            accentColor,
                          ),
                          _buildDiyTab(accentColor),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildDockTab({
    required int index,
    required IconData icon,
    required String label,
    required Color accentColor,
  }) {
    final selected = _activeTab == index;
    final showDiyProBadge =
        index == 3 &&
        context.watch<TicketBookProvider>().showProBadges &&
        !_unlockedAdFreeDesigns.contains(FourCutFrameDesign.customPhoto);
    return Expanded(
      child: GestureDetector(
        onTap: () async {
          if (index == 3) {
            final allowed = await _ensureCanUseDesign(
              context,
              FourCutFrameDesign.customPhoto,
            );
            if (!allowed || !mounted) return;
          }
          setState(() {
            _activeTab = index;
            _vm.setDockCollapsed(false);
            if (index == 3) {
              _design = FourCutFrameDesign.customPhoto;
            }
          });
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
              decoration: BoxDecoration(
                color: selected ? accentColor : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 14,
                    color: selected ? Colors.white : context.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: selected ? Colors.white : context.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (showDiyProBadge)
              Positioned(
                top: -5,
                right: 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF131D36),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: const Color(0xFFFCD34D).withValues(alpha: 0.65),
                      width: 0.7,
                    ),
                  ),
                  child: const Text(
                    'PRO',
                    style: TextStyle(
                      fontSize: 7.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.2,
                      color: Color(0xFFFCD34D),
                      height: 1.1,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterTab(Color accentColor) {
    final targetIdx = _photos[_selectedCutIndex] != null
        ? _selectedCutIndex
        : math.max(
            0,
            _photos
                .take(_layout.cutCount)
                .toList()
                .indexWhere((f) => f != null),
          );
    final slotEdit = _slotEdits[targetIdx];
    final activeFilter = _applyFilterSingleCut
        ? (slotEdit.customFilter ?? _globalFilter)
        : _globalFilter;
    final activeIntensity =
        _applyFilterSingleCut && slotEdit.customFilter != null
        ? (slotEdit.customIntensity ?? 1.0)
        : _globalFilterIntensity;
    final previewFile =
        _photos[targetIdx] ?? _photos.whereType<File>().firstOrNull;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '감성 색감 필터 (6종)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: context.textPrimary,
                ),
              ),
              Row(
                children: [
                  _buildFilterScopeChip(
                    label: '전체 컷',
                    selected: !_applyFilterSingleCut,
                    accentColor: accentColor,
                    onTap: () => setState(() => _applyFilterSingleCut = false),
                  ),
                  const SizedBox(width: 5),
                  _buildFilterScopeChip(
                    label: '0${targetIdx + 1}번 컷만',
                    selected: _applyFilterSingleCut,
                    accentColor: accentColor,
                    onTap: () => setState(() => _applyFilterSingleCut = true),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 76,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: FourCutColorFilter.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final f = FourCutColorFilter.values[idx];
                final isSel = activeFilter == f;
                final cf = f.buildColorFilter(1.0);
                Widget thumb = previewFile != null
                    ? Image.file(previewFile, fit: BoxFit.cover)
                    : const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFFDBEAFE),
                              Color(0xFFFCE7F3),
                              Color(0xFFFEF3C7),
                            ],
                          ),
                        ),
                      );
                if (cf != null) {
                  thumb = ColorFiltered(colorFilter: cf, child: thumb);
                }
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      if (_applyFilterSingleCut) {
                        _slotEdits[targetIdx] = _slotEdits[targetIdx].copyWith(
                          customFilter: f,
                          customIntensity: activeIntensity,
                        );
                      } else {
                        _globalFilter = f;
                        for (int i = 0; i < _slotEdits.length; i++) {
                          _slotEdits[i] = _slotEdits[i].copyWith(
                            clearCustomFilter: true,
                          );
                        }
                      }
                    });
                  },
                  child: SizedBox(
                    width: 62,
                    child: Column(
                      children: [
                        Container(
                          width: 60,
                          height: 52,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: isSel ? accentColor : context.borderColor,
                              width: isSel ? 2.2 : 1,
                            ),
                          ),
                          child: thumb,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          f.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: isSel ? accentColor : context.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                '강도',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: context.textSecondary,
                ),
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 6,
                    ),
                  ),
                  child: Slider(
                    value: activeIntensity,
                    min: 0.0,
                    max: 1.0,
                    activeColor: accentColor,
                    onChanged: (val) {
                      setState(() {
                        if (_applyFilterSingleCut) {
                          _slotEdits[targetIdx] = _slotEdits[targetIdx]
                              .copyWith(
                                customFilter: activeFilter,
                                customIntensity: val,
                              );
                        } else {
                          _globalFilterIntensity = val;
                        }
                      });
                    },
                  ),
                ),
              ),
              Text(
                '${(activeIntensity * 100).round()}%',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: context.textPrimary,
                ),
              ),
              if (previewFile != null) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _openCropScreen(targetIdx),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      '✂️ 0${targetIdx + 1} 구도',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: accentColor,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterScopeChip({
    required String label,
    required bool selected,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
        decoration: BoxDecoration(
          color: selected ? accentColor : context.bgColor,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? accentColor : context.borderColor,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : context.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildLayoutTab(TeamModel? team, Color accentColor) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 현재 선택된 프레임 카드 (클릭 시 2단계 프레임 선택 시트 열기)
          GestureDetector(
            onTap: () => _showFramePickerSheet(team, accentColor),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: context.bgColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.borderColor),
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 54,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE9EEF5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: IgnorePointer(
                        child: _buildFourCutFrame(
                          team,
                          overrideLayout: _layout,
                          overrideDesign: _design,
                          isThumbnail: true,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              _layout.label,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: context.textSecondary,
                              ),
                            ),
                            if (_design.badge.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: accentColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  _design.badge,
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: accentColor,
                                  ),
                                ),
                              ),
                            ],
                            if (context
                                    .watch<TicketBookProvider>()
                                    .showProBadges &&
                                (_layout.isPro ||
                                    _design.tier != FourCutTier.free)) ...[
                              const SizedBox(width: 5),
                              _buildTierBadgePill(
                                (_layout.isPro ||
                                        _design.tier == FourCutTier.pro)
                                    ? 'PRO'
                                    : 'AD FREE',
                                bgColor:
                                    (_layout.isPro ||
                                        _design.tier == FourCutTier.pro)
                                    ? const Color(0xFF131D36)
                                    : const Color(0xFFEEF2FF),
                                textColor:
                                    (_layout.isPro ||
                                        _design.tier == FourCutTier.pro)
                                    ? const Color(0xFFFCD34D)
                                    : const Color(0xFF4338CA),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _design.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: context.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: accentColor,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '프레임 변경',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 2),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 최애 유니폼 전용 직접 커스텀 UI
          if (_design == FourCutFrameDesign.customJersey) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _jerseyNameCtrl,
                    maxLength: 10,
                    onChanged: (_) => setState(() {}),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: context.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: '선수 이름',
                      counterText: '',
                      isDense: true,
                      filled: true,
                      fillColor: context.bgColor,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: context.borderColor),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: TextField(
                    controller: _jerseyNumCtrl,
                    maxLength: 3,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: context.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: '등번호',
                      counterText: '',
                      isDense: true,
                      filled: true,
                      fillColor: context.bgColor,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: context.borderColor),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: JerseyTopperMode.values.map((m) {
                final sel = _jerseyTopperMode == m;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: m != JerseyTopperMode.away ? 5 : 0,
                    ),
                    child: GestureDetector(
                      onTap: () => setState(() => _jerseyTopperMode = m),
                      child: Container(
                        height: 29,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: sel ? accentColor : context.bgColor,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: sel ? accentColor : context.borderColor,
                          ),
                        ),
                        child: Text(
                          m.label,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: sel ? Colors.white : context.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ] else if (_design == FourCutFrameDesign.dugoutLineup) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: context.bgColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '라인업 커스텀 (비우면 기본값)',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: context.textSecondary,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => setState(() {
                          for (final c in _lineupNameCtrls) {
                            c.clear();
                          }
                          for (final c in _lineupPosCtrls) {
                            c.clear();
                          }
                        }),
                        child: Text(
                          '기본값 복원',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: context.textSecondary,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (int i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          width: 26,
                          height: 33,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: context.cardColor,
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: context.borderColor),
                          ),
                          child: Text(
                            '0${i + 1}',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              color: accentColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextField(
                            controller: _lineupNameCtrls[i],
                            maxLength: 20,
                            onChanged: (_) => setState(() {}),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: context.textPrimary,
                            ),
                            decoration: InputDecoration(
                              hintText: '선수명 또는 문구',
                              counterText: '',
                              isDense: true,
                              filled: true,
                              fillColor: context.cardColor,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 8,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                  color: context.borderColor,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                  color: context.borderColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        SizedBox(
                          width: 56,
                          child: TextField(
                            controller: _lineupPosCtrls[i],
                            maxLength: 4,
                            textAlign: TextAlign.center,
                            onChanged: (_) => setState(() {}),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: context.textPrimary,
                            ),
                            decoration: InputDecoration(
                              hintText: const ['CF', 'SS', 'P'][i],
                              counterText: '',
                              isDense: true,
                              filled: true,
                              fillColor: context.cardColor,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 8,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                  color: context.borderColor,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                  color: context.borderColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ] else if (_design == FourCutFrameDesign.lockerRoom) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: context.bgColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '네임플레이트 커스텀 (비우면 기본값)',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: context.textSecondary,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => setState(() {
                          _lockerNameCtrl.clear();
                          _lockerNumCtrl.clear();
                          _lockerPlateColor = null;
                        }),
                        child: Text(
                          '기본값 복원',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: context.textSecondary,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _lockerNameCtrl,
                          maxLength: 16,
                          onChanged: (_) => setState(() {}),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: context.textPrimary,
                          ),
                          decoration: InputDecoration(
                            hintText: '플레이트 이름 (예: WONTAE)',
                            counterText: '',
                            isDense: true,
                            filled: true,
                            fillColor: context.cardColor,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 8,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(
                                color: context.borderColor,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(
                                color: context.borderColor,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      SizedBox(
                        width: 78,
                        child: TextField(
                          controller: _lockerNumCtrl,
                          maxLength: 3,
                          textAlign: TextAlign.center,
                          onChanged: (_) => setState(() {}),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: context.textPrimary,
                          ),
                          decoration: InputDecoration(
                            hintText: '번호 (01)',
                            counterText: '',
                            isDense: true,
                            filled: true,
                            fillColor: context.cardColor,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 8,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(
                                color: context.borderColor,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(
                                color: context.borderColor,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final opt in <({String label, Color? color})>[
                        (label: '구단 컬러', color: null),
                        (label: '딥 차콜', color: const Color(0xFF1F2937)),
                        (label: '네이비', color: const Color(0xFF132238)),
                      ]) ...[
                        if (opt.label != '구단 컬러') const SizedBox(width: 5),
                        Expanded(
                          child: GestureDetector(
                            onTap: () =>
                                setState(() => _lockerPlateColor = opt.color),
                            child: Container(
                              height: 32,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: context.cardColor,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: _lockerPlateColor == opt.color
                                      ? context.textPrimary
                                      : context.borderColor,
                                  width: _lockerPlateColor == opt.color
                                      ? 1.5
                                      : 1,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 9,
                                    height: 9,
                                    decoration: BoxDecoration(
                                      color: opt.color ?? accentColor,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    opt.label,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: _lockerPlateColor == opt.color
                                          ? FontWeight.w800
                                          : FontWeight.w700,
                                      color: _lockerPlateColor == opt.color
                                          ? context.textPrimary
                                          : context.textSecondary,
                                    ),
                                  ),
                                ],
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
          ] else if (_design == FourCutFrameDesign.signaturePosition) ...[
            const SizedBox(height: 8),
            Row(
              children: PositionCharacter.values.map((pos) {
                final sel = _positionChar == pos;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: pos != PositionCharacter.catcher ? 6 : 0,
                    ),
                    child: GestureDetector(
                      onTap: () => setState(() => _positionChar = pos),
                      child: Container(
                        height: 32,
                        decoration: BoxDecoration(
                          color: sel
                              ? accentColor.withValues(alpha: 0.14)
                              : context.bgColor,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: sel ? accentColor : context.borderColor,
                            width: sel ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Image.asset(pos.assetPath, width: 20, height: 20),
                            const SizedBox(width: 5),
                            Text(
                              pos.label,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: sel ? accentColor : context.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],

          const SizedBox(height: 8),
          // 멀티컷 그리드 6종 3×2 고정 그리드 (가로 스크롤 없음)
          _buildStudioLayoutGrid(
            accentColor: accentColor,
            isDiyTab: false,
            onSelect: (item) => setState(() => _layout = item),
          ),
        ],
      ),
    );
  }

  Widget _buildDiyTab(Color accentColor) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCustomPhotoControls(accentColor),
          const SizedBox(height: 8),
          _buildStudioLayoutGrid(
            accentColor: accentColor,
            isDiyTab: true,
            onSelect: (item) => setState(() {
              _layout = item;
              _design = FourCutFrameDesign.customPhoto;
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildStudioLayoutGrid({
    required Color accentColor,
    required bool isDiyTab,
    required ValueChanged<FourCutLayout> onSelect,
  }) {
    final showProBadges = context.watch<TicketBookProvider>().showProBadges;
    return GridView.builder(
      shrinkWrap: true,
      clipBehavior: Clip.none,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 8,
        crossAxisSpacing: 6,
        childAspectRatio: 3.1,
      ),
      itemCount: FourCutLayout.values.length,
      itemBuilder: (_, idx) {
        final item = FourCutLayout.values[idx];
        final selected = _layout == item;
        final bgColor = isDiyTab
            ? (selected ? accentColor.withValues(alpha: 0.12) : context.bgColor)
            : (selected ? accentColor : context.cardColor);
        final borderColor = selected ? accentColor : context.borderColor;
        final fgColor = isDiyTab
            ? (selected ? accentColor : context.textPrimary)
            : (selected ? Colors.white : context.textPrimary);
        final iconColor = isDiyTab
            ? (selected ? accentColor : context.textSecondary)
            : (selected ? Colors.white : context.textSecondary);

        return GestureDetector(
          onTap: () async {
            if (!await _ensureCanUseLayout(context, item)) return;
            if (!mounted) return;
            onSelect(item);
          },
          child: Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: borderColor,
                    width: isDiyTab && selected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildGridMiniIcon(item, color: iconColor),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: isDiyTab || selected
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: fgColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (showProBadges && item.isPro)
                Positioned(
                  top: -5,
                  right: 4,
                  child: _buildTierBadgePill(
                    'PRO',
                    bgColor: const Color(0xFF131D36),
                    textColor: const Color(0xFFFCD34D),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCustomPhotoControls(Color accentColor) {
    final bool hasBg = _customBgFile != null && _customBgFile!.existsSync();
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. 갤러리 사진 선택 + 보관함 열기 + 저장 버튼
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: _pickCustomBgPhoto,
                  child: Container(
                    height: 34,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: context.cardColor,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: accentColor.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_photo_alternate_rounded,
                          size: 15,
                          color: accentColor,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            hasBg ? '배경 변경' : '배경 선택',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: accentColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () => _showDiyLockerSheet(accentColor),
                child: Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: context.cardColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.collections_bookmark_outlined,
                        size: 14,
                        color: context.textPrimary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '보관함 (${_savedCustomPresets.length})',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: context.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 5),
              GestureDetector(
                onTap: _resetCustomPhotoSettings,
                child: Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: context.cardColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.restart_alt_rounded,
                        size: 14,
                        color: context.textSecondary,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '초기화',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: context.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 5),
              GestureDetector(
                onTap: _saveCurrentCustomPreset,
                child: Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.bookmark_add_rounded,
                        size: 14,
                        color: Colors.white,
                      ),
                      SizedBox(width: 4),
                      Text(
                        '저장',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // 2. 블러 & 확대 슬라이더 (배경 사진이 선택된 경우에만 노출)
          if (_customBgFile != null && _customBgFile!.existsSync()) ...[
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '블러',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: context.textSecondary,
                          ),
                        ),
                        Text(
                          '${_customBgBlur.toStringAsFixed(0)}px',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: context.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 2.5,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 6,
                        ),
                        overlayShape: SliderComponentShape.noOverlay,
                      ),
                      child: Slider(
                        value: _customBgBlur,
                        min: 0,
                        max: 12,
                        divisions: 12,
                        activeColor: accentColor,
                        onChanged: (v) => setState(() => _customBgBlur = v),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '확대',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: context.textSecondary,
                          ),
                        ),
                        Text(
                          '${_customBgZoom.toStringAsFixed(2)}x',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: context.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 2.5,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 6,
                        ),
                        overlayShape: SliderComponentShape.noOverlay,
                      ),
                      child: Slider(
                        value: _customBgZoom,
                        min: 1.0,
                        max: 1.6,
                        divisions: 12,
                        activeColor: accentColor,
                        onChanged: (v) => setState(() => _customBgZoom = v),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ],

          // 고도화 DIY 4탭 컨트롤 (배경 컬러 16종+HEX / 스티커 / 로고 위치 / 말풍선)
          DiyStudioControlsPanel(
            bgColor: _diyBgColor,
            logoPosition: _diyLogoPosition,
            showWatermark: _diyShowWatermark,
            bubbleScale: _diyBubbleScale,
            bubbleStyle: _diyBubbleStyle,
            selectedBubbleId:
                _diyBubbles.any((b) => b.id == _selectedDiyItemId)
                ? _selectedDiyItemId
                : null,
            onBgColorChanged: (c) => setState(() {
              _diyBgColor = c;
              _diyUseCustomBgColor = true;
            }),
            onLogoPositionChanged: (p) => setState(() => _diyLogoPosition = p),
            onShowWatermarkChanged: (v) => setState(() => _diyShowWatermark = v),
            onAddChibiSticker: (asset) => setState(() {
              if (_diyStickers.length + _diyBubbles.length >= 12) return;
              final id = 'stk_${DateTime.now().microsecondsSinceEpoch}';
              _diyStickers.add(
                DiyStickerItem(
                  id: id,
                  assetPath: asset,
                  offset: const Offset(190, 146),
                ),
              );
              _selectedDiyItemId = id;
            }),
            onAddBadgeSticker: (text) => setState(() {
              if (_diyStickers.length + _diyBubbles.length >= 12) return;
              final id = 'bdg_${DateTime.now().microsecondsSinceEpoch}';
              _diyStickers.add(
                DiyStickerItem(
                  id: id,
                  badgeText: text,
                  offset: const Offset(18, 22),
                ),
              );
              _selectedDiyItemId = id;
            }),
            onBubbleStyleChanged: (st) => setState(() {
              _diyBubbleStyle = st;
              final idx = _diyBubbles.indexWhere(
                (b) => b.id == _selectedDiyItemId,
              );
              if (idx >= 0) {
                _diyBubbles[idx] = _diyBubbles[idx].copyWith(style: st);
              }
            }),
            onBubbleScaleChanged: (sc) => setState(() {
              _diyBubbleScale = sc;
              final idx = _diyBubbles.indexWhere(
                (b) => b.id == _selectedDiyItemId,
              );
              if (idx >= 0) {
                _diyBubbles[idx] = _diyBubbles[idx].copyWith(scale: sc);
              }
            }),
            onAddBubble: (txt, st, sc) => setState(() {
              if (_diyStickers.length + _diyBubbles.length >= 12) return;
              final id = 'bbl_${DateTime.now().microsecondsSinceEpoch}';
              _diyBubbles.add(
                DiyBubbleItem(
                  id: id,
                  text: txt,
                  style: st,
                  scale: sc,
                  offset: const Offset(48, 152),
                ),
              );
              _selectedDiyItemId = id;
            }),
          ),
          const SizedBox(height: 10),

          // 5. 내 프레임 보관함 (저장된 프리셋이 있을 때)
          if (_savedCustomPresets.isNotEmpty) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 28,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _savedCustomPresets.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (_, idx) {
                  final p = _savedCustomPresets[idx];
                  final isCurrent =
                      _customBgFile?.path == p.imagePath &&
                      (_customBgBlur - p.blur).abs() < 0.01 &&
                      _customBgTint.index == p.tintIndex;
                  return GestureDetector(
                    onTap: () => setState(() => _applyCustomPresetState(p)),
                    onLongPress: () => _deleteCustomPreset(p.id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isCurrent
                            ? accentColor.withValues(alpha: 0.16)
                            : context.cardColor,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: isCurrent ? accentColor : context.borderColor,
                        ),
                      ),
                      child: Text(
                        p.name,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: isCurrent ? accentColor : context.textPrimary,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _showDiyLockerSheet(Color accentColor) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return Container(
              height: MediaQuery.of(sheetCtx).size.height * 0.80,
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
                            '내 DIY 프레임 보관함',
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
                              color: accentColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${_savedCustomPresets.length}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: accentColor,
                              ),
                            ),
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: () {
                              Navigator.pop(sheetCtx);
                              _pickCustomBgPhoto();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: accentColor,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                '+ 새 DIY',
                                style: TextStyle(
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
                      child: _savedCustomPresets.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.collections_bookmark_outlined,
                                      size: 42,
                                      color: Colors.grey.shade400,
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      '저장된 DIY 프레임이 아직 없어요',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF111827),
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    const Text(
                                      '배경사진을 고르고 블러·틴트를 꾸민 뒤\n저장 버튼을 누르면 여기에 모아볼 수 있어요.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF64748B),
                                        height: 1.45,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    ElevatedButton(
                                      onPressed: () {
                                        Navigator.pop(sheetCtx);
                                        _pickCustomBgPhoto();
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: accentColor,
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                      ),
                                      child: const Text(
                                        '지금 배경사진 고르기',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : GridView.builder(
                              padding: const EdgeInsets.all(14),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 10,
                                    mainAxisSpacing: 10,
                                    childAspectRatio: 0.72,
                                  ),
                              itemCount: _savedCustomPresets.length,
                              itemBuilder: (_, idx) {
                                final p = _savedCustomPresets[idx];
                                final presetLayout =
                                    FourCutLayout.values[p.layoutIndex.clamp(
                                      0,
                                      FourCutLayout.values.length - 1,
                                    )];
                                final tint =
                                    CustomPhotoTint.values[p.tintIndex.clamp(
                                      0,
                                      CustomPhotoTint.values.length - 1,
                                    )];
                                final isCurrent =
                                    _design == FourCutFrameDesign.customPhoto &&
                                    _layout == presetLayout &&
                                    _customBgFile?.path == p.imagePath &&
                                    (_customBgBlur - p.blur).abs() < 0.01 &&
                                    _customBgTint.index == p.tintIndex;

                                return GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _applyCustomPresetState(p);
                                      _design = FourCutFrameDesign.customPhoto;
                                    });
                                    Navigator.pop(sheetCtx);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(9),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: isCurrent
                                            ? accentColor
                                            : const Color(0xFFE2E8F0),
                                        width: isCurrent ? 2 : 1,
                                      ),
                                    ),
                                    child: Stack(
                                      children: [
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Expanded(
                                              child: Container(
                                                width: double.infinity,
                                                padding: const EdgeInsets.all(
                                                  8,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: const Color(
                                                    0xFFEEF2F6,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                alignment: Alignment.center,
                                                child: FittedBox(
                                                  fit: BoxFit.contain,
                                                  child: IgnorePointer(
                                                    child: _buildFourCutFrame(
                                                      _selectedTeam,
                                                      overrideLayout:
                                                          presetLayout,
                                                      overrideDesign:
                                                          FourCutFrameDesign
                                                              .customPhoto,
                                                      overrideCustomPreset: p,
                                                      isThumbnail: true,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              p.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFF111827),
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${presetLayout.label} · ${tint.label} ${(p.tintOpacity * 100).round()}%',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF64748B),
                                              ),
                                            ),
                                            if (isCurrent) ...[
                                              const SizedBox(height: 4),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: accentColor.withValues(
                                                    alpha: 0.12,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        999,
                                                      ),
                                                ),
                                                child: Text(
                                                  '적용 중',
                                                  style: TextStyle(
                                                    fontSize: 9,
                                                    fontWeight: FontWeight.w800,
                                                    color: accentColor,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        Positioned(
                                          top: 4,
                                          right: 4,
                                          child: GestureDetector(
                                            onTap: () async {
                                              await _deleteCustomPreset(p.id);
                                              setSheetState(() {});
                                            },
                                            child: Container(
                                              width: 22,
                                              height: 22,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: const Color(
                                                  0xFF0F172A,
                                                ).withValues(alpha: 0.65),
                                              ),
                                              child: const Icon(
                                                Icons.close_rounded,
                                                size: 13,
                                                color: Colors.white,
                                              ),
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

  Widget _buildGridMiniIcon(FourCutLayout layout, {required Color color}) {
    if (layout == FourCutLayout.strip1x3 || layout == FourCutLayout.strip) {
      final count = layout == FourCutLayout.strip1x3 ? 3 : 4;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(
          count,
          (i) => Container(
            width: 8,
            height: 2.2,
            margin: EdgeInsets.only(bottom: i < count - 1 ? 1.5 : 0),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(0.8),
            ),
          ),
        ),
      );
    }
    if (layout == FourCutLayout.gridStaggered) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 5.5, height: 5.2, color: color),
              const SizedBox(height: 1.5),
              Container(width: 5.5, height: 5.2, color: color),
            ],
          ),
          const SizedBox(width: 1.5),
          Padding(
            padding: const EdgeInsets.only(top: 2.2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 5.5, height: 5.2, color: color),
                const SizedBox(height: 1.5),
                Container(width: 5.5, height: 5.2, color: color),
              ],
            ),
          ),
        ],
      );
    }
    if (layout == FourCutLayout.grid2x3) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(
          3,
          (r) => Padding(
            padding: EdgeInsets.only(bottom: r < 2 ? 1.5 : 0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 5, height: 3.8, color: color),
                const SizedBox(width: 1.5),
                Container(width: 5, height: 3.8, color: color),
              ],
            ),
          ),
        ),
      );
    }
    if (layout == FourCutLayout.landscape1plus3) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 6, height: 12, color: color),
          const SizedBox(width: 1.5),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 8, height: 5.2, color: color),
              const SizedBox(height: 1.5),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 3.2, height: 5.2, color: color),
                  const SizedBox(width: 1.5),
                  Container(width: 3.2, height: 5.2, color: color),
                ],
              ),
            ],
          ),
        ],
      );
    }
    final isLand = layout == FourCutLayout.landscape2x2;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        2,
        (r) => Padding(
          padding: EdgeInsets.only(bottom: r == 0 ? 1.8 : 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: isLand ? 7 : 5.5,
                height: isLand ? 5 : 5.5,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
              const SizedBox(width: 1.8),
              Container(
                width: isLand ? 7 : 5.5,
                height: isLand ? 5 : 5.5,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showFramePickerSheet(TeamModel? team, Color accentColor) async {
    final profile = resolveTeamMemeProfile(team);
    String selectedCat = 'all';
    FourCutLayout pendingLayout = _layout;
    FourCutFrameDesign pendingDesign = _design;
    TeamModel? pendingOpp = _opponentTeam;
    final allTeams = context
        .read<TeamProvider>()
        .getTeam('team')
        .where(
          (t) => const [
            '삼성',
            'LG',
            '두산',
            '기아',
            'SSG',
            '한화',
            '롯데',
            'NC',
            'KT',
            '키움',
          ].any((k) => t.name.contains(k) || t.symplename.contains(k)),
        )
        .toList();
    if (pendingOpp == null && allTeams.isNotEmpty) {
      pendingOpp = allTeams.firstWhere(
        (t) => t.name != team?.name,
        orElse: () => allTeams.first,
      );
    }

    const categories = <({String id, String label})>[
      (id: 'recommended', label: '추천'),
      (id: 'all', label: '전체'),
      (id: 'basic', label: '기본'),
      (id: 'baseball', label: '야구'),
      (id: 'season', label: '시즌'),
      (id: 'mood', label: '감성'),
      (id: 'intuition', label: '직관'),
      (id: 'meme', label: '밈'),
    ];

    final sheetController = DraggableScrollableController();
    final result =
        await showModalBottomSheet<
          ({
            FourCutLayout layout,
            FourCutFrameDesign design,
            TeamModel? oppTeam,
          })
        >(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (sheetCtx) {
            return StatefulBuilder(
              builder: (sheetCtx, setSheetState) {
                final showProBadges = sheetCtx
                    .watch<TicketBookProvider>()
                    .showProBadges;
                final designs = FourCutFrameDesign.values
                    .where(
                      (d) =>
                          d != FourCutFrameDesign.customPhoto &&
                          d != FourCutFrameDesign.signaturePosition &&
                          d != FourCutFrameDesign.toploader &&
                          d != FourCutFrameDesign.washiDiary,
                    )
                    .toList();
                const recommendedOrder = <FourCutFrameDesign>[
                  FourCutFrameDesign.againStadium,
                  FourCutFrameDesign.chatMeme,
                  FourCutFrameDesign.noWalkMeme,
                  FourCutFrameDesign.unfairBaseball,
                  FourCutFrameDesign.openingMeme,
                  FourCutFrameDesign.viewerHardMeme,
                  FourCutFrameDesign.lineScore,
                  FourCutFrameDesign.ticketStub,
                  FourCutFrameDesign.infieldDiamond,
                  FourCutFrameDesign.classic,
                ];
                final filtered = selectedCat == 'recommended'
                    ? recommendedOrder
                    : selectedCat == 'all'
                    ? designs
                    : designs.where((d) => d.category == selectedCat).toList();

                return DraggableScrollableSheet(
                  controller: sheetController,
                  initialChildSize: 0.72,
                  minChildSize: 0.50,
                  maxChildSize: 0.96,
                  expand: false,
                  snap: true,
                  snapSizes: const [0.72, 0.96],
                  builder: (_, scrollController) {
                    return Container(
                      decoration: const BoxDecoration(
                        color: Color(0xFFF9FAFC),
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(26),
                        ),
                      ),
                      child: SafeArea(
                        top: false,
                        child: Column(
                          children: [
                            GestureDetector(
                              behavior: HitTestBehavior.translucent,
                              onVerticalDragUpdate: (details) {
                                final screenH = MediaQuery.of(
                                  sheetCtx,
                                ).size.height;
                                if (screenH <= 0 ||
                                    !sheetController.isAttached) {
                                  return;
                                }
                                final nextSize =
                                    (sheetController.size -
                                            details.delta.dy / screenH)
                                        .clamp(0.42, 0.96);
                                sheetController.jumpTo(nextSize);
                              },
                              onVerticalDragEnd: (details) {
                                if (!sheetController.isAttached) return;
                                final vel = details.primaryVelocity ?? 0;
                                if (vel > 700 || sheetController.size < 0.48) {
                                  Navigator.pop(sheetCtx);
                                  return;
                                }
                                final target =
                                    vel < -350 || sheetController.size >= 0.84
                                    ? 0.96
                                    : 0.72;
                                sheetController.animateTo(
                                  target,
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOutCubic,
                                );
                              },
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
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
                                  const SizedBox(height: 8),
                                ],
                              ),
                            ),
                            // 상단 헤더 + STEP 1 그리드 먼저 고르기
                            Container(
                              padding: const EdgeInsets.fromLTRB(16, 2, 14, 12),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                border: Border(
                                  bottom: BorderSide(color: Color(0xFFE2E8F0)),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Text(
                                        '프레임 선택',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF111827),
                                        ),
                                      ),
                                      const Spacer(),
                                      IconButton(
                                        onPressed: () =>
                                            Navigator.pop(sheetCtx),
                                        icon: const Icon(
                                          Icons.close_rounded,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: accentColor,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: const Text(
                                          'STEP 1',
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      const Text(
                                        '그리드 먼저 고르기',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF111827),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  GridView.builder(
                                    shrinkWrap: true,
                                    clipBehavior: Clip.none,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: 3,
                                          mainAxisSpacing: 6,
                                          crossAxisSpacing: 6,
                                          childAspectRatio: 2.35,
                                        ),
                                    itemCount: FourCutLayout.values.length,
                                    itemBuilder: (_, idx) {
                                      final g = FourCutLayout.values[idx];
                                      final isSel = pendingLayout == g;
                                      return GestureDetector(
                                        onTap: () async {
                                          if (!await _ensureCanUseLayout(
                                            sheetCtx,
                                            g,
                                          )) {
                                            return;
                                          }
                                          if (!sheetCtx.mounted) return;
                                          setSheetState(
                                            () => pendingLayout = g,
                                          );
                                        },
                                        child: Stack(
                                          fit: StackFit.expand,
                                          clipBehavior: Clip.none,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: isSel
                                                    ? profile.softTint
                                                    : const Color(0xFFF8FAFC),
                                                borderRadius:
                                                    BorderRadius.circular(11),
                                                border: Border.all(
                                                  color: isSel
                                                      ? accentColor
                                                      : const Color(0xFFE2E8F0),
                                                  width: isSel ? 1.8 : 1,
                                                ),
                                              ),
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  _buildGridMiniIcon(
                                                    g,
                                                    color: isSel
                                                        ? accentColor
                                                        : const Color(
                                                            0xFF94A3B8,
                                                          ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Flexible(
                                                    child: Text(
                                                      g.label,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: Color(
                                                          0xFF111827,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            if (showProBadges && g.isPro)
                                              Positioned(
                                                top: -4,
                                                right: 4,
                                                child: _buildTierBadgePill(
                                                  'PRO',
                                                  bgColor: const Color(
                                                    0xFF131D36,
                                                  ),
                                                  textColor: const Color(
                                                    0xFFFCD34D,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),

                            // STEP 2 디자인 선택 (가로 스크롤 없이 4등분 카테고리 + 2열 1:1 실제 프레임 2x2 뷰)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: accentColor,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: const Text(
                                          'STEP 2',
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '프레임 디자인 고르기 (${pendingLayout.label} 미리보기)',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF111827),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: categories.map((cat) {
                                        final isActive = selectedCat == cat.id;
                                        return Padding(
                                          padding: EdgeInsets.only(
                                            right: cat.id != categories.last.id
                                                ? 6
                                                : 0,
                                          ),
                                          child: GestureDetector(
                                            onTap: () => setSheetState(
                                              () => selectedCat = cat.id,
                                            ),
                                            child: Container(
                                              height: 31,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 13,
                                                  ),
                                              alignment: Alignment.center,
                                              decoration: BoxDecoration(
                                                color: isActive
                                                    ? accentColor
                                                    : Colors.white,
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                                border: Border.all(
                                                  color: isActive
                                                      ? accentColor
                                                      : const Color(0xFFE2E8F0),
                                                ),
                                              ),
                                              child: Text(
                                                cat.label,
                                                maxLines: 1,
                                                softWrap: false,
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: isActive
                                                      ? Colors.white
                                                      : const Color(0xFF64748B),
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            if (pendingDesign ==
                                    FourCutFrameDesign.splitRival &&
                                allTeams.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  2,
                                  14,
                                  6,
                                ),
                                child: Row(
                                  children: [
                                    const Text(
                                      '상대 팀:',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF475569),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Wrap(
                                        spacing: 5,
                                        runSpacing: 5,
                                        children: allTeams.map((ot) {
                                          final isOpp =
                                              pendingOpp?.name == ot.name;
                                          return GestureDetector(
                                            onTap: () => setSheetState(
                                              () => pendingOpp = ot,
                                            ),
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3.5,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: isOpp
                                                    ? ot.color
                                                    : Colors.white,
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                                border: Border.all(
                                                  color: isOpp
                                                      ? ot.color
                                                      : const Color(0xFFE2E8F0),
                                                ),
                                              ),
                                              child: Text(
                                                ot.symplename.isNotEmpty
                                                    ? ot.symplename
                                                    : ot.name,
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                  color: isOpp
                                                      ? Colors.white
                                                      : const Color(0xFF334155),
                                                ),
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            // 2열 실제 프레임 1:1 축소 카드 그리드
                            Expanded(
                              child: GridView.builder(
                                controller: scrollController,
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  4,
                                  14,
                                  14,
                                ),
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      mainAxisSpacing: 11,
                                      crossAxisSpacing: 11,
                                      childAspectRatio: 0.68,
                                    ),
                                itemCount: filtered.length,
                                itemBuilder: (_, idx) {
                                  final item = filtered[idx];
                                  final isSelected = pendingDesign == item;
                                  Future<void> selectDesignInSheet() async {
                                    final isPro = context
                                        .read<TicketBookProvider>()
                                        .isPro;
                                    final needsAdUnlock =
                                        !isPro &&
                                        item.tier != FourCutTier.free &&
                                        !_unlockedAdFreeDesigns.contains(item);
                                    if (!await _ensureCanUseDesign(
                                      sheetCtx,
                                      item,
                                    )) {
                                      return;
                                    }
                                    if (!sheetCtx.mounted) return;
                                    if (needsAdUnlock) {
                                      Navigator.pop(sheetCtx, (
                                        layout: pendingLayout,
                                        design: item,
                                        oppTeam: pendingOpp,
                                      ));
                                    } else {
                                      setSheetState(() => pendingDesign = item);
                                    }
                                  }

                                  return GestureDetector(
                                    onTap: selectDesignInSheet,
                                    onLongPress: () => _showFrameZoomDialog(
                                      sheetCtx,
                                      team: team,
                                      layout: pendingLayout,
                                      design: item,
                                      oppTeam: pendingOpp,
                                      accentColor: accentColor,
                                      onSelect: selectDesignInSheet,
                                    ),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 150,
                                      ),
                                      padding: const EdgeInsets.all(9),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? profile.softTint
                                            : Colors.white,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: isSelected
                                              ? accentColor
                                              : const Color(0xFFE2E8F0),
                                          width: isSelected ? 2 : 1,
                                        ),
                                      ),
                                      child: Stack(
                                        children: [
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Expanded(
                                                child: Container(
                                                  width: double.infinity,
                                                  decoration: BoxDecoration(
                                                    color: const Color(
                                                      0xFFE9EEF5,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          11,
                                                        ),
                                                  ),
                                                  padding: const EdgeInsets.all(
                                                    8,
                                                  ),
                                                  child: FittedBox(
                                                    fit: BoxFit.contain,
                                                    child: IgnorePointer(
                                                      child: _buildFourCutFrame(
                                                        team,
                                                        overrideLayout:
                                                            pendingLayout,
                                                        overrideDesign: item,
                                                        overrideOppTeam:
                                                            pendingOpp,
                                                        isThumbnail: true,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      item.label,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontSize: 12.5,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: Color(
                                                          0xFF111827,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  if (item.badge.isNotEmpty)
                                                    Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 6,
                                                            vertical: 2,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color: profile.softTint,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              999,
                                                            ),
                                                      ),
                                                      child: Text(
                                                        item.badge,
                                                        style: TextStyle(
                                                          fontSize: 9,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          color: accentColor,
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ],
                                          ),
                                          Positioned(
                                            top: 4,
                                            left: 4,
                                            child: GestureDetector(
                                              onTap: () => _showFrameZoomDialog(
                                                sheetCtx,
                                                team: team,
                                                layout: pendingLayout,
                                                design: item,
                                                oppTeam: pendingOpp,
                                                accentColor: accentColor,
                                                onSelect: selectDesignInSheet,
                                              ),
                                              child: Container(
                                                width: 24,
                                                height: 24,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: Colors.white
                                                      .withValues(alpha: 0.92),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: Colors.black
                                                          .withValues(
                                                            alpha: 0.14,
                                                          ),
                                                      blurRadius: 4,
                                                    ),
                                                  ],
                                                ),
                                                child: const Icon(
                                                  Icons.zoom_in_rounded,
                                                  size: 14,
                                                  color: Color(0xFF334155),
                                                ),
                                              ),
                                            ),
                                          ),
                                          if (showProBadges &&
                                              item.tier != FourCutTier.free)
                                            Positioned(
                                              top: 4,
                                              right: isSelected ? 26 : 4,
                                              child: _buildTierBadgePill(
                                                item.tier == FourCutTier.pro
                                                    ? 'PRO'
                                                    : 'AD FREE',
                                                bgColor:
                                                    item.tier == FourCutTier.pro
                                                    ? const Color(0xFF131D36)
                                                    : const Color(0xFFEEF2FF),
                                                textColor:
                                                    item.tier == FourCutTier.pro
                                                    ? const Color(0xFFFCD34D)
                                                    : const Color(0xFF4338CA),
                                              ),
                                            ),
                                          if (isSelected)
                                            Positioned(
                                              top: 2,
                                              right: 2,
                                              child: Container(
                                                width: 20,
                                                height: 20,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: accentColor,
                                                ),
                                                child: const Icon(
                                                  Icons.check_rounded,
                                                  size: 13,
                                                  color: Colors.white,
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

                            // 하단 고정 CTA
                            Container(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                12,
                                16,
                                14,
                              ),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                border: Border(
                                  top: BorderSide(color: Color(0xFFE2E8F0)),
                                ),
                              ),
                              child: SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: () => Navigator.pop(sheetCtx, (
                                    layout: pendingLayout,
                                    design: pendingDesign,
                                    oppTeam: pendingOpp,
                                  )),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: accentColor,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: Text(
                                    '${pendingLayout.label} · ${pendingDesign.label} 적용하기',
                                    style: const TextStyle(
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
                    );
                  },
                );
              },
            );
          },
        );
    sheetController.dispose();

    if (result != null && mounted) {
      setState(() {
        _layout = result.layout;
        _design = result.design;
        _hasCustomMemeTheme = false;
        _opponentTeam = result.oppTeam;
        final sc = result.design.seasonalDefaultCaption;
        final currentComment = _commentController.text.trim();
        final isAutoCaption =
            currentComment.toLowerCase() == 'merry baseball' ||
            FourCutFrameDesign.values.any(
              (d) =>
                  d.seasonalDefaultCaption != null &&
                  d.seasonalDefaultCaption!.trim() == currentComment,
            );
        if (sc != null) {
          _commentController.text = sc;
        } else if (isAutoCaption) {
          _commentController.clear();
        }
      });
      if (result.design == FourCutFrameDesign.awayTrip &&
          !_shownAwayTripGuide) {
        _shownAwayTripGuide = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showAwayTripGuideDialog(accentColor);
        });
      }
    }
  }

  Widget _buildTierBadgePill(
    String label, {
    required Color bgColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 1.5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.10), blurRadius: 3),
        ],
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 7.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.3,
          color: textColor,
        ),
      ),
    );
  }

  void _showFrameZoomDialog(
    BuildContext parentContext, {
    required TeamModel? team,
    required FourCutLayout layout,
    required FourCutFrameDesign design,
    required TeamModel? oppTeam,
    required Color accentColor,
    required VoidCallback onSelect,
  }) {
    showDialog<void>(
      context: parentContext,
      barrierColor: Colors.black.withValues(alpha: 0.78),
      builder: (dlgCtx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 28,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${design.label} (${layout.label})',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(dlgCtx),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Flexible(
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 2.5,
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: IgnorePointer(
                      child: _buildFourCutFrame(
                        team,
                        overrideLayout: layout,
                        overrideDesign: design,
                        overrideOppTeam: oppTeam,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(dlgCtx),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.4),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        '닫기',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(dlgCtx);
                        onSelect();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accentColor,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        '이 프레임 선택',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildThemeAndTeamTab(
    TeamModel? team,
    List<TeamModel> availableTeams,
    Color accentColor,
  ) {
    final profile = resolveTeamMemeProfile(team);
    final pastelColor = profile.softTint;
    final swatchColors = {
      FourCutTheme.white: Colors.white,
      FourCutTheme.cream: const Color(0xFFF7F3EB),
      FourCutTheme.babyPink: const Color(0xFFFCE7EC),
      FourCutTheme.softSky: const Color(0xFFE6F1FA),
      FourCutTheme.butterYellow: const Color(0xFFFDF6D8),
      FourCutTheme.sageMint: const Color(0xFFE6F2EC),
      FourCutTheme.softLavender: const Color(0xFFEFEAFA),
      FourCutTheme.pastel: pastelColor,
      FourCutTheme.team: accentColor,
      FourCutTheme.dark: const Color(0xFF0E0E0E),
    };

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. 인화지 베이스 톤 (밝은 파스텔·솔리드 컬러)
          if (_design.supportsBaseTone) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: FourCutTheme.values.map((t) {
                  final selected = _theme == t;
                  final swatch = swatchColors[t]!;
                  final isLightSwatch = t.isLight;
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: GestureDetector(
                      onTap: () => setState(() {
                        _theme = t;
                        _hasCustomMemeTheme = true;
                      }),
                      child: Column(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: swatch,
                              border: Border.all(
                                color: selected
                                    ? accentColor
                                    : context.borderColor,
                                width: selected ? 2.5 : 1,
                              ),
                              boxShadow: selected
                                  ? [
                                      BoxShadow(
                                        color: accentColor.withValues(
                                          alpha: 0.3,
                                        ),
                                        blurRadius: 7,
                                      ),
                                    ]
                                  : null,
                            ),
                            child: selected
                                ? Icon(
                                    Icons.check_rounded,
                                    size: 15,
                                    color: isLightSwatch
                                        ? (t == FourCutTheme.pastel
                                              ? accentColor
                                              : Colors.black87)
                                        : Colors.white,
                                  )
                                : null,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            t.label,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: selected
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: selected
                                  ? context.textPrimary
                                  : context.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 10),
          ] else ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                color: context.bgColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.borderColor),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: context.cardColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: context.borderColor),
                    ),
                    child: Icon(
                      Icons.palette_outlined,
                      size: 18,
                      color: context.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '전용 컬러 프레임이에요',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_design.label}의 무드를 살리기 위해\n배경 컬러가 고정되어 있어요.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.4,
                      color: context.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton(
                        onPressed: () =>
                            _showFramePickerSheet(team, accentColor),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: context.textPrimary,
                          side: BorderSide(color: context.borderColor),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          '프레임 변경',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _design = FourCutFrameDesign.classic;
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accentColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          '기본 프레임으로 쓰기',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _rebuild(VoidCallback fn) => setState(fn);
}
