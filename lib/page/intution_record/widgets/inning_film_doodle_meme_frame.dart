import 'package:flutter/material.dart';
import 'package:lockerroom/model/four_cut_studio_models.dart';

/// 손그림 치비 두들 + 경계 걸침 말풍선 밈 프레임 10종 (`chatMeme` 제외)
/// - 좌상단 타원형 `inning film`(볼드 이탤릭) 필
/// - 컷 번호 없음
/// - `1×4` 스트립 우측 세로 `TAKE A inningfilm` 마이크로 타이포
/// - 하단 공식 워터마크: 좌 `TAKE A inningfilm` / 우 `ilu` (모두 볼드 이탤릭)
/// - 배경색 교체(`FourCutTheme`) 완벽 연동
class InningFilmDoodleMemeFrame extends StatelessWidget {
  final FourCutFrameDesign design;
  final FourCutLayout layout;
  final double frameWidth;
  final Widget cuts;
  final Color bgColor;
  final Color inkColor;
  final bool isStrip;
  final bool isThumbnail;

  const InningFilmDoodleMemeFrame({
    super.key,
    required this.design,
    required this.layout,
    required this.frameWidth,
    required this.cuts,
    required this.bgColor,
    required this.inkColor,
    required this.isStrip,
    this.isThumbnail = false,
  });

  static const Set<FourCutFrameDesign> supportedDesigns = {
    FourCutFrameDesign.unfairBaseball,
    FourCutFrameDesign.noWalkMeme,
    FourCutFrameDesign.openingMeme,
    FourCutFrameDesign.viewerHardMeme,
    FourCutFrameDesign.againStadium,
    FourCutFrameDesign.yaalmot,
    FourCutFrameDesign.seungyo,
    FourCutFrameDesign.mukbang,
    FourCutFrameDesign.bias,
    FourCutFrameDesign.diehard,
  };

  /// 각 밈 프레임의 시그니처 솔리드 팔레트 (인화지 배경 × 잉크)
  static ({Color bg, Color ink}) signaturePalette(FourCutFrameDesign design) {
    return switch (design) {
      FourCutFrameDesign.unfairBaseball => (
        bg: const Color(0xFFFFFFFF),
        ink: const Color(0xFF141414),
      ),
      FourCutFrameDesign.noWalkMeme => (
        bg: const Color(0xFFF5F2EB),
        ink: const Color(0xFF7F1D1D),
      ),
      FourCutFrameDesign.openingMeme => (
        bg: const Color(0xFF141E30),
        ink: const Color(0xFFF3F1EA),
      ),
      FourCutFrameDesign.viewerHardMeme => (
        bg: const Color(0xFFE7E7E4),
        ink: const Color(0xFF1F2937),
      ),
      FourCutFrameDesign.againStadium => (
        bg: const Color(0xFF1E3A5F),
        ink: const Color(0xFFF8FAFC),
      ),
      FourCutFrameDesign.yaalmot => (
        bg: const Color(0xFFEFE9DD),
        ink: const Color(0xFF3B2F2F),
      ),
      FourCutFrameDesign.seungyo => (
        bg: const Color(0xFF17332A),
        ink: const Color(0xFFF5F3EC),
      ),
      FourCutFrameDesign.mukbang => (
        bg: const Color(0xFFF2ECE1),
        ink: const Color(0xFF5C3A21),
      ),
      FourCutFrameDesign.bias => (
        bg: const Color(0xFF4A1926),
        ink: const Color(0xFFFBF7F8),
      ),
      FourCutFrameDesign.diehard => (
        bg: const Color(0xFF161618),
        ink: const Color(0xFFF4F4F2),
      ),
      _ => (bg: const Color(0xFFFFFFFF), ink: const Color(0xFF141414)),
    };
  }

  static _DoodleMemeSpec _specFor(FourCutFrameDesign design) {
    return switch (design) {
      FourCutFrameDesign.unfairBaseball => const _DoodleMemeSpec(
        topBubble: '삼진 당한건 넌데,,\n왜 항상 힘든건 난지,,',
        midBubble: '야구는 불공평해..\n나만 울고 힘들고..',
        botBubble: '너만 돈 받고\n행복한지,,',
        charA: 'assets/images/four_cut_doodles/doodle_batter.png',
        charB: 'assets/images/four_cut_doodles/doodle_cry.png',
        charC: 'assets/images/four_cut_doodles/doodle_batter.png',
      ),
      FourCutFrameDesign.noWalkMeme => const _DoodleMemeSpec(
        topBubble: '야구선수가\n주면 안 되는 것,,',
        midBubble: '마음 · 인감도장,,',
        botBubble: '그리고 진짜 볼넷,,✕',
        charA: 'assets/images/four_cut_doodles/doodle_cry.png',
        charB: 'assets/images/four_cut_doodles/doodle_cry.png',
        charC: 'assets/images/four_cut_doodles/doodle_cheer.png',
      ),
      FourCutFrameDesign.openingMeme => const _DoodleMemeSpec(
        topBubble: '개막 하라 했지,,',
        midBubble: '개 막하라 안 했는데,,',
        botBubble: '외면',
        charA: 'assets/images/four_cut_doodles/doodle_batter.png',
        charB: 'assets/images/four_cut_doodles/doodle_cry.png',
        charC: 'assets/images/four_cut_doodles/doodle_batter.png',
      ),
      FourCutFrameDesign.viewerHardMeme => const _DoodleMemeSpec(
        topBubble: '경기 뛰는 건\n너희인데,,',
        midBubble: '보는 내가 더 고생이네,,',
        botBubble: '수명 단축,,',
        charA: 'assets/images/four_cut_doodles/doodle_tired.png',
        charB: 'assets/images/four_cut_doodles/doodle_cry.png',
        charC: 'assets/images/four_cut_doodles/doodle_tired.png',
      ),
      FourCutFrameDesign.againStadium => const _DoodleMemeSpec(
        topBubble: '님 또 야구장\n가셨어요?',
        midBubble: '넹ㅎ',
        botBubble: '오늘도 짜잔,,',
        charA: 'assets/images/four_cut_doodles/doodle_cheer.png',
        charB: 'assets/images/four_cut_doodles/doodle_cheer.png',
        charC: 'assets/images/four_cut_doodles/doodle_cheer.png',
      ),
      FourCutFrameDesign.yaalmot => const _DoodleMemeSpec(
        topBubble: '여름 더운데\n가을에 하면 안 돼?',
        midBubble: '못하는데 왜 계속\n팬이야,,?',
        botBubble: '그냥 사랑,,',
        charA: 'assets/images/four_cut_doodles/doodle_cry.png',
        charB: 'assets/images/four_cut_doodles/doodle_cry.png',
        charC: 'assets/images/four_cut_doodles/doodle_tired.png',
      ),
      FourCutFrameDesign.seungyo => const _DoodleMemeSpec(
        topBubble: '내가 오면 이상하게\n9회말에 이김,,',
        midBubble: '공식 직관 승요,,',
        botBubble: '직관 오면 이김,,',
        charA: 'assets/images/four_cut_doodles/doodle_cheer.png',
        charB: 'assets/images/four_cut_doodles/doodle_batter.png',
        charC: 'assets/images/four_cut_doodles/doodle_cheer.png',
      ),
      FourCutFrameDesign.mukbang => const _DoodleMemeSpec(
        topBubble: '야구 보러 왔나\n먹으러 왔나,,',
        midBubble: '크림새우 먼저\n먹고 볼게요,,',
        botBubble: '먹산이 본체,,',
        charA: 'assets/images/four_cut_doodles/doodle_tired.png',
        charB: 'assets/images/four_cut_doodles/doodle_cheer.png',
        charC: 'assets/images/four_cut_doodles/doodle_tired.png',
      ),
      FourCutFrameDesign.bias => const _DoodleMemeSpec(
        topBubble: '이 선수 때문에\n야구 봐요,,',
        midBubble: '오늘도 입덕 완료,,',
        botBubble: '최애 최고,,',
        charA: 'assets/images/four_cut_doodles/doodle_cheer.png',
        charB: 'assets/images/four_cut_doodles/doodle_cheer.png',
        charC: 'assets/images/four_cut_doodles/doodle_batter.png',
      ),
      FourCutFrameDesign.diehard => const _DoodleMemeSpec(
        topBubble: '져도 응원함,,\n내일 이기면 됨,,',
        midBubble: '탈덕은 없음,,',
        botBubble: '평생 우리팀,,',
        charA: 'assets/images/four_cut_doodles/doodle_cry.png',
        charB: 'assets/images/four_cut_doodles/doodle_batter.png',
        charC: 'assets/images/four_cut_doodles/doodle_cheer.png',
      ),
      _ => const _DoodleMemeSpec(
        topBubble: '삼진 당한건 넌데,,',
        midBubble: '힘든건 난지,,',
        botBubble: '야구 좋아,,',
        charA: 'assets/images/four_cut_doodles/doodle_batter.png',
        charB: 'assets/images/four_cut_doodles/doodle_cry.png',
        charC: 'assets/images/four_cut_doodles/doodle_cheer.png',
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final spec = _specFor(design);
    final isDark = bgColor.computeLuminance() < 0.45;
    final hPad = isStrip ? 7.0 : 7.0;

    return Container(
      width: frameWidth,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: inkColor, width: 1.5),
        boxShadow: isThumbnail
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.16),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
      ),
      padding: EdgeInsets.fromLTRB(hPad, isStrip ? 9 : 10, hPad, isStrip ? 8 : 9),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 좌상단 `inning film` 텍스트 (컨테이너 제거 · 미니멀 이탤릭)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: 1, bottom: 1),
              child: Text(
                'inning film',
                style: TextStyle(
                  fontSize: isStrip ? 10.0 : 11.5,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  letterSpacing: -0.3,
                  color: inkColor,
                  height: 1.0,
                ),
              ),
            ),
          ),
          SizedBox(height: isStrip ? 5 : 6),

          // 사진 영역 + 경계 걸침 두들 캐릭터 & 타원형 코믹 말풍선
          if (isStrip)
            _buildStripContent(spec, isDark)
          else
            _buildGridContent(spec, isDark),

          SizedBox(height: isStrip ? 7 : 8),

          // 공식 하단 워터마크: 좌 `TAKE A inningfilm` / 우 `ilu`
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    'TAKE A ',
                    style: TextStyle(
                      fontSize: isStrip ? 6.2 : 7.0,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.9,
                      color: inkColor.withValues(alpha: 0.88),
                    ),
                  ),
                  Text(
                    'inningfilm',
                    style: TextStyle(
                      fontSize: isStrip ? 8.0 : 9.2,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                      letterSpacing: -0.2,
                      color: inkColor,
                    ),
                  ),
                ],
              ),
              Text(
                'ilu',
                style: TextStyle(
                  fontSize: isStrip ? 8.6 : 9.8,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  letterSpacing: -0.2,
                  color: inkColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGridContent(_DoodleMemeSpec spec, bool isDark) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // 컷 외곽 잉크 테두리 (직각)
        Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: inkColor.withValues(alpha: 0.85),
              width: 1.2,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: cuts,
        ),

        // 상단 우측 작은 야구공 느낌 말풍선 (상단 경계 걸침)
        Positioned(
          top: -10,
          right: 4,
          child: IgnorePointer(
            child: _ovalBubble(spec.topBubble, fontSize: 7.0),
          ),
        ),

        // 중앙 가로 경계선 좌측: 말풍선
        Positioned.fill(
          child: IgnorePointer(
            child: Align(
              alignment: const Alignment(-0.92, 0.02),
              child: _ovalBubble(spec.midBubble, fontSize: 7.0),
            ),
          ),
        ),

        // 중앙 가로 경계선 우측: 컬러 치비 캐릭터
        Positioned.fill(
          child: IgnorePointer(
            child: Align(
              alignment: const Alignment(0.95, 0.04),
              child: _doodleChar(spec.charA, size: isThumbnail ? 28 : 48, isDark: isDark),
            ),
          ),
        ),

        // 하단 좌측: 컬러 치비 캐릭터 (하단 경계 걸침)
        Positioned(
          bottom: -10,
          left: -2,
          child: IgnorePointer(
            child: _doodleChar(spec.charB, size: isThumbnail ? 24 : 42, isDark: isDark),
          ),
        ),

        // 하단 우측: 마무리 말풍선 (하단 경계 걸침)
        Positioned(
          bottom: -8,
          right: 2,
          child: IgnorePointer(
            child: _ovalBubble(spec.botBubble, fontSize: 6.9),
          ),
        ),
      ],
    );
  }

  Widget _buildStripContent(_DoodleMemeSpec spec, bool isDark) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: inkColor.withValues(alpha: 0.85),
              width: 1.2,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: cuts,
        ),

        // 1컷 상단 경계 말풍선
        Positioned(
          top: -9,
          right: 4,
          child: IgnorePointer(
            child: _ovalBubble(spec.topBubble, fontSize: 6.0),
          ),
        ),

        // 1-2컷 사이 우측 경계 캐릭터
        Positioned.fill(
          child: IgnorePointer(
            child: Align(
              alignment: const Alignment(0.98, -0.50),
              child: _doodleChar(spec.charA, size: isThumbnail ? 22 : 36, isDark: isDark),
            ),
          ),
        ),

        // 2-3컷 사이 좌측 경계 캐릭터 + 말풍선
        Positioned.fill(
          child: IgnorePointer(
            child: Align(
              alignment: const Alignment(-0.98, 0.02),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _doodleChar(spec.charB, size: isThumbnail ? 20 : 32, isDark: isDark),
                  _ovalBubble(spec.midBubble, fontSize: 5.8),
                ],
              ),
            ),
          ),
        ),

        // 하단 좌측 캐릭터 + 우측 말풍선
        Positioned(
          bottom: -10,
          left: -4,
          child: IgnorePointer(
            child: _doodleChar(spec.charC, size: isThumbnail ? 22 : 36, isDark: isDark),
          ),
        ),
        Positioned(
          bottom: -8,
          right: 2,
          child: IgnorePointer(
            child: _ovalBubble(spec.botBubble, fontSize: 5.9),
          ),
        ),
      ],
    );
  }

  Widget _ovalBubble(String text, {required double fontSize}) {
    return Container(
      constraints: BoxConstraints(maxWidth: isStrip ? 112 : 138),
      padding: EdgeInsets.symmetric(
        horizontal: isStrip ? 7 : 9,
        vertical: isStrip ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: inkColor, width: 1.15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          color: inkColor,
          height: 1.22,
          letterSpacing: -0.2,
        ),
      ),
    );
  }

  Widget _doodleChar(
    String assetPath, {
    required double size,
    required bool isDark,
  }) {
    final img = Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );
    if (!isDark) return img;
    // 어두운 인화지에서는 컬러 반전 없이 얇은 화이트 스티커 테두리로 또렷하게 유지
    return Stack(
      alignment: Alignment.center,
      children: [
        Transform.translate(
          offset: const Offset(0.9, 0),
          child: ColorFiltered(
            colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
            child: img,
          ),
        ),
        Transform.translate(
          offset: const Offset(-0.9, 0),
          child: ColorFiltered(
            colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
            child: img,
          ),
        ),
        Transform.translate(
          offset: const Offset(0, 0.9),
          child: ColorFiltered(
            colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
            child: img,
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -0.9),
          child: ColorFiltered(
            colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
            child: img,
          ),
        ),
        img,
      ],
    );
  }
}

class _DoodleMemeSpec {
  final String topBubble;
  final String midBubble;
  final String botBubble;
  final String charA;
  final String charB;
  final String charC;

  const _DoodleMemeSpec({
    required this.topBubble,
    required this.midBubble,
    required this.botBubble,
    required this.charA,
    required this.charB,
    required this.charC,
  });
}
