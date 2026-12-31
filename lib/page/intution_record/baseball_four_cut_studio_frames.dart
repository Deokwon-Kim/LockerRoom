part of 'baseball_four_cut_studio_page.dart';

extension _BaseballFourCutStudioFrames on _BaseballFourCutStudioPageState {
  Widget _buildFourCutFrame(
    TeamModel? team, {
    FourCutLayout? overrideLayout,
    FourCutFrameDesign? overrideDesign,
    TeamModel? overrideOppTeam,
    CustomPhotoPreset? overrideCustomPreset,
    bool isThumbnail = false,
  }) {
    final layout = overrideLayout ?? _layout;
    final design = overrideDesign ?? _design;
    final oppTeam = overrideOppTeam ?? _opponentTeam;
    final File? customBgFile = overrideCustomPreset != null
        ? (overrideCustomPreset.imagePath.isNotEmpty
              ? File(overrideCustomPreset.imagePath)
              : null)
        : _customBgFile;
    final double customBgBlur = overrideCustomPreset?.blur ?? _customBgBlur;
    final double customBgZoom = overrideCustomPreset?.zoom ?? _customBgZoom;
    final CustomPhotoTint customBgTint = overrideCustomPreset != null
        ? CustomPhotoTint.values[overrideCustomPreset.tintIndex.clamp(
            0,
            CustomPhotoTint.values.length - 1,
          )]
        : _customBgTint;
    final double customBgTintOpacity =
        overrideCustomPreset?.tintOpacity ?? _customBgTintOpacity;
    final teamColor = team?.color ?? const Color(0xFF074CA1);
    final oppColor = oppTeam?.color ?? const Color(0xFF9E0E31);
    final profile = resolveTeamMemeProfile(team);
    final oppProfile = resolveTeamMemeProfile(oppTeam);
    final isMemeDesign = design.isMeme;
    final isStadiumDesign = design.isStadium;
    final isSpecialDesign = design.isSpecialTheme;
    final specialSpec = design.specialSpec;
    final isRecentMemeDesign =
        design == FourCutFrameDesign.chatMeme ||
        design == FourCutFrameDesign.againStadium ||
        design == FourCutFrameDesign.openingMeme ||
        design == FourCutFrameDesign.noWalkMeme ||
        design == FourCutFrameDesign.viewerHardMeme ||
        design == FourCutFrameDesign.unfairBaseball;
    final isLightFrame = specialSpec != null
        ? !specialSpec.isDark
        : design == FourCutFrameDesign.customPhoto
        ? (customBgTint == CustomPhotoTint.glass ||
              customBgTint == CustomPhotoTint.cream)
        : !design.supportsBaseTone
        ? true
        : isRecentMemeDesign
        ? (_theme == FourCutTheme.team
              ? teamColor.computeLuminance() > 0.55
              : _theme != FourCutTheme.dark)
        : isMemeDesign
        ? (design == FourCutFrameDesign.diehard
              ? false
              : _theme != FourCutTheme.dark)
        : isStadiumDesign
        ? (design == FourCutFrameDesign.stadiumGlass &&
              _theme != FourCutTheme.dark)
        : isSpecialDesign
        ? (design == FourCutFrameDesign.customJersey
              ? _theme.isLight
              : (design != FourCutFrameDesign.nightLights &&
                    design != FourCutFrameDesign.christmas &&
                    design != FourCutFrameDesign.christmasSanta &&
                    design != FourCutFrameDesign.christmasSantaRed &&
                    design != FourCutFrameDesign.christmasSleigh &&
                    _theme != FourCutTheme.dark))
        : _theme.isLight;
    final fgColor = specialSpec != null
        ? specialSpec.fgColor
        : design == FourCutFrameDesign.christmas
        ? const Color(0xFFF6DFAF)
        : (design == FourCutFrameDesign.christmasSanta ||
                  design == FourCutFrameDesign.christmasSantaRed
              ? const Color(0xFFFFFBEB)
              : (isLightFrame ? const Color(0xFF111827) : Colors.white));
    final isStrip = layout.isNarrowStrip;

    BoxDecoration frameDecoration;
    if (specialSpec != null) {
      final shadowList = isThumbnail
          ? null
          : [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ];
      frameDecoration = BoxDecoration(
        color: specialSpec.bgColors.length == 1
            ? specialSpec.bgColors.first
            : null,
        gradient: specialSpec.bgColors.length > 1
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: specialSpec.bgColors,
              )
            : null,
        borderRadius: BorderRadius.circular(specialSpec.radius),
        border: specialSpec.outerBorderColor != null
            ? Border.all(
                color: specialSpec.outerBorderColor!,
                width: specialSpec.outerBorderWidth,
              )
            : null,
        boxShadow: shadowList,
      );
    } else if (isMemeDesign) {
      final isDarkMode = _theme == FourCutTheme.dark;
      Color resolveMemeBg(Color defaultLight, Color defaultDark) {
        switch (_theme) {
          case FourCutTheme.white:
            return defaultLight;
          case FourCutTheme.dark:
            return defaultDark;
          case FourCutTheme.team:
            return teamColor;
          case FourCutTheme.pastel:
            return profile.softTint;
          case FourCutTheme.cream:
          case FourCutTheme.babyPink:
          case FourCutTheme.softSky:
          case FourCutTheme.butterYellow:
          case FourCutTheme.sageMint:
          case FourCutTheme.softLavender:
            return _theme.fixedColor ?? defaultLight;
        }
      }

      Color resolveMemeBorder(Color defaultLight, Color defaultDark) {
        switch (_theme) {
          case FourCutTheme.team:
            return isLightFrame
                ? Colors.black.withValues(alpha: 0.14)
                : Colors.white.withValues(alpha: 0.24);
          case FourCutTheme.pastel:
            return teamColor.withValues(alpha: 0.28);
          case FourCutTheme.dark:
            return defaultDark;
          case FourCutTheme.white:
          case FourCutTheme.cream:
          case FourCutTheme.babyPink:
          case FourCutTheme.softSky:
          case FourCutTheme.butterYellow:
          case FourCutTheme.sageMint:
          case FourCutTheme.softLavender:
            return defaultLight;
        }
      }
      switch (design) {
        case FourCutFrameDesign.yaalmot:
          frameDecoration = BoxDecoration(
            color: isDarkMode ? const Color(0xFF18181B) : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isDarkMode ? Colors.white : const Color(0xFF111827),
              width: 2.5,
            ),
            boxShadow: isThumbnail
                ? null
                : [
                    BoxShadow(
                      color: isDarkMode
                          ? Colors.white.withValues(alpha: 0.25)
                          : const Color(0xFF111827),
                      blurRadius: 0,
                      offset: const Offset(4, 4),
                    ),
                  ],
          );
          break;
        case FourCutFrameDesign.seungyo:
          frameDecoration = BoxDecoration(
            color: isDarkMode ? const Color(0xFF2B2412) : const Color(0xFFFFFBEA),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5C158), width: 2.0),
            boxShadow: isThumbnail
                ? null
                : [
                    BoxShadow(
                      color: const Color(0xFFB48200).withValues(alpha: 0.14),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
          );
          break;
        case FourCutFrameDesign.mukbang:
          frameDecoration = BoxDecoration(
            color: isDarkMode ? const Color(0xFF2A2118) : const Color(0xFFFDF8F0),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFD3B48E), width: 1.8),
            boxShadow: isThumbnail
                ? null
                : [
                    BoxShadow(
                      color: const Color(0xFF785028).withValues(alpha: 0.12),
                      blurRadius: 18,
                      offset: const Offset(0, 9),
                    ),
                  ],
          );
          break;
        case FourCutFrameDesign.bias:
          frameDecoration = BoxDecoration(
            color: isDarkMode ? const Color(0xFF2D1921) : const Color(0xFFFFF5F7),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFF2B5C7), width: 2.2),
            boxShadow: isThumbnail
                ? null
                : [
                    BoxShadow(
                      color: const Color(0xFFD94862).withValues(alpha: 0.14),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
          );
          break;
        case FourCutFrameDesign.diehard:
          frameDecoration = BoxDecoration(
            color: const Color(0xFF151B28),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: teamColor.withValues(alpha: 0.6),
              width: 1.5,
            ),
            boxShadow: isThumbnail
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.28),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
          );
          break;
        case FourCutFrameDesign.chatMeme:
          frameDecoration = BoxDecoration(
            color: resolveMemeBg(Colors.white, const Color(0xFF111827)),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: resolveMemeBorder(
                const Color(0xFFDCE2EC),
                const Color(0xFF334155),
              ),
              width: 1.5,
            ),
            boxShadow: isThumbnail
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
          );
          break;
        case FourCutFrameDesign.againStadium:
          frameDecoration = BoxDecoration(
            color: resolveMemeBg(
              const Color(0xFFFCFCFA),
              const Color(0xFF1A1E26),
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: resolveMemeBorder(
                const Color(0xFFE2E6EE),
                const Color(0xFF334155),
              ),
              width: 1.5,
            ),
            boxShadow: isThumbnail
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
          );
          break;
        case FourCutFrameDesign.openingMeme:
          frameDecoration = BoxDecoration(
            color: resolveMemeBg(
              const Color(0xFFFDFBF7),
              const Color(0xFF1C1917),
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: resolveMemeBorder(
                const Color(0xFF27272A),
                Colors.white70,
              ),
              width: 1.8,
            ),
            boxShadow: isThumbnail
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
          );
          break;
        case FourCutFrameDesign.noWalkMeme:
          frameDecoration = BoxDecoration(
            color: resolveMemeBg(Colors.white, const Color(0xFF111827)),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: resolveMemeBorder(
                const Color(0xFF94A3B8),
                const Color(0xFF475569),
              ),
              width: 1.8,
            ),
            boxShadow: isThumbnail
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
          );
          break;
        case FourCutFrameDesign.viewerHardMeme:
          frameDecoration = BoxDecoration(
            color: resolveMemeBg(
              const Color(0xFFF3F6FA),
              const Color(0xFF141C29),
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: resolveMemeBorder(
                const Color(0xFFCBD5E1),
                const Color(0xFF334155),
              ),
              width: 1.8,
            ),
            boxShadow: isThumbnail
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
          );
          break;
        case FourCutFrameDesign.unfairBaseball:
          frameDecoration = BoxDecoration(
            color: resolveMemeBg(Colors.white, const Color(0xFF0E0E10)),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: resolveMemeBorder(
                const Color(0xFFD4D4D8),
                const Color(0xFF27272A),
              ),
              width: 1.8,
            ),
            boxShadow: isThumbnail
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: isLightFrame ? 0.12 : 0.3,
                      ),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
          );
          break;
        default:
          frameDecoration = BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          );
      }
    } else if (isStadiumDesign) {
      frameDecoration = BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(8),
        boxShadow: isThumbnail
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.32),
                  blurRadius: 26,
                  offset: const Offset(0, 14),
                ),
              ],
      );
    } else if (isSpecialDesign) {
      final shadowList = isThumbnail
          ? null
          : [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ];
      switch (design) {
        case FourCutFrameDesign.toploader:
          frameDecoration = BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFDF2F8), Color(0xFFEFF6FF), Color(0xFFF5F3FF)],
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: shadowList,
          );
          break;
        case FourCutFrameDesign.washiDiary:
          frameDecoration = BoxDecoration(
            color: const Color(0xFFFFFDF7),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE7E0D3)),
            boxShadow: shadowList,
          );
          break;
        case FourCutFrameDesign.receipt:
          frameDecoration = BoxDecoration(
            color: const Color(0xFFFAF9F6),
            borderRadius: BorderRadius.circular(2),
            border: Border.all(color: const Color(0xFFCBD5E1)),
            boxShadow: shadowList,
          );
          break;
        case FourCutFrameDesign.nightLights:
          frameDecoration = BoxDecoration(
            color: const Color(0xFF0B1120),
            borderRadius: BorderRadius.circular(8),
            boxShadow: shadowList,
          );
          break;
        case FourCutFrameDesign.springCherry:
          frameDecoration = BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFF1F5), Color(0xFFFFE4EC), Color(0xFFFFF9FB)],
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFFBCFE8)),
            boxShadow: shadowList,
          );
          break;
        case FourCutFrameDesign.summerWater:
          frameDecoration = BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFECFEFF), Color(0xFFCFFAFE), Color(0xFFE0F2FE)],
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFA5F3FC)),
            boxShadow: shadowList,
          );
          break;
        case FourCutFrameDesign.autumnPostseason:
          frameDecoration = BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFFBEB), Color(0xFFFEF3C7), Color(0xFFFFEDD5)],
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFFCD34D)),
            boxShadow: shadowList,
          );
          break;
        case FourCutFrameDesign.winter:
          frameDecoration = BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFEAF3FA), Color(0xFFC6DCF0)],
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF93C5FD)),
            boxShadow: shadowList,
          );
          break;
        case FourCutFrameDesign.christmas:
          frameDecoration = BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF164431), Color(0xFF0D291D)],
            ),
            borderRadius: BorderRadius.circular(13),
            boxShadow: shadowList,
          );
          break;
        case FourCutFrameDesign.christmasSanta:
      case FourCutFrameDesign.christmasSantaRed:
      case FourCutFrameDesign.christmasSleigh:
      case FourCutFrameDesign.springCherryPhoto:
      case FourCutFrameDesign.summerOceanPhoto:
      case FourCutFrameDesign.summerWavePhoto:
      case FourCutFrameDesign.autumnMaplePhoto:
      case FourCutFrameDesign.winterForestPhoto:
      case FourCutFrameDesign.winterSparklePhoto:
      case FourCutFrameDesign.holidayGoldTreePhoto:
      case FourCutFrameDesign.halloweenNightPhoto:
      case FourCutFrameDesign.fireworksNightPhoto:
          frameDecoration = BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFB91C1C), Color(0xFF7F1D1D)],
            ),
            borderRadius: BorderRadius.circular(13),
            boxShadow: shadowList,
          );
          break;
        case FourCutFrameDesign.splitRival:
          frameDecoration = BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              stops: const [0.0, 0.5, 0.5, 1.0],
              colors: [
                profile.softTint,
                profile.softTint,
                oppProfile.softTint,
                oppProfile.softTint,
              ],
            ),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: shadowList,
          );
          break;
        case FourCutFrameDesign.loserCare:
          frameDecoration = BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFCBD5E1)),
            boxShadow: shadowList,
          );
          break;
        case FourCutFrameDesign.signaturePosition:
          frameDecoration = BoxDecoration(
            color: profile.softTint,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: teamColor, width: 3.5),
            boxShadow: shadowList,
          );
          break;
        case FourCutFrameDesign.customJersey:
          final Color jBodyCol = _theme == FourCutTheme.white
              ? Colors.white
              : _theme == FourCutTheme.cream
              ? const Color(0xFFF6F1E7)
              : _theme == FourCutTheme.pastel
              ? profile.softTint
              : _theme == FourCutTheme.team
              ? teamColor
              : const Color(0xFF111827);
          frameDecoration = BoxDecoration(
            color: jBodyCol,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(
              color: _theme == FourCutTheme.white
                  ? const Color(0xFFE2E8F0)
                  : Colors.transparent,
            ),
            boxShadow: shadowList,
          );
          break;
        case FourCutFrameDesign.customPhoto:
          frameDecoration = BoxDecoration(
            color: _diyUseCustomBgColor ? _diyBgColor : const Color(0xFF111827),
            borderRadius: BorderRadius.circular(10),
            border: _diyUseCustomBgColor
                ? Border.all(
                    color: _diyBgColor.computeLuminance() < 0.45
                        ? const Color(0xFFF4F4F2)
                        : const Color(0xFF141414),
                    width: 1.5,
                  )
                : null,
            boxShadow: shadowList,
          );
          break;
        default:
          frameDecoration = BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
          );
      }
    } else {
      switch (_theme) {
        case FourCutTheme.team:
          frameDecoration = BoxDecoration(
            color: teamColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: isThumbnail
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.35),
                      blurRadius: 28,
                      offset: const Offset(0, 14),
                    ),
                  ],
          );
          break;
        case FourCutTheme.dark:
          frameDecoration = BoxDecoration(
            color: const Color(0xFF0E0E10),
            borderRadius: BorderRadius.circular(16),
            boxShadow: isThumbnail
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.38),
                      blurRadius: 28,
                      offset: const Offset(0, 14),
                    ),
                  ],
          );
          break;
        case FourCutTheme.white:
          frameDecoration = BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5E7EB)),
            boxShadow: isThumbnail
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
          );
          break;
        case FourCutTheme.pastel:
          frameDecoration = BoxDecoration(
            color: profile.softTint,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: teamColor.withValues(alpha: 0.22)),
            boxShadow: isThumbnail
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
          );
          break;
        case FourCutTheme.cream:
        case FourCutTheme.babyPink:
        case FourCutTheme.softSky:
        case FourCutTheme.butterYellow:
        case FourCutTheme.sageMint:
        case FourCutTheme.softLavender:
          frameDecoration = BoxDecoration(
            color: _theme.fixedColor ?? const Color(0xFFF7F3EB),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
            boxShadow: isThumbnail
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
          );
          break;
      }
    }

    if (design.isSimpleInningFilm) {
      frameDecoration = frameDecoration.copyWith(
        borderRadius: BorderRadius.zero,
      );
    }

    final frameWidth = isStrip
        ? 166.0
        : (layout.isLandscape
              ? 356.0
              : (design == FourCutFrameDesign.customPhoto || design.isMeme
                    ? 268.0
                    : 292.0));
    if (design.isSimpleInningFilm) {
      return _buildSimpleInningFilmFrame(
        design: design,
        layout: layout,
        frameWidth: frameWidth,
        frameDecoration: frameDecoration,
        fgColor: fgColor,
        isLightFrame: isLightFrame,
        isStrip: isStrip,
        isThumbnail: isThumbnail,
      );
    }

    if (InningFilmBaseballFrame.supportedKeys.contains(design.name)) {
      final frameIsLight = _resolveFixedFrameIsLight(design) ?? isLightFrame;
      final cuts = _buildCutsStage(
        frameIsLight,
        frameIsLight ? const Color(0xFF111827) : Colors.white,
        overrideLayout: layout,
        overrideDesign: design,
        isThumbnail: isThumbnail,
      );
      return InningFilmBaseballFrame(
        designKey: design.name,
        frameWidth: frameWidth,
        cuts: cuts,
        team: team,
        dateLabel: (_dateText?.trim().isNotEmpty ?? false)
            ? _dateText!.trim()
            : _todayDateLabel(),
        opponentName: _opponentName,
        myScore: _myScore,
        oppScore: _oppScore,
        isStrip: isStrip,
        isThumbnail: isThumbnail,
        customLineupRows: isThumbnail
            ? null
            : [
                for (int i = 0; i < 3; i++)
                  (
                    name: _lineupNameCtrls[i].text,
                    pos: _lineupPosCtrls[i].text,
                  ),
              ],
        customLockerName: isThumbnail ? null : _lockerNameCtrl.text,
        customLockerNumber: isThumbnail ? null : _lockerNumCtrl.text,
        customLockerPlateColor: isThumbnail ? null : _lockerPlateColor,
      );
    }

    if (InningFilmDoodleMemeFrame.supportedDesigns.contains(design)) {
      final sig = InningFilmDoodleMemeFrame.signaturePalette(design);
      final bool useCustom = !isThumbnail && _hasCustomMemeTheme;
      final Color dBg;
      final Color dInk;
      if (!useCustom) {
        dBg = sig.bg;
        dInk = sig.ink;
      } else {
        dBg = switch (_theme) {
          FourCutTheme.white => Colors.white,
          FourCutTheme.dark => const Color(0xFF141416),
          FourCutTheme.team => teamColor,
          FourCutTheme.pastel => profile.softTint,
          _ => _theme.fixedColor ?? Colors.white,
        };
        dInk = dBg.computeLuminance() < 0.45
            ? const Color(0xFFF4F4F2)
            : const Color(0xFF141414);
      }
      final frameIsLight = dBg.computeLuminance() >= 0.45;
      final cuts = _buildCutsStage(
        frameIsLight,
        dInk,
        overrideLayout: layout,
        overrideDesign: design,
        isThumbnail: isThumbnail,
      );
      return InningFilmDoodleMemeFrame(
        design: design,
        layout: layout,
        frameWidth: frameWidth,
        cuts: cuts,
        bgColor: dBg,
        inkColor: dInk,
        isStrip: isStrip,
        isThumbnail: isThumbnail,
      );
    }

    if (InningFilmVectorFrame.supportedKeys.contains(design.name)) {
      final frameIsLight = _resolveFixedFrameIsLight(design) ?? isLightFrame;
      final cuts = _buildCutsStage(
        frameIsLight,
        frameIsLight ? const Color(0xFF111827) : Colors.white,
        overrideLayout: layout,
        overrideDesign: design,
        isThumbnail: isThumbnail,
      );
      return InningFilmVectorFrame(
        designKey: design.name,
        frameWidth: frameWidth,
        cuts: cuts,
        dateLabel: (_dateText?.trim().isNotEmpty ?? false)
            ? _dateText!.trim()
            : _todayDateLabel(),
        isStrip: isStrip,
        isThumbnail: isThumbnail,
      );
    }

    if (design.isEditorialSpecial) {
      return _buildEditorialSpecialFrame(
        design: design,
        layout: layout,
        frameWidth: frameWidth,
        isLightFrame: isLightFrame,
        isStrip: isStrip,
        isThumbnail: isThumbnail,
      );
    }
    final watermarkPath =
        team?.logoPath ?? 'assets/images/korean_logo/lions.png';
    final showPhotoismStitches =
        design == FourCutFrameDesign.diehard ||
        design == FourCutFrameDesign.stadiumHybrid;
    final showLogoFreeHeader =
        isMemeDesign || isStadiumDesign || isSpecialDesign;

    final frameBody = Container(
      width: frameWidth,
      decoration: frameDecoration,
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (isStadiumDesign) ...[
            Positioned.fill(
              child: ImageFiltered(
                imageFilter: ui.ImageFilter.blur(
                  sigmaX: design == FourCutFrameDesign.stadiumGlass
                      ? 3.5
                      : (design == FourCutFrameDesign.stadiumHybrid
                            ? 1.8
                            : 0.0),
                  sigmaY: design == FourCutFrameDesign.stadiumGlass
                      ? 3.5
                      : (design == FourCutFrameDesign.stadiumHybrid
                            ? 1.8
                            : 0.0),
                ),
                child: Image.asset(profile.stadiumAsset, fit: BoxFit.cover),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: design == FourCutFrameDesign.stadiumGlass
                        ? [
                            Colors.white.withValues(alpha: 0.72),
                            Colors.white.withValues(alpha: 0.56),
                            Colors.white.withValues(alpha: 0.80),
                          ]
                        : design == FourCutFrameDesign.stadiumCrisp
                        ? [
                            const Color(0xFF0F172A).withValues(alpha: 0.34),
                            const Color(0xFF0F172A).withValues(alpha: 0.14),
                            const Color(0xFF0F172A).withValues(alpha: 0.58),
                          ]
                        : [
                            teamColor.withValues(alpha: 0.44),
                            Colors.white.withValues(alpha: 0.36),
                            teamColor.withValues(alpha: 0.56),
                          ],
                  ),
                ),
              ),
            ),
          ],
          if (design == FourCutFrameDesign.customPhoto) ...[
            Positioned.fill(
              child: Transform.scale(
                scale: math.max(customBgZoom, 1.0 + customBgBlur * 0.012),
                child: ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(
                    sigmaX: customBgBlur,
                    sigmaY: customBgBlur,
                  ),
                  child: (customBgFile != null && customBgFile.existsSync())
                      ? Image.file(customBgFile, fit: BoxFit.cover)
                      : ColoredBox(
                          color: _diyUseCustomBgColor
                              ? _diyBgColor
                              : const Color(0xFFF3F4F6),
                        ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: switch (customBgTint) {
                    CustomPhotoTint.glass => Colors.white.withValues(
                      alpha: customBgTintOpacity,
                    ),
                    CustomPhotoTint.cream => const Color(
                      0xFFFDF6E8,
                    ).withValues(alpha: customBgTintOpacity),
                    CustomPhotoTint.team => teamColor.withValues(
                      alpha: customBgTintOpacity,
                    ),
                    CustomPhotoTint.dark => const Color(
                      0xFF0F172A,
                    ).withValues(alpha: customBgTintOpacity),
                    CustomPhotoTint.none => Colors.transparent,
                  },
                ),
              ),
            ),
          ],
          if (design == FourCutFrameDesign.nightLights) ...[
            Positioned.fill(
              child: Image.asset(
                'assets/images/stadium/night_lights.jpg',
                fit: BoxFit.cover,
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFF0B1120).withValues(alpha: 0.52),
                      const Color(0xFF0B1120).withValues(alpha: 0.28),
                      teamColor.withValues(alpha: 0.65),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (design == FourCutFrameDesign.signaturePosition) ...[
            Positioned.fill(
              child: CustomPaint(
                painter: SignaturePinstripePainter(
                  stripeColor: teamColor.withValues(alpha: 0.08),
                ),
              ),
            ),
            const Positioned(
              top: 3,
              left: 3,
              child: Text('⚾', style: TextStyle(fontSize: 9)),
            ),
            const Positioned(
              top: 3,
              right: 3,
              child: Text('⚾', style: TextStyle(fontSize: 9)),
            ),
            const Positioned(
              bottom: 3,
              left: 3,
              child: Text('⚾', style: TextStyle(fontSize: 9)),
            ),
            const Positioned(
              bottom: 3,
              right: 3,
              child: Text('⚾', style: TextStyle(fontSize: 9)),
            ),
          ],
          if (design == FourCutFrameDesign.washiDiary)
            Positioned.fill(
              child: CustomPaint(
                painter: GridPaperPainter(tapeColor: teamColor),
              ),
            ),
          if (specialSpec?.pattern == SpecialFramePattern.gingham)
            const Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: GinghamPatternPainter()),
              ),
            ),
          if (specialSpec?.pattern == SpecialFramePattern.fireworks)
            const Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: FireworksGlowPainter()),
              ),
            ),
          if (showPhotoismStitches)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: PhotoismStitchPainter(isStrip: isStrip),
                ),
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              specialSpec?.pattern == SpecialFramePattern.film
                  ? 19
                  : (design == FourCutFrameDesign.customPhoto || design.isMeme
                        ? 7
                        : 13),
              design == FourCutFrameDesign.customPhoto
                  ? ((_diyLogoPosition == DiyLogoPosition.topLeft ||
                            _diyLogoPosition == DiyLogoPosition.topCenter ||
                            _diyLogoPosition == DiyLogoPosition.topRight)
                        ? 34
                        : 14)
                  : (design == FourCutFrameDesign.christmas ||
                        design == FourCutFrameDesign.christmasSanta ||
                        design == FourCutFrameDesign.christmasSantaRed ||
                        design == FourCutFrameDesign.christmasSleigh ||
                        specialSpec != null)
                  ? 16
                  : 13,
              specialSpec?.pattern == SpecialFramePattern.film
                  ? 19
                  : (design == FourCutFrameDesign.customPhoto || design.isMeme
                        ? 7
                        : 13),
              design == FourCutFrameDesign.customPhoto
                  ? (_diyShowWatermark ? 28 : 14)
                  : 12,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (specialSpec?.pattern == SpecialFramePattern.scoreboard) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(
                        color: const Color(0xFF38BDF8).withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      'EXT · 11TH INNING · LIVE',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.courierPrime(
                        fontSize: isStrip ? 8.5 : 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.4,
                        color: const Color(0xFF38BDF8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                ] else if (specialSpec?.pattern ==
                    SpecialFramePattern.newspaper) ...[
                  Container(
                    padding: const EdgeInsets.only(bottom: 4),
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: Color(0xFF44403C),
                          width: 1.4,
                        ),
                      ),
                    ),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(text: 'THE '),
                          TextSpan(
                            text: 'ilu',
                            style: TextStyle(
                              fontFamily: '.SF Pro Display',
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                              letterSpacing: -0.4,
                              fontSize: isStrip ? 10.5 : 12,
                            ),
                          ),
                          const TextSpan(text: ' BASEBALL DAILY'),
                        ],
                      ),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.playfairDisplay(
                        fontSize: isStrip ? 9.5 : 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.6,
                        color: const Color(0xFF1C1917),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                ] else if (design != FourCutFrameDesign.christmas &&
                    design != FourCutFrameDesign.christmasSanta &&
                    design != FourCutFrameDesign.christmasSantaRed &&
                    design != FourCutFrameDesign.christmasSleigh &&
                    specialSpec == null) ...[
                  if (showLogoFreeHeader)
                    _buildLogoFreeHeader(
                      profile: profile,
                      oppProfile: oppProfile,
                      teamKor: team?.symplename ?? '두산',
                      teamColor: teamColor,
                      oppColor: oppColor,
                      isStrip: isStrip,
                      design: design,
                    )
                  else if (design == FourCutFrameDesign.classic)
                    Padding(
                      padding: EdgeInsets.only(
                        top: isStrip ? 4 : 8,
                        bottom: isStrip ? 6 : 8,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            'inning film',
                            style: TextStyle(
                              fontSize: isStrip ? 14.5 : 19.5,
                              fontWeight: FontWeight.w800,
                              fontStyle: FontStyle.italic,
                              letterSpacing: -0.6,
                              height: 1.0,
                              color: fgColor,
                            ),
                          ),
                          if (design.supportsScheduleSync &&
                              (_dateText?.trim().isNotEmpty ?? false))
                            Text(
                              _dateText!.trim(),
                              style: TextStyle(
                                fontSize: isStrip ? 8.5 : 9.5,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.9,
                                color: fgColor.withValues(alpha: 0.52),
                              ),
                            ),
                        ],
                      ),
                    )
                  else
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: TeamWordmark(
                            team: team,
                            mode: _wordmarkMode,
                            textColor: fgColor,
                            compact: isStrip,
                          ),
                        ),
                        if (!isStrip &&
                            design.supportsScheduleSync &&
                            (_dateText?.trim().isNotEmpty ?? false))
                          Text(
                            _dateText!.trim(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: fgColor.withValues(alpha: 0.72),
                            ),
                          ),
                      ],
                    ),
                  const SizedBox(height: 9),
                ],

                // 4컷 사진 영역 + 말풍선 밈 오버레이 (컷 경계·가장자리만 사용)
                _buildMemeOverlayStack(
                  child: _buildCutsStage(
                    isLightFrame,
                    fgColor,
                    overrideLayout: layout,
                    overrideDesign: design,
                    isThumbnail: isThumbnail,
                  ),
                  profile: profile,
                  teamColor: teamColor,
                  isStrip: isStrip,
                  design: design,
                  layout: layout,
                ),

                if (design == FourCutFrameDesign.receipt) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.only(top: 7),
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: Color(0xFF94A3B8), width: 1),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '[✓] 오늘도 직관 출근 · 먹방 + 응원가 완창',
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF334155),
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'TOTAL: 추억 100% 적립',
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF111827),
                          ),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          height: 18,
                          width: double.infinity,
                          child: CustomPaint(painter: ReceiptBarcodePainter()),
                        ),
                      ],
                    ),
                  ),
                ],
                if (design == FourCutFrameDesign.signaturePosition) ...[
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${profile.code} · ${_positionChar.label}',
                        style: TextStyle(
                          fontSize: isStrip ? 8.5 : 10,
                          fontWeight: FontWeight.w900,
                          color: teamColor,
                        ),
                      ),
                      Container(
                        width: isStrip ? 38 : 46,
                        height: isStrip ? 34 : 40,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: teamColor, width: 1.5),
                        ),
                        child: Image.asset(
                          _positionChar.assetPath,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ],
                  ),
                ],
                // 하단 푸터 (포토이즘 스타일 기본 프레임은 여백만 남기고 심플 마감)
                if (design == FourCutFrameDesign.classic &&
                    _commentController.text.trim().isEmpty &&
                    _selectedSticker.isEmpty) ...[
                  const SizedBox(height: 6),
                ] else ...[
                  const SizedBox(height: 9),
                  Stack(
                    children: [
                      if (!showLogoFreeHeader &&
                          design != FourCutFrameDesign.classic)
                        Positioned(
                          right: 2,
                          top: -2,
                          child: Opacity(
                            opacity: 0.16,
                            child: Image.asset(
                              watermarkPath,
                              width: isStrip ? 30 : 38,
                              height: isStrip ? 30 : 38,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      Column(
                        crossAxisAlignment: design.seasonalSubCaption != null
                            ? CrossAxisAlignment.center
                            : CrossAxisAlignment.start,
                        children: [
                          if (design.seasonalSubCaption != null) ...[
                            if (specialSpec?.pattern ==
                                SpecialFramePattern.boarding)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: SizedBox(
                                  height: 1.5,
                                  width: double.infinity,
                                  child: CustomPaint(
                                    painter: DashedHLinePainter(
                                      color: const Color(
                                        0xFF10B981,
                                      ).withValues(alpha: 0.65),
                                    ),
                                  ),
                                ),
                              )
                            else
                              const SizedBox(height: 2),
                            Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: isStrip ? 20 : 28,
                              ),
                              child: SizedBox(
                                width: double.infinity,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Builder(
                                      builder: (context) {
                                        const legacySeasonalCaptions = <String>{
                                          'Spring Opening · 봄날의 직관',
                                          'Summer Ocean · 여름 야구',
                                          'Autumn Classic · 가을야구',
                                          'Winter Stove · 겨울 기록',
                                          'Merry Baseball · HOLIDAY',
                                          'Merry Baseball',
                                          'MERRY BASEBALL',
                                          'Ho Ho Baseball · SANTA',
                                        };
                                        final rawText = _commentController.text
                                            .trim();
                                        final displayText =
                                            (overrideDesign != null &&
                                                overrideDesign != _design &&
                                                design.seasonalDefaultCaption !=
                                                    null)
                                            ? design.seasonalDefaultCaption!
                                            : (rawText.isEmpty ||
                                                  legacySeasonalCaptions
                                                      .contains(rawText))
                                            ? (design.seasonalDefaultCaption ??
                                                  ' ')
                                            : rawText;
                                        final TextStyle titleStyle =
                                            specialSpec?.pattern ==
                                                SpecialFramePattern.film
                                            ? GoogleFonts.courierPrime(
                                                fontWeight: FontWeight.w700,
                                                fontSize: isStrip ? 11.5 : 13.0,
                                                letterSpacing: 0.8,
                                                color: fgColor,
                                              )
                                            : specialSpec?.pattern ==
                                                  SpecialFramePattern.newspaper
                                            ? GoogleFonts.playfairDisplay(
                                                fontStyle: FontStyle.normal,
                                                fontWeight: FontWeight.w700,
                                                fontSize: isStrip ? 14.0 : 16.5,
                                                height: 1.05,
                                                color: fgColor,
                                              )
                                            : GoogleFonts.playfairDisplay(
                                                fontStyle: FontStyle.italic,
                                                fontWeight: FontWeight.w700,
                                                fontSize: isStrip ? 14.5 : 17.0,
                                                height: 1.05,
                                                color: fgColor,
                                              );
                                        if (displayText.trim().isEmpty) {
                                          return const SizedBox.shrink();
                                        }
                                        return Text(
                                          displayText,
                                          textAlign: TextAlign.center,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: titleStyle,
                                        );
                                      },
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      design.seasonalSubCaption!,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: isStrip ? 7.5 : 8.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.4,
                                        color:
                                            specialSpec?.subColor ??
                                            fgColor.withValues(alpha: 0.88),
                                      ),
                                    ),
                                    if (specialSpec?.pattern ==
                                        SpecialFramePattern.boarding) ...[
                                      const SizedBox(height: 6),
                                      const SizedBox(
                                        width: 76,
                                        height: 10,
                                        child: CustomPaint(
                                          painter: ReceiptBarcodePainter(
                                            barColor: Color(0xCC065F46),
                                          ),
                                        ),
                                      ),
                                    ],
                                    if (_selectedSticker.isNotEmpty) ...[
                                      const SizedBox(height: 5),
                                      _buildStickerPill(),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                          ] else ...[
                            if (design.supportsScheduleSync &&
                                _hasLinkedMatchInfo) ...[
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      _buildMetaLine(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: fgColor.withValues(alpha: 0.78),
                                      ),
                                    ),
                                  ),
                                  if (_buildResultBadge().isNotEmpty) ...[
                                    const SizedBox(width: 6),
                                    Text(
                                      _buildResultBadge(),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                        color: fgColor,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                            ],
                            if (isStrip) ...[
                              Builder(
                                builder: (_) {
                                  final footerCaption =
                                      _resolveSafeFooterCaption(
                                        design,
                                        overrideDesign,
                                      );
                                  if (footerCaption.isEmpty &&
                                      _selectedSticker.isEmpty) {
                                    return const SizedBox.shrink();
                                  }
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (footerCaption.isNotEmpty)
                                        Text(
                                          footerCaption,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                            color: fgColor,
                                          ),
                                        ),
                                      if (_selectedSticker.isNotEmpty) ...[
                                        if (footerCaption.isNotEmpty)
                                          const SizedBox(height: 5),
                                        _buildStickerPill(),
                                      ],
                                      const SizedBox(height: 8),
                                    ],
                                  );
                                },
                              ),
                            ] else
                              Builder(
                                builder: (_) {
                                  final footerCaption =
                                      _resolveSafeFooterCaption(
                                        design,
                                        overrideDesign,
                                      );
                                  if (footerCaption.isEmpty &&
                                      _selectedSticker.isEmpty) {
                                    return const SizedBox.shrink();
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Row(
                                      children: [
                                        if (footerCaption.isNotEmpty)
                                          Expanded(
                                            child: Text(
                                              footerCaption,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w800,
                                                color: fgColor,
                                              ),
                                            ),
                                          ),
                                        if (_selectedSticker.isNotEmpty) ...[
                                          if (footerCaption.isNotEmpty)
                                            const SizedBox(width: 6),
                                          _buildStickerPill(),
                                        ],
                                      ],
                                    ),
                                  );
                                },
                              ),
                            if (design != FourCutFrameDesign.customPhoto)
                            Container(
                              padding: const EdgeInsets.only(top: 6),
                              decoration: BoxDecoration(
                                border: Border(
                                  top: BorderSide(
                                    color: fgColor.withValues(alpha: 0.16),
                                  ),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (!design.isMeme) ...[
                                          Text(
                                            'inning film',
                                            style: TextStyle(
                                              fontSize: isStrip ? 10.5 : 12,
                                              fontWeight: FontWeight.w800,
                                              fontStyle: FontStyle.italic,
                                              letterSpacing: -0.2,
                                              color: fgColor.withValues(
                                                alpha: 0.90,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 1.5),
                                        ],
                                        _buildTakeAInningFilmWatermark(
                                          fgColor,
                                          alignment: Alignment.centerLeft,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'ilu',
                                    style: TextStyle(
                                      fontSize: isStrip ? 9.5 : 10.5,
                                      fontWeight: FontWeight.w900,
                                      fontStyle: FontStyle.italic,
                                      letterSpacing: -0.3,
                                      color: fgColor.withValues(alpha: 0.72),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          ..._buildSpecialDecoOverlays(design),
        ],
      ),
    );
    if (design == FourCutFrameDesign.customPhoto && !isThumbnail) {
      return _buildDiyCustomFrameWrapper(
        frameBody: frameBody,
        frameWidth: frameWidth,
        isStrip: isStrip,
        isLightFrame: isLightFrame,
      );
    }
    if (design != FourCutFrameDesign.customJersey) {
      return frameBody;
    }

    final jerseySpec = JerseyTeamSpec.resolve(team?.name, teamColor);
    final jName = _jerseyNameCtrl.text.trim().isEmpty
        ? jerseySpec.defName
        : _jerseyNameCtrl.text.trim();
    final jNum = _jerseyNumCtrl.text.trim().isEmpty
        ? jerseySpec.defNum
        : _jerseyNumCtrl.text.trim();
    final showTwoToppers =
        !isStrip && _jerseyTopperMode == JerseyTopperMode.both;
    final topperSize = isStrip ? 96.0 : 110.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Transform.translate(
          offset: const Offset(0, 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: showTwoToppers
                ? [
                    SizedBox(
                      width: topperSize,
                      height: topperSize * 0.9,
                      child: CustomPaint(
                        painter: JerseyTopperPainter(
                          spec: jerseySpec,
                          isAway: false,
                          jerseyName: jName,
                          jerseyNumber: jNum,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    SizedBox(
                      width: topperSize,
                      height: topperSize * 0.9,
                      child: CustomPaint(
                        painter: JerseyTopperPainter(
                          spec: jerseySpec,
                          isAway: true,
                          jerseyName: jName,
                          jerseyNumber: jNum,
                        ),
                      ),
                    ),
                  ]
                : [
                    SizedBox(
                      width: topperSize,
                      height: topperSize * 0.9,
                      child: CustomPaint(
                        painter: JerseyTopperPainter(
                          spec: jerseySpec,
                          isAway: _jerseyTopperMode == JerseyTopperMode.away,
                          jerseyName: jName,
                          jerseyNumber: jNum,
                        ),
                      ),
                    ),
                  ],
          ),
        ),
        frameBody,
      ],
    );
  }

  Widget _buildStickerPill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Text(
        _selectedSticker,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          color: Color(0xFF0F172A),
        ),
      ),
    );
  }

  Future<void> _showAwayTripGuideDialog(Color accentColor) async {
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF162B49).withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.flight_takeoff_rounded,
                  color: Color(0xFF162B49),
                  size: 22,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                '원정 보딩패스 노선 안내',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111827),
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                '프레임 상단의 출발·도착 구장(SEL → PUS)을 직접 눌러 변경할 수 있어요.\n우상단 캘린더에서 경기를 연동하면 내 홈 구장 → 원정 구장으로 자동 반영됩니다.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: Color(0xFF475569),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showAwayRouteSheet(accentColor);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF162B49),
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        '직접 설정',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _pickScheduleForFourCut(accentColor);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF162B49),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        '일정 연동하기',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(
                  '닫기',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAwayRouteSheet(Color accentColor) async {
    String tempOrig = _awayOriginCode;
    String tempDest = _awayDestCode;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  '출발 · 도착 구장 설정',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  '우상단 캘린더에서 경기를 연동하면 자동으로 채워져요.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6F8FB),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            value: tempOrig,
                            items: kboRouteStops
                                .map(
                                  (stop) => DropdownMenuItem(
                                    value: stop.code,
                                    child: Text(
                                      '출발 · ${stop.ko} (${stop.code})',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setSheetState(() => tempOrig = v);
                              }
                            },
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => setSheetState(() {
                          final tmp = tempOrig;
                          tempOrig = tempDest;
                          tempDest = tmp;
                        }),
                        icon: Icon(
                          Icons.swap_horiz_rounded,
                          color: accentColor,
                        ),
                      ),
                      Expanded(
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            value: tempDest,
                            items: kboRouteStops
                                .map(
                                  (stop) => DropdownMenuItem(
                                    value: stop.code,
                                    child: Text(
                                      '도착 · ${stop.ko} (${stop.code})',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setSheetState(() => tempDest = v);
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(sheetCtx);
                          _pickScheduleForFourCut(accentColor);
                        },
                        icon: const Icon(
                          Icons.calendar_month_outlined,
                          size: 16,
                        ),
                        label: const Text('일정 연동'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF162B49),
                          side: const BorderSide(color: Color(0xFFCBD5E1)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          _rebuild(() {
                            _awayOriginCode = tempOrig;
                            _awayDestCode = tempDest;
                          });
                          Navigator.pop(sheetCtx);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF162B49),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          '적용하기',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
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
      ),
    );
  }

  Widget _buildEditorialSpecialFrame({
    required FourCutFrameDesign design,
    required FourCutLayout layout,
    required double frameWidth,
    required bool isLightFrame,
    required bool isStrip,
    required bool isThumbnail,
  }) {
    final dateLabel = (_dateText?.trim().isNotEmpty ?? false)
        ? _dateText!.trim()
        : _todayDateLabel();
    final shortDate = dateLabel.length >= 10
        ? dateLabel.substring(5)
        : dateLabel;
    final filmDate = dateLabel.length >= 10
        ? "'${dateLabel.substring(2, 4)} ${dateLabel.substring(5, 7)} ${dateLabel.substring(8, 10)}"
        : dateLabel;
    final commentText = _commentController.text.trim();

    final frameIsLight = _resolveFixedFrameIsLight(design) ?? isLightFrame;
    final cuts = _buildCutsStage(
      frameIsLight,
      frameIsLight ? const Color(0xFF111827) : Colors.white,
      overrideLayout: layout,
      overrideDesign: design,
      isThumbnail: isThumbnail,
    );

    final shadow = isThumbnail
        ? null
        : [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.20),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ];

    switch (design) {
      case FourCutFrameDesign.openingDay:
        const bg = Color(0xFFFAF6EE);
        const ink = Color(0xFF131D36);
        const gold = Color(0xFFB8924A);
        const goldText = Color(0xFF9A7432);
        return Container(
          width: frameWidth,
          decoration: BoxDecoration(
            color: bg,
            border: Border.all(color: const Color(0xFFDFD3BC)),
            boxShadow: shadow,
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Padding(
                padding: EdgeInsets.all(isStrip ? 9 : 12),
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: gold, width: 1),
                  ),
                  padding: EdgeInsets.fromLTRB(
                    isStrip ? 8 : 10,
                    isStrip ? 9 : 12,
                    isStrip ? 8 : 10,
                    isStrip ? 8 : 10,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.only(bottom: 7),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: gold.withValues(alpha: 0.45),
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '2027 KBO SEASON',
                                  style: TextStyle(
                                    fontSize: isStrip ? 6.5 : 7.5,
                                    letterSpacing: 1.8,
                                    fontWeight: FontWeight.w700,
                                    color: goldText,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'OPENING DAY',
                                  style: GoogleFonts.playfairDisplay(
                                    fontSize: isStrip ? 13 : 16,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.6,
                                    height: 1.0,
                                    color: ink,
                                  ),
                                ),
                              ],
                            ),
                            if (!isStrip)
                              Transform.rotate(
                                angle: -0.05,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    border: Border.all(color: goldText),
                                  ),
                                  child: const Text(
                                    'NO. 001',
                                    style: TextStyle(
                                      fontSize: 7.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.0,
                                      color: goldText,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 9),
                      cuts,
                      const SizedBox(height: 11),
                      SizedBox(
                        height: 1.5,
                        child: CustomPaint(
                          painter: DashedHLinePainter(
                            color: gold.withValues(alpha: 0.72),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dateLabel,
                                style: const TextStyle(
                                  fontSize: 7.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.0,
                                  color: Color(0xFF6E6555),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'inning film',
                                style: TextStyle(
                                  fontSize: isStrip ? 10 : 11.5,
                                  fontWeight: FontWeight.w800,
                                  fontStyle: FontStyle.italic,
                                  color: ink,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(
                            width: isStrip ? 48 : 70,
                            height: 20,
                            child: CustomPaint(
                              painter: ReceiptBarcodePainter(barColor: ink),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              // 티켓 반원 펀칭 노치
              Positioned(
                left: -7,
                bottom: isStrip ? 42 : 48,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B1120),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFDFD3BC)),
                  ),
                ),
              ),
              Positioned(
                right: -7,
                bottom: isStrip ? 42 : 48,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B1120),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFDFD3BC)),
                  ),
                ),
              ),
            ],
          ),
        );

      case FourCutFrameDesign.championship:
        const bg = Color(0xFF0E121B);
        const gold = Color(0xFFE2C27A);
        return Container(
          width: frameWidth,
          decoration: BoxDecoration(color: bg, boxShadow: shadow),
          padding: EdgeInsets.all(isStrip ? 9 : 12),
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: gold.withValues(alpha: 0.58), width: 1),
            ),
            padding: EdgeInsets.fromLTRB(
              isStrip ? 8 : 10,
              isStrip ? 10 : 14,
              isStrip ? 8 : 10,
              isStrip ? 9 : 12,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'KOREAN SERIES · V1',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: isStrip ? 6.5 : 7.5,
                    letterSpacing: 2.2,
                    fontWeight: FontWeight.w700,
                    color: gold.withValues(alpha: 0.72),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CustomPaint(
                        painter: LaurelWreathPainter(color: gold),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'CHAMPIONS',
                      style: GoogleFonts.playfairDisplay(
                        fontSize: isStrip ? 13 : 17.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.6,
                        color: gold,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Transform.scale(
                      scaleX: -1,
                      child: const SizedBox(
                        width: 16,
                        height: 16,
                        child: CustomPaint(
                          painter: LaurelWreathPainter(color: gold),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                cuts,
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.only(top: 8),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: gold.withValues(alpha: 0.30)),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'inning film',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          fontStyle: FontStyle.italic,
                          color: Color(0xFFF8FAFC),
                        ),
                      ),
                      Text(
                        '2026 EDITION',
                        style: TextStyle(
                          fontSize: isStrip ? 6.5 : 8,
                          letterSpacing: 1.6,
                          fontWeight: FontWeight.w700,
                          color: gold.withValues(alpha: 0.78),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );

      case FourCutFrameDesign.springCherry:
        const bg = Color(0xFFFCF4F5);
        const ink = Color(0xFF4A2830);
        const rose = Color(0xFFC87D8A);
        return Container(
          width: frameWidth,
          decoration: BoxDecoration(
            color: bg,
            border: Border.all(color: const Color(0xFFF0D9DE)),
            boxShadow: shadow,
          ),
          child: Stack(
            children: [
              const Positioned(
                top: 0,
                right: 0,
                child: SizedBox(
                  width: 82,
                  height: 46,
                  child: CustomPaint(
                    painter: CherryBranchPainter(strokeColor: rose),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  isStrip ? 10 : 12,
                  isStrip ? 11 : 14,
                  isStrip ? 10 : 12,
                  isStrip ? 10 : 12,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Spring Inning',
                          style: GoogleFonts.playfairDisplay(
                            fontSize: isStrip ? 14 : 17,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w600,
                            color: ink,
                          ),
                        ),
                        if (!isStrip)
                          Text(
                            dateLabel,
                            style: const TextStyle(
                              fontSize: 8,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFA06B76),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    cuts,
                    const SizedBox(height: 11),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'inning film',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            fontStyle: FontStyle.italic,
                            color: ink,
                          ),
                        ),
                        Row(
                          children: [
                            Container(
                              width: 4.5,
                              height: 4.5,
                              decoration: const BoxDecoration(
                                color: Color(0xFFE3A8B4),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Container(
                              width: 3.5,
                              height: 3.5,
                              decoration: const BoxDecoration(
                                color: rose,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Container(
                              width: 4.5,
                              height: 4.5,
                              decoration: const BoxDecoration(
                                color: Color(0xFFE3A8B4),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

      case FourCutFrameDesign.awayTrip:
        const bg = Color(0xFFF7F8FA);
        const ink = Color(0xFF162B49);
        const muted = Color(0xFF64748B);
        return Container(
          width: frameWidth,
          decoration: BoxDecoration(
            color: bg,
            border: Border.all(color: const Color(0xFFDDE3EC)),
            boxShadow: shadow,
          ),
          padding: EdgeInsets.all(isStrip ? 9 : 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: isThumbnail
                    ? null
                    : () => _showAwayRouteSheet(
                        _selectedTeam?.color ?? const Color(0xFF162B49),
                      ),
                child: Container(
                  padding: const EdgeInsets.only(bottom: 9),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: ink, width: 1.2)),
                  ),
                  child: Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _awayOriginCode,
                            style: TextStyle(
                              fontSize: isStrip ? 14 : 17.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.6,
                              height: 1.0,
                              color: ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            routeEn(_awayOriginCode),
                            style: const TextStyle(
                              fontSize: 7,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                              color: muted,
                            ),
                          ),
                        ],
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: SizedBox(
                            height: 1.5,
                            child: CustomPaint(
                              painter: DashedHLinePainter(color: muted),
                            ),
                          ),
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            _awayDestCode,
                            style: TextStyle(
                              fontSize: isStrip ? 14 : 17.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.6,
                              height: 1.0,
                              color: ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            routeEn(_awayDestCode),
                            style: const TextStyle(
                              fontSize: 7,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                              color: muted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 9),
              cuts,
              const SizedBox(height: 9),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: Color(0xFFCBD5E1), width: 1),
                    bottom: BorderSide(color: Color(0xFFCBD5E1), width: 1),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _boardingCell('DATE', shortDate),
                    _boardingCell('GATE', '1B-04'),
                    _boardingCell(
                      'SEAT',
                      commentText.isNotEmpty ? commentText : 'A-12',
                      rightAlign: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'inning film',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      fontStyle: FontStyle.italic,
                      color: ink,
                    ),
                  ),
                  SizedBox(
                    width: isStrip ? 46 : 62,
                    height: 18,
                    child: CustomPaint(
                      painter: ReceiptBarcodePainter(barColor: ink),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

      case FourCutFrameDesign.retroFilm:
        return Container(
          width: frameWidth,
          decoration: BoxDecoration(
            color: const Color(0xFF141414),
            boxShadow: shadow,
          ),
          child: Stack(
            children: [
              const Positioned(
                top: 8,
                bottom: 8,
                left: 6,
                width: 9,
                child: CustomPaint(
                  painter: EditorialFilmSprocketPainter(
                    holeColor: Color(0xFF0B1120),
                  ),
                ),
              ),
              const Positioned(
                top: 8,
                bottom: 8,
                right: 6,
                width: 9,
                child: CustomPaint(
                  painter: EditorialFilmSprocketPainter(
                    holeColor: Color(0xFF0B1120),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isStrip ? 19 : 22,
                  vertical: 12,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'ilu 400',
                          style: GoogleFonts.courierPrime(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w700,
                            fontStyle: FontStyle.italic,
                            color: Colors.white60,
                            letterSpacing: 0.6,
                          ),
                        ),
                        Text(
                          '14A · 15A',
                          style: GoogleFonts.courierPrime(
                            fontSize: 8,
                            color: Colors.white60,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    cuts,
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'inning film',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            fontStyle: FontStyle.italic,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          filmDate,
                          style: GoogleFonts.courierPrime(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFE07A38),
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

      default:
        // newspaperHero
        const bg = Color(0xFFF3EFE6);
        const ink = Color(0xFF1C1917);
        return Container(
          width: frameWidth,
          decoration: BoxDecoration(
            color: bg,
            border: Border.all(color: const Color(0xFFDCD6C8)),
            boxShadow: shadow,
          ),
          padding: EdgeInsets.fromLTRB(
            isStrip ? 10 : 12,
            12,
            isStrip ? 10 : 12,
            14,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(vertical: 5),
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: ink, width: 2),
                    bottom: BorderSide(color: ink, width: 2),
                  ),
                ),
                child: Text(
                  'THE INNING DAILY',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.playfairDisplay(
                    fontSize: isStrip ? 11.5 : 14.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.8,
                    color: ink,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.only(top: 4, bottom: 5),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: ink, width: 1)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'EXTRA EDITION',
                      style: TextStyle(
                        fontSize: 6.8,
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF57534E),
                      ),
                    ),
                    if (!isStrip)
                      const Text(
                        'VOL. 2027',
                        style: TextStyle(
                          fontSize: 6.8,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF57534E),
                        ),
                      ),
                    Text(
                      dateLabel,
                      style: const TextStyle(
                        fontSize: 6.8,
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF57534E),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              cuts,
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.only(top: 7),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: ink, width: 1)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: Text(
                        commentText.isNotEmpty
                            ? commentText
                            : '오늘의 직관 기록, 1면 장식',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.playfairDisplay(
                          fontSize: isStrip ? 10 : 12,
                          fontWeight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'inning film',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        fontStyle: FontStyle.italic,
                        color: ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
    }
  }

  Widget _boardingCell(String label, String value, {bool rightAlign = false}) {
    return Column(
      crossAxisAlignment: rightAlign
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 6.5,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
            color: Color(0xFF162B49),
          ),
        ),
      ],
    );
  }

  Widget _buildSimpleInningFilmFrame({
    required FourCutFrameDesign design,
    required FourCutLayout layout,
    required double frameWidth,
    required BoxDecoration frameDecoration,
    required Color fgColor,
    required bool isLightFrame,
    required bool isStrip,
    required bool isThumbnail,
  }) {
    final subColor = fgColor.withValues(alpha: 0.50);
    final lineColor = fgColor.withValues(alpha: 0.16);

    Text wordmark(double fontSize) => Text(
      'inning film',
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w800,
        fontStyle: FontStyle.italic,
        letterSpacing: -0.6,
        height: 1.0,
        color: fgColor,
      ),
    );

    Widget dateWidget(double fontSize) => const SizedBox.shrink();

    final cuts = _buildCutsStage(
      isLightFrame,
      fgColor,
      overrideLayout: layout,
      overrideDesign: design,
      isThumbnail: isThumbnail,
    );

    final sharpDecoration = frameDecoration.copyWith(
      borderRadius: BorderRadius.zero,
    );

    Widget content;
    switch (design) {
      case FourCutFrameDesign.classicBottom:
        content = Padding(
          padding: EdgeInsets.fromLTRB(
            isStrip ? 10 : 12,
            isStrip ? 10 : 12,
            isStrip ? 10 : 12,
            0,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              cuts,
              SizedBox(
                height: isStrip ? 38 : 44,
                child: Center(child: wordmark(isStrip ? 13 : 15)),
              ),
            ],
          ),
        );
        break;
      case FourCutFrameDesign.edgeSide:
        content = Padding(
          padding: EdgeInsets.fromLTRB(
            isStrip ? 9 : 11,
            isStrip ? 9 : 11,
            isStrip ? 26 : 32,
            isStrip ? 9 : 11,
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              cuts,
              Positioned(
                right: isStrip ? -19 : -24,
                bottom: 2,
                child: RotatedBox(
                  quarterTurns: 3,
                  child: wordmark(isStrip ? 11 : 12.5),
                ),
              ),
            ],
          ),
        );
        break;
      case FourCutFrameDesign.polaroidShort:
        final polaroidCaption = _resolveSafeFooterCaption(design, design);
        content = Padding(
          padding: EdgeInsets.fromLTRB(
            isStrip ? 9 : 11,
            isStrip ? 9 : 11,
            isStrip ? 9 : 11,
            0,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              cuts,
              SizedBox(
                height: polaroidCaption.isNotEmpty
                    ? (isStrip ? 42 : 50)
                    : (isStrip ? 28 : 32),
                child: Padding(
                  padding: EdgeInsets.only(
                    top: polaroidCaption.isNotEmpty ? 6 : 4,
                    bottom: polaroidCaption.isNotEmpty ? 10 : 6,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            wordmark(isStrip ? 12 : 14),
                            if (polaroidCaption.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                polaroidCaption,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: isStrip ? 7 : 8,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.0,
                                  color: subColor,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
        break;
      case FourCutFrameDesign.centerBar:
        Widget body;
        if (layout == FourCutLayout.grid) {
          body = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildCutSlot(
                      0,
                      height: 174,
                      radius: 0,
                      overrideDesign: design,
                      isThumbnail: isThumbnail,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: _buildCutSlot(
                      1,
                      height: 174,
                      radius: 0,
                      overrideDesign: design,
                      isThumbnail: isThumbnail,
                    ),
                  ),
                ],
              ),
              SizedBox(
                height: 30,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [wordmark(12), dateWidget(8.5)],
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _buildCutSlot(
                      2,
                      height: 174,
                      radius: 0,
                      overrideDesign: design,
                      isThumbnail: isThumbnail,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: _buildCutSlot(
                      3,
                      height: 174,
                      radius: 0,
                      overrideDesign: design,
                      isThumbnail: isThumbnail,
                    ),
                  ),
                ],
              ),
            ],
          );
        } else {
          body = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              cuts,
              SizedBox(
                height: 28,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    wordmark(isStrip ? 11 : 12),
                    if (!isStrip) dateWidget(8.5),
                  ],
                ),
              ),
            ],
          );
        }
        content = Padding(
          padding: EdgeInsets.all(isStrip ? 10 : 12),
          child: body,
        );
        break;
      case FourCutFrameDesign.stampCorner:
        content = Padding(
          padding: EdgeInsets.fromLTRB(
            isStrip ? 9 : 11,
            isStrip ? 9 : 11,
            isStrip ? 9 : 11,
            0,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              cuts,
              const SizedBox(height: 6),
              Container(
                height: isStrip ? 34 : 38,
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: lineColor, width: 1)),
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: wordmark(isStrip ? 11 : 13),
                ),
              ),
            ],
          ),
        );
        break;
      default:
        // classic (01 · 오리지널 탑)
        content = Padding(
          padding: EdgeInsets.fromLTRB(
            isStrip ? 10 : 12,
            0,
            isStrip ? 10 : 12,
            isStrip ? 10 : 12,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: isStrip ? 34 : 40,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: wordmark(isStrip ? 12.5 : 14.5),
                ),
              ),
              cuts,
            ],
          ),
        );
        break;
    }

    return Container(
      width: frameWidth,
      decoration: sharpDecoration,
      clipBehavior: Clip.hardEdge,
      child: content,
    );
  }

  /// 현재 프레임에 속하지 않는 다른 프레임의 자동 기본 문구(seasonalDefaultCaption)가
  /// 밈/폴라 프레임이나 프레임 선택 썸네일에 따라가지 않도록 차단한다.
  String _resolveSafeFooterCaption(
    FourCutFrameDesign design,
    FourCutFrameDesign? overrideDesign,
  ) {
    final own = design.seasonalDefaultCaption?.trim();
    if (overrideDesign != null && overrideDesign != _design) {
      return own ?? '';
    }
    final raw = _commentController.text.trim();
    if (raw.isEmpty) return own ?? '';
    final isAnyAutoCaption =
        raw.toLowerCase() == 'merry baseball' ||
        FourCutFrameDesign.values.any(
          (d) =>
              d.seasonalDefaultCaption != null &&
              d.seasonalDefaultCaption!.trim() == raw,
        );
    if (isAnyAutoCaption && raw != own) {
      return own ?? '';
    }
    return raw;
  }

  /// 고정 배경색을 갖는 프레임의 명도 여부 (어두운 프레임: false → 흰색 텍스트, 밝은 프레임: true → 검정 텍스트)
  bool? _resolveFixedFrameIsLight(FourCutFrameDesign design) {
    switch (design) {
      case FourCutFrameDesign.lineScore:
      case FourCutFrameDesign.starryFireworks:
      case FourCutFrameDesign.spookyHalloween:
      case FourCutFrameDesign.allStar:
      case FourCutFrameDesign.christmas:
      case FourCutFrameDesign.christmasSanta:
      case FourCutFrameDesign.christmasSantaRed:
      case FourCutFrameDesign.christmasSleigh:
      case FourCutFrameDesign.springCherryPhoto:
      case FourCutFrameDesign.summerOceanPhoto:
      case FourCutFrameDesign.summerWavePhoto:
      case FourCutFrameDesign.autumnMaplePhoto:
      case FourCutFrameDesign.winterForestPhoto:
      case FourCutFrameDesign.winterSparklePhoto:
      case FourCutFrameDesign.holidayGoldTreePhoto:
      case FourCutFrameDesign.halloweenNightPhoto:
      case FourCutFrameDesign.fireworksNightPhoto:
      case FourCutFrameDesign.rainyDay:
      case FourCutFrameDesign.rainyMoodPhoto:
      case FourCutFrameDesign.extraInnings:
      case FourCutFrameDesign.sweetValentine:
      case FourCutFrameDesign.championship:
      case FourCutFrameDesign.retroFilm:
        return false;
      case FourCutFrameDesign.ticketStub:
      case FourCutFrameDesign.infieldDiamond:
      case FourCutFrameDesign.dugoutLineup:
      case FourCutFrameDesign.lockerRoom:
      case FourCutFrameDesign.foodieSnack:
      case FourCutFrameDesign.coquetteRibbon:
      case FourCutFrameDesign.cherryPicnic:
      case FourCutFrameDesign.biasBirthday:
      case FourCutFrameDesign.luckyCharm:
      case FourCutFrameDesign.y2kHologram:
      case FourCutFrameDesign.bestieTwin:
      case FourCutFrameDesign.newYearCamp:
      case FourCutFrameDesign.springCherry:
      case FourCutFrameDesign.summerWater:
      case FourCutFrameDesign.autumnPostseason:
      case FourCutFrameDesign.winter:
      case FourCutFrameDesign.openingDay:
      case FourCutFrameDesign.awayTrip:
      case FourCutFrameDesign.newspaperHero:
        return true;
      default:
        return null;
    }
  }

  Widget _buildCutsStage(
    bool isLightFrame,
    Color fgColor, {
    FourCutLayout? overrideLayout,
    FourCutFrameDesign? overrideDesign,
    bool isThumbnail = false,
  }) {
    final layout = overrideLayout ?? _layout;
    final design = overrideDesign ?? _design;
    final spec = design.specialSpec;
    final bool isSimple =
        design.isSimpleInningFilm ||
        design.isBaseballObjectSeries ||
        design.isMeme ||
        design == FourCutFrameDesign.customPhoto;
    final bool sharpCorner =
        design.isMeme ||
        spec?.pattern == SpecialFramePattern.film ||
        spec?.pattern == SpecialFramePattern.newspaper;
    final radius = isSimple
        ? 0.0
        : sharpCorner
        ? 2.0
        : design == FourCutFrameDesign.coquetteRibbon
        ? 7.0
        : spec != null
        ? 5.0
        : design.isStadium || design == FourCutFrameDesign.signaturePosition
        ? 4.0
        : 9.0;

    const skipStageWatermark = {
      FourCutFrameDesign.stadiumGlass,
      FourCutFrameDesign.stadiumCrisp,
      FourCutFrameDesign.stadiumHybrid,
      FourCutFrameDesign.nightLights,
      FourCutFrameDesign.receipt,
      FourCutFrameDesign.customJersey,
      FourCutFrameDesign.loserCare,
      FourCutFrameDesign.splitRival,
      FourCutFrameDesign.customPhoto,
    };
    final hideStageWatermark =
        isThumbnail || design.isMeme || skipStageWatermark.contains(design);

    final Widget stage;
    switch (layout) {
      case FourCutLayout.strip1x3:
        stage = Column(
          children: [
            for (int i = 0; i < 3; i++) ...[
              _buildCutSlot(
                i,
                height: 124,
                radius: isSimple
                    ? 0.0
                    : (sharpCorner ? 2.0 : (spec != null ? 5.0 : 6.0)),
                overrideDesign: design,
                isThumbnail: isThumbnail,
              ),
              if (i < 2) const SizedBox(height: 6),
            ],
          ],
        );
      case FourCutLayout.strip:
        stage = Column(
          children: [
            for (int i = 0; i < 4; i++) ...[
              _buildCutSlot(
                i,
                height: 124,
                radius: isSimple
                    ? 0.0
                    : (sharpCorner ? 2.0 : (spec != null ? 5.0 : 8.0)),
                overrideDesign: design,
                isThumbnail: isThumbnail,
              ),
              if (i < 3) const SizedBox(height: 6),
            ],
          ],
        );
      case FourCutLayout.grid:
        stage = _build2x2Grid(
          height: 174,
          gap: 7,
          radius: radius,
          overrideDesign: design,
          isThumbnail: isThumbnail,
        );
      case FourCutLayout.gridStaggered:
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildCutSlot(
                    0,
                    height: 158,
                    radius: radius,
                    overrideDesign: design,
                    isThumbnail: isThumbnail,
                  ),
                  const SizedBox(height: 7),
                  _buildCutSlot(
                    2,
                    height: 158,
                    radius: radius,
                    overrideDesign: design,
                    isThumbnail: isThumbnail,
                  ),
                  SizedBox(
                    height: 22,
                    child: hideStageWatermark
                        ? null
                        : Align(
                            alignment: Alignment.centerLeft,
                            child: Padding(
                              padding: const EdgeInsets.only(left: 2),
                              child: _buildIluMark(fgColor),
                            ),
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 22,
                    child: hideStageWatermark
                        ? null
                        : _buildTakeAInningFilmWatermark(
                            fgColor,
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 2),
                          ),
                  ),
                  _buildCutSlot(
                    1,
                    height: 158,
                    radius: radius,
                    overrideDesign: design,
                    isThumbnail: isThumbnail,
                  ),
                  const SizedBox(height: 7),
                  _buildCutSlot(
                    3,
                    height: 158,
                    radius: radius,
                    overrideDesign: design,
                    isThumbnail: isThumbnail,
                  ),
                ],
              ),
            ),
          ],
        );
      case FourCutLayout.grid2x3:
        stage = Column(
          children: [
            for (int r = 0; r < 3; r++) ...[
              Row(
                children: [
                  Expanded(
                    child: _buildCutSlot(
                      r * 2,
                      height: 112,
                      radius: radius,
                      overrideDesign: design,
                      isThumbnail: isThumbnail,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _buildCutSlot(
                      r * 2 + 1,
                      height: 112,
                      radius: radius,
                      overrideDesign: design,
                      isThumbnail: isThumbnail,
                    ),
                  ),
                ],
              ),
              if (r < 2) const SizedBox(height: 6),
            ],
          ],
        );
      case FourCutLayout.landscape2x2:
        stage = _build2x2Grid(
          height: 112,
          gap: 6,
          radius: radius,
          overrideDesign: design,
          isThumbnail: isThumbnail,
        );
      case FourCutLayout.landscape1plus3:
        stage = SizedBox(
          height: 204,
          child: Row(
            children: [
              Expanded(
                flex: 10,
                child: _buildCutSlot(
                  0,
                  height: 204,
                  radius: radius,
                  overrideDesign: design,
                  isThumbnail: isThumbnail,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 12,
                child: Column(
                  children: [
                    Expanded(
                      flex: 11,
                      child: _buildCutSlot(
                        1,
                        radius: radius,
                        overrideDesign: design,
                        isThumbnail: isThumbnail,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      flex: 10,
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildCutSlot(
                              2,
                              radius: radius,
                              overrideDesign: design,
                              isThumbnail: isThumbnail,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _buildCutSlot(
                              3,
                              radius: radius,
                              overrideDesign: design,
                              isThumbnail: isThumbnail,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
    }

    if (hideStageWatermark) return stage;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        stage,
        const SizedBox(height: 5),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(
              child: _buildTakeAInningFilmWatermark(
                fgColor,
                alignment: Alignment.centerLeft,
              ),
            ),
            const SizedBox(width: 4),
            _buildIluMark(fgColor),
          ],
        ),
      ],
    );
  }

  Widget _buildIluMark(Color fgColor) {
    return Text(
      'ilu',
      style: TextStyle(
        fontSize: 9.5,
        fontWeight: FontWeight.w900,
        fontStyle: FontStyle.italic,
        letterSpacing: -0.35,
        height: 1.0,
        color: fgColor.withValues(alpha: 0.78),
      ),
    );
  }

  Widget _buildTakeAInningFilmWatermark(
    Color fgColor, {
    Alignment alignment = Alignment.center,
    EdgeInsetsGeometry padding = EdgeInsets.zero,
  }) {
    return Align(
      alignment: alignment,
      child: Padding(
        padding: padding,
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'TAKE A ',
                style: TextStyle(
                  fontSize: 7.0,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.9,
                  color: fgColor.withValues(alpha: 0.78),
                ),
              ),
              TextSpan(
                text: 'inningfilm',
                style: TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  letterSpacing: -0.25,
                  color: fgColor.withValues(alpha: 0.78),
                ),
              ),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  Widget _build2x2Grid({
    required double height,
    required double gap,
    required double radius,
    FourCutFrameDesign? overrideDesign,
    bool isThumbnail = false,
  }) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildCutSlot(
                0,
                height: height,
                radius: radius,
                overrideDesign: overrideDesign,
                isThumbnail: isThumbnail,
              ),
            ),
            SizedBox(width: gap),
            Expanded(
              child: _buildCutSlot(
                1,
                height: height,
                radius: radius,
                overrideDesign: overrideDesign,
                isThumbnail: isThumbnail,
              ),
            ),
          ],
        ),
        SizedBox(height: gap),
        Row(
          children: [
            Expanded(
              child: _buildCutSlot(
                2,
                height: height,
                radius: radius,
                overrideDesign: overrideDesign,
                isThumbnail: isThumbnail,
              ),
            ),
            SizedBox(width: gap),
            Expanded(
              child: _buildCutSlot(
                3,
                height: height,
                radius: radius,
                overrideDesign: overrideDesign,
                isThumbnail: isThumbnail,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCutSlot(
    int index, {
    double? height,
    double radius = 9,
    FourCutFrameDesign? overrideDesign,
    bool isThumbnail = false,
  }) {
    final file = _photos[index];
    final slotEdit = _slotEdits[index];
    final bool hideGuides = _isExporting || isThumbnail;
    final bool isSwapPicked =
        !hideGuides && _swapMode && _swapFirstIndex == index;
    final activeDesign = overrideDesign ?? _design;
    final specialSpec = activeDesign.specialSpec;
    final bool isChristmasTree = activeDesign == FourCutFrameDesign.christmas;
    final bool isChristmasSanta =
        activeDesign == FourCutFrameDesign.christmasSanta ||
        activeDesign == FourCutFrameDesign.christmasSantaRed ||
        activeDesign == FourCutFrameDesign.christmasSleigh;
    final bool isChristmasLightSlot =
        isChristmasTree || isChristmasSanta || specialSpec != null;
    const placeholders = [
      '경기장 전경',
      '유니폼 인증',
      '치맥 타임',
      '승리 세리머니',
      '응원가 떼창',
      '직관 베스트',
    ];
    final bool useCustomBorder = activeDesign == FourCutFrameDesign.customPhoto;
    final BoxBorder? slotBorder = specialSpec != null
        ? Border.all(
            color: specialSpec.slotBorderColor,
            width: specialSpec.slotBorderWidth,
          )
        : isChristmasTree
        ? Border.all(
            color: const Color(0xFFDC2626).withValues(alpha: 0.55),
            width: 1.3,
          )
        : isChristmasSanta
        ? Border.all(color: const Color(0xFFFDE68A), width: 1.5)
        : useCustomBorder
        ? null
        : (file == null
              ? Border.all(
                  color: Colors.white.withValues(alpha: 0.16),
                  width: 1,
                )
              : null);
    final bool hasCustomShadow = false;
    return GestureDetector(
      onTap: () {
        if (_swapMode) {
          if (_swapFirstIndex == null) {
            _rebuild(() => _swapFirstIndex = index);
          } else if (_swapFirstIndex == index) {
            _rebuild(() => _swapFirstIndex = null);
          } else {
            _swapCutSlots(_swapFirstIndex!, index);
          }
          return;
        }
        if (file != null) {
          _showCutActionSheet(index);
        } else {
          _pickSinglePhoto(index);
        }
      },
      onLongPress: () {
        _rebuild(() {
          _swapMode = true;
          _swapFirstIndex = index;
        });
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: hasCustomShadow
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.42),
                    blurRadius: 10,
                    spreadRadius: 0.5,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            color: file == null && specialSpec != null
                ? specialSpec.emptySlotColor
                : file == null && isChristmasTree
                ? Colors.white.withValues(alpha: 0.88)
                : (file == null && isChristmasSanta
                      ? const Color(0xFFFFFBEB).withValues(alpha: 0.92)
                      : null),
            gradient: file == null && !isChristmasLightSlot
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                  )
                : null,
          ),
          foregroundDecoration: isSwapPicked
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(
                    color: const Color(0xFFF59E0B),
                    width: 2.5,
                  ),
                )
              : slotBorder != null
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  border: slotBorder,
                )
              : null,
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (file != null)
                buildTransformedCutImage(
                  file: file,
                  edit: slotEdit,
                  globalFilter: _globalFilter,
                  globalIntensity: _globalFilterIntensity,
                )
              else if (_loadingSlots[index])
                Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: isChristmasLightSlot
                          ? const Color(0xFF475569)
                          : Colors.white70,
                    ),
                  ),
                )
              else
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isChristmasLightSlot
                              ? const Color(0xFF475569).withValues(alpha: 0.10)
                              : Colors.white.withValues(alpha: 0.08),
                        ),
                        child: Icon(
                          Icons.add_a_photo_outlined,
                          size: 16,
                          color: isChristmasLightSlot
                              ? const Color(0xFF475569)
                              : Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        placeholders[index],
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isChristmasLightSlot
                              ? const Color(0xFF475569)
                              : Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              if (!hideGuides)
                Positioned(
                  top: 5,
                  left: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.48),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '0${index + 1}',
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              if (!hideGuides && file != null && slotEdit.hasCrop)
                Positioned(
                  bottom: 5,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.90),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${slotEdit.scale.toStringAsFixed(1)}×',
                      style: const TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F172A),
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

  List<Widget> _buildSpecialDecoOverlays(FourCutFrameDesign design) {
    final spec = design.specialSpec;
    if (spec != null) {
      return [
        if (spec.innerBorderStyle == InnerBorderStyle.solid)
          Positioned.fill(
            child: IgnorePointer(
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(spec.innerRadius),
                    border: Border.all(
                      color: spec.innerBorderColor,
                      width: spec.innerBorderWidth,
                    ),
                  ),
                ),
              ),
            ),
          )
        else if (spec.innerBorderStyle == InnerBorderStyle.dashed ||
            spec.innerBorderStyle == InnerBorderStyle.dotted)
          Positioned.fill(
            child: IgnorePointer(
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: CustomPaint(
                  painter: DashedRRectBorderPainter(
                    color: spec.innerBorderColor,
                    radius: spec.innerRadius,
                    strokeWidth: spec.innerBorderWidth,
                    dashLen: spec.innerBorderStyle == InnerBorderStyle.dotted
                        ? 2.0
                        : 5.0,
                    gapLen: spec.innerBorderStyle == InnerBorderStyle.dotted
                        ? 3.0
                        : 3.5,
                  ),
                ),
              ),
            ),
          ),
        if (spec.pattern == SpecialFramePattern.lace)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 7,
            child: IgnorePointer(
              child: CustomPaint(painter: ScallopedLacePainter()),
            ),
          ),
        if (spec.pattern == SpecialFramePattern.film) ...[
          const Positioned(
            top: 10,
            bottom: 10,
            left: 5,
            width: 7,
            child: IgnorePointer(
              child: CustomPaint(painter: FilmSprocketPainter()),
            ),
          ),
          const Positioned(
            top: 10,
            bottom: 10,
            right: 5,
            width: 7,
            child: IgnorePointer(
              child: CustomPaint(painter: FilmSprocketPainter()),
            ),
          ),
        ],
        for (final deco in spec.decos)
          if (deco.align != null)
            Positioned.fill(
              child: IgnorePointer(
                child: Align(
                  alignment: deco.align!,
                  child: deco.vectorType != null
                      ? FourCutVectorDeco(
                          type: deco.vectorType!,
                          size: deco.fontSize,
                        )
                      : Text(
                          deco.emoji,
                          style: TextStyle(
                            fontSize: deco.fontSize,
                            color: deco.color,
                          ),
                        ),
                ),
              ),
            )
          else
            Positioned(
              top: deco.top,
              bottom: deco.bottom,
              left: deco.left,
              right: deco.right,
              child: IgnorePointer(
                child: deco.vectorType != null
                    ? FourCutVectorDeco(
                        type: deco.vectorType!,
                        size: deco.fontSize,
                      )
                    : Text(
                        deco.emoji,
                        style: TextStyle(
                          fontSize: deco.fontSize,
                          color: deco.color,
                        ),
                      ),
              ),
            ),
      ];
    }
    switch (design) {
      case FourCutFrameDesign.toploader:
        return const [
          Positioned(
            top: 8,
            right: 12,
            child: Text('🎀', style: TextStyle(fontSize: 16)),
          ),
          Positioned(
            bottom: 34,
            left: 10,
            child: Text('✨', style: TextStyle(fontSize: 15)),
          ),
          Positioned(
            bottom: 36,
            right: 12,
            child: Text('💖', style: TextStyle(fontSize: 15)),
          ),
        ];
      case FourCutFrameDesign.springCherry:
        return [
          const Positioned(
            top: 8,
            left: 10,
            child: Opacity(
              opacity: 0.78,
              child: Text('🌸', style: TextStyle(fontSize: 13)),
            ),
          ),
          const Positioned(
            top: 8,
            right: 12,
            child: Text('🌸', style: TextStyle(fontSize: 16)),
          ),
          const Positioned(
            top: 95,
            left: 3,
            child: Opacity(
              opacity: 0.70,
              child: Text('🩷', style: TextStyle(fontSize: 10)),
            ),
          ),
          const Positioned(
            top: 150,
            right: 3,
            child: Opacity(
              opacity: 0.75,
              child: Text('🌸', style: TextStyle(fontSize: 12)),
            ),
          ),
          const Positioned(
            bottom: 34,
            left: 10,
            child: Text('🌸', style: TextStyle(fontSize: 15)),
          ),
          const Positioned(
            bottom: 36,
            right: 12,
            child: Text('🌷', style: TextStyle(fontSize: 15)),
          ),
        ];
      case FourCutFrameDesign.summerWater:
        return [
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 28,
            child: IgnorePointer(
              child: CustomPaint(painter: OceanWaveFramePainter()),
            ),
          ),
          const Positioned(
            top: 8,
            left: 10,
            child: Opacity(
              opacity: 0.75,
              child: Text('🫧', style: TextStyle(fontSize: 13)),
            ),
          ),
          const Positioned(
            top: 8,
            right: 12,
            child: Text('💦', style: TextStyle(fontSize: 15)),
          ),
          const Positioned(
            top: 120,
            left: 3,
            child: Opacity(
              opacity: 0.7,
              child: Text('✨', style: TextStyle(fontSize: 11)),
            ),
          ),
          const Positioned(
            top: 170,
            right: 3,
            child: Opacity(
              opacity: 0.8,
              child: Text('🐚', style: TextStyle(fontSize: 11)),
            ),
          ),
          const Positioned(
            bottom: 34,
            left: 10,
            child: Text('🌊', style: TextStyle(fontSize: 15)),
          ),
          const Positioned(
            bottom: 36,
            right: 12,
            child: Text('🍉', style: TextStyle(fontSize: 14)),
          ),
        ];
      case FourCutFrameDesign.autumnPostseason:
        return const [
          Positioned(
            top: 8,
            left: 10,
            child: Opacity(
              opacity: 0.78,
              child: Text('🍂', style: TextStyle(fontSize: 13)),
            ),
          ),
          Positioned(
            top: 8,
            right: 12,
            child: Text('🍁', style: TextStyle(fontSize: 16)),
          ),
          Positioned(
            top: 110,
            left: 3,
            child: Opacity(
              opacity: 0.72,
              child: Text('🍁', style: TextStyle(fontSize: 12)),
            ),
          ),
          Positioned(
            top: 168,
            right: 3,
            child: Opacity(
              opacity: 0.72,
              child: Text('🍂', style: TextStyle(fontSize: 12)),
            ),
          ),
          Positioned(
            bottom: 34,
            left: 10,
            child: Text('🏆', style: TextStyle(fontSize: 15)),
          ),
          Positioned(
            bottom: 35,
            right: 12,
            child: Text('🍁', style: TextStyle(fontSize: 15)),
          ),
        ];
      case FourCutFrameDesign.winter:
        return const [
          Positioned(
            top: 7,
            left: 8,
            child: Opacity(
              opacity: 0.78,
              child: SizedBox(
                width: 16,
                height: 16,
                child: CustomPaint(painter: SnowflakeCrystalPainter()),
              ),
            ),
          ),
          Positioned(
            top: 7,
            right: 10,
            child: SizedBox(
              width: 22,
              height: 22,
              child: CustomPaint(painter: SnowflakeCrystalPainter()),
            ),
          ),
          Positioned(
            top: 108,
            left: 3,
            child: Opacity(
              opacity: 0.65,
              child: SizedBox(
                width: 14,
                height: 14,
                child: CustomPaint(painter: SnowflakeCrystalPainter()),
              ),
            ),
          ),
          Positioned(
            top: 165,
            right: 3,
            child: Opacity(
              opacity: 0.68,
              child: SizedBox(
                width: 15,
                height: 15,
                child: CustomPaint(painter: SnowflakeCrystalPainter()),
              ),
            ),
          ),
          Positioned(
            bottom: 34,
            left: 10,
            child: SizedBox(
              width: 18,
              height: 18,
              child: CustomPaint(painter: SnowflakeCrystalPainter()),
            ),
          ),
          Positioned(
            bottom: 34,
            right: 10,
            child: Opacity(
              opacity: 0.85,
              child: SizedBox(
                width: 16,
                height: 16,
                child: CustomPaint(painter: SnowflakeCrystalPainter()),
              ),
            ),
          ),
        ];
      case FourCutFrameDesign.christmas:
        return [
          Positioned.fill(
            child: IgnorePointer(
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: const Color(0xFFF6DFAF).withValues(alpha: 0.38),
                      width: 1.0,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            right: 14,
            child: IgnorePointer(
              child: ClipPath(
                clipper: const RibbonBookmarkClipper(),
                child: Container(
                  width: 14,
                  height: 22,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFDC2626), Color(0xFF991B1B)],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 5,
            child: IgnorePointer(
              child: CustomPaint(painter: CandyCaneStripPainter()),
            ),
          ),
          const Positioned(
            top: 6,
            left: 8,
            child: IgnorePointer(
              child: FourCutVectorDeco(
                type: FourCutVectorDecoType.hollyBerry,
                size: 16,
              ),
            ),
          ),
          const Positioned.fill(
            child: IgnorePointer(
              child: Align(
                alignment: Alignment(-0.99, -0.10),
                child: Text('🔔', style: TextStyle(fontSize: 11)),
              ),
            ),
          ),
          const Positioned.fill(
            child: IgnorePointer(
              child: Align(
                alignment: Alignment(0.99, 0.16),
                child: Text('🍬', style: TextStyle(fontSize: 11)),
              ),
            ),
          ),
          const Positioned(
            bottom: 22,
            left: 8,
            child: IgnorePointer(
              child: FourCutVectorDeco(
                type: FourCutVectorDecoType.christmasTree,
                size: 19,
              ),
            ),
          ),
          const Positioned(
            bottom: 22,
            right: 8,
            child: IgnorePointer(
              child: FourCutVectorDeco(
                type: FourCutVectorDecoType.giftBox,
                size: 17,
              ),
            ),
          ),
        ];
      case FourCutFrameDesign.christmasSanta:
      case FourCutFrameDesign.christmasSantaRed:
      case FourCutFrameDesign.christmasSleigh:
      case FourCutFrameDesign.springCherryPhoto:
      case FourCutFrameDesign.summerOceanPhoto:
      case FourCutFrameDesign.summerWavePhoto:
      case FourCutFrameDesign.autumnMaplePhoto:
      case FourCutFrameDesign.winterForestPhoto:
      case FourCutFrameDesign.winterSparklePhoto:
      case FourCutFrameDesign.holidayGoldTreePhoto:
      case FourCutFrameDesign.halloweenNightPhoto:
      case FourCutFrameDesign.fireworksNightPhoto:
        return [
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 5,
            child: IgnorePointer(child: ColoredBox(color: Color(0xFFFFF7ED))),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: CustomPaint(
                  painter: DashedRRectBorderPainter(
                    color: const Color(0xFFFEF3C7).withValues(alpha: 0.52),
                    radius: 8,
                    strokeWidth: 1.2,
                  ),
                ),
              ),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 5,
            child: IgnorePointer(
              child: CustomPaint(painter: CandyCaneStripPainter()),
            ),
          ),
          const Positioned(
            top: 7,
            left: 8,
            child: IgnorePointer(
              child: Text('🎅', style: TextStyle(fontSize: 14)),
            ),
          ),
          const Positioned(
            top: 7,
            right: 8,
            child: IgnorePointer(
              child: Text('❄️', style: TextStyle(fontSize: 13)),
            ),
          ),
          const Positioned.fill(
            child: IgnorePointer(
              child: Align(
                alignment: Alignment(-0.99, -0.10),
                child: Text('🍬', style: TextStyle(fontSize: 11)),
              ),
            ),
          ),
          const Positioned.fill(
            child: IgnorePointer(
              child: Align(
                alignment: Alignment(0.99, 0.16),
                child: Text('🧦', style: TextStyle(fontSize: 11)),
              ),
            ),
          ),
          const Positioned(
            bottom: 22,
            left: 8,
            child: IgnorePointer(
              child: Text('🦌', style: TextStyle(fontSize: 15)),
            ),
          ),
          const Positioned(
            bottom: 22,
            right: 8,
            child: IgnorePointer(
              child: Text('🎁', style: TextStyle(fontSize: 15)),
            ),
          ),
        ];
      case FourCutFrameDesign.nightLights:
        return const [
          Positioned(
            top: 36,
            right: 12,
            child: Text('✨', style: TextStyle(fontSize: 15)),
          ),
        ];
      case FourCutFrameDesign.loserCare:
        return const [
          Positioned(
            top: 8,
            right: 12,
            child: Text('🩹', style: TextStyle(fontSize: 16)),
          ),
        ];
      default:
        return const [];
    }
  }

  Widget _buildLogoFreeHeader({
    required TeamMemeProfile profile,
    required TeamMemeProfile oppProfile,
    required String teamKor,
    required Color teamColor,
    required Color oppColor,
    required bool isStrip,
    required FourCutFrameDesign design,
  }) {
    final String leftLabel;
    switch (design) {
      case FourCutFrameDesign.receipt:
        leftLabel = 'ilu BASEBALL RECEIPT';
        break;
      case FourCutFrameDesign.springCherry:
        leftLabel = '🌸 SPRING OPENING';
        break;
      case FourCutFrameDesign.summerWater:
        leftLabel = '🌊 SUMMER BASEBALL';
        break;
      case FourCutFrameDesign.autumnPostseason:
        leftLabel = '🍁 AUTUMN BASEBALL';
        break;
      case FourCutFrameDesign.winter:
        leftLabel = '❄️ WINTER STOVE';
        break;
      case FourCutFrameDesign.christmas:
        leftLabel = '';
        break;
      case FourCutFrameDesign.christmasSanta:
      case FourCutFrameDesign.christmasSantaRed:
      case FourCutFrameDesign.christmasSleigh:
      case FourCutFrameDesign.springCherryPhoto:
      case FourCutFrameDesign.summerOceanPhoto:
      case FourCutFrameDesign.summerWavePhoto:
      case FourCutFrameDesign.autumnMaplePhoto:
      case FourCutFrameDesign.winterForestPhoto:
      case FourCutFrameDesign.winterSparklePhoto:
      case FourCutFrameDesign.holidayGoldTreePhoto:
      case FourCutFrameDesign.halloweenNightPhoto:
      case FourCutFrameDesign.fireworksNightPhoto:
        leftLabel = 'SANTA EDITION';
        break;
      case FourCutFrameDesign.nightLights:
        leftLabel = '🌙 NIGHT GAME';
        break;
      case FourCutFrameDesign.splitRival:
        leftLabel = '${profile.code} × ${oppProfile.code}';
        break;
      case FourCutFrameDesign.loserCare:
        leftLabel = '🩹 졌잘싸 멘탈 케어';
        break;
      default:
        leftLabel = design.isStadium
            ? '📍 ${profile.stadiumName}'
            : design.isMeme
            ? 'inning film'
            : '';
    }
    if (leftLabel.isEmpty) {
      return const SizedBox.shrink();
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: isStrip ? 7 : 9,
              vertical: 3.5,
            ),
            decoration: BoxDecoration(
              color: design.isStadium
                  ? Colors.white.withValues(alpha: 0.92)
                  : const Color(0xFF111827),
              borderRadius: BorderRadius.circular(999),
              boxShadow: design.isStadium
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 6,
                      ),
                    ]
                  : null,
            ),
            child: Text(
              leftLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: isStrip ? 8 : 9,
                fontWeight: FontWeight.w900,
                fontStyle: design.isMeme ? FontStyle.italic : FontStyle.normal,
                color: design.isStadium
                    ? const Color(0xFF111827)
                    : Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMemeOverlayStack({
    required Widget child,
    required TeamMemeProfile profile,
    required Color teamColor,
    required bool isStrip,
    required FourCutFrameDesign design,
    required FourCutLayout layout,
  }) {
    final isStrip1x3 = layout == FourCutLayout.strip1x3;
    final bubbleAlign =
        isStrip1x3 ? const Alignment(0, 0.34) : Alignment.center;
    if (!design.isMeme &&
        design != FourCutFrameDesign.stadiumHybrid &&
        design != FourCutFrameDesign.splitRival &&
        design != FourCutFrameDesign.loserCare) {
      return child;
    }

    late final String topText;
    late final String midText;
    late final String bottomText;
    bool topAccent = true;

    switch (design) {
      case FourCutFrameDesign.yaalmot:
        topText = '여름은 더운데 가을에 야구하면 안 돼?';
        midText = '못하는데 왜 팬이야?';
        bottomText = profile.yaalmotExtra;
        topAccent = false;
        break;
      case FourCutFrameDesign.seungyo:
        topText = profile.seungyo[0];
        midText = profile.seungyo[2];
        bottomText = profile.seungyo[3];
        break;
      case FourCutFrameDesign.mukbang:
        topText = profile.mukbang[0];
        midText = profile.mukbang[2];
        bottomText = profile.mukbang[3];
        topAccent = false;
        break;
      case FourCutFrameDesign.bias:
        topText = profile.bias[0];
        midText = profile.bias[2];
        bottomText = profile.bias[3];
        break;
      case FourCutFrameDesign.diehard:
        topText = profile.diehard[0];
        midText = profile.diehard[2];
        bottomText = profile.diehard[3];
        break;
      case FourCutFrameDesign.chatMeme:
        return _buildChatMemeOverlay(
          child,
          teamColor: teamColor,
          isStrip: isStrip,
        );
      case FourCutFrameDesign.againStadium:
        return _buildAgainStadiumOverlay(
          child,
          teamColor: teamColor,
          isStrip: isStrip,
          alignment: bubbleAlign,
        );
      case FourCutFrameDesign.openingMeme:
        return _buildCenterMemeBubbleOverlay(
          child,
          text: '개막 하라 했지\n개 막하라 안했는데',
          bgColor: Colors.white,
          borderColor: const Color(0xFF111827),
          textColor: const Color(0xFF111827),
          isStrip: isStrip,
          alignment: bubbleAlign,
        );
      case FourCutFrameDesign.noWalkMeme:
        return _buildCenterMemeBubbleOverlay(
          child,
          text: '마음 · 인감도장 · 볼넷 ✕',
          bgColor: Colors.white,
          borderColor: const Color(0xFFDC2626),
          textColor: const Color(0xFFDC2626),
          isStrip: isStrip,
          alignment: bubbleAlign,
        );
      case FourCutFrameDesign.viewerHardMeme:
        return _buildCenterMemeBubbleOverlay(
          child,
          text: '보는 내가\n더 고생이네',
          bgColor: Colors.white,
          borderColor: const Color(0xFF111827),
          textColor: const Color(0xFF111827),
          isStrip: isStrip,
          alignment: bubbleAlign,
        );
      case FourCutFrameDesign.unfairBaseball:
        return _buildCenterMemeBubbleOverlay(
          child,
          text: '삼진 당한건 넌데\n힘든건 난지..',
          bgColor: const Color(0xFF0E0E10),
          borderColor: const Color(0xFFEF4444),
          textColor: Colors.white,
          isStrip: isStrip,
          alignment: bubbleAlign,
        );
      case FourCutFrameDesign.stadiumHybrid:
        topText = profile.stadiumMeme;
        midText = profile.stadiumSubMeme;
        bottomText = '';
        break;
      case FourCutFrameDesign.splitRival:
        topText = '';
        midText = '타팀 친구랑 같이 직관 중 🤝';
        bottomText = '';
        break;
      case FourCutFrameDesign.loserCare:
        topText = '졌지만 치킨은 맛있었다 🍗';
        midText = '내일 이기면 그만이야 🥹';
        bottomText = '';
        break;
      default:
        return child;
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        if (topText.isNotEmpty)
          Positioned(
            top: -7,
            left: isStrip ? 4 : 8,
            child: _buildSpeechBubble(
              topText,
              borderColor: topAccent ? teamColor : const Color(0xFF111827),
              textColor: topAccent ? teamColor : const Color(0xFF111827),
              isStrip: isStrip,
            ),
          ),
        Positioned.fill(
          child: IgnorePointer(
            child: Align(
              alignment: bubbleAlign,
              child: _buildSpeechBubble(
                midText,
                borderColor: design == FourCutFrameDesign.stadiumHybrid
                    ? teamColor
                    : const Color(0xFFB45309),
                textColor: design == FourCutFrameDesign.stadiumHybrid
                    ? teamColor
                    : const Color(0xFF92400E),
                bgColor: design == FourCutFrameDesign.stadiumHybrid
                    ? Colors.white
                    : const Color(0xFFFFFBEB),
                isStrip: isStrip,
              ),
            ),
          ),
        ),
        if (bottomText.isNotEmpty)
          Positioned(
            bottom: -7,
            right: isStrip ? 4 : 8,
            child: _buildSpeechBubble(
              bottomText,
              borderColor: teamColor,
              textColor: teamColor,
              isStrip: isStrip,
            ),
          ),
      ],
    );
  }

  Widget _buildSpeechBubble(
    String text, {
    required Color borderColor,
    required Color textColor,
    Color bgColor = Colors.white,
    required bool isStrip,
  }) {
    return Container(
      constraints: BoxConstraints(maxWidth: isStrip ? 156 : 230),
      padding: EdgeInsets.symmetric(
        horizontal: isStrip ? 6 : 8,
        vertical: isStrip ? 2.5 : 3.5,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor, width: 1.3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: isStrip ? 7.5 : 8.5,
          fontWeight: FontWeight.w800,
          color: textColor,
          height: 1.15,
        ),
      ),
    );
  }

  /// DIY 프레임 위에 로고 위치 교체 + 공식 워터마크 + 드래그 가능한 스티커/말풍선 레이어 렌더링
  Widget _buildDiyCustomFrameWrapper({
    required Widget frameBody,
    required double frameWidth,
    required bool isStrip,
    required bool isLightFrame,
  }) {
    final bg = _diyUseCustomBgColor
        ? _diyBgColor
        : (isLightFrame ? Colors.white : const Color(0xFF111827));
    final isDark = _diyUseCustomBgColor
        ? _diyBgColor.computeLuminance() < 0.45
        : !isLightFrame;
    final ink = isDark ? const Color(0xFFF4F4F2) : const Color(0xFF141414);

    Widget logoPill() => Text(
      'inning film',
      style: TextStyle(
        fontSize: isStrip ? 10.0 : 11.5,
        fontWeight: FontWeight.w900,
        fontStyle: FontStyle.italic,
        letterSpacing: -0.3,
        color: ink,
        height: 1.0,
      ),
    );

    Widget stickerContent(DiyStickerItem s) {
      if (s.assetPath != null) {
        final img = Image.asset(
          s.assetPath!,
          width: 48,
          height: 48,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        );
        if (!isDark) return img;
        return Stack(
          alignment: Alignment.center,
          children: [
            Transform.translate(
              offset: const Offset(0.9, 0),
              child: ColorFiltered(
                colorFilter: const ColorFilter.mode(
                  Colors.white,
                  BlendMode.srcIn,
                ),
                child: img,
              ),
            ),
            Transform.translate(
              offset: const Offset(-0.9, 0),
              child: ColorFiltered(
                colorFilter: const ColorFilter.mode(
                  Colors.white,
                  BlendMode.srcIn,
                ),
                child: img,
              ),
            ),
            Transform.translate(
              offset: const Offset(0, 0.9),
              child: ColorFiltered(
                colorFilter: const ColorFilter.mode(
                  Colors.white,
                  BlendMode.srcIn,
                ),
                child: img,
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -0.9),
              child: ColorFiltered(
                colorFilter: const ColorFilter.mode(
                  Colors.white,
                  BlendMode.srcIn,
                ),
                child: img,
              ),
            ),
            img,
          ],
        );
      }
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: ink, width: 1.4),
        ),
        child: Text(
          s.badgeText ?? '',
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w900,
            color: ink,
          ),
        ),
      );
    }

    Widget bubbleContent(DiyBubbleItem b) {
      final radius = switch (b.style) {
        DiyBubbleStyle.oval => 999.0,
        DiyBubbleStyle.pill => 9.0,
        DiyBubbleStyle.tag => 2.5,
      };
      return Transform.scale(
        scale: b.scale.clamp(0.6, 1.8),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 148),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: const Color(0xFF141414), width: 1.3),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 4,
                offset: const Offset(0, 1.5),
              ),
            ],
          ),
          child: Text(
            b.text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF141414),
              height: 1.24,
            ),
          ),
        ),
      );
    }

    Widget wrapDraggable({
      required String id,
      required Offset offset,
      required Widget child,
      required ValueChanged<Offset> onMove,
      required VoidCallback onDelete,
    }) {
      final selected = _selectedDiyItemId == id && !_isExporting;
      return Positioned(
        left: offset.dx,
        top: offset.dy,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _selectedDiyItemId = id),
          onPanUpdate: (d) => setState(() {
            _selectedDiyItemId = id;
            onMove(offset + d.delta);
          }),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                decoration: selected
                    ? BoxDecoration(
                        border: Border.all(
                          color: const Color(0xFF0284C7),
                          width: 1.4,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      )
                    : null,
                child: child,
              ),
              if (selected)
                Positioned(
                  top: -9,
                  right: -9,
                  child: GestureDetector(
                    onTap: () => setState(() {
                      onDelete();
                      if (_selectedDiyItemId == id) _selectedDiyItemId = null;
                    }),
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: const BoxDecoration(
                        color: Color(0xFF0F172A),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.close_rounded,
                        size: 11,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: _selectedDiyItemId != null
          ? () => setState(() => _selectedDiyItemId = null)
          : null,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          frameBody,

          // 상단/하단 중앙 로고 위치 오버레이
          if (_diyLogoPosition != DiyLogoPosition.hidden)
            Positioned(
              top: _diyLogoPosition == DiyLogoPosition.bottomCenter ? null : 8,
              bottom: _diyLogoPosition == DiyLogoPosition.bottomCenter
                  ? (_diyShowWatermark ? 26 : 10)
                  : null,
              left: 10,
              right: 10,
              child: IgnorePointer(
                child: Align(
                  alignment: switch (_diyLogoPosition) {
                    DiyLogoPosition.topLeft => Alignment.centerLeft,
                    DiyLogoPosition.topCenter => Alignment.center,
                    DiyLogoPosition.topRight => Alignment.centerRight,
                    DiyLogoPosition.bottomCenter => Alignment.center,
                    DiyLogoPosition.hidden => Alignment.centerLeft,
                  },
                  child: logoPill(),
                ),
              ),
            ),

          // 공식 하단 워터마크 (`TAKE A inningfilm` / `ilu`)
          if (_diyShowWatermark)
            Positioned(
              bottom: 6,
              left: 12,
              right: 12,
              child: IgnorePointer(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          'TAKE A ',
                          style: TextStyle(
                            fontSize: isStrip ? 6.0 : 6.8,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.9,
                            color: ink.withValues(alpha: 0.88),
                          ),
                        ),
                        Text(
                          'inningfilm',
                          style: TextStyle(
                            fontSize: isStrip ? 7.8 : 9.0,
                            fontWeight: FontWeight.w900,
                            fontStyle: FontStyle.italic,
                            letterSpacing: -0.2,
                            color: ink,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'ilu',
                      style: TextStyle(
                        fontSize: isStrip ? 8.4 : 9.6,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                        color: ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 드래그 가능한 스티커 레이어
          for (int i = 0; i < _diyStickers.length; i++)
            wrapDraggable(
              id: _diyStickers[i].id,
              offset: _diyStickers[i].offset,
              child: stickerContent(_diyStickers[i]),
              onMove: (next) =>
                  _diyStickers[i] = _diyStickers[i].copyWith(offset: next),
              onDelete: () => _diyStickers.removeAt(i),
            ),

          // 드래그 가능한 화이트 고정 말풍선 레이어
          for (int i = 0; i < _diyBubbles.length; i++)
            wrapDraggable(
              id: _diyBubbles[i].id,
              offset: _diyBubbles[i].offset,
              child: bubbleContent(_diyBubbles[i]),
              onMove: (next) =>
                  _diyBubbles[i] = _diyBubbles[i].copyWith(offset: next),
              onDelete: () => _diyBubbles.removeAt(i),
            ),
        ],
      ),
    );
  }

  /// A안: "혹시 야구선수예요?" 야구톡 메신저 말풍선 밈 프레임 (모든 레이아웃 대응)
  Widget _buildChatMemeOverlay(
    Widget child, {
    required Color teamColor,
    required bool isStrip,
  }) {
    final bubbleFg = teamColor.computeLuminance() < 0.45
        ? Colors.white
        : const Color(0xFF0F172A);
    final grayBg = const Color(0xFFECEEF2);
    final fs = isStrip ? 6.8 : 7.8;

    Widget chatBubble(String text, {required bool isMine}) {
      return Container(
        constraints: BoxConstraints(maxWidth: isStrip ? 116 : 165),
        padding: EdgeInsets.symmetric(
          horizontal: isStrip ? 6 : 8,
          vertical: isStrip ? 2.5 : 3.5,
        ),
        decoration: BoxDecoration(
          color: isMine ? teamColor : grayBg,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(10),
            topRight: const Radius.circular(10),
            bottomLeft: Radius.circular(isMine ? 10 : 3),
            bottomRight: Radius.circular(isMine ? 3 : 10),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 5,
              offset: const Offset(0, 1.5),
            ),
          ],
        ),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: fs,
            fontWeight: FontWeight.w800,
            color: isMine ? bubbleFg : const Color(0xFF1F2937),
            height: 1.15,
          ),
        ),
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: -8,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFFDCE2EC)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 4,
                      offset: const Offset(0, 1.5),
                    ),
                  ],
                ),
                child: Text(
                  '야구에 진심인 사람들',
                  style: TextStyle(
                    fontSize: isStrip ? 6.5 : 7.2,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF141923),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: isStrip ? 14 : 12,
          left: isStrip ? 4 : 6,
          child: IgnorePointer(
            child: chatBubble('어디가요?', isMine: false),
          ),
        ),
        Positioned(
          top: isStrip ? 30 : 30,
          right: isStrip ? 4 : 6,
          child: IgnorePointer(
            child: chatBubble('야구 보러,,', isMine: true),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: Align(
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.only(left: isStrip ? 4 : 6),
                      child: chatBubble('내일은 뭐해요?', isMine: false),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: EdgeInsets.only(right: isStrip ? 4 : 6),
                      child: chatBubble('야구,,봐,,,', isMine: true),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: isStrip ? 26 : 28,
          left: isStrip ? 4 : 6,
          child: IgnorePointer(
            child: chatBubble('혹시 야구선수예요?', isMine: false),
          ),
        ),
        Positioned(
          bottom: -8,
          left: isStrip ? 4 : 8,
          right: isStrip ? 4 : 8,
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.fromLTRB(9, 3, 3, 3),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0xFFD5DCE6), width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '너도 야구,,,,할래,,,,?',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isStrip ? 6.8 : 7.8,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1F2937),
                      ),
                    ),
                  ),
                  Container(
                    width: isStrip ? 14 : 16,
                    height: isStrip ? 14 : 16,
                    decoration: BoxDecoration(
                      color: teamColor,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.arrow_upward_rounded,
                      size: isStrip ? 9 : 10.5,
                      color: bubbleFg,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// B안: "님 또 야구장 가셨어요? 넹ㅎ" 스티커 말풍선 밈 프레임 (모든 레이아웃 대응)
  Widget _buildAgainStadiumOverlay(
    Widget child, {
    required Color teamColor,
    required bool isStrip,
    Alignment alignment = Alignment.center,
  }) {
    final replyFg = teamColor.computeLuminance() < 0.45
        ? Colors.white
        : const Color(0xFF0F172A);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: -8,
          left: isStrip ? 2 : 6,
          child: IgnorePointer(
            child: Transform.rotate(
              angle: -0.04,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isStrip ? 7 : 10,
                  vertical: isStrip ? 2.5 : 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: const Color(0xFF1E293B),
                    width: 1.3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.14),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  '님 또 야구장 가셨어요?',
                  style: TextStyle(
                    fontSize: isStrip ? 7.0 : 8.2,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF141923),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: -8,
          right: isStrip ? 2 : 6,
          child: IgnorePointer(
            child: Transform.rotate(
              angle: 0.06,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isStrip ? 8 : 11,
                  vertical: isStrip ? 2.5 : 4,
                ),
                decoration: BoxDecoration(
                  color: teamColor,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white, width: 1.4),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  '넹ㅎ',
                  style: TextStyle(
                    fontSize: isStrip ? 7.5 : 8.8,
                    fontWeight: FontWeight.w900,
                    color: replyFg,
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: Align(
              alignment: alignment,
              child: Transform.rotate(
                angle: -0.1,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isStrip ? 9 : 12,
                    vertical: isStrip ? 3 : 4.5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: const Color(0xFF1F9D55),
                      width: 2.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.16),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Text(
                    '짜잔',
                    style: TextStyle(
                      fontSize: isStrip ? 8.5 : 10.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                      color: const Color(0xFF1D4ED8),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// 방향 B: 캐릭터 없이 중앙에 딱 하나의 큰 말풍선을 얹는 밈 오버레이 (전 레이아웃 대응)
  Widget _buildCenterMemeBubbleOverlay(
    Widget child, {
    required String text,
    required Color bgColor,
    required Color borderColor,
    required Color textColor,
    required bool isStrip,
    Alignment alignment = Alignment.center,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: Align(
              alignment: alignment,
              child: Transform.rotate(
                angle: -0.045,
                child: Container(
                  constraints: BoxConstraints(maxWidth: isStrip ? 168 : 228),
                  padding: EdgeInsets.symmetric(
                    horizontal: isStrip ? 11 : 14,
                    vertical: isStrip ? 6 : 8,
                  ),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: borderColor, width: 2.0),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.18),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Text(
                    text,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: isStrip ? 9.2 : 10.8,
                      fontWeight: FontWeight.w900,
                      color: textColor,
                      height: 1.28,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
