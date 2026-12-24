import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:lockerroom/model/dakku_layer_model.dart';
import 'package:lockerroom/model/four_cut_studio_models.dart';
import 'package:lockerroom/model/team_model.dart';
import 'package:lockerroom/page/intution_record/widgets/four_cut_photo_editor_widgets.dart';
import 'package:lockerroom/widgets/team_wordmark.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// `inning film` 네컷 스튜디오의 상태 및 비즈니스 로직을 관리하는 ViewModel Provider
class FourCutStudioProvider extends ChangeNotifier {
  static const String customPresetsPrefKey =
      'four_cut_custom_photo_presets_v1';

  // 프레임 / 레이아웃 / 테마 / 탭 상태
  FourCutLayout layout;
  FourCutFrameDesign design;
  FourCutTheme theme;
  int activeTab;
  bool isDockCollapsed = false;
  bool isExporting = false;
  bool loadingDialogVisible = false;

  // 사진 / 슬롯 편집 / 필터 상태
  final List<File?> photos = List<File?>.filled(6, null);
  final List<FourCutSlotEdit> slotEdits = List<FourCutSlotEdit>.generate(
    6,
    (_) => const FourCutSlotEdit(),
  );
  final List<bool> loadingSlots = List<bool>.filled(6, false);

  FourCutColorFilter globalFilter = FourCutColorFilter.original;
  double globalFilterIntensity = 1.0;
  bool applyFilterSingleCut = false;
  int selectedCutIndex = 0;
  bool swapMode = false;
  int? swapFirstIndex;

  // 팀 / 워드마크 / 경기 메타
  TeamModel? selectedTeam;
  TeamModel? opponentTeam;
  WordmarkMode wordmarkMode;
  TopBadgeStyle badgeStyle;
  PositionCharacter positionChar = PositionCharacter.pitcher;
  JerseyTopperMode jerseyTopperMode = JerseyTopperMode.both;

  String? opponentName;
  String? dateText;
  String? myScore;
  String? oppScore;

  // 원정 보딩패스 경로 상태
  String awayOriginCode = 'SEL';
  String awayDestCode = 'PUS';
  bool shownAwayTripGuide = false;

  // 권한 / 언락 상태
  final Set<FourCutLayout> unlockedProLayouts = {};
  final Set<FourCutFrameDesign> unlockedAdFreeDesigns = {};
  final Set<String> unlockedStickerIds = {};

  // 레거시 호환 상태
  String selectedSticker;
  List<DakkuLayer> dakkuLayers = [];
  String? selectedDakkuLayerId;
  int dakkuTabIdx = 0;

  // 내 배경사진 DIY 상태
  File? customBgFile;
  double customBgBlur = 4.0;
  double customBgZoom = 1.05;
  CustomPhotoTint customBgTint = CustomPhotoTint.glass;
  double customBgTintOpacity = 0.55;
  CustomCutBorder customCutBorder = CustomCutBorder.white;
  List<CustomPhotoPreset> savedCustomPresets = [];

  FourCutStudioProvider({
    this.selectedTeam,
    this.opponentName,
    this.dateText,
    this.myScore,
    this.oppScore,
    this.layout = FourCutLayout.grid,
    this.design = FourCutFrameDesign.classic,
    this.theme = FourCutTheme.white,
    this.wordmarkMode = WordmarkMode.english,
    this.selectedSticker = '',
    this.activeTab = 0,
    List<File?>? initialCutPhotos,
  }) : badgeStyle = switch (wordmarkMode) {
         WordmarkMode.english => TopBadgeStyle.english,
         WordmarkMode.korean => TopBadgeStyle.korean,
         WordmarkMode.hidden => TopBadgeStyle.hidden,
       } {
    if (initialCutPhotos != null) {
      for (int i = 0; i < 6 && i < initialCutPhotos.length; i++) {
        photos[i] = initialCutPhotos[i];
      }
    }
  }

  /// View에서 상태 변경 후 UI 리빌드를 트리거할 때 호출
  void notify() => notifyListeners();

  /// 현재 레이아웃에서 채워진 사진 수
  int get filledPhotoCount {
    final limit = layout.cutCount;
    int count = 0;
    for (int i = 0; i < limit && i < photos.length; i++) {
      if (photos[i] != null) count++;
    }
    return count;
  }

  void setLayout(FourCutLayout next) {
    layout = next;
    if (selectedCutIndex >= next.cutCount) {
      selectedCutIndex = 0;
    }
    if (swapFirstIndex != null && swapFirstIndex! >= next.cutCount) {
      swapFirstIndex = null;
    }
    notifyListeners();
  }

  void setDesign(FourCutFrameDesign next) {
    design = next;
    notifyListeners();
  }

  void setTheme(FourCutTheme next) {
    theme = next;
    notifyListeners();
  }

  void setActiveTab(int index) {
    activeTab = index.clamp(0, 3);
    isDockCollapsed = false;
    notifyListeners();
  }

  void setDockCollapsed(bool collapsed) {
    if (isDockCollapsed == collapsed) return;
    isDockCollapsed = collapsed;
    notifyListeners();
  }

  void toggleDockCollapsed() {
    isDockCollapsed = !isDockCollapsed;
    notifyListeners();
  }

  void setExporting(bool value) {
    isExporting = value;
    notifyListeners();
  }

  void setSelectedCutIndex(int index) {
    selectedCutIndex = index;
    notifyListeners();
  }

  void setSwapMode(bool enabled, {int? firstIndex}) {
    swapMode = enabled;
    swapFirstIndex = enabled ? firstIndex : null;
    notifyListeners();
  }

  void swapPhotos(int a, int b) {
    if (a == b || a < 0 || b < 0 || a >= 6 || b >= 6) return;
    final tmpPhoto = photos[a];
    photos[a] = photos[b];
    photos[b] = tmpPhoto;
    final tmpEdit = slotEdits[a];
    slotEdits[a] = slotEdits[b];
    slotEdits[b] = tmpEdit;
    swapFirstIndex = null;
    swapMode = false;
    notifyListeners();
  }

  void setPhoto(int index, File? file) {
    if (index < 0 || index >= 6) return;
    photos[index] = file;
    if (file == null) {
      slotEdits[index] = const FourCutSlotEdit();
    }
    notifyListeners();
  }

  void setSlotEdit(int index, FourCutSlotEdit edit) {
    if (index < 0 || index >= 6) return;
    slotEdits[index] = edit;
    notifyListeners();
  }

  void setSlotLoading(int index, bool loading) {
    if (index < 0 || index >= 6) return;
    loadingSlots[index] = loading;
    notifyListeners();
  }

  void setAwayRoute({String? origin, String? dest}) {
    if (origin != null) awayOriginCode = origin;
    if (dest != null) awayDestCode = dest;
    notifyListeners();
  }

  void swapAwayRoute() {
    final prev = awayOriginCode;
    awayOriginCode = awayDestCode;
    awayDestCode = prev;
    notifyListeners();
  }

  void applyScheduleMeta({
    String? opponentName,
    String? dateText,
    String? myScore,
    String? oppScore,
    String? awayOrigin,
    String? awayDest,
  }) {
    if (opponentName != null) this.opponentName = opponentName;
    if (dateText != null) this.dateText = dateText;
    if (myScore != null) this.myScore = myScore;
    if (oppScore != null) this.oppScore = oppScore;
    if (awayOrigin != null) awayOriginCode = awayOrigin;
    if (awayDest != null) awayDestCode = awayDest;
    notifyListeners();
  }

  void setTeam(TeamModel? team) {
    selectedTeam = team;
    notifyListeners();
  }

  void setWordmarkMode(WordmarkMode mode) {
    wordmarkMode = mode;
    badgeStyle = switch (mode) {
      WordmarkMode.english => TopBadgeStyle.english,
      WordmarkMode.korean => TopBadgeStyle.korean,
      WordmarkMode.hidden => TopBadgeStyle.hidden,
    };
    notifyListeners();
  }

  void applyCustomPhotoPreset(CustomPhotoPreset preset) {
    customBgBlur = preset.blur;
    customBgZoom = preset.zoom;
    customBgTint = CustomPhotoTint.values[
      preset.tintIndex.clamp(0, CustomPhotoTint.values.length - 1)
    ];
    customBgTintOpacity = preset.tintOpacity;
    customCutBorder = CustomCutBorder.values[
      preset.borderIndex.clamp(0, CustomCutBorder.values.length - 1)
    ];
    layout = FourCutLayout.values[
      preset.layoutIndex.clamp(0, FourCutLayout.values.length - 1)
    ];
    if (preset.imagePath.isNotEmpty) {
      final f = File(preset.imagePath);
      if (f.existsSync()) customBgFile = f;
    }
    design = FourCutFrameDesign.customPhoto;
    notifyListeners();
  }

  Future<void> loadCustomPhotoPresets() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(customPresetsPrefKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      final list = <CustomPhotoPreset>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          list.add(CustomPhotoPreset.fromJson(item));
        } else if (item is Map) {
          list.add(
            CustomPhotoPreset.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
      savedCustomPresets = list;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> persistCustomPhotoPresets() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(
        savedCustomPresets.map((e) => e.toJson()).toList(),
      );
      await prefs.setString(customPresetsPrefKey, encoded);
    } catch (_) {}
  }

  void restoreExtraConfig(Map<String, dynamic>? cfg) {
    if (cfg == null) return;
    if (cfg['awayOriginCode'] is String &&
        (cfg['awayOriginCode'] as String).isNotEmpty) {
      awayOriginCode = cfg['awayOriginCode'] as String;
    }
    if (cfg['awayDestCode'] is String &&
        (cfg['awayDestCode'] as String).isNotEmpty) {
      awayDestCode = cfg['awayDestCode'] as String;
    }
    if (cfg['globalFilter'] is String) {
      globalFilter = FourCutColorFilter.values.firstWhere(
        (e) => e.name == cfg['globalFilter'],
        orElse: () => FourCutColorFilter.original,
      );
    }
    if (cfg['globalFilterIntensity'] is num) {
      globalFilterIntensity =
          (cfg['globalFilterIntensity'] as num).toDouble().clamp(0.0, 1.0);
    }
    if (cfg['slotEdits'] is List) {
      final list = cfg['slotEdits'] as List;
      for (int i = 0; i < list.length && i < slotEdits.length; i++) {
        final raw = list[i];
        if (raw is Map<String, dynamic>) {
          slotEdits[i] = FourCutSlotEdit.fromJson(raw);
        } else if (raw is Map) {
          slotEdits[i] =
              FourCutSlotEdit.fromJson(Map<String, dynamic>.from(raw));
        }
      }
    }
    if (cfg['dakkuLayers'] is List) {
      final restored = <DakkuLayer>[];
      for (final item in cfg['dakkuLayers'] as List) {
        if (item is Map<String, dynamic>) {
          restored.add(DakkuLayer.fromJson(item));
        } else if (item is Map) {
          restored.add(DakkuLayer.fromJson(Map<String, dynamic>.from(item)));
        }
      }
      dakkuLayers = restored;
    }
    if (cfg['customBgBlur'] is num) {
      customBgBlur = (cfg['customBgBlur'] as num).toDouble();
    }
    if (cfg['customBgZoom'] is num) {
      customBgZoom = (cfg['customBgZoom'] as num).toDouble();
    }
    if (cfg['customBgTint'] is String) {
      customBgTint = CustomPhotoTint.values.firstWhere(
        (e) => e.name == cfg['customBgTint'],
        orElse: () => CustomPhotoTint.glass,
      );
    }
    if (cfg['customBgTintOpacity'] is num) {
      customBgTintOpacity = (cfg['customBgTintOpacity'] as num).toDouble();
    }
    if (cfg['customCutBorder'] is String) {
      customCutBorder = CustomCutBorder.values.firstWhere(
        (e) => e.name == cfg['customCutBorder'],
        orElse: () => CustomCutBorder.white,
      );
    }
    if (cfg['customBgPath'] is String &&
        (cfg['customBgPath'] as String).isNotEmpty) {
      final f = File(cfg['customBgPath'] as String);
      if (f.existsSync()) customBgFile = f;
    }
  }
}
