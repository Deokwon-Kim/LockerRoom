import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Vector-illustrated, emoji-free, gradient-free special & seasonal frames
/// matching the approved `inning_film_editorial_batch2_ui.html` designs.
class InningFilmVectorFrame extends StatelessWidget {
  final String designKey;
  final double frameWidth;
  final Widget cuts;
  final String dateLabel;
  final bool isStrip;
  final bool isThumbnail;

  const InningFilmVectorFrame({
    super.key,
    required this.designKey,
    required this.frameWidth,
    required this.cuts,
    required this.dateLabel,
    required this.isStrip,
    required this.isThumbnail,
  });

  static const Set<String> supportedKeys = {
    'rainyDay',
    'rainyMoodPhoto',
    'foodieSnack',
    'coquetteRibbon',
    'cherryPicnic',
    'starryFireworks',
    'spookyHalloween',
    'biasBirthday',
    'extraInnings',
    'allStar',
    'luckyCharm',
    'y2kHologram',
    'sweetValentine',
    'bestieTwin',
    'newYearCamp',
    'springCherry',
    'summerWater',
    'autumnPostseason',
    'winter',
    'christmas',
    'christmasSanta',
    'christmasSantaRed',
    'christmasSleigh',
    'springCherryPhoto',
    'summerOceanPhoto',
    'summerWavePhoto',
    'autumnMaplePhoto',
    'winterForestPhoto',
    'winterSparklePhoto',
    'holidayGoldTreePhoto',
    'halloweenNightPhoto',
    'fireworksNightPhoto',
  };

  @override
  Widget build(BuildContext context) {
    final shadow = isThumbnail
        ? null
        : [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ];

    final wmSize = isStrip ? 10.5 : 12.0;

    Widget wm(Color color) => Text(
      'inning film',
      style: TextStyle(
        fontSize: wmSize,
        fontWeight: FontWeight.w800,
        fontStyle: FontStyle.italic,
        letterSpacing: -0.25,
        color: color,
      ),
    );

    Widget wrapArt({
      required Color bg,
      Color? borderColor,
      double borderWidth = 1.0,
      required CustomPainter painter,
      required EdgeInsets padding,
      required Widget child,
    }) {
      return Container(
        width: frameWidth,
        decoration: BoxDecoration(
          color: bg,
          border: borderColor != null
              ? Border.all(color: borderColor, width: borderWidth)
              : null,
          boxShadow: shadow,
        ),
        clipBehavior: Clip.hardEdge,
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(child: CustomPaint(painter: painter)),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      );
    }

    switch (designKey) {
      case 'rainyDay':
        return _buildPhotoHolidayFrame(
          assetPath: 'assets/images/season_rainy_cancel.jpg',
          kicker: 'RAIN DELAY · CANCELED',
          title: 'Rainy Ballpark',
          dateLine: '우천취소도 추억이 되는 날',
          cuts: cuts,
          isStrip: isStrip,
          frameWidth: frameWidth,
          shadow: shadow,
          wm: wm,
          borderColor: const Color(0xFFD8E4EE),
          accentColor: const Color(0xFFC5D7E6),
          scrimColor: const Color(0xFF0E1620),
          scrimAlpha: 0.34,
          alignment: Alignment.center,
        );

      case 'rainyMoodPhoto':
        return _buildPhotoHolidayFrame(
          assetPath: 'assets/images/season_rainy_mood.jpg',
          kicker: 'RAINY MOOD',
          title: 'Rainy Day',
          dateLine: 'SOFT RAIN · INNING FILM',
          cuts: cuts,
          isStrip: isStrip,
          frameWidth: frameWidth,
          shadow: shadow,
          wm: wm,
          borderColor: const Color(0xFFE0ECE6),
          accentColor: const Color(0xFFCDE0D6),
          scrimColor: const Color(0xFF0C1814),
          scrimAlpha: 0.28,
          alignment: Alignment.center,
        );

      case 'foodieSnack':
        const ink = Color(0xFF4A2E1B);
        return Container(
          width: frameWidth,
          decoration: BoxDecoration(
            color: const Color(0xFFFCF6EA),
            border: Border.all(color: const Color(0xFFE6D7C3)),
            boxShadow: shadow,
          ),
          clipBehavior: Clip.hardEdge,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 16,
                child: Row(
                  children: List.generate(
                    10,
                    (i) => Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: i.isEven
                              ? const Color(0xFFC84B31)
                              : const Color(0xFFFFFDF8),
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  isStrip ? 10 : 12,
                  10,
                  isStrip ? 10 : 12,
                  14,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'BALLPARK SNACK BAR',
                              style: TextStyle(
                                fontSize: 6.5,
                                letterSpacing: 1.6,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFC84B31),
                              ),
                            ),
                            Text(
                              "Today's Menu",
                              style: GoogleFonts.playfairDisplay(
                                fontSize: isStrip ? 13 : 15.5,
                                fontWeight: FontWeight.w700,
                                color: ink,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(
                          width: 26,
                          height: 28,
                          child: CustomPaint(painter: _BeerMugPainter()),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    cuts,
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.only(top: 8),
                      decoration: const BoxDecoration(
                        border: Border(
                          top: BorderSide(color: Color(0xFFCBB39B)),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: CustomPaint(
                                  painter: _ChickenDrumPainter(),
                                ),
                              ),
                              SizedBox(width: 6),
                              SizedBox(
                                width: 18,
                                height: 20,
                                child: CustomPaint(painter: _FriesPainter()),
                              ),
                              SizedBox(width: 6),
                              Text(
                                '크림새우 · 치맥',
                                style: TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF8C583A),
                                ),
                              ),
                            ],
                          ),
                          wm(ink),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

      case 'coquetteRibbon':
        const ink = Color(0xFF6E3446);
        return wrapArt(
          bg: const Color(0xFFFCEEF2),
          borderColor: const Color(0xFFF0D2DA),
          painter: const _LaceTrimPainter(),
          padding: EdgeInsets.fromLTRB(
            isStrip ? 10 : 12,
            18,
            isStrip ? 10 : 12,
            14,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(
                child: SizedBox(
                  width: 72,
                  height: 30,
                  child: CustomPaint(painter: _RibbonBowPainter()),
                ),
              ),
              const SizedBox(height: 6),
              cuts,
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  wm(ink),
                  Text(
                    'balletcore',
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 10.5,
                      fontStyle: FontStyle.italic,
                      color: const Color(0xFFA6586D),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

      case 'cherryPicnic':
        const ink = Color(0xFF75252E);
        return Container(
          width: frameWidth,
          decoration: BoxDecoration(
            color: const Color(0xFFFCF8F2),
            border: Border.all(color: const Color(0xFFE6D8D0)),
            boxShadow: shadow,
          ),
          clipBehavior: Clip.hardEdge,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(
                height: 14,
                child: CustomPaint(painter: _GinghamBandPainter()),
              ),
              Padding(
                padding: EdgeInsets.all(isStrip ? 10 : 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Picnic Inning',
                          style: GoogleFonts.playfairDisplay(
                            fontSize: isStrip ? 13 : 15,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                        const SizedBox(
                          width: 28,
                          height: 26,
                          child: CustomPaint(painter: _TwinCherryPainter()),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    cuts,
                    const SizedBox(height: 9),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        wm(ink),
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CustomPaint(painter: _DaisyPainter()),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(
                height: 14,
                child: CustomPaint(painter: _GinghamBandPainter()),
              ),
            ],
          ),
        );

      case 'starryFireworks':
        const gold = Color(0xFFF6D57A);
        return wrapArt(
          bg: const Color(0xFF0C1224),
          painter: const _FireworksArtPainter(),
          padding: EdgeInsets.fromLTRB(
            isStrip ? 10 : 12,
            isStrip ? 18 : 22,
            isStrip ? 10 : 12,
            isStrip ? 18 : 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'SUMMER NIGHT',
                style: TextStyle(
                  fontSize: 6.5,
                  letterSpacing: 2.0,
                  fontWeight: FontWeight.w700,
                  color: gold,
                ),
              ),
              Text(
                'NIGHT INNING',
                style: GoogleFonts.playfairDisplay(
                  fontSize: isStrip ? 13 : 15.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                  color: const Color(0xFFF5E6C4),
                ),
              ),
              const SizedBox(height: 12),
              cuts,
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  wm(Colors.white),
                  Text(
                    'FIREWORKS',
                    style: GoogleFonts.courierPrime(
                      fontSize: 7.5,
                      letterSpacing: 1.0,
                      color: gold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

      case 'spookyHalloween':
        const orange = Color(0xFFF08A3C);
        return wrapArt(
          bg: const Color(0xFF1A1326),
          painter: const _HalloweenArtPainter(),
          padding: EdgeInsets.fromLTRB(
            isStrip ? 10 : 12,
            14,
            isStrip ? 10 : 12,
            18,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'HALLOWEEN',
                    style: GoogleFonts.playfairDisplay(
                      fontSize: isStrip ? 12.5 : 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.3,
                      color: orange,
                    ),
                  ),
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CustomPaint(painter: _CrescentMoonPainter()),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              cuts,
              const SizedBox(height: 12),
              Row(
                children: [
                  wm(const Color(0xFFF8FAFC)),
                  const SizedBox(width: 8),
                  Text(
                    'OCT 31',
                    style: GoogleFonts.courierPrime(
                      fontSize: 7.5,
                      color: orange,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

      case 'biasBirthday':
        const ink = Color(0xFF613940);
        return wrapArt(
          bg: const Color(0xFFFEF6ED),
          borderColor: const Color(0xFFEDDCD4),
          painter: const _GarlandPainter(),
          padding: EdgeInsets.fromLTRB(
            isStrip ? 10 : 12,
            isStrip ? 28 : 34,
            isStrip ? 10 : 12,
            14,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'HAPPY BIRTHDAY',
                        style: TextStyle(
                          fontSize: 6.5,
                          letterSpacing: 1.8,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFA67B81),
                        ),
                      ),
                      Text(
                        'Special Day',
                        style: GoogleFonts.playfairDisplay(
                          fontSize: isStrip ? 13 : 15.5,
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(
                    width: 26,
                    height: 26,
                    child: CustomPaint(painter: _CakePainter()),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              cuts,
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  wm(ink),
                  const Text(
                    'BIRTHDAY',
                    style: TextStyle(
                      fontSize: 7.5,
                      letterSpacing: 1.0,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFA67B81),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

      case 'extraInnings':
        return Container(
          width: frameWidth,
          decoration: BoxDecoration(
            color: const Color(0xFF111722),
            boxShadow: shadow,
          ),
          padding: EdgeInsets.all(isStrip ? 9 : 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'EXTRA INNINGS',
                    style: GoogleFonts.courierPrime(
                      fontSize: isStrip ? 9 : 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                      color: const Color(0xFFF8FAFC),
                    ),
                  ),
                  Text(
                    'LIVE 12TH',
                    style: GoogleFonts.courierPrime(
                      fontSize: 7.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFFF59E0B),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              _buildScoreboard12(),
              const SizedBox(height: 8),
              cuts,
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  wm(Colors.white),
                  Text(
                    'BALL · STRIKE · OUT',
                    style: GoogleFonts.courierPrime(
                      fontSize: 6.5,
                      color: const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

      case 'allStar':
        return wrapArt(
          bg: const Color(0xFF141836),
          painter: const _AllStarArtPainter(),
          padding: EdgeInsets.all(isStrip ? 10 : 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'KBO FESTIVAL',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 6.5,
                  letterSpacing: 2.4,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFFDE047),
                ),
              ),
              Text(
                'ALL-STAR',
                textAlign: TextAlign.center,
                style: GoogleFonts.playfairDisplay(
                  fontSize: isStrip ? 14 : 17.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.6,
                  color: const Color(0xFFF0F2FF),
                ),
              ),
              const SizedBox(height: 10),
              cuts,
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  wm(Colors.white),
                  Text(
                    '2026 GAME',
                    style: GoogleFonts.courierPrime(
                      fontSize: 7.5,
                      color: const Color(0xFF93C5FD),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

      case 'luckyCharm':
        const ink = Color(0xFF194A36);
        return Container(
          width: frameWidth,
          decoration: BoxDecoration(
            color: const Color(0xFFE4F2EB),
            border: Border.all(color: const Color(0xFFC6DFD2)),
            boxShadow: shadow,
          ),
          padding: EdgeInsets.all(isStrip ? 9 : 11),
          child: Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFF2D6A4F), width: 1.4),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'VICTORY TALISMAN',
                          style: TextStyle(
                            fontSize: 6.5,
                            letterSpacing: 1.6,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF2D6A4F),
                          ),
                        ),
                        Text(
                          'LUCKY CHARM',
                          style: GoogleFonts.playfairDisplay(
                            fontSize: isStrip ? 12 : 14.5,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(
                      width: 28,
                      height: 28,
                      child: CustomPaint(painter: _CloverPainter()),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                cuts,
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    wm(ink),
                    const Text(
                      '승요 기운 가득',
                      style: TextStyle(
                        fontSize: 7.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: ink,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );

      case 'y2kHologram':
        const ink = Color(0xFF1C2433);
        return Container(
          width: frameWidth,
          decoration: BoxDecoration(
            color: const Color(0xFFE9EDF4),
            border: Border.all(color: const Color(0xFF94A3B8), width: 1.8),
            boxShadow: shadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: ink,
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'inning_film.exe',
                      style: GoogleFonts.courierPrime(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          color: const Color(0xFFFDE047),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          width: 7,
                          height: 7,
                          color: const Color(0xFF93C5FD),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          width: 7,
                          height: 7,
                          color: const Color(0xFFF472B6),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.all(isStrip ? 10 : 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    cuts,
                    const SizedBox(height: 9),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        wm(ink),
                        const SizedBox(
                          width: 28,
                          height: 16,
                          child: CustomPaint(painter: _Y2kOrbitStarPainter()),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

      case 'sweetValentine':
        const cream = Color(0xFFFCE8EC);
        return Container(
          width: frameWidth,
          decoration: BoxDecoration(
            color: const Color(0xFF5B1B2B),
            boxShadow: shadow,
          ),
          padding: EdgeInsets.all(isStrip ? 9 : 11),
          child: Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              border: Border.all(color: cream.withValues(alpha: 0.45)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Sweet Inning',
                      style: GoogleFonts.playfairDisplay(
                        fontSize: isStrip ? 12.5 : 15,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w700,
                        color: cream,
                      ),
                    ),
                    const SizedBox(
                      width: 26,
                      height: 20,
                      child: CustomPaint(painter: _DoubleHeartPainter()),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                cuts,
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    wm(cream),
                    Text(
                      'FEB 14',
                      style: TextStyle(
                        fontSize: 7.5,
                        letterSpacing: 1.4,
                        color: cream.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );

      case 'bestieTwin':
        const ink = Color(0xFF3D2E59);
        return Container(
          width: frameWidth,
          decoration: BoxDecoration(
            color: const Color(0xFFF1ECFA),
            border: Border.all(color: const Color(0xFFDED5EC)),
            boxShadow: shadow,
          ),
          padding: EdgeInsets.all(isStrip ? 9 : 11),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFA794C9), width: 1.2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'BESTIE TWINS',
                      style: GoogleFonts.playfairDisplay(
                        fontSize: isStrip ? 11.5 : 13.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: ink,
                      ),
                    ),
                    const SizedBox(
                      width: 22,
                      height: 16,
                      child: CustomPaint(painter: _TwinRingsPainter()),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                cuts,
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    wm(ink),
                    const Text(
                      'WITH MY MATE',
                      style: TextStyle(
                        fontSize: 7,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF6E55A0),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );

      case 'newYearCamp':
        const ink = Color(0xFF593524);
        return wrapArt(
          bg: const Color(0xFFFDF1E7),
          borderColor: const Color(0xFFF0DACB),
          painter: const _SunriseCampPainter(),
          padding: EdgeInsets.fromLTRB(
            isStrip ? 10 : 12,
            14,
            isStrip ? 10 : 12,
            22,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'NEW SEASON',
                style: TextStyle(
                  fontSize: 6.5,
                  letterSpacing: 1.8,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFB56B3D),
                ),
              ),
              Text(
                'SPRING CAMP',
                style: GoogleFonts.playfairDisplay(
                  fontSize: isStrip ? 13 : 15.5,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 12),
              cuts,
              const SizedBox(height: 12),
              Row(
                children: [
                  wm(ink),
                  const SizedBox(width: 8),
                  Text(
                    '2027 PLAY BALL',
                    style: GoogleFonts.courierPrime(
                      fontSize: 7,
                      color: const Color(0xFF8F522B),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

      case 'springCherry':
        const ink = Color(0xFF542C36);
        return wrapArt(
          bg: const Color(0xFFFCF3F5),
          borderColor: const Color(0xFFF0D6DC),
          painter: const _BotanicalSakuraPainter(),
          padding: EdgeInsets.fromLTRB(
            isStrip ? 10 : 12,
            14,
            isStrip ? 10 : 12,
            24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'SPRING OPENING',
                style: TextStyle(
                  fontSize: 6.5,
                  letterSpacing: 2.0,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFB56B7A),
                ),
              ),
              Text(
                'Spring Inning',
                style: GoogleFonts.playfairDisplay(
                  fontSize: isStrip ? 13.5 : 16,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 12),
              cuts,
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  wm(ink),
                  Text(
                    'MAR · APR',
                    style: GoogleFonts.courierPrime(
                      fontSize: 7,
                      color: const Color(0xFFA06270),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

      case 'summerWater':
        return wrapArt(
          bg: const Color(0xFFE8F4FC),
          borderColor: const Color(0xFFC6DFEF),
          painter: const _SummerOceanPainter(),
          padding: EdgeInsets.fromLTRB(
            isStrip ? 10 : 12,
            14,
            isStrip ? 10 : 12,
            28,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'SUMMER WATER FESTIVAL',
                style: TextStyle(
                  fontSize: 6.5,
                  letterSpacing: 1.8,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF2B76A8),
                ),
              ),
              Text(
                'Summer Inning',
                style: GoogleFonts.playfairDisplay(
                  fontSize: isStrip ? 13.5 : 16,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF123C59),
                ),
              ),
              const SizedBox(height: 10),
              cuts,
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  wm(Colors.white),
                  Text(
                    'JUL · AUG',
                    style: GoogleFonts.courierPrime(
                      fontSize: 7,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

      case 'autumnPostseason':
        const ink = Color(0xFF4F281A);
        return wrapArt(
          bg: const Color(0xFFFAF0E4),
          borderColor: const Color(0xFFE8D2BB),
          painter: const _BotanicalMaplePainter(),
          padding: EdgeInsets.fromLTRB(
            isStrip ? 10 : 12,
            14,
            isStrip ? 10 : 12,
            24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'POSTSEASON',
                style: TextStyle(
                  fontSize: 6.5,
                  letterSpacing: 2.0,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFB84B2A),
                ),
              ),
              Text(
                'Autumn Classic',
                style: GoogleFonts.playfairDisplay(
                  fontSize: isStrip ? 13.5 : 16,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 12),
              cuts,
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  wm(ink),
                  Text(
                    'OCT · NOV',
                    style: GoogleFonts.courierPrime(
                      fontSize: 7,
                      color: const Color(0xFF8A4528),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

      case 'christmas':
        const gold = Color(0xFFF2DFB6);
        return Container(
          width: frameWidth,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: const Color(0xFF0A1424),
            border: Border.all(color: const Color(0xFF1A263A), width: 1),
            boxShadow: shadow,
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/images/christmas_night_backdrop.jpg',
                  fit: BoxFit.cover,
                  alignment: Alignment.centerRight,
                ),
              ),
              Positioned.fill(
                child: ColoredBox(
                  color: const Color(0xFF070E1A).withValues(alpha: 0.22),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  isStrip ? 10 : 14,
                  isStrip ? 12 : 16,
                  isStrip ? 10 : 14,
                  isStrip ? 14 : 18,
                ),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
                  decoration: BoxDecoration(
                    border: Border.all(color: gold.withValues(alpha: 0.50)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'WINTER HOLIDAY',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 6.5,
                          letterSpacing: 2.2,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFEBD08E),
                        ),
                      ),
                      Text(
                        'Merry Christmas',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.playfairDisplay(
                          fontSize: isStrip ? 14 : 18.5,
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.w700,
                          color: gold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      cuts,
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              wm(Colors.white),
                              const SizedBox(height: 2),
                              Text(
                                'DEC 25 · ${DateTime.now().year}',
                                style: TextStyle(
                                  fontSize: 7.5,
                                  letterSpacing: 1.3,
                                  color: gold.withValues(alpha: 0.80),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );

      case 'christmasSanta':
        return _buildPhotoHolidayFrame(
          assetPath: 'assets/images/christmas_santa_backdrop.jpg',
          kicker: 'SPECIAL EDITION',
          title: "Santa's Night",
          dateLine: 'DEC 25 · ${DateTime.now().year}',
          cuts: cuts,
          isStrip: isStrip,
          frameWidth: frameWidth,
          shadow: shadow,
          wm: wm,
        );

      case 'christmasSantaRed':
        return _buildPhotoHolidayFrame(
          assetPath: 'assets/images/christmas_santa_red_backdrop.jpg',
          kicker: 'HOLIDAY EDITION',
          title: 'Merry Santa',
          dateLine: 'DEC 25 · ${DateTime.now().year}',
          cuts: cuts,
          isStrip: isStrip,
          frameWidth: frameWidth,
          shadow: shadow,
          wm: wm,
        );

      case 'halloweenNightPhoto':
        return _buildPhotoHolidayFrame(
          assetPath: 'assets/images/season_halloween_night.jpg',
          kicker: 'HALLOWEEN NIGHT',
          title: 'Happy Halloween',
          dateLine: 'OCT 31 · ${DateTime.now().year}',
          cuts: cuts,
          isStrip: isStrip,
          frameWidth: frameWidth,
          shadow: shadow,
          wm: wm,
        );

      case 'fireworksNightPhoto':
        return _buildPhotoHolidayFrame(
          assetPath: 'assets/images/season_fireworks_night.jpg',
          kicker: 'FIREWORKS NIGHT',
          title: 'Starry Fireworks',
          dateLine: 'NIGHT GAME · ${DateTime.now().year}',
          cuts: cuts,
          isStrip: isStrip,
          frameWidth: frameWidth,
          shadow: shadow,
          wm: wm,
        );

      case 'christmasSleigh':
        return _buildPhotoHolidayFrame(
          assetPath: 'assets/images/christmas_sleigh_backdrop.jpg',
          kicker: 'WINTER HOLIDAY',
          title: 'Santa Sleigh',
          dateLine: 'DEC 25 · ${DateTime.now().year}',
          cuts: cuts,
          isStrip: isStrip,
          frameWidth: frameWidth,
          shadow: shadow,
          wm: wm,
        );

      case 'springCherryPhoto':
        return _buildPhotoHolidayFrame(
          assetPath: 'assets/images/season_spring_cherry.jpg',
          kicker: 'SPRING OPENING',
          title: 'Spring Opening',
          dateLine: 'MAR · MAY',
          cuts: cuts,
          isStrip: isStrip,
          frameWidth: frameWidth,
          shadow: shadow,
          wm: wm,
          borderColor: const Color(0xFFFFF0F4),
          accentColor: const Color(0xFFFDE7EE),
          scrimColor: const Color(0xFF1A0E12),
          scrimAlpha: 0.28,
          alignment: Alignment.center,
        );

      case 'summerOceanPhoto':
        return _buildPhotoHolidayFrame(
          assetPath: 'assets/images/season_summer_ocean.jpg',
          kicker: 'SUMMER BALLPARK',
          title: 'Summer Ocean',
          dateLine: 'JUN · AUG',
          cuts: cuts,
          isStrip: isStrip,
          frameWidth: frameWidth,
          shadow: shadow,
          wm: wm,
          borderColor: const Color(0xFFE1F4F8),
          accentColor: const Color(0xFFCBEAF0),
          scrimColor: const Color(0xFF0A1C24),
          scrimAlpha: 0.28,
          alignment: Alignment.center,
        );

      case 'summerWavePhoto':
        return _buildPhotoHolidayFrame(
          assetPath: 'assets/images/season_summer_wave.jpg',
          kicker: 'SUMMER WAVE',
          title: 'Blue Inning',
          dateLine: 'JUN · AUG',
          cuts: cuts,
          isStrip: isStrip,
          frameWidth: frameWidth,
          shadow: shadow,
          wm: wm,
          borderColor: const Color(0xFFE0F5FF),
          accentColor: const Color(0xFFD8F4FF),
          scrimColor: const Color(0xFF08202E),
          scrimAlpha: 0.24,
          alignment: Alignment.center,
        );

      case 'autumnMaplePhoto':
        return _buildPhotoHolidayFrame(
          assetPath: 'assets/images/season_autumn_maple.jpg',
          kicker: 'AUTUMN BASEBALL',
          title: 'Autumn Classic',
          dateLine: 'SEP · NOV',
          cuts: cuts,
          isStrip: isStrip,
          frameWidth: frameWidth,
          shadow: shadow,
          wm: wm,
          borderColor: const Color(0xFFF8E0C2),
          accentColor: const Color(0xFFF3C995),
          scrimColor: const Color(0xFF180E0A),
          scrimAlpha: 0.30,
          alignment: Alignment.center,
        );

      case 'winterForestPhoto':
        return _buildPhotoHolidayFrame(
          assetPath: 'assets/images/season_winter_forest.jpg',
          kicker: 'WINTER STOVE',
          title: 'Winter Inning',
          dateLine: 'DEC · FEB',
          cuts: cuts,
          isStrip: isStrip,
          frameWidth: frameWidth,
          shadow: shadow,
          wm: wm,
          borderColor: const Color(0xFFEBF3FA),
          accentColor: const Color(0xFFDCE8F4),
          scrimColor: const Color(0xFF0F1822),
          scrimAlpha: 0.28,
          alignment: Alignment.center,
        );

      case 'winterSparklePhoto':
        return _buildPhotoHolidayFrame(
          assetPath: 'assets/images/season_winter_sparkle.jpg',
          kicker: 'SNOW SPARKLE',
          title: 'Snowy Diary',
          dateLine: 'DEC · FEB',
          cuts: cuts,
          isStrip: isStrip,
          frameWidth: frameWidth,
          shadow: shadow,
          wm: wm,
          borderColor: const Color(0xFFFFF4E2),
          accentColor: const Color(0xFFF7E2BC),
          scrimColor: const Color(0xFF14100E),
          scrimAlpha: 0.28,
          alignment: Alignment.center,
        );

      case 'holidayGoldTreePhoto':
        return _buildPhotoHolidayFrame(
          assetPath: 'assets/images/season_holiday_gold_tree.jpg',
          kicker: 'WINTER HOLIDAY',
          title: 'Merry Christmas',
          dateLine: 'DEC 25',
          cuts: cuts,
          isStrip: isStrip,
          frameWidth: frameWidth,
          shadow: shadow,
          wm: wm,
          borderColor: const Color(0xFFF5E0B4),
          accentColor: const Color(0xFFF0D39A),
          scrimColor: const Color(0xFF16100C),
          scrimAlpha: 0.26,
          alignment: Alignment.center,
        );

      default:
        // winter
        const ink = Color(0xFF1D3557);
        return wrapArt(
          bg: const Color(0xFFEAF2F9),
          borderColor: const Color(0xFFC9D9E8),
          painter: const _WinterSnowflakePainter(),
          padding: EdgeInsets.fromLTRB(
            isStrip ? 10 : 12,
            14,
            isStrip ? 10 : 12,
            26,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'WINTER STOVE LEAGUE',
                style: TextStyle(
                  fontSize: 6.5,
                  letterSpacing: 1.8,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF48749E),
                ),
              ),
              Text(
                'Winter Inning',
                style: GoogleFonts.playfairDisplay(
                  fontSize: isStrip ? 13.5 : 16,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 12),
              cuts,
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  wm(ink),
                  Text(
                    'DEC · FEB',
                    style: GoogleFonts.courierPrime(
                      fontSize: 7,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF48749E),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
    }
  }

  Widget _buildPhotoHolidayFrame({
    required String assetPath,
    required String kicker,
    required String title,
    required String dateLine,
    required Widget cuts,
    required bool isStrip,
    required double frameWidth,
    required List<BoxShadow>? shadow,
    required Widget Function(Color) wm,
    Color borderColor = const Color(0xFFF2DFB6),
    Color accentColor = const Color(0xFFEBD08E),
    Color scrimColor = const Color(0xFF070E1A),
    double scrimAlpha = 0.22,
    Alignment alignment = Alignment.centerRight,
  }) {
    return Container(
      width: frameWidth,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF0A1424),
        border: Border.all(color: const Color(0xFF1A263A), width: 1),
        boxShadow: shadow,
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              assetPath,
              fit: BoxFit.cover,
              alignment: alignment,
            ),
          ),
          Positioned.fill(
            child: ColoredBox(
              color: scrimColor.withValues(alpha: scrimAlpha),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              isStrip ? 10 : 14,
              isStrip ? 12 : 16,
              isStrip ? 10 : 14,
              isStrip ? 14 : 18,
            ),
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
              decoration: BoxDecoration(
                border: Border.all(color: borderColor.withValues(alpha: 0.58)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    kicker,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 6.5,
                      letterSpacing: 2.2,
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                    ),
                  ),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.playfairDisplay(
                      fontSize: isStrip ? 14 : 18.5,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  cuts,
                  const SizedBox(height: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      wm(Colors.white),
                      const SizedBox(height: 2),
                      Text(
                        dateLine,
                        style: TextStyle(
                          fontSize: 7.5,
                          letterSpacing: 1.3,
                          color: accentColor.withValues(alpha: 0.85),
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
    );
  }

  Widget _buildScoreboard12() {
    const header = [
      'I',
      '1',
      '2',
      '3',
      '4',
      '5',
      '6',
      '7',
      '8',
      '9',
      '10',
      '11',
      '12',
    ];
    const away = [
      'A',
      '0',
      '1',
      '0',
      '0',
      '2',
      '0',
      '0',
      '1',
      '0',
      '0',
      '0',
      '1',
    ];
    const home = [
      'H',
      '1',
      '0',
      '0',
      '2',
      '0',
      '0',
      '1',
      '0',
      '0',
      '0',
      '0',
      '1',
    ];

    Widget rowOf(List<String> cells, {bool isHeader = false}) {
      return Row(
        children: List.generate(cells.length, (i) {
          final isExtra = i >= 10;
          final isLabel = isHeader || i == 0;
          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(
                horizontal: 0.7,
                vertical: 0.7,
              ),
              padding: const EdgeInsets.symmetric(vertical: 2),
              decoration: BoxDecoration(
                color: isExtra
                    ? const Color(0xFF271E12)
                    : (isLabel
                          ? const Color(0xFF0F172A)
                          : const Color(0xFF1E293B)),
                border: Border.all(
                  color: isExtra
                      ? const Color(0xFF92400E)
                      : const Color(0xFF334155),
                  width: 0.6,
                ),
              ),
              child: Text(
                cells[i],
                textAlign: TextAlign.center,
                style: GoogleFonts.courierPrime(
                  fontSize: 5.8,
                  fontWeight: FontWeight.w700,
                  color: isLabel
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFFFCD34D),
                ),
              ),
            ),
          );
        }),
      );
    }

    return Column(
      children: [rowOf(header, isHeader: true), rowOf(away), rowOf(home)],
    );
  }
}

class _RainyArtPainter extends CustomPainter {
  const _RainyArtPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 264;
    final sy = size.height / 380;
    final rain = Paint()
      ..color = const Color(0xFF7BA4C4).withValues(alpha: 0.55)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    const streaks = [
      [28.0, 30.0, 18.0, 56.0],
      [68.0, 16.0, 58.0, 42.0],
      [118.0, 24.0, 108.0, 52.0],
      [176.0, 18.0, 166.0, 46.0],
      [230.0, 28.0, 220.0, 56.0],
      [12.0, 120.0, 4.0, 146.0],
      [256.0, 140.0, 248.0, 166.0],
      [14.0, 260.0, 4.0, 290.0],
      [256.0, 250.0, 246.0, 280.0],
      [92.0, 332.0, 84.0, 354.0],
      [144.0, 338.0, 136.0, 360.0],
    ];
    for (final s in streaks) {
      canvas.drawLine(
        Offset(s[0] * sx, s[1] * sy),
        Offset(s[2] * sx, s[3] * sy),
        rain,
      );
    }
    final cloud = Paint()..color = Colors.white.withValues(alpha: 0.9);
    for (final c in const [
      [24.0, 8.0, 22.0],
      [52.0, 14.0, 18.0],
      [76.0, 8.0, 15.0],
      [206.0, 8.0, 18.0],
      [234.0, 12.0, 22.0],
      [256.0, 6.0, 16.0],
    ]) {
      canvas.drawCircle(Offset(c[0] * sx, c[1] * sy), c[2] * sx, cloud);
    }
    // Umbrella bottom-right
    final ox = size.width - 52;
    final oy = size.height - 46;
    final dome = Path()
      ..moveTo(ox, oy + 16)
      ..cubicTo(ox, oy + 5, ox + 10, oy, ox + 18, oy)
      ..cubicTo(ox + 26, oy, ox + 36, oy + 5, ox + 36, oy + 16)
      ..close();
    canvas.drawPath(dome, Paint()..color = const Color(0xFF6E9FC4));
    final stroke = Paint()
      ..color = const Color(0xFF1E3D59)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(dome, stroke);
    canvas.drawLine(Offset(ox + 18, oy - 2), Offset(ox + 18, oy + 28), stroke);
    final hook = Path()
      ..moveTo(ox + 18, oy + 28)
      ..cubicTo(ox + 18, oy + 32, ox + 12, oy + 32, ox + 12, oy + 28);
    canvas.drawPath(hook, stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BeerMugPainter extends CustomPainter {
  const _BeerMugPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final s = Paint()
      ..color = const Color(0xFF4A2E1B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeJoin = StrokeJoin.round;
    final mug = Rect.fromLTWH(4, 9, 14, 16);
    canvas.drawRect(mug, Paint()..color = const Color(0xFFF6C453));
    canvas.drawRect(mug, s);
    final handle = Path()
      ..moveTo(18, 12)
      ..lineTo(22, 12)
      ..cubicTo(24, 12, 24, 21, 22, 21)
      ..lineTo(18, 21);
    canvas.drawPath(handle, s);
    canvas.drawOval(
      const Rect.fromLTWH(2, 4, 18, 8),
      Paint()..color = Colors.white,
    );
    canvas.drawOval(const Rect.fromLTWH(2, 4, 18, 8), s);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ChickenDrumPainter extends CustomPainter {
  const _ChickenDrumPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final s = Paint()
      ..color = const Color(0xFF4A2E1B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    canvas.drawLine(const Offset(4, 16), const Offset(10, 10), s);
    canvas.drawCircle(
      const Offset(12, 7),
      5.5,
      Paint()..color = const Color(0xFFD9824C),
    );
    canvas.drawCircle(const Offset(12, 7), 5.5, s);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FriesPainter extends CustomPainter {
  const _FriesPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final f = Paint()..color = const Color(0xFFF6C453);
    canvas.drawRect(const Rect.fromLTWH(5, 3, 2.2, 6), f);
    canvas.drawRect(const Rect.fromLTWH(8, 1.5, 2.2, 7.5), f);
    canvas.drawRect(const Rect.fromLTWH(11, 3.5, 2.2, 5.5), f);
    final cup = Path()
      ..moveTo(3, 9)
      ..lineTo(15, 9)
      ..lineTo(13, 18)
      ..lineTo(5, 18)
      ..close();
    canvas.drawPath(cup, Paint()..color = const Color(0xFFC84B31));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LaceTrimPainter extends CustomPainter {
  const _LaceTrimPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(0, 12);
    const step = 22.0;
    for (double x = 0; x < size.width; x += step) {
      path.quadraticBezierTo(x + step / 2, 22, x + step, 12);
    }
    path
      ..lineTo(size.width, 0)
      ..lineTo(0, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = Colors.white);
    final pearl = Paint()..color = const Color(0xFFE5A9B8);
    for (final y in [0.28, 0.45, 0.62]) {
      canvas.drawCircle(Offset(8, size.height * y), 2.2, pearl);
      canvas.drawCircle(Offset(size.width - 8, size.height * y), 2.2, pearl);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RibbonBowPainter extends CustomPainter {
  const _RibbonBowPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    const cy = 14.0;
    final fill = Paint()..color = const Color(0xFFF2B8C6);
    final stroke = Paint()
      ..color = const Color(0xFFA6586D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    final left = Path()
      ..moveTo(cx, cy)
      ..cubicTo(cx - 12, cy - 14, cx - 32, cy - 12, cx - 30, cy + 2)
      ..cubicTo(cx - 28, cy + 12, cx - 12, cy + 9, cx, cy)
      ..close();
    final right = Path()
      ..moveTo(cx, cy)
      ..cubicTo(cx + 12, cy - 14, cx + 32, cy - 12, cx + 30, cy + 2)
      ..cubicTo(cx + 28, cy + 12, cx + 12, cy + 9, cx, cy)
      ..close();
    canvas.drawPath(left, fill);
    canvas.drawPath(left, stroke);
    canvas.drawPath(right, fill);
    canvas.drawPath(right, stroke);
    final tailL = Path()
      ..moveTo(cx - 3, cy + 2)
      ..lineTo(cx - 15, cy + 15)
      ..lineTo(cx - 7, cy + 12)
      ..lineTo(cx - 2, cy + 6);
    final tailR = Path()
      ..moveTo(cx + 3, cy + 2)
      ..lineTo(cx + 15, cy + 15)
      ..lineTo(cx + 7, cy + 12)
      ..lineTo(cx + 2, cy + 6);
    canvas.drawPath(tailL, fill);
    canvas.drawPath(tailL, stroke);
    canvas.drawPath(tailR, fill);
    canvas.drawPath(tailR, stroke);
    canvas.drawCircle(Offset(cx, cy), 4.2, fill);
    canvas.drawCircle(Offset(cx, cy), 4.2, stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GinghamBandPainter extends CustomPainter {
  const _GinghamBandPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0xFFC83E4D).withValues(alpha: 0.30);
    const cell = 12.0;
    for (double y = 0; y < size.height; y += cell) {
      for (double x = 0; x < size.width; x += cell) {
        if (((x ~/ cell) + (y ~/ cell)).isEven) {
          canvas.drawRect(Rect.fromLTWH(x, y, cell, cell), p);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TwinCherryPainter extends CustomPainter {
  const _TwinCherryPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final stem = Paint()
      ..color = const Color(0xFF3F7A4D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawLine(const Offset(14, 4), const Offset(8, 17), stem);
    canvas.drawLine(const Offset(14, 4), const Offset(20, 18), stem);
    final leaf = Path()
      ..moveTo(14, 4)
      ..cubicTo(18, 1, 22, 2, 23, 6)
      ..cubicTo(19, 7, 16, 6, 14, 4);
    canvas.drawPath(leaf, Paint()..color = const Color(0xFF5D9C6A));
    canvas.drawCircle(
      const Offset(8, 19),
      5.0,
      Paint()..color = const Color(0xFFC83E4D),
    );
    canvas.drawCircle(
      const Offset(20, 20),
      5.0,
      Paint()..color = const Color(0xFFD94F5E),
    );
    canvas.drawCircle(
      const Offset(6.5, 17.5),
      1.1,
      Paint()..color = Colors.white.withValues(alpha: 0.7),
    );
    canvas.drawCircle(
      const Offset(18.5, 18.5),
      1.1,
      Paint()..color = Colors.white.withValues(alpha: 0.7),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DaisyPainter extends CustomPainter {
  const _DaisyPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final petal = Paint()..color = Colors.white;
    final stroke = Paint()
      ..color = const Color(0xFFE2C7B8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6;
    for (final o in const [
      Offset(10, 5),
      Offset(10, 15),
      Offset(5, 10),
      Offset(15, 10),
    ]) {
      canvas.drawCircle(o, 2.8, petal);
      canvas.drawCircle(o, 2.8, stroke);
    }
    canvas.drawCircle(
      const Offset(10, 10),
      2.5,
      Paint()..color = const Color(0xFFF2C14E),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FireworksArtPainter extends CustomPainter {
  const _FireworksArtPainter();
  void _drawBurst(
    Canvas canvas,
    Offset center,
    double radius,
    int rays,
    Color mainColor,
    Color tipColor,
  ) {
    canvas.drawCircle(center, 2.8, Paint()..color = tipColor);
    final ring = Paint()
      ..color = mainColor.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;
    canvas.drawCircle(center, radius * 0.24, ring);
    final line = Paint()
      ..color = mainColor
      ..strokeWidth = 1.25
      ..strokeCap = StrokeCap.round;
    final tip = Paint()..color = tipColor;
    for (int i = 0; i < rays; i++) {
      final a = (math.pi * 2 / rays) * i;
      final dx = math.cos(a);
      final dy = math.sin(a);
      canvas.drawLine(
        Offset(center.dx + dx * radius * 0.28, center.dy + dy * radius * 0.28),
        Offset(center.dx + dx * radius * 0.90, center.dy + dy * radius * 0.90),
        line,
      );
      canvas.drawCircle(
        Offset(center.dx + dx * radius, center.dy + dy * radius),
        1.45,
        tip,
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    _drawBurst(
      canvas,
      Offset(size.width - 42, 36),
      32,
      12,
      const Color(0xFFF6D57A),
      const Color(0xFFFFF6D6),
    );
    _drawBurst(
      canvas,
      Offset(36, size.height - 34),
      23,
      9,
      const Color(0xFFF4A7B9),
      const Color(0xFFFFE6EC),
    );
    _drawBurst(
      canvas,
      Offset(size.width - 34, size.height - 30),
      15,
      8,
      const Color(0xFF93C5FD),
      const Color(0xFFE0F2FE),
    );
    final star = Paint()..color = Colors.white.withValues(alpha: 0.8);
    for (final o in [
      const Offset(38, 18),
      Offset(size.width * 0.55, 22),
      Offset(size.width - 14, size.height * 0.3),
      Offset(16, size.height * 0.68),
    ]) {
      canvas.drawCircle(o, 1.3, star);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HalloweenArtPainter extends CustomPainter {
  const _HalloweenArtPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final web = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(w, 0), Offset(w - 78, 0), web);
    canvas.drawLine(Offset(w, 0), Offset(w - 64, 52), web);
    canvas.drawLine(Offset(w, 0), Offset(w - 30, 74), web);
    canvas.drawLine(Offset(w, 0), Offset(w, 82), web);
    final arc1 = Path()
      ..moveTo(w - 28, 0)
      ..quadraticBezierTo(w - 22, 20, w, 26);
    final arc2 = Path()
      ..moveTo(w - 56, 0)
      ..quadraticBezierTo(w - 46, 42, w, 54);
    canvas.drawPath(arc1, web);
    canvas.drawPath(arc2, web);
    // Pumpkin bottom-right
    final px = w - 34;
    final py = size.height - 26;
    canvas.drawRect(
      Rect.fromLTWH(px - 2, py - 15, 4, 6),
      Paint()..color = const Color(0xFF5D8C5A),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(px, py), width: 28, height: 22),
      Paint()..color = const Color(0xFFE07A38),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(px, py), width: 14, height: 22),
      Paint()..color = const Color(0xFFC96426),
    );
    final face = Paint()..color = const Color(0xFF1A1326);
    canvas.drawCircle(Offset(px - 5, py - 2), 2.1, face);
    canvas.drawCircle(Offset(px + 5, py - 2), 2.1, face);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CrescentMoonPainter extends CustomPainter {
  const _CrescentMoonPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final full = Path()
      ..addOval(Rect.fromLTWH(1, 1, size.width - 2, size.height - 2));
    final cut = Path()
      ..addOval(Rect.fromLTWH(5, -2, size.width - 2, size.height - 2));
    final moon = Path.combine(PathOperation.difference, full, cut);
    canvas.drawPath(moon, Paint()..color = const Color(0xFFFDE68A));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GarlandPainter extends CustomPainter {
  const _GarlandPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final rope = Path()
      ..moveTo(0, 8)
      ..quadraticBezierTo(size.width / 2, 30, size.width, 8);
    canvas.drawPath(
      rope,
      Paint()
        ..color = const Color(0xFFC89B96)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    const colors = [
      Color(0xFFF4C7C3),
      Color(0xFFFCE1A6),
      Color(0xFFCDE5D9),
      Color(0xFFF4C7C3),
      Color(0xFFFCE1A6),
      Color(0xFFD9D2F0),
    ];
    for (int i = 0; i < 6; i++) {
      final t = (i + 0.5) / 6;
      final x = size.width * t;
      final y = 8 + 4 * t * (1 - t) * 22;
      final flag = Path()
        ..moveTo(x - 10, y - 1)
        ..lineTo(x + 10, y - 1)
        ..lineTo(x, y + 15)
        ..close();
      canvas.drawPath(flag, Paint()..color = colors[i]);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CakePainter extends CustomPainter {
  const _CakePainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      const Rect.fromLTWH(12, 4, 2, 6),
      Paint()..color = const Color(0xFFE89A94),
    );
    canvas.drawCircle(
      const Offset(13, 2.5),
      2,
      Paint()..color = const Color(0xFFF5B041),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(4, 11, 18, 12),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFF7D6D0),
    );
    canvas.drawLine(
      const Offset(4, 15),
      const Offset(22, 15),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 2.4,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _AllStarArtPainter extends CustomPainter {
  const _AllStarArtPainter();
  void _drawStar(Canvas canvas, Offset c, double r, Color color) {
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + r * 0.25, c.dy - r * 0.25)
      ..lineTo(c.dx + r, c.dy)
      ..lineTo(c.dx + r * 0.25, c.dy + r * 0.25)
      ..lineTo(c.dx, c.dy + r)
      ..lineTo(c.dx - r * 0.25, c.dy + r * 0.25)
      ..lineTo(c.dx - r, c.dy)
      ..lineTo(c.dx - r * 0.25, c.dy - r * 0.25)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final beam = Paint()
      ..color = const Color(0xFF2A3163).withValues(alpha: 0.55);
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(70, 0)
        ..lineTo(size.width / 2, size.height * 0.42)
        ..close(),
      beam,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width, 0)
        ..lineTo(size.width - 70, 0)
        ..lineTo(size.width / 2, size.height * 0.42)
        ..close(),
      beam,
    );
    _drawStar(canvas, const Offset(22, 36), 9, const Color(0xFFFDE047));
    _drawStar(
      canvas,
      Offset(size.width - 22, size.height - 26),
      8,
      const Color(0xFF93C5FD),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CloverPainter extends CustomPainter {
  const _CloverPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final center = Offset(size.width * 0.48, size.height * 0.43);

    // 자연스럽게 휘어진 줄기 (잎 아래쪽 레이어)
    final stemPath = Path()
      ..moveTo(center.dx, center.dy + s * 0.04)
      ..quadraticBezierTo(
        center.dx + s * 0.03,
        size.height * 0.72,
        center.dx + s * 0.24,
        size.height * 0.93,
      );
    canvas.drawPath(
      stemPath,
      Paint()
        ..color = const Color(0xFF1E563B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.072
        ..strokeCap = StrokeCap.round,
    );

    // 4장의 하트형 클로버 잎 (솔리드 컬러 · 얇은 딥그린 보더 · 잎맥 디테일)
    final angles = <double>[
      -math.pi / 4,
      math.pi / 4,
      3 * math.pi / 4,
      -3 * math.pi / 4,
    ];
    final leafFills = <Color>[
      const Color(0xFF49B07F),
      const Color(0xFF3E9E71),
      const Color(0xFF56BD8C),
      const Color(0xFF44A677),
    ];
    final borderPaint = Paint()
      ..color = const Color(0xFF194A36)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.04
      ..strokeJoin = StrokeJoin.round;
    final veinPaint = Paint()
      ..color = const Color(0xFF236647).withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.032
      ..strokeCap = StrokeCap.round;

    final leafH = s * 0.36;
    final leafW = s * 0.30;

    Path buildHeartLeaf() {
      return Path()
        ..moveTo(0, -s * 0.02)
        ..cubicTo(
          -leafW * 0.95,
          -leafH * 0.28,
          -leafW * 1.02,
          -leafH * 0.98,
          -leafW * 0.30,
          -leafH * 0.98,
        )
        ..quadraticBezierTo(0, -leafH * 0.98, 0, -leafH * 0.72)
        ..quadraticBezierTo(0, -leafH * 0.98, leafW * 0.30, -leafH * 0.98)
        ..cubicTo(
          leafW * 1.02,
          -leafH * 0.98,
          leafW * 0.95,
          -leafH * 0.28,
          0,
          -s * 0.02,
        )
        ..close();
    }

    final leafPath = buildHeartLeaf();
    for (int i = 0; i < 4; i++) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angles[i]);

      // 은은한 솔리드 하이라이트/음영 차이
      canvas.drawPath(leafPath, Paint()..color = leafFills[i]);
      canvas.drawPath(leafPath, borderPaint);
      // 중앙 잎맥
      canvas.drawLine(
        Offset(0, -s * 0.06),
        Offset(0, -leafH * 0.62),
        veinPaint,
      );
      canvas.restore();
    }

    // 네 잎이 모이는 중앙 매듭 점
    canvas.drawCircle(
      center,
      s * 0.052,
      Paint()..color = const Color(0xFF194A36),
    );
    canvas.drawCircle(
      center.translate(-s * 0.01, -s * 0.01),
      s * 0.02,
      Paint()..color = const Color(0xFFA7DFC2),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Y2kOrbitStarPainter extends CustomPainter {
  const _Y2kOrbitStarPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-0.2);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 24, height: 8),
      Paint()
        ..color = const Color(0xFF1E2433)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.restore();
    final star = Path()
      ..moveTo(c.dx, c.dy - 7)
      ..lineTo(c.dx + 2, c.dy - 2)
      ..lineTo(c.dx + 7, c.dy)
      ..lineTo(c.dx + 2, c.dy + 2)
      ..lineTo(c.dx, c.dy + 7)
      ..lineTo(c.dx - 2, c.dy + 2)
      ..lineTo(c.dx - 7, c.dy)
      ..lineTo(c.dx - 2, c.dy - 2)
      ..close();
    canvas.drawPath(star, Paint()..color = const Color(0xFF1E2433));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DoubleHeartPainter extends CustomPainter {
  const _DoubleHeartPainter();
  void _heart(Canvas canvas, Offset c, double s, Color color) {
    final p = Path()
      ..moveTo(c.dx, c.dy + s)
      ..cubicTo(
        c.dx - s * 1.6,
        c.dy - s * 0.2,
        c.dx - s * 0.8,
        c.dy - s * 1.2,
        c.dx,
        c.dy - s * 0.4,
      )
      ..cubicTo(
        c.dx + s * 0.8,
        c.dy - s * 1.2,
        c.dx + s * 1.6,
        c.dy - s * 0.2,
        c.dx,
        c.dy + s,
      )
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  void paint(Canvas canvas, Size size) {
    _heart(canvas, const Offset(9, 10), 6.5, const Color(0xFFE89AAE));
    _heart(canvas, const Offset(19, 9), 4.5, const Color(0xFFFCE8EC));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TwinRingsPainter extends CustomPainter {
  const _TwinRingsPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final s = Paint()
      ..color = const Color(0xFF6E55A0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawCircle(const Offset(8, 8), 5.5, s);
    canvas.drawCircle(const Offset(14, 8), 5.5, s);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SunriseCampPainter extends CustomPainter {
  const _SunriseCampPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final sunC = Offset(size.width - 36, 40);
    final rays = Paint()
      ..color = const Color(0xFFE39762)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (final a in [-math.pi / 2, -3 * math.pi / 4, -math.pi / 4, -math.pi]) {
      canvas.drawLine(
        Offset(sunC.dx + math.cos(a) * 16, sunC.dy + math.sin(a) * 16),
        Offset(sunC.dx + math.cos(a) * 23, sunC.dy + math.sin(a) * 23),
        rays,
      );
    }
    canvas.drawArc(
      Rect.fromCircle(center: sunC, radius: 12),
      math.pi,
      math.pi,
      true,
      Paint()..color = const Color(0xFFF2B880),
    );
    final hills = Path()
      ..moveTo(0, size.height - 16)
      ..quadraticBezierTo(
        size.width * 0.28,
        size.height - 44,
        size.width * 0.52,
        size.height - 22,
      )
      ..quadraticBezierTo(
        size.width * 0.78,
        size.height - 38,
        size.width,
        size.height - 18,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(hills, Paint()..color = const Color(0xFFEED2BC));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BotanicalSakuraPainter extends CustomPainter {
  const _BotanicalSakuraPainter();

  void _drawBlossom(Canvas canvas, Offset c, double s, double rot) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(rot);
    final stroke = Paint()
      ..color = const Color(0xFFD48EA2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;
    for (int i = 0; i < 5; i++) {
      canvas.save();
      canvas.rotate((math.pi * 2 / 5) * i);
      final petal = Path()
        ..moveTo(0, -1.5 * s)
        ..cubicTo(-3 * s, -7 * s, -6.5 * s, -12 * s, -2.5 * s, -15 * s)
        ..cubicTo(-0.8 * s, -15.8 * s, 0, -13.2 * s, 0, -13.2 * s)
        ..cubicTo(0, -13.2 * s, 0.8 * s, -15.8 * s, 2.5 * s, -15 * s)
        ..cubicTo(6.5 * s, -12 * s, 3 * s, -7 * s, 0, -1.5 * s)
        ..close();
      canvas.drawPath(
        petal,
        Paint()
          ..color = i.isEven
              ? const Color(0xFFF6C8D6)
              : const Color(0xFFF9DAE4),
      );
      canvas.drawPath(petal, stroke);
      canvas.restore();
    }
    canvas.drawCircle(
      Offset.zero,
      2.0 * s,
      Paint()..color = const Color(0xFFD4748E),
    );
    final stamen = Paint()
      ..color = const Color(0xFFB85670)
      ..strokeWidth = 0.55;
    final anther = Paint()..color = const Color(0xFFE8C27A);
    for (int i = 0; i < 5; i++) {
      final a = (math.pi * 2 / 5) * i - math.pi / 2;
      final tip = Offset(math.cos(a) * 4.4 * s, math.sin(a) * 4.4 * s);
      canvas.drawLine(Offset.zero, tip, stamen);
      canvas.drawCircle(tip, 0.85 * s, anther);
    }
    canvas.restore();
  }

  void _drawPetal(Canvas canvas, Offset c, double s, double rot) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(rot);
    final p = Path()
      ..moveTo(0, 0)
      ..cubicTo(-2.8 * s, -3.5 * s, -3.6 * s, -8.5 * s, -1 * s, -10 * s)
      ..cubicTo(0, -10.4 * s, 0, -8.2 * s, 0, -8.2 * s)
      ..cubicTo(0, -8.2 * s, 0, -10.4 * s, 1 * s, -10 * s)
      ..cubicTo(3.6 * s, -8.5 * s, 2.8 * s, -3.5 * s, 0, 0)
      ..close();
    canvas.drawPath(p, Paint()..color = const Color(0xFFF3BFD0));
    canvas.drawPath(
      p,
      Paint()
        ..color = const Color(0xFFD48EA2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.45,
    );
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final branch = Paint()
      ..color = const Color(0xFF6E4A4E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    final mainB = Path()
      ..moveTo(w + 6, 6)
      ..cubicTo(w - 28, 16, w - 58, 28, w - 92, 44)
      ..cubicTo(w - 114, 54, w - 130, 60, w - 148, 62);
    canvas.drawPath(mainB, branch);
    final twig = Paint()
      ..color = const Color(0xFF6E4A4E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w - 50, 26), Offset(w - 76, 54), twig);
    canvas.drawLine(Offset(w - 94, 44), Offset(w - 124, 24), twig);

    _drawBlossom(canvas, Offset(w - 26, 20), 1.1, 0.2);
    _drawBlossom(canvas, Offset(w - 64, 36), 0.9, -0.3);
    _drawBlossom(canvas, Offset(w - 102, 44), 0.72, 0.45);
    _drawBlossom(canvas, Offset(w - 124, 24), 0.58, -0.5);

    _drawPetal(canvas, Offset(24, h - 22), 1.0, -0.6);
    _drawPetal(canvas, Offset(62, h - 32), 0.76, 0.5);
    _drawPetal(canvas, Offset(w - 68, h - 22), 0.92, -0.4);
    _drawPetal(canvas, Offset(w - 26, h - 28), 1.05, 0.7);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SummerOceanPainter extends CustomPainter {
  const _SummerOceanPainter();

  void _drop(Canvas canvas, Offset c, double s, double rot, Color fill) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(rot);
    final p = Path()
      ..moveTo(0, -8 * s)
      ..cubicTo(-4 * s, -2 * s, -6 * s, 2 * s, -6 * s, 5 * s)
      ..arcToPoint(Offset(6 * s, 5 * s), radius: Radius.circular(6 * s))
      ..cubicTo(6 * s, 2 * s, 4 * s, -2 * s, 0, -8 * s)
      ..close();
    canvas.drawPath(p, Paint()..color = fill);
    canvas.drawLine(
      Offset(-2.2 * s, 4 * s),
      Offset(-1 * s, 0.2 * s),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.8)
        ..strokeWidth = 1.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    _drop(canvas, Offset(w - 36, 24), 1.2, 0, const Color(0xFF5BA4D6));
    _drop(canvas, Offset(w - 18, 42), 0.85, 0.24, const Color(0xFF89C4EB));
    _drop(canvas, Offset(w - 54, 16), 0.55, -0.3, const Color(0xFF3B8AC4));

    Path wavePath(double y, double amp) {
      final p = Path()..moveTo(0, y);
      final seg = w / 3;
      for (int i = 0; i < 3; i++) {
        final x0 = i * seg;
        p.quadraticBezierTo(x0 + seg * 0.25, y - amp, x0 + seg * 0.5, y);
        p.quadraticBezierTo(x0 + seg * 0.75, y + amp, x0 + seg, y);
      }
      return p;
    }

    final w1 = wavePath(h - 52, 10)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(w1, Paint()..color = const Color(0xFFB5DCF4));
    canvas.drawPath(
      wavePath(h - 52, 10),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    final w2 = wavePath(h - 34, 9)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(w2, Paint()..color = const Color(0xFF7FBEE6));
    canvas.drawPath(
      wavePath(h - 34, 9),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    final w3 = wavePath(h - 18, 7)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(w3, Paint()..color = const Color(0xFF4A9AD0));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BotanicalMaplePainter extends CustomPainter {
  const _BotanicalMaplePainter();

  /// 참조 설탕단풍(Sugar Maple) 실루엣을 반영한 5열편 단풍잎 벡터
  Path _maplePath(double s) {
    final p = Path()
      // 오른쪽 하단 기저부(줄기 연결점)에서 시계방향으로 회전
      ..moveTo(0.8 * s, 9.5 * s)
      // 1. 우측 하단 열편 (Basal lobe)
      ..quadraticBezierTo(5.5 * s, 11.2 * s, 9.2 * s, 14.8 * s)
      ..quadraticBezierTo(8.3 * s, 12.2 * s, 9.5 * s, 10.6 * s)
      ..quadraticBezierTo(12.2 * s, 10.4 * s, 14.8 * s, 11.0 * s)
      ..quadraticBezierTo(13.8 * s, 9.6 * s, 14.4 * s, 8.8 * s)
      ..quadraticBezierTo(17.8 * s, 8.2 * s, 21.8 * s, 8.2 * s)
      // 하단-상단 열편 사이 깊은 U자 만입
      ..quadraticBezierTo(15.6 * s, 5.2 * s, 11.6 * s, 3.0 * s)
      // 2. 우측 상단 주 열편 (3개의 톱니)
      ..quadraticBezierTo(15.8 * s, 1.4 * s, 19.6 * s, 1.0 * s)
      ..quadraticBezierTo(18.0 * s, -0.6 * s, 18.8 * s, -2.0 * s)
      ..quadraticBezierTo(20.6 * s, -2.4 * s, 21.2 * s, -2.6 * s)
      ..quadraticBezierTo(18.8 * s, -4.4 * s, 18.2 * s, -6.2 * s)
      ..quadraticBezierTo(20.8 * s, -9.8 * s, 21.8 * s, -11.8 * s)
      ..quadraticBezierTo(16.6 * s, -9.2 * s, 14.4 * s, -8.8 * s)
      ..quadraticBezierTo(14.0 * s, -10.8 * s, 14.2 * s, -12.6 * s)
      ..quadraticBezierTo(11.6 * s, -9.2 * s, 9.2 * s, -8.2 * s)
      // 우측 상단-중앙 열편 사이 U자 만입
      ..cubicTo(6.6 * s, -6.2 * s, 4.4 * s, -6.8 * s, 4.6 * s, -9.4 * s)
      // 3. 중앙 주 열편 (좌우 보조 톱니 + 중앙 뾰족한 끝)
      ..quadraticBezierTo(5.6 * s, -13.6 * s, 7.6 * s, -17.4 * s)
      ..quadraticBezierTo(4.6 * s, -16.2 * s, 3.2 * s, -17.4 * s)
      ..quadraticBezierTo(2.4 * s, -21.0 * s, 0.0 * s, -26.0 * s)
      ..quadraticBezierTo(-2.4 * s, -21.0 * s, -3.2 * s, -17.4 * s)
      ..quadraticBezierTo(-4.6 * s, -16.2 * s, -7.6 * s, -17.4 * s)
      ..quadraticBezierTo(-5.6 * s, -13.6 * s, -4.6 * s, -9.4 * s)
      // 좌측 상단-중앙 열편 사이 U자 만입
      ..cubicTo(-4.4 * s, -6.8 * s, -6.6 * s, -6.2 * s, -9.2 * s, -8.2 * s)
      // 4. 좌측 상단 주 열편 (3개의 톱니)
      ..quadraticBezierTo(-11.6 * s, -9.2 * s, -14.2 * s, -12.6 * s)
      ..quadraticBezierTo(-14.0 * s, -10.8 * s, -14.4 * s, -8.8 * s)
      ..quadraticBezierTo(-16.6 * s, -9.2 * s, -21.8 * s, -11.8 * s)
      ..quadraticBezierTo(-20.8 * s, -9.8 * s, -18.2 * s, -6.2 * s)
      ..quadraticBezierTo(-18.8 * s, -4.4 * s, -21.2 * s, -2.6 * s)
      ..quadraticBezierTo(-20.6 * s, -2.4 * s, -18.8 * s, -2.0 * s)
      ..quadraticBezierTo(-18.0 * s, -0.6 * s, -19.6 * s, 1.0 * s)
      ..quadraticBezierTo(-15.8 * s, 1.4 * s, -11.6 * s, 3.0 * s)
      // 좌측 하단-상단 열편 사이 깊은 U자 만입
      ..quadraticBezierTo(-15.6 * s, 5.2 * s, -21.8 * s, 8.2 * s)
      // 5. 좌측 하단 열편 (Basal lobe)
      ..quadraticBezierTo(-17.8 * s, 8.2 * s, -14.4 * s, 8.8 * s)
      ..quadraticBezierTo(-13.8 * s, 9.6 * s, -14.8 * s, 11.0 * s)
      ..quadraticBezierTo(-12.2 * s, 10.4 * s, -9.5 * s, 10.6 * s)
      ..quadraticBezierTo(-8.3 * s, 12.2 * s, -9.2 * s, 14.8 * s)
      ..quadraticBezierTo(-5.5 * s, 11.2 * s, -0.8 * s, 9.5 * s)
      ..close();
    return p;
  }

  void _drawMaple(Canvas canvas, Offset c, double s, double rot, Color fill) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(rot);

    // 아래쪽으로 곧게 뻗고 끝이 미세하게 두꺼워지는 잎자루(stem)
    final stem = Path()
      ..moveTo(-0.55 * s, 9.0 * s)
      ..lineTo(0.55 * s, 9.0 * s)
      ..lineTo(0.95 * s, 22.8 * s)
      ..quadraticBezierTo(0.0, 23.8 * s, -0.95 * s, 22.8 * s)
      ..close();
    canvas.drawPath(stem, Paint()..color = const Color(0xFF6B3A20));

    final leaf = _maplePath(s);
    canvas.drawPath(leaf, Paint()..color = fill);
    canvas.drawPath(
      leaf,
      Paint()
        ..color = const Color(0xFF5A2614).withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.75 * s
        ..strokeJoin = StrokeJoin.round,
    );

    // 중심점에서 방사형으로 뻗는 5개 주맥 + 좌우 측맥
    final mainVein = Paint()
      ..color = const Color(0xFF5A2614).withValues(alpha: 0.52)
      ..strokeWidth = 0.72 * s
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final subVein = Paint()
      ..color = const Color(0xFF5A2614).withValues(alpha: 0.34)
      ..strokeWidth = 0.45 * s
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final origin = Offset(0, 9.2 * s);
    // 주맥 5줄
    canvas.drawLine(origin, Offset(0, -24.2 * s), mainVein);
    canvas.drawLine(origin, Offset(-20.2 * s, -10.8 * s), mainVein);
    canvas.drawLine(origin, Offset(20.2 * s, -10.8 * s), mainVein);
    canvas.drawLine(origin, Offset(-20.2 * s, 7.8 * s), mainVein);
    canvas.drawLine(origin, Offset(20.2 * s, 7.8 * s), mainVein);

    // 중앙 열편 측맥
    canvas.drawLine(Offset(0, -1.5 * s), Offset(-4.0 * s, -8.0 * s), subVein);
    canvas.drawLine(Offset(0, -1.5 * s), Offset(4.0 * s, -8.0 * s), subVein);
    canvas.drawLine(Offset(0, -9.5 * s), Offset(-6.2 * s, -15.8 * s), subVein);
    canvas.drawLine(Offset(0, -9.5 * s), Offset(6.2 * s, -15.8 * s), subVein);

    // 좌/우 상단 열편 측맥
    canvas.drawLine(
      Offset(-9.5 * s, -0.4 * s),
      Offset(-13.6 * s, -10.8 * s),
      subVein,
    );
    canvas.drawLine(
      Offset(9.5 * s, -0.4 * s),
      Offset(13.6 * s, -10.8 * s),
      subVein,
    );
    canvas.drawLine(
      Offset(-11.2 * s, -1.8 * s),
      Offset(-18.6 * s, -2.5 * s),
      subVein,
    );
    canvas.drawLine(
      Offset(11.2 * s, -1.8 * s),
      Offset(18.6 * s, -2.5 * s),
      subVein,
    );

    // 좌/우 하단 열편 보조맥
    canvas.drawLine(
      Offset(-6.5 * s, 8.8 * s),
      Offset(-9.0 * s, 13.4 * s),
      subVein,
    );
    canvas.drawLine(
      Offset(6.5 * s, 8.8 * s),
      Offset(9.0 * s, 13.4 * s),
      subVein,
    );
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    _drawMaple(canvas, Offset(w - 30, 32), 1.0, -0.4, const Color(0xFFB33F22));
    _drawMaple(canvas, Offset(w - 64, 24), 0.72, -0.9, const Color(0xFFD9822B));
    _drawMaple(canvas, Offset(w - 18, 62), 0.62, 0.35, const Color(0xFFC8552E));
    _drawMaple(canvas, Offset(30, h - 28), 0.82, 0.55, const Color(0xFFC8552E));
    _drawMaple(
      canvas,
      Offset(w - 52, h - 24),
      0.74,
      -0.6,
      const Color(0xFFD9822B),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WinterSnowflakePainter extends CustomPainter {
  const _WinterSnowflakePainter();

  void _flake(Canvas canvas, Offset c, double r, double rot, Color color) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(rot);
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 6; i++) {
      canvas.save();
      canvas.rotate((math.pi / 3) * i);
      canvas.drawLine(Offset.zero, Offset(0, -r), p);
      canvas.drawLine(Offset(0, -r * 0.6), Offset(-r * 0.22, -r * 0.8), p);
      canvas.drawLine(Offset(0, -r * 0.6), Offset(r * 0.22, -r * 0.8), p);
      canvas.drawLine(Offset(0, -r * 0.32), Offset(-r * 0.28, -r * 0.5), p);
      canvas.drawLine(Offset(0, -r * 0.32), Offset(r * 0.28, -r * 0.5), p);
      canvas.restore();
    }
    final hex = Path();
    for (int i = 0; i < 6; i++) {
      final a = (math.pi / 3) * i - math.pi / 2;
      final pt = Offset(math.cos(a) * r * 0.2, math.sin(a) * r * 0.2);
      if (i == 0) {
        hex.moveTo(pt.dx, pt.dy);
      } else {
        hex.lineTo(pt.dx, pt.dy);
      }
    }
    hex.close();
    canvas.drawPath(hex, Paint()..color = Colors.white);
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final drift = Path()
      ..moveTo(0, h - 26)
      ..quadraticBezierTo(w * 0.26, h - 46, w * 0.54, h - 28)
      ..quadraticBezierTo(w * 0.8, h - 14, w, h - 36)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      drift,
      Paint()..color = Colors.white.withValues(alpha: 0.92),
    );

    _flake(canvas, Offset(w - 36, 34), 20, 0, const Color(0xFF5E8BB5));
    _flake(canvas, Offset(w - 72, 20), 11, 0.38, const Color(0xFF7FA7CB));
    _flake(canvas, Offset(w - 20, 68), 9, 0.25, const Color(0xFF8FB4D4));
    _flake(canvas, Offset(28, h - 32), 14, 0.2, const Color(0xFF6F98BE));
    _flake(canvas, Offset(w - 44, h - 28), 11, 0.5, const Color(0xFF8FB4D4));

    final dot = Paint()..color = Colors.white.withValues(alpha: 0.95);
    for (final o in [
      Offset(w * 0.56, 30),
      Offset(18, h * 0.32),
      Offset(w - 14, h * 0.48),
      Offset(w * 0.34, h - 26),
    ]) {
      canvas.drawCircle(o, 2.2, dot);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ChristmasTreeArtPainter extends CustomPainter {
  const _ChristmasTreeArtPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft snow dots
    final snow = Paint()
      ..color = const Color(0xFFF8F4EA).withValues(alpha: 0.72);
    for (final o in [
      const Offset(36, 26),
      Offset(w - 38, 34),
      Offset(w * 0.5, 16),
      Offset(22, h * 0.48),
      Offset(w - 20, h * 0.52),
    ]) {
      canvas.drawCircle(o, 1.8, snow);
    }

    // Holly leaves & red berries top-left
    final leaf1 = Path()
      ..moveTo(30, 34)
      ..cubicTo(22, 30, 18, 22, 26, 18)
      ..cubicTo(29, 23, 34, 24, 36, 32)
      ..close();
    final leaf2 = Path()
      ..moveTo(36, 32)
      ..cubicTo(42, 26, 52, 24, 54, 33)
      ..cubicTo(48, 35, 44, 38, 38, 36)
      ..close();
    canvas.drawPath(leaf1, Paint()..color = const Color(0xFF2E6B4F));
    canvas.drawPath(leaf2, Paint()..color = const Color(0xFF3D8262));
    canvas.drawCircle(
      const Offset(33, 33),
      3.3,
      Paint()..color = const Color(0xFFC83E4D),
    );
    canvas.drawCircle(
      const Offset(38, 35),
      2.9,
      Paint()..color = const Color(0xFFD94E5D),
    );
    canvas.drawCircle(
      const Offset(35, 30),
      2.6,
      Paint()..color = const Color(0xFFB22E3D),
    );

    // Hanging red bauble top-right
    final bx = w - 26;
    canvas.drawLine(
      Offset(bx, 0),
      Offset(bx, 18),
      Paint()
        ..color = const Color(0xFFF2DFB6)
        ..strokeWidth = 1.0,
    );
    canvas.drawRect(
      Rect.fromLTWH(bx - 3, 17, 6, 4),
      Paint()..color = const Color(0xFFE2C27A),
    );
    canvas.drawCircle(
      Offset(bx, 29),
      9.0,
      Paint()..color = const Color(0xFFC83E4D),
    );
    canvas.drawCircle(
      Offset(bx, 29),
      9.0,
      Paint()
        ..color = const Color(0xFFF2DFB6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    // 3-tier Christmas tree bottom-right
    final tx = w - 60;
    final ty = h - 72;
    canvas.drawRect(
      Rect.fromLTWH(tx + 20, ty + 48, 10, 14),
      Paint()..color = const Color(0xFF6E4632),
    );
    final treeBorder = Paint()
      ..color = const Color(0xFF10291E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..strokeJoin = StrokeJoin.round;

    final t3 = Path()
      ..moveTo(tx + 25, ty + 24)
      ..lineTo(tx + 4, ty + 50)
      ..quadraticBezierTo(tx + 14, ty + 47, tx + 25, ty + 51)
      ..quadraticBezierTo(tx + 36, ty + 47, tx + 46, ty + 50)
      ..close();
    canvas.drawPath(t3, Paint()..color = const Color(0xFF276348));
    canvas.drawPath(t3, treeBorder);

    final t2 = Path()
      ..moveTo(tx + 25, ty + 13)
      ..lineTo(tx + 8, ty + 34)
      ..quadraticBezierTo(tx + 16, ty + 31, tx + 25, ty + 35)
      ..quadraticBezierTo(tx + 34, ty + 31, tx + 42, ty + 34)
      ..close();
    canvas.drawPath(t2, Paint()..color = const Color(0xFF317A5A));
    canvas.drawPath(t2, treeBorder);

    final t1 = Path()
      ..moveTo(tx + 25, ty + 4)
      ..lineTo(tx + 12, ty + 21)
      ..quadraticBezierTo(tx + 18, ty + 18, tx + 25, ty + 22)
      ..quadraticBezierTo(tx + 32, ty + 18, tx + 38, ty + 21)
      ..close();
    canvas.drawPath(t1, Paint()..color = const Color(0xFF3E8E6A));
    canvas.drawPath(t1, treeBorder);

    // Gold garland & star
    final garland = Paint()
      ..color = const Color(0xFFF2D07A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawPath(
      Path()
        ..moveTo(tx + 16, ty + 24)
        ..quadraticBezierTo(tx + 25, ty + 29, tx + 34, ty + 24),
      garland,
    );
    canvas.drawPath(
      Path()
        ..moveTo(tx + 12, ty + 39)
        ..quadraticBezierTo(tx + 25, ty + 45, tx + 38, ty + 39),
      garland,
    );
    final star = Path();
    for (int i = 0; i < 10; i++) {
      final a = -math.pi / 2 + (math.pi / 5) * i;
      final r = i.isEven ? 7.0 : 3.2;
      final pt = Offset(tx + 25 + math.cos(a) * r, ty + 2 + math.sin(a) * r);
      if (i == 0) {
        star.moveTo(pt.dx, pt.dy);
      } else {
        star.lineTo(pt.dx, pt.dy);
      }
    }
    star.close();
    canvas.drawPath(star, Paint()..color = const Color(0xFFF2D07A));

    // Tiny baubles
    canvas.drawCircle(
      Offset(tx + 19, ty + 29),
      2.1,
      Paint()..color = const Color(0xFFD94E5D),
    );
    canvas.drawCircle(
      Offset(tx + 31, ty + 30),
      1.9,
      Paint()..color = const Color(0xFFFDF3E7),
    );
    canvas.drawCircle(
      Offset(tx + 15, ty + 44),
      2.2,
      Paint()..color = const Color(0xFFF2D07A),
    );
    canvas.drawCircle(
      Offset(tx + 26, ty + 46),
      2.1,
      Paint()..color = const Color(0xFFD94E5D),
    );
    canvas.drawCircle(
      Offset(tx + 35, ty + 43),
      1.9,
      Paint()..color = const Color(0xFFFDF3E7),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ChristmasSantaArtPainter extends CustomPainter {
  const _ChristmasSantaArtPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Snow dots
    final snow = Paint()
      ..color = const Color(0xFFFDF3E7).withValues(alpha: 0.65);
    for (final o in [
      Offset(w * 0.28, 20),
      Offset(w * 0.72, 18),
      Offset(12, h * 0.42),
      Offset(w - 12, h * 0.56),
    ]) {
      canvas.drawCircle(o, 1.8, snow);
    }

    // Santa top-left
    const sx = 16.0;
    const sy = 14.0;
    canvas.drawCircle(
      const Offset(sx + 20, sy + 24),
      11,
      Paint()..color = const Color(0xFFFAD7BE),
    );
    canvas.drawCircle(
      const Offset(sx + 16, sy + 23),
      1.3,
      Paint()..color = const Color(0xFF2A1F1D),
    );
    canvas.drawCircle(
      const Offset(sx + 24, sy + 23),
      1.3,
      Paint()..color = const Color(0xFF2A1F1D),
    );
    final blush = Paint()
      ..color = const Color(0xFFE88B8B).withValues(alpha: 0.7);
    canvas.drawCircle(const Offset(sx + 13.5, sy + 26), 1.9, blush);
    canvas.drawCircle(const Offset(sx + 26.5, sy + 26), 1.9, blush);
    final beard = Path()
      ..moveTo(sx + 9, sy + 26)
      ..quadraticBezierTo(sx + 8, sy + 40, sx + 20, sy + 42)
      ..quadraticBezierTo(sx + 32, sy + 40, sx + 31, sy + 26)
      ..quadraticBezierTo(sx + 25, sy + 30, sx + 20, sy + 27)
      ..quadraticBezierTo(sx + 15, sy + 30, sx + 9, sy + 26)
      ..close();
    canvas.drawPath(beard, Paint()..color = Colors.white);
    canvas.drawCircle(
      const Offset(sx + 20, sy + 25.5),
      2.1,
      Paint()..color = const Color(0xFFD9535E),
    );
    final hat = Path()
      ..moveTo(sx + 8, sy + 18)
      ..cubicTo(sx + 10, sy + 6, sx + 26, sy + 2, sx + 34, sy + 14)
      ..cubicTo(sx + 30, sy + 16, sx + 22, sy + 18, sx + 8, sy + 18)
      ..close();
    canvas.drawPath(hat, Paint()..color = const Color(0xFFC82834));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(sx + 7, sy + 15, 26, 5.5),
        const Radius.circular(3),
      ),
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      const Offset(sx + 35, sy + 14),
      3.3,
      Paint()..color = Colors.white,
    );

    // Rudolph top-right
    final rx = w - 60;
    const ry = 12.0;
    final antler = Paint()
      ..color = const Color(0xFF6E4427)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(rx + 16, ry + 14), Offset(rx + 12, ry + 4), antler);
    canvas.drawLine(Offset(rx + 12, ry + 8), Offset(rx + 8, ry + 7), antler);
    canvas.drawLine(Offset(rx + 30, ry + 14), Offset(rx + 34, ry + 4), antler);
    canvas.drawLine(Offset(rx + 34, ry + 8), Offset(rx + 38, ry + 7), antler);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(rx + 23, ry + 25), width: 24, height: 22),
      Paint()..color = const Color(0xFFB57E56),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(rx + 23, ry + 30), width: 15, height: 11),
      Paint()..color = const Color(0xFFD9B08C),
    );
    canvas.drawCircle(
      Offset(rx + 18.5, ry + 22.5),
      1.5,
      Paint()..color = const Color(0xFF2A1F1D),
    );
    canvas.drawCircle(
      Offset(rx + 27.5, ry + 22.5),
      1.5,
      Paint()..color = const Color(0xFF2A1F1D),
    );
    canvas.drawCircle(
      Offset(rx + 23, ry + 28.5),
      3.0,
      Paint()..color = const Color(0xFFD92938),
    );
    canvas.drawCircle(
      Offset(rx + 22, ry + 27.4),
      0.9,
      Paint()..color = Colors.white.withValues(alpha: 0.8),
    );

    // Knitted Christmas stocking bottom-right
    final stX = w - 58;
    final stY = h - 60;
    final sock = Path()
      ..moveTo(stX + 16, stY + 8)
      ..lineTo(stX + 34, stY + 8)
      ..lineTo(stX + 34, stY + 28)
      ..cubicTo(stX + 34, stY + 38, stX + 22, stY + 44, stX + 12, stY + 44)
      ..cubicTo(stX + 6, stY + 44, stX + 3, stY + 39, stX + 7, stY + 34)
      ..cubicTo(stX + 11, stY + 30, stX + 16, stY + 29, stX + 16, stY + 24)
      ..close();
    canvas.drawPath(sock, Paint()..color = const Color(0xFFC82834));
    canvas.drawPath(
      sock,
      Paint()
        ..color = const Color(0xFFFDF3E7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(stX + 13, stY + 4, 24, 8),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFFDF3E7),
    );

    // Candy cane bottom-left
    canvas.save();
    canvas.translate(22, h - 54);
    canvas.rotate(-0.24);
    final cane = Path()
      ..moveTo(10, 38)
      ..lineTo(10, 12)
      ..arcToPoint(const Offset(22, 12), radius: const Radius.circular(6));
    canvas.drawPath(
      cane,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      const Offset(10, 16),
      const Offset(10, 21),
      Paint()
        ..color = const Color(0xFFC82834)
        ..strokeWidth = 6.5,
    );
    canvas.drawLine(
      const Offset(10, 27),
      const Offset(10, 32),
      Paint()
        ..color = const Color(0xFFC82834)
        ..strokeWidth = 6.5,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
