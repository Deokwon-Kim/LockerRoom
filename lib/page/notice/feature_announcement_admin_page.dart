import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/feature_announcement_model.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/services/feature_announcement_service.dart';
import 'package:lockerroom/widgets/feature_announcement_dialog.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';

class FeatureAnnouncementAdminPage extends StatefulWidget {
  const FeatureAnnouncementAdminPage({super.key});

  @override
  State<FeatureAnnouncementAdminPage> createState() =>
      _FeatureAnnouncementAdminPageState();
}

class _FeatureAnnouncementAdminPageState
    extends State<FeatureAnnouncementAdminPage> {
  final FeatureAnnouncementService _service = FeatureAnnouncementService();
  late Future<List<FeatureAnnouncementModel>> _listFuture;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() {
      _listFuture = _service.fetchAllAnnouncements();
    });
  }

  Future<void> _openCreatePage() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        settings: const RouteSettings(name: '기능공지_등록'),
        builder: (_) => const _FeatureAnnouncementCreatePage(),
      ),
    );
    if (created == true) {
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final teamColor = context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
    final accentColor = context.readableColor(teamColor);

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: context.bgColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: context.textPrimary),
        title: Text(
          '신규 기능 안내 관리',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: context.textPrimary,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _openCreatePage,
            tooltip: '새 안내 등록',
            icon: Icon(Icons.add_circle_outline, color: accentColor),
          ),
        ],
      ),
      body: FutureBuilder<List<FeatureAnnouncementModel>>(
        future: _listFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(color: accentColor),
            );
          }
          final list = snapshot.data ?? const [];
          if (list.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.campaign_outlined,
                    size: 48,
                    color: context.textMuted,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '등록된 신규 기능 안내가 없습니다.',
                    style: TextStyle(color: context.textMuted, fontSize: 14),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _openCreatePage,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentColor,
                      foregroundColor: WHITE,
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('새 기능 안내 만들기'),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final item = list[index];
              final totalMedia = item.features.fold<int>(
                0,
                (sum, f) => sum + f.mediaItems.length,
              );
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            item.badge,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: accentColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: item.isOverlay
                                ? const Color(0xFFEEF2FF)
                                : context.surfaceAltColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            item.isOverlay ? '오버레이' : '플로팅',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: item.isOverlay
                                  ? const Color(0xFF4338CA)
                                  : context.textSecondary,
                            ),
                          ),
                        ),
                        if (item.targetVersion.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: context.surfaceAltColor,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'v${item.targetVersion}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: context.textSecondary,
                              ),
                            ),
                          ),
                        ],
                        if (item.showOnlyPatched) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFECFDF5),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFA7F3D0),
                              ),
                            ),
                            child: Text(
                              '패치 전용 · Rev ${item.minPatchRevision}+',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF047857),
                              ),
                            ),
                          ),
                        ],
                        const Spacer(),
                        if (!item.showOnlyPatched)
                          Switch(
                            value: item.isActive,
                            activeThumbColor: accentColor,
                            onChanged: (val) async {
                              await _service.toggleActive(item.id, val);
                              _reload();
                            },
                          ),
                      ],
                    ),
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: context.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '기능 ${item.features.length}개 · 미디어 $totalMedia개 · 우선순위 ${item.priority}',
                      style: TextStyle(fontSize: 12, color: context.textMuted),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () {
                            FeatureAnnouncementDialog.show(
                              context,
                              announcement: item,
                            );
                          },
                          icon: const Icon(Icons.visibility_outlined, size: 18),
                          label: const Text('미리보기'),
                        ),
                        const SizedBox(width: 4),
                        TextButton.icon(
                          onPressed: () async {
                            final updated = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                settings: const RouteSettings(name: '기능공지_등록'),
                                builder: (_) =>
                                    _FeatureAnnouncementCreatePage(
                                      existing: item,
                                    ),
                              ),
                            );
                            if (updated == true) _reload();
                          },
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('수정'),
                        ),
                        const SizedBox(width: 4),
                        TextButton.icon(
                          onPressed: () async {
                            await _service.deleteAnnouncement(item.id);
                            _reload();
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.redAccent,
                          ),
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text('삭제'),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _DraftMedia {
  final File? file;
  final String? remoteUrl;
  final bool isVideo;
  final TextEditingController captionCtrl = TextEditingController();

  _DraftMedia({
    this.file,
    this.remoteUrl,
    required this.isVideo,
    String initialCaption = '',
  }) {
    captionCtrl.text = initialCaption;
  }

  void dispose() => captionCtrl.dispose();
}

class _DraftFeature {
  final TextEditingController tabLabelCtrl = TextEditingController();
  final TextEditingController titleCtrl = TextEditingController();
  final TextEditingController ctaLabelCtrl = TextEditingController();
  String ctaTarget = '';
  String bgColorKey = '';
  final List<_DraftMedia> media = [];

  void dispose() {
    tabLabelCtrl.dispose();
    titleCtrl.dispose();
    ctaLabelCtrl.dispose();
    for (final m in media) {
      m.dispose();
    }
  }
}

class _FeatureAnnouncementCreatePage extends StatefulWidget {
  final FeatureAnnouncementModel? existing;
  const _FeatureAnnouncementCreatePage({this.existing});

  @override
  State<_FeatureAnnouncementCreatePage> createState() =>
      _FeatureAnnouncementCreatePageState();
}

class _FeatureAnnouncementCreatePageState
    extends State<_FeatureAnnouncementCreatePage> {
  final _service = FeatureAnnouncementService();
  final _picker = ImagePicker();
  final _badgeCtrl = TextEditingController(text: 'UPDATE');
  final _titleCtrl = TextEditingController();
  final _overlayBodyCtrl = TextEditingController();
  final _targetVersionCtrl = TextEditingController();
  final _updateMessageCtrl = TextEditingController();
  final _priorityCtrl = TextEditingController(text: '100');
  final _minPatchRevisionCtrl = TextEditingController(
    text: '${FeatureAnnouncementModel.kClientPatchRevision}',
  );
  final List<_DraftFeature> _features = [];
  String _displayType = 'floating';
  bool _isActive = true;
  bool _showOnlyPatched = false;
  bool _isUploading = false;
  String _currentAppVersion = '';

  bool get _isEditMode => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    if (ex != null) {
      _badgeCtrl.text = ex.badge;
      _titleCtrl.text = ex.title;
      _overlayBodyCtrl.text = ex.overlayBody;
      _displayType = ex.displayType == 'overlay' ? 'overlay' : 'floating';
      _targetVersionCtrl.text = ex.targetVersion;
      _updateMessageCtrl.text = ex.updateMessage;
      _priorityCtrl.text = '${ex.priority}';
      _isActive = ex.isActive;
      _showOnlyPatched = ex.showOnlyPatched;
      if (ex.minPatchRevision > 0) {
        _minPatchRevisionCtrl.text = '${ex.minPatchRevision}';
      }
      for (final f in ex.features) {
        final draft = _DraftFeature();
        draft.tabLabelCtrl.text = f.tabLabel;
        draft.titleCtrl.text = f.title;
        draft.ctaLabelCtrl.text = f.ctaLabel;
        draft.ctaTarget = f.ctaTarget;
        draft.bgColorKey = f.bgColorKey;
        for (final m in f.mediaItems) {
          draft.media.add(
            _DraftMedia(
              remoteUrl: m.url,
              isVideo: m.isVideo,
              initialCaption: m.caption,
            ),
          );
        }
        _features.add(draft);
      }
    }
    if (_features.isEmpty) {
      _features.add(_DraftFeature());
    }
    PackageInfo.fromPlatform().then((info) {
      if (mounted) setState(() => _currentAppVersion = info.version);
    });
  }

  static const _bgColorOptions = <({String key, String label, Color color})>[
    (key: '', label: '자동', color: Color(0xFFCBD5E1)),
    (key: 'green', label: '그린', color: Color(0xFF1A3D2E)),
    (key: 'navy', label: '네이비', color: Color(0xFF0D1526)),
    (key: 'cream', label: '크림', color: Color(0xFFF5F1E8)),
    (key: 'burgundy', label: '버건디', color: Color(0xFF5B1B2B)),
    (key: 'slate', label: '슬레이트', color: Color(0xFF1E293B)),
    (key: 'team', label: '응원팀 컬러', color: Color(0xFF0A2E6E)),
  ];

  static const _ctaTargets = <MapEntry<String, String>>[
    MapEntry('', '이동 없음 (확인 버튼)'),
    MapEntry('store_update', '스토어 업데이트로 이동'),
    // 퀴즈 · 모의고사
    MapEntry('mock_exam', '구단별 모의고사'),
    MapEntry('mock_exam_korea', '대한민국 대표팀 모의고사'),
    MapEntry('mock_exam_ranking', '모의고사 석차표'),
    MapEntry('mock_exam_history', '나의 모의고사 기록장'),
    MapEntry('quiz', '야잘알 퀴즈'),
    MapEntry('quiz_ranking', '퀴즈 랭킹'),
    MapEntry('quiz_record', '나의 타격 기록'),
    // 직관 · 기록
    MapEntry('four_cut', 'inning film (네컷)'),
    MapEntry('four_cut_studio', '야구네컷 스튜디오'),
    MapEntry('diary', '야구 다이어리'),
    MapEntry('photobook', '직관 포토북'),
    MapEntry('ticket_book', '티켓북'),
    MapEntry('ticket_scan', '스마트 티켓 스캔'),
    MapEntry('intuition_record', '나의 직관기록'),
    // 커뮤니티 · 홈 탭
    MapEntry('daily_vote', '오늘의 투표 토크'),
    MapEntry('lounge', '라운지 (피드 탭)'),
    MapEntry('feed_upload', '게시글 작성 (업로드 탭)'),
    MapEntry('meetup', '직관 모임'),
    MapEntry('schedule', '경기 일정'),
    MapEntry('mypage', '마이페이지 탭'),
  ];

  @override
  void dispose() {
    _badgeCtrl.dispose();
    _titleCtrl.dispose();
    _overlayBodyCtrl.dispose();
    _targetVersionCtrl.dispose();
    _updateMessageCtrl.dispose();
    _priorityCtrl.dispose();
    _minPatchRevisionCtrl.dispose();
    for (final f in _features) {
      f.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImages(_DraftFeature feature) async {
    final files = await _picker.pickMultiImage(imageQuality: 88);
    if (files.isEmpty) return;
    setState(() {
      for (final x in files) {
        feature.media.add(_DraftMedia(file: File(x.path), isVideo: false));
      }
    });
  }

  Future<void> _pickVideo(_DraftFeature feature) async {
    final file = await _picker.pickVideo(source: ImageSource.gallery);
    if (file == null) return;
    setState(() {
      feature.media.add(_DraftMedia(file: File(file.path), isVideo: true));
    });
  }

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      LiquidGlassToast.show(context, '공지 제목을 입력해 주세요.');
      return;
    }

    final targetVersion = _targetVersionCtrl.text.trim();
    final updateMessage = _updateMessageCtrl.text.trim();
    final isUpdateOnlyNotice =
        targetVersion.isNotEmpty &&
        _features.every((f) => f.media.isEmpty);
    final isOverlayNotice = _displayType == 'overlay';

    if (!isUpdateOnlyNotice && !isOverlayNotice) {
      for (final f in _features) {
        final isBuiltInPreview =
            f.ctaTarget == 'mock_exam' || f.ctaTarget == 'mock_exam_korea';
        if (f.media.isEmpty && !isBuiltInPreview) {
          LiquidGlassToast.show(context, '각 기능에 사진/동영상을 추가하거나, 오버레이 팝업 또는 업데이트 전용 공지를 선택해 주세요.');
          return;
        }
      }
    }

    setState(() => _isUploading = true);
    try {
      final docId =
          widget.existing?.id ??
          'feat_${DateTime.now().millisecondsSinceEpoch}';
      final builtFeatures = <FeatureAnnouncementItem>[];

      for (var i = 0; i < _features.length; i++) {
        final f = _features[i];
        final hasText =
            f.titleCtrl.text.trim().isNotEmpty ||
            f.tabLabelCtrl.text.trim().isNotEmpty;
        if (f.media.isEmpty && !hasText) continue;

        final uploadedMedia = <FeatureMediaItem>[];
        for (final m in f.media) {
          final String url;
          if (m.remoteUrl != null && m.remoteUrl!.isNotEmpty) {
            url = m.remoteUrl!;
          } else if (m.file != null) {
            url = await _service.uploadMediaFile(
              m.file!,
              docId,
              isVideo: m.isVideo,
            );
          } else {
            continue;
          }
          uploadedMedia.add(
            FeatureMediaItem(
              type: m.isVideo ? 'video' : 'image',
              url: url,
              caption: m.captionCtrl.text.trim(),
            ),
          );
        }

        final fTitle = f.titleCtrl.text.trim().isNotEmpty
            ? f.titleCtrl.text.trim()
            : title;
        final tabLabel = f.tabLabelCtrl.text.trim().isNotEmpty
            ? f.tabLabelCtrl.text.trim()
            : fTitle;

        builtFeatures.add(
          FeatureAnnouncementItem(
            id: 'f_$i',
            tabLabel: tabLabel,
            title: fTitle,
            ctaLabel: f.ctaLabelCtrl.text.trim(),
            ctaTarget: f.ctaTarget,
            bgColorKey: f.bgColorKey,
            mediaItems: uploadedMedia,
          ),
        );
      }

      final badgeText = _badgeCtrl.text.trim().isNotEmpty
          ? _badgeCtrl.text.trim()
          : 'NEW FEATURE';
      final priorityVal = int.tryParse(_priorityCtrl.text.trim()) ?? 100;
      final minPatchRevVal =
          int.tryParse(_minPatchRevisionCtrl.text.trim()) ??
          FeatureAnnouncementModel.kClientPatchRevision;

      if (_isEditMode) {
        await _service.updateAnnouncement(
          docId: docId,
          badge: badgeText,
          title: title,
          priority: priorityVal,
          isActive: _isActive,
          showOnlyPatched: _showOnlyPatched,
          minPatchRevision: minPatchRevVal,
          targetVersion: targetVersion,
          updateMessage: updateMessage,
          displayType: _displayType,
          overlayBody: _overlayBodyCtrl.text.trim(),
          features: builtFeatures,
        );
      } else {
        await _service.createAnnouncement(
          docId: docId,
          badge: badgeText,
          title: title,
          priority: priorityVal,
          isActive: _isActive,
          showOnlyPatched: _showOnlyPatched,
          minPatchRevision: minPatchRevVal,
          targetVersion: targetVersion,
          updateMessage: updateMessage,
          displayType: _displayType,
          overlayBody: _overlayBodyCtrl.text.trim(),
          features: builtFeatures,
        );
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      LiquidGlassToast.show(context, '업로드 중 오류가 발생했습니다: $e');
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final teamColor = context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
    final accentColor = context.readableColor(teamColor);

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: context.bgColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: context.textPrimary),
        title: Text(
          _isEditMode ? '새 기능 안내 수정' : '새 기능 안내 등록',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: context.textPrimary,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: _isUploading ? null : _submit,
              style: TextButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: WHITE,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              child: _isUploading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: WHITE,
                      ),
                    )
                  : Text(
                      _isEditMode ? '저장' : '등록',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ),
        ],
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
          children: [
            _buildSectionCard(
              context,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '기본 공지 정보',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: context.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _fieldLabel(context, '노출 방식'),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      for (final opt in const [
                        (
                          key: 'floating',
                          title: '플로팅 팝업',
                          sub: '기능 탭 · 미디어 슬라이드',
                        ),
                        (
                          key: 'overlay',
                          title: '오버레이 팝업',
                          sub: '중앙 집중 · 텍스트/공지형',
                        ),
                      ]) ...[
                        if (opt.key == 'overlay') const SizedBox(width: 8),
                        Expanded(
                          child: GestureDetector(
                            onTap: () =>
                                setState(() => _displayType = opt.key),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: _displayType == opt.key
                                    ? context.cardColor
                                    : context.bgColor,
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(
                                  color: _displayType == opt.key
                                      ? accentColor
                                      : context.borderColor,
                                  width: _displayType == opt.key ? 1.6 : 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    opt.title,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: _displayType == opt.key
                                          ? accentColor
                                          : context.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    opt.sub,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: context.textSecondary,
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
                  if (_displayType == 'overlay') ...[
                    const SizedBox(height: 14),
                    _fieldLabel(context, '오버레이 본문', tag: '이미지 없이도 노출 가능'),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _overlayBodyCtrl,
                      minLines: 3,
                      maxLines: 6,
                      keyboardType: TextInputType.multiline,
                      style: _inputTextStyle(context),
                      decoration: _inputDecoration(
                        context,
                        '공지 본문을 입력해 주세요.\n비워두면 기능 제목 목록 또는 업데이트 문구가 표시됩니다.',
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  _fieldLabel(context, '상단 배지', tag: '예: UPDATE v2.4'),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _badgeCtrl,
                    style: _inputTextStyle(context),
                    decoration: _inputDecoration(context, 'UPDATE'),
                  ),
                  const SizedBox(height: 14),
                  _fieldLabel(context, '전체 공지 제목'),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _titleCtrl,
                    minLines: 1,
                    maxLines: 3,
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.newline,
                    style: _inputTextStyle(context),
                    decoration: _inputDecoration(
                      context,
                      '새로워진 ilu를 만나보세요!',
                    ),
                  ),
                  const SizedBox(height: 14),
                  _fieldLabel(context, '대상 앱 버전', tag: '선택 · 비우면 전체'),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _targetVersionCtrl,
                    style: _inputTextStyle(context),
                    decoration: _inputDecoration(context, '예: 1.4.4'),
                  ),
                  if (_currentAppVersion.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      '현재 앱 버전 v$_currentAppVersion · 입력 버전 이상은 기능 안내, 미만은 업데이트 유도',
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.35,
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  _fieldLabel(context, '구버전 유저 안내 문구', tag: '선택'),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _updateMessageCtrl,
                    maxLines: 2,
                    style: _inputTextStyle(context),
                    decoration: _inputDecoration(
                      context,
                      '비우면 기본 업데이트 안내 문구가 표시돼요',
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _fieldLabel(context, '우선순위', tag: '높을수록 먼저'),
                            const SizedBox(height: 6),
                            TextField(
                              controller: _priorityCtrl,
                              keyboardType: TextInputType.number,
                              style: _inputTextStyle(context),
                              decoration: _inputDecoration(context, '100'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        height: 46,
                        padding: const EdgeInsets.only(left: 12, right: 6),
                        decoration: BoxDecoration(
                          color: context.surfaceAltColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: context.borderColor),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '즉시 노출',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: context.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 2),
                            Switch(
                              value: _showOnlyPatched ? false : _isActive,
                              activeThumbColor: accentColor,
                              onChanged: _showOnlyPatched
                                  ? null
                                  : (v) => setState(() => _isActive = v),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: _showOnlyPatched
                          ? const Color(0xFFECFDF5)
                          : context.surfaceAltColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _showOnlyPatched
                            ? const Color(0xFFA7F3D0)
                            : context.borderColor,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '패치 완료 유저만 노출',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: _showOnlyPatched
                                          ? const Color(0xFF047857)
                                          : context.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '구버전(미패치) 앱에는 자동으로 숨겨져요 · 현재 앱 Rev ${FeatureAnnouncementModel.kClientPatchRevision}',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: _showOnlyPatched
                                          ? const Color(0xFF047857)
                                          : context.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: _showOnlyPatched,
                              activeThumbColor: const Color(0xFF047857),
                              onChanged: (v) => setState(() {
                                _showOnlyPatched = v;
                                if (v) _isActive = false;
                              }),
                            ),
                          ],
                        ),
                        if (_showOnlyPatched) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Text(
                                '최소 Rev',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF047857),
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 80,
                                child: TextField(
                                  controller: _minPatchRevisionCtrl,
                                  keyboardType: TextInputType.number,
                                  style: _inputTextStyle(context),
                                  decoration: _inputDecoration(
                                    context,
                                    '${FeatureAnnouncementModel.kClientPatchRevision}',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          ...List.generate(_features.length, (idx) {
            final f = _features[idx];
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _buildSectionCard(
                context,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '기능 ${idx + 1}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: context.textPrimary,
                          ),
                        ),
                        if (_features.length > 1)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: '위로 이동',
                                visualDensity: VisualDensity.compact,
                                onPressed: idx > 0
                                    ? () {
                                        setState(() {
                                          final item = _features.removeAt(idx);
                                          _features.insert(idx - 1, item);
                                        });
                                      }
                                    : null,
                                icon: Icon(
                                  Icons.arrow_upward_rounded,
                                  size: 20,
                                  color: idx > 0
                                      ? context.textPrimary
                                      : context.textMuted.withValues(
                                          alpha: 0.35,
                                        ),
                                ),
                              ),
                              IconButton(
                                tooltip: '아래로 이동',
                                visualDensity: VisualDensity.compact,
                                onPressed: idx < _features.length - 1
                                    ? () {
                                        setState(() {
                                          final item = _features.removeAt(idx);
                                          _features.insert(idx + 1, item);
                                        });
                                      }
                                    : null,
                                icon: Icon(
                                  Icons.arrow_downward_rounded,
                                  size: 20,
                                  color: idx < _features.length - 1
                                      ? context.textPrimary
                                      : context.textMuted.withValues(
                                          alpha: 0.35,
                                        ),
                                ),
                              ),
                              IconButton(
                                tooltip: '기능 삭제',
                                visualDensity: VisualDensity.compact,
                                onPressed: () {
                                  setState(() {
                                    final removed = _features.removeAt(idx);
                                    removed.dispose();
                                  });
                                },
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.redAccent,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _fieldLabel(context, '탭 이름', tag: '기능 2개 이상 시 표시'),
                    const SizedBox(height: 6),
                    TextField(
                      controller: f.tabLabelCtrl,
                      style: _inputTextStyle(context),
                      decoration: _inputDecoration(context, '예: 신규 프레임'),
                    ),
                    const SizedBox(height: 14),
                    _fieldLabel(context, '기능 소제목'),
                    const SizedBox(height: 6),
                    TextField(
                      controller: f.titleCtrl,
                      minLines: 1,
                      maxLines: 3,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      style: _inputTextStyle(context),
                      decoration: _inputDecoration(
                        context,
                        '예: 사계절 · 홀리데이\n프레임 12종 추가',
                      ),
                    ),
                    const SizedBox(height: 14),
                    _fieldLabel(context, '버튼 문구'),
                    const SizedBox(height: 6),
                    TextField(
                      controller: f.ctaLabelCtrl,
                      style: _inputTextStyle(context),
                      decoration: _inputDecoration(context, '예: 지금 만들기'),
                    ),
                    const SizedBox(height: 14),
                    _fieldLabel(context, '버튼 클릭 시 이동 화면'),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: f.ctaTarget,
                      style: _inputTextStyle(context),
                      decoration: _inputDecoration(context, '이동 화면 선택'),
                      items: _ctaTargets
                          .map(
                            (e) => DropdownMenuItem(
                              value: e.key,
                              child: Text(e.value),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => f.ctaTarget = v ?? ''),
                    ),
                    const SizedBox(height: 14),
                    _fieldLabel(context, '배너 배경색'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _bgColorOptions.map((opt) {
                        final selected = f.bgColorKey == opt.key;
                        return GestureDetector(
                          onTap: () => setState(() => f.bgColorKey = opt.key),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? context.textPrimary
                                  : context.surfaceAltColor,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: selected
                                    ? context.textPrimary
                                    : context.borderColor,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: opt.color,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.black.withValues(
                                        alpha: 0.18,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  opt.label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: selected
                                        ? context.cardColor
                                        : context.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pickImages(f),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: context.textPrimary,
                              side: BorderSide(color: context.borderColor),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(
                              Icons.photo_library_outlined,
                              size: 18,
                            ),
                            label: const Text(
                              '사진 여러 장 추가',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pickVideo(f),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: context.textPrimary,
                              side: BorderSide(color: context.borderColor),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(
                              Icons.videocam_outlined,
                              size: 18,
                            ),
                            label: const Text(
                              '동영상 추가',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (f.media.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      ...List.generate(f.media.length, (mIdx) {
                        final m = f.media[mIdx];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: context.surfaceAltColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: m.isVideo
                                    ? Container(
                                        width: 56,
                                        height: 56,
                                        color: Colors.black87,
                                        child: const Icon(
                                          Icons.videocam,
                                          color: WHITE,
                                        ),
                                      )
                                    : (m.remoteUrl != null &&
                                          m.remoteUrl!.isNotEmpty)
                                    ? Image.network(
                                        m.remoteUrl!,
                                        width: 56,
                                        height: 56,
                                        fit: BoxFit.cover,
                                      )
                                    : Image.file(
                                        m.file!,
                                        width: 56,
                                        height: 56,
                                        fit: BoxFit.cover,
                                      ),
                              ),
                              const SizedBox(width: 10),
                                Expanded(
                                child: TextField(
                                  controller: m.captionCtrl,
                                  minLines: 1,
                                  maxLines: 4,
                                  keyboardType: TextInputType.multiline,
                                  decoration: InputDecoration(
                                    hintText: m.isVideo
                                        ? '동영상 설명(캡션 · 엔터로 줄바꿈 가능)'
                                        : '사진 ${mIdx + 1} 설명(캡션 · 엔터로 줄바꿈 가능)',
                                    isDense: true,
                                    border: const OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: () {
                                  setState(() {
                                    final removed = f.media.removeAt(mIdx);
                                    removed.dispose();
                                  });
                                },
                                icon: const Icon(Icons.close, size: 18),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
            );
          }),
          OutlinedButton.icon(
            onPressed: () => setState(() => _features.add(_DraftFeature())),
            style: OutlinedButton.styleFrom(
              foregroundColor: context.textPrimary,
              side: BorderSide(color: context.borderColor),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text(
              '다른 신규 기능 추가하기',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _fieldLabel(BuildContext context, String label, {String? tag}) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: context.textPrimary,
            letterSpacing: -0.2,
          ),
        ),
        if (tag != null) ...[
          const SizedBox(width: 6),
          Text(
            tag,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: context.textSecondary,
            ),
          ),
        ],
      ],
    );
  }

  TextStyle _inputTextStyle(BuildContext context) {
    return TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: context.textPrimary,
    );
  }

  InputDecoration _inputDecoration(BuildContext context, String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
        color: Color(0xFF94A3B8),
      ),
      filled: true,
      fillColor: context.surfaceAltColor,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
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
        borderSide: BorderSide(color: context.textPrimary, width: 1.4),
      ),
    );
  }

  Widget _buildSectionCard(BuildContext context, {required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.borderColor),
      ),
      child: child,
    );
  }
}
