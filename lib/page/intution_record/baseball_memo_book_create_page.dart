import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/baseball_memo_book_model.dart';
import 'package:lockerroom/model/dakku_layer_model.dart';
import 'package:lockerroom/page/intution_record/widgets/baseball_memo_book_cover_widget.dart';
import 'package:lockerroom/page/intution_record/widgets/baseball_memo_sheet_widget.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/services/baseball_memo_book_service.dart';
import 'package:provider/provider.dart';

/// 풀화면 새 야구 다이어리 만들기 페이지
/// - 상단: 선택한 표지 + 기본 속지 실시간 듀얼 미리보기
/// - 중단: 다이어리 이름, 표지 컬러(12종), 속지 컬러(8종), 표지 디자인(6종), 기본 속지(13종)
/// - 하단: 이 디자인으로 다이어리 만들기 CTA
class BaseballMemoBookCreatePage extends StatefulWidget {
  final BaseballMemoBook? initialBook;

  const BaseballMemoBookCreatePage({super.key, this.initialBook});

  @override
  State<BaseballMemoBookCreatePage> createState() =>
      _BaseballMemoBookCreatePageState();
}

enum _SheetCat { all, layout, classic }

class _SheetOption {
  final BaseballMemoType type;
  final String tag;
  final _SheetCat category;

  const _SheetOption({
    required this.type,
    required this.tag,
    required this.category,
  });
}

class _BaseballMemoBookCreatePageState
    extends State<BaseballMemoBookCreatePage> {
  late final TextEditingController _titleCtrl;
  BaseballMemoCoverTheme _coverTheme = BaseballMemoCoverTheme.teamMatte;
  BaseballMemoCoverStyle _coverStyle = BaseballMemoCoverStyle.classicDiamond;
  BaseballMemoType _memoType = BaseballMemoType.magazineHero;
  _SheetCat _sheetCat = _SheetCat.all;

  late int _paperColorVal;
  late int _accentColorVal;
  bool _initializedColors = false;
  File? _coverImageFile;
  bool _clearCoverImage = false;
  bool _isSaving = false;

  static const List<({String label, int paper, int accent})> _extraColors = [
    (label: '로즈 핑크', paper: 0xFFFFF1F7, accent: 0xFFEC4899),
    (label: '피치 코랄', paper: 0xFFFFF7ED, accent: 0xFFF97316),
    (label: '허니 버터', paper: 0xFFFEFCE8, accent: 0xFFD97706),
    (label: '민트 크림', paper: 0xFFECFDF5, accent: 0xFF059669),
    (label: '소다 스카이', paper: 0xFFF0F9FF, accent: 0xFF0284C7),
    (label: '라일락', paper: 0xFFF5F3FF, accent: 0xFF8B5CF6),
    (label: '모노 슬레이트', paper: 0xFFF8FAFC, accent: 0xFF475569),
  ];

  static const List<_SheetOption> _sheetOptions = [
    _SheetOption(
      type: BaseballMemoType.magazineHero,
      tag: '빅스코어 · 3×3',
      category: _SheetCat.layout,
    ),
    _SheetOption(
      type: BaseballMemoType.ticketVertical,
      tag: '세로 이닝 2단',
      category: _SheetCat.layout,
    ),
    _SheetOption(
      type: BaseballMemoType.polaroidTop,
      tag: '포토 프레임',
      category: _SheetCat.layout,
    ),
    _SheetOption(
      type: BaseballMemoType.diaryFirst,
      tag: '대형 일기장 60%',
      category: _SheetCat.layout,
    ),
    _SheetOption(
      type: BaseballMemoType.turfDiamond,
      tag: '대형 그라운드 74%',
      category: _SheetCat.layout,
    ),
    _SheetOption(
      type: BaseballMemoType.bentoGrid,
      tag: '2×2 카드 모듈',
      category: _SheetCat.layout,
    ),
    _SheetOption(
      type: BaseballMemoType.dualLineup,
      tag: '홈·원정 + 리뷰',
      category: _SheetCat.layout,
    ),
    _SheetOption(
      type: BaseballMemoType.gingham,
      tag: '파스텔 다꾸',
      category: _SheetCat.classic,
    ),
    _SheetOption(
      type: BaseballMemoType.ticket,
      tag: '티켓 스텁',
      category: _SheetCat.classic,
    ),
    _SheetOption(
      type: BaseballMemoType.pinstripe,
      tag: '스트라이프',
      category: _SheetCat.classic,
    ),
    _SheetOption(
      type: BaseballMemoType.nightBoard,
      tag: '다크 네온',
      category: _SheetCat.classic,
    ),
    _SheetOption(
      type: BaseballMemoType.gridTape,
      tag: '그리드 노트',
      category: _SheetCat.classic,
    ),
    _SheetOption(
      type: BaseballMemoType.allInOne,
      tag: '정갈한 기록',
      category: _SheetCat.classic,
    ),
    _SheetOption(
      type: BaseballMemoType.ground,
      tag: '야구장 맵',
      category: _SheetCat.classic,
    ),
  ];

  @override
  void initState() {
    super.initState();
    final init = widget.initialBook;
    if (init != null) {
      _titleCtrl = TextEditingController(text: init.title);
      _coverTheme = init.coverTheme;
      _coverStyle = init.coverStyle;
      _memoType = init.defaultMemoType;
      _paperColorVal = init.defaultPaperColorValue;
      _accentColorVal = init.defaultAccentColorValue;
      _initializedColors = true;
    } else {
      _titleCtrl = TextEditingController(
        text: '${DateTime.now().year} 나의 직관 일기',
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedColors) {
      final teamColor = context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
      _paperColorVal = Color.lerp(Colors.white, teamColor, 0.08)!.toARGB32();
      _accentColorVal = teamColor.toARGB32();
      _initializedColors = true;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPolaroidCoverImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1080,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _coverImageFile = File(picked.path);
      _clearCoverImage = false;
    });
  }

  Future<void> _createBook(Color teamColor, String teamName) async {
    if (_isSaving) return;
    final now = DateTime.now();
    final init = widget.initialBook;
    final bookId = init?.id ?? 'book_${now.millisecondsSinceEpoch}';
    final cleanTitle = _titleCtrl.text.trim().isEmpty
        ? '새 야구 다이어리'
        : _titleCtrl.text.trim();

    String? uploadedUrl = _clearCoverImage ? null : init?.coverImageUrl;
    if (_coverImageFile != null) {
      setState(() => _isSaving = true);
      try {
        uploadedUrl = await BaseballMemoBookService.instance.uploadCoverImage(
          bookId,
          _coverImageFile!,
        );
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
    }
    if (!mounted) return;

    final result = init != null
        ? init.copyWith(
            title: cleanTitle,
            coverTheme: _coverTheme,
            coverStyle: _coverStyle,
            defaultMemoType: _memoType,
            defaultPaperColorValue: _paperColorVal,
            defaultAccentColorValue: _accentColorVal,
            coverImageUrl: uploadedUrl,
            clearCoverImage: _clearCoverImage && _coverImageFile == null,
            updatedAt: now,
          )
        : BaseballMemoBook(
            id: bookId,
            title: cleanTitle,
            coverTheme: _coverTheme,
            coverStyle: _coverStyle,
            defaultMemoType: _memoType,
            defaultPaperColorValue: _paperColorVal,
            defaultAccentColorValue: _accentColorVal,
            teamName: teamName,
            teamColorValue: teamColor.toARGB32(),
            coverImageUrl: uploadedUrl,
            createdAt: now,
            updatedAt: now,
          );
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final team = context.watch<TeamProvider>().selectedTeam;
    final teamColor = team?.color ?? BUTTON;
    final teamName = team?.symplename ?? 'ILU';
    final now = DateTime.now();

    final previewCoverUrl = _clearCoverImage
        ? null
        : widget.initialBook?.coverImageUrl;
    final hasPolaroidPhoto =
        _coverImageFile != null ||
        (previewCoverUrl != null && previewCoverUrl.isNotEmpty);

    final previewBook = BaseballMemoBook(
      id: 'preview',
      title: _titleCtrl.text,
      coverTheme: _coverTheme,
      coverStyle: _coverStyle,
      teamName: teamName,
      teamColorValue: teamColor.toARGB32(),
      coverImageUrl: previewCoverUrl,
      createdAt: now,
      updatedAt: now,
    );

    final previewSheetData = BaseballMemoData(
      type: _memoType,
      date:
          '${now.year}.${now.month.toString().padLeft(2, '0')}.${now.day.toString().padLeft(2, '0')}',
      stadium: team?.sympleStadiumName ?? '잠실',
      awayTeam: '원정',
      homeTeam: teamName,
      awayScore: 1,
      homeScore: 6,
      memoText: '오늘의 직관 기록이 이 스타일로 담겨요!',
      paperColorValue: _paperColorVal,
      accentColorValue: _accentColorVal,
      teamAccentColorValue: teamColor.toARGB32(),
      teamLabel: teamName,
    );

    final filteredSheets = _sheetCat == _SheetCat.all
        ? _sheetOptions
        : _sheetOptions.where((o) => o.category == _sheetCat).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.initialBook != null ? '다이어리 표지 · 정보 수정' : '새 야구 다이어리 만들기',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 14),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: teamColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              teamName,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: teamColor,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                // 상단 실시간 듀얼 미리보기 (표지 + 속지)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 44,
                        child: Column(
                          children: [
                            SizedBox(
                              height: 152,
                              child: AspectRatio(
                                aspectRatio: 0.74,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Positioned.fill(
                                      child: BaseballMemoBookCoverWidget(
                                        book: previewBook,
                                        localCoverImage: _coverImageFile,
                                        onPolaroidTap:
                                            _coverStyle ==
                                                BaseballMemoCoverStyle
                                                    .polaroidWindow
                                            ? _pickPolaroidCoverImage
                                            : null,
                                      ),
                                    ),
                                    if (_coverStyle ==
                                            BaseballMemoCoverStyle
                                                .polaroidWindow &&
                                        hasPolaroidPhoto)
                                      Positioned(
                                        top: -4,
                                        right: -2,
                                        child: GestureDetector(
                                          onTap: () => setState(() {
                                            _coverImageFile = null;
                                            _clearCoverImage = true;
                                          }),
                                          child: Container(
                                            width: 22,
                                            height: 22,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF0F172A),
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: Colors.white,
                                                width: 1.5,
                                              ),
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
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              '선택한 표지',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 56,
                        child: Column(
                          children: [
                            SizedBox(
                              height: 152,
                              child: AspectRatio(
                                aspectRatio: 0.86,
                                child: IgnorePointer(
                                  child: BaseballMemoSheetWidget(
                                    data: previewSheetData,
                                    compact: true,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              '선택한 기본 속지',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Step 1. 다이어리 이름 & 컬러
                const Text(
                  '1. 다이어리 이름 & 컬러',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _titleCtrl,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                  decoration: InputDecoration(
                    hintText: '다이어리 이름',
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: teamColor, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  '표지 컬러 (12종)',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 9,
                  runSpacing: 9,
                  children: BaseballMemoCoverTheme.values.map((t) {
                    final sel = _coverTheme == t;
                    return GestureDetector(
                      onTap: () => setState(() => _coverTheme = t),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: t.resolveBackground(teamColor),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: sel
                                ? const Color(0xFF0F172A)
                                : const Color(0xFFCBD5E1),
                            width: sel ? 2.5 : 1,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                const Text(
                  '속지 포인트 컬러 (8종)',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 9,
                  runSpacing: 9,
                  children: [
                    _sheetColorDot(
                      color: teamColor,
                      selected: _accentColorVal == teamColor.toARGB32(),
                      onTap: () => setState(() {
                        _paperColorVal = Color.lerp(
                          Colors.white,
                          teamColor,
                          0.08,
                        )!.toARGB32();
                        _accentColorVal = teamColor.toARGB32();
                      }),
                    ),
                    ..._extraColors.map((c) {
                      return _sheetColorDot(
                        color: Color(c.accent),
                        selected: _accentColorVal == c.accent,
                        onTap: () => setState(() {
                          _paperColorVal = c.paper;
                          _accentColorVal = c.accent;
                        }),
                      );
                    }),
                  ],
                ),

                const SizedBox(height: 22),

                // Step 2. 표지 디자인 (6종)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '2. 표지 디자인',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      _coverStyle.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: teamColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 142,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: BaseballMemoCoverStyle.values.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (_, idx) {
                      final style = BaseballMemoCoverStyle.values[idx];
                      final sel = _coverStyle == style;
                      return GestureDetector(
                        onTap: () => setState(() => _coverStyle = style),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 140),
                          width: 102,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: sel
                                ? teamColor.withValues(alpha: 0.08)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: sel
                                  ? teamColor
                                  : const Color(0xFFE2E8F0),
                              width: sel ? 2 : 1.2,
                            ),
                          ),
                          child: Column(
                            children: [
                              Expanded(
                                child: AspectRatio(
                                  aspectRatio: 0.74,
                                  child: BaseballMemoBookCoverWidget(
                                    book: previewBook.copyWith(
                                      coverStyle: style,
                                    ),
                                    compact: true,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                style.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: sel
                                      ? teamColor
                                      : const Color(0xFF334155),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 22),

                // Step 3. 기본 속지 디자인 (13종)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '3. 기본 속지 디자인',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      _memoType.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: teamColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _catChip('전체 (13)', _SheetCat.all, teamColor),
                      const SizedBox(width: 6),
                      _catChip('레이아웃 특화 (6)', _SheetCat.layout, teamColor),
                      const SizedBox(width: 6),
                      _catChip('클래식 (7)', _SheetCat.classic, teamColor),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.68,
                  ),
                  itemCount: filteredSheets.length,
                  itemBuilder: (_, idx) {
                    final item = filteredSheets[idx];
                    final sel = _memoType == item.type;
                    return GestureDetector(
                      onTap: () => setState(() => _memoType = item.type),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: sel ? teamColor : const Color(0xFFE2E8F0),
                            width: sel ? 2 : 1.2,
                          ),
                        ),
                        child: Stack(
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Center(
                                    child: AspectRatio(
                                      aspectRatio: 0.86,
                                      child: IgnorePointer(
                                        child: BaseballMemoSheetWidget(
                                          data: previewSheetData.copyWith(
                                            type: item.type,
                                          ),
                                          compact: true,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  item.type.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                Text(
                                  item.tag,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                            if (sel)
                              Positioned(
                                top: 2,
                                right: 2,
                                child: Container(
                                  width: 20,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    color: teamColor,
                                    shape: BoxShape.circle,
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
              ],
            ),
          ),

          // 하단 고정 CTA
          Container(
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              MediaQuery.of(context).padding.bottom + 14,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFEEF2F6))),
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSaving
                    ? null
                    : () => _createBook(teamColor, teamName),
                style: ElevatedButton.styleFrom(
                  backgroundColor: teamColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        widget.initialBook != null
                            ? '표지 · 정보 수정 완료'
                            : '이 디자인으로 다이어리 만들기',
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sheetColorDot({
    required Color color,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected
                ? const Color(0xFF0F172A)
                : const Color(0xFFCBD5E1),
            width: selected ? 2.5 : 1,
          ),
        ),
      ),
    );
  }

  Widget _catChip(String label, _SheetCat cat, Color teamColor) {
    final sel = _sheetCat == cat;
    return GestureDetector(
      onTap: () => setState(() => _sheetCat = cat),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: sel ? teamColor : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: sel ? teamColor : const Color(0xFFE2E8F0),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: sel ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }
}
