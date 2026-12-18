import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/dakku_layer_model.dart';
import 'package:lockerroom/model/team_model.dart';
import 'package:lockerroom/page/intution_record/four_cut_camera_guide_page.dart';
import 'package:lockerroom/page/intution_record/widgets/dakku_sticker_widget.dart';
import 'package:lockerroom/page/intution_record/widgets/game_schedule_picker_sheet.dart';
import 'package:lockerroom/page/intution_record/widgets/jersey_back_stage_layer.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/services/dev_analytics_service.dart';
import 'package:lockerroom/provider/ticket_book_provider.dart';
import 'package:lockerroom/widgets/ilu_share_card.dart';
import 'package:lockerroom/widgets/team_wordmark.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toastification/toastification.dart';

enum FourCutLayout {
  strip1x3('1×3 스트립', isPro: false),
  strip('1×4 스트립', isPro: false),
  grid('2×2 그리드', isPro: false),
  grid2x3('2×3 그리드', isPro: true),
  landscape2x2('가로 2×2', isPro: true),
  landscape1plus3('가로 1+3', isPro: true);

  final String label;
  final bool isPro;
  const FourCutLayout(this.label, {required this.isPro});

  int get cutCount {
    switch (this) {
      case FourCutLayout.strip1x3:
        return 3;
      case FourCutLayout.grid2x3:
        return 6;
      default:
        return 4;
    }
  }

  bool get isNarrowStrip => this == strip1x3 || this == strip;
  bool get isLandscape => this == landscape2x2 || this == landscape1plus3;

  String get subLabel {
    switch (this) {
      case FourCutLayout.strip1x3:
        return '3컷 슬림';
      case FourCutLayout.strip:
        return '2×6 네컷';
      case FourCutLayout.grid:
        return '4×6 정석';
      case FourCutLayout.grid2x3:
        return '6컷 세로';
      case FourCutLayout.landscape2x2:
        return '4컷 가로';
      case FourCutLayout.landscape1plus3:
        return '비대칭 4컷';
    }
  }
}

enum FourCutFrameDesign {
  classic('기본 클린'),
  yaalmot('야알못 팩폭'),
  seungyo('직관 승요'),
  mukbang('먹방·굿즈'),
  bias('최애 앓이'),
  diehard('찐팬 어록'),
  stadiumGlass('구장 글래스'),
  stadiumCrisp('구장 폴라'),
  stadiumHybrid('구장 실밥'),
  toploader('탑로더 데코'),
  washiDiary('다꾸 마테'),
  receipt('직관 영수증'),
  nightLights('나이트 게임'),
  springCherry('개막 벚꽃'),
  summerWater('서머 워터'),
  autumnPostseason('가을야구'),
  splitRival('타팀 반반'),
  loserCare('패요 위로'),
  signaturePosition('포지션 시그니처'),
  customJersey('최애 유니폼'),
  customPhoto('내 배경 DIY');

  final String label;
  const FourCutFrameDesign(this.label);

  bool get isMeme =>
      this == yaalmot ||
      this == seungyo ||
      this == mukbang ||
      this == bias ||
      this == diehard;

  bool get isStadium =>
      this == stadiumGlass || this == stadiumCrisp || this == stadiumHybrid;

  bool get isSpecialTheme =>
      this == toploader ||
      this == washiDiary ||
      this == receipt ||
      this == nightLights ||
      this == springCherry ||
      this == summerWater ||
      this == autumnPostseason ||
      this == splitRival ||
      this == loserCare ||
      this == signaturePosition ||
      this == customJersey ||
      this == customPhoto;

  bool get supportsBaseTone =>
      this != splitRival &&
      this != springCherry &&
      this != summerWater &&
      this != autumnPostseason &&
      this != signaturePosition &&
      this != customPhoto;

  String get category {
    if (isMeme) return 'meme';
    if (isStadium) return 'stadium';
    if (isSpecialTheme) return 'special';
    return 'basic';
  }

  String get description {
    switch (this) {
      case FourCutFrameDesign.classic:
        return '깔끔한 솔리드 · 팀 컬러';
      case FourCutFrameDesign.yaalmot:
        return '포토이즘 오마주 · 팩폭 말풍선';
      case FourCutFrameDesign.seungyo:
        return '구단별 승요 밈 + 9회말 텐션';
      case FourCutFrameDesign.mukbang:
        return '먹산·크림새우·유니폼 플렉스';
      case FourCutFrameDesign.bias:
        return '소프트 팀 틴트 + 최애 응원';
      case FourCutFrameDesign.diehard:
        return '팀 컬러 배지 + 찐팬 선언';
      case FourCutFrameDesign.stadiumGlass:
        return '소프트 블러 + 화이트 글래스';
      case FourCutFrameDesign.stadiumCrisp:
        return '선명한 구장 전경 + 폴라로이드';
      case FourCutFrameDesign.stadiumHybrid:
        return '구장 + 팀 컬러 + 빨간 실밥';
      case FourCutFrameDesign.toploader:
        return '홀로그램 보더 + 리본·하트 데코';
      case FourCutFrameDesign.washiDiary:
        return '크림 모눈노트 + 구단 마스킹테이프';
      case FourCutFrameDesign.receipt:
        return '감열 영수증 체크리스트 + 바코드';
      case FourCutFrameDesign.nightLights:
        return '야간 라이트 보케 + 네온 라인';
      case FourCutFrameDesign.springCherry:
        return '연핑크 블라썸 + 벚꽃 잎 흩날림';
      case FourCutFrameDesign.summerWater:
        return '아이스 블루 + 시원한 여름 직관';
      case FourCutFrameDesign.autumnPostseason:
        return '웜 골드·단풍 틴트 + 가을야구';
      case FourCutFrameDesign.splitRival:
        return '내 팀 × 상대 팀 컬러 반반 분할';
      case FourCutFrameDesign.loserCare:
        return '졌잘싸 치킨 위로 + 반창고 밈';
      case FourCutFrameDesign.signaturePosition:
        return '포토시그니처 × 타자·포수·투수';
      case FourCutFrameDesign.customJersey:
        return '다이컷 토퍼 · 내 최애 등번호 마킹';
      case FourCutFrameDesign.customPhoto:
        return '내 갤러리 사진 + 블러·틴트 커스텀';
    }
  }

  String get badge {
    switch (this) {
      case FourCutFrameDesign.classic:
        return '기본';
      case FourCutFrameDesign.yaalmot:
        return '인기';
      case FourCutFrameDesign.seungyo:
        return '공감';
      case FourCutFrameDesign.mukbang:
        return '여덕 PICK';
      case FourCutFrameDesign.bias:
        return '덕질용';
      case FourCutFrameDesign.diehard:
        return '구단특화';
      case FourCutFrameDesign.stadiumGlass:
        return '감성';
      case FourCutFrameDesign.stadiumCrisp:
        return '직관인증';
      case FourCutFrameDesign.stadiumHybrid:
        return '실밥';
      case FourCutFrameDesign.toploader:
        return '포카';
      case FourCutFrameDesign.washiDiary:
        return '다꾸';
      case FourCutFrameDesign.receipt:
        return '트렌드';
      case FourCutFrameDesign.nightLights:
        return '야간';
      case FourCutFrameDesign.springCherry:
        return '봄';
      case FourCutFrameDesign.summerWater:
        return '여름';
      case FourCutFrameDesign.autumnPostseason:
        return '가을';
      case FourCutFrameDesign.splitRival:
        return '2인직관';
      case FourCutFrameDesign.loserCare:
        return '졌잘싸';
      case FourCutFrameDesign.signaturePosition:
        return '캐릭터';
      case FourCutFrameDesign.customJersey:
        return '유니폼';
      case FourCutFrameDesign.customPhoto:
        return 'DIY';
    }
  }
}

enum FourCutTheme {
  team('구단 컬러'),
  pastel('파스텔'),
  white('클린 화이트'),
  cream('레트로 크림'),
  dark('다크 필름');

  final String label;
  const FourCutTheme(this.label);
}

enum _TopBadgeStyle { english, korean, nickname, hidden }

enum _PositionCharacter {
  pitcher('투수', 'assets/images/characters/pitcher.png'),
  batter('타자', 'assets/images/characters/batter.png'),
  catcher('포수', 'assets/images/characters/catcher.png');

  final String label;
  final String assetPath;
  const _PositionCharacter(this.label, this.assetPath);
}

enum _JerseyTopperMode {
  both('2벌 (홈+어웨이)'),
  home('1벌 (홈)'),
  away('1벌 (어웨이)');

  final String label;
  const _JerseyTopperMode(this.label);
}

enum _CustomPhotoTint {
  glass('화이트'),
  cream('크림'),
  team('구단컬러'),
  dark('다크'),
  none('원본');

  final String label;
  const _CustomPhotoTint(this.label);
}

enum _CustomCutBorder {
  white('클린 화이트'),
  shadow('섀도우'),
  team('구단 라인'),
  none('노테두리');

  final String label;
  const _CustomCutBorder(this.label);
}

class _CustomPhotoPreset {
  final String id;
  final String name;
  final String imagePath;
  final double blur;
  final double zoom;
  final int tintIndex;
  final double tintOpacity;
  final int borderIndex;
  final int layoutIndex;

  const _CustomPhotoPreset({
    required this.id,
    required this.name,
    required this.imagePath,
    required this.blur,
    required this.zoom,
    required this.tintIndex,
    required this.tintOpacity,
    required this.borderIndex,
    this.layoutIndex = 2,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'imagePath': imagePath,
    'blur': blur,
    'zoom': zoom,
    'tintIndex': tintIndex,
    'tintOpacity': tintOpacity,
    'borderIndex': borderIndex,
    'layoutIndex': layoutIndex,
  };

  factory _CustomPhotoPreset.fromJson(Map<String, dynamic> json) {
    return _CustomPhotoPreset(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '내 프레임',
      imagePath: json['imagePath'] as String? ?? '',
      blur: (json['blur'] as num?)?.toDouble() ?? 4.0,
      zoom: (json['zoom'] as num?)?.toDouble() ?? 1.05,
      tintIndex: (json['tintIndex'] as int?) ?? 0,
      tintOpacity: (json['tintOpacity'] as num?)?.toDouble() ?? 0.55,
      borderIndex: (json['borderIndex'] as int?) ?? 0,
      layoutIndex: (json['layoutIndex'] as int?) ?? FourCutLayout.grid.index,
    );
  }
}

class _TeamMemeProfile {
  final String code;
  final String nick;
  final String stadiumName;
  final String stadiumEng;
  final String stadiumAsset;
  final Color softTint;
  final String yaalmotExtra;
  final List<String> seungyo;
  final List<String> mukbang;
  final List<String> bias;
  final List<String> diehard;
  final String stadiumMeme;
  final String stadiumSubMeme;

  const _TeamMemeProfile({
    required this.code,
    required this.nick,
    required this.stadiumName,
    required this.stadiumEng,
    required this.stadiumAsset,
    required this.softTint,
    required this.yaalmotExtra,
    required this.seungyo,
    required this.mukbang,
    required this.bias,
    required this.diehard,
    required this.stadiumMeme,
    required this.stadiumSubMeme,
  });
}

_TeamMemeProfile _resolveTeamMemeProfile(TeamModel? team) {
  final key = '${team?.name ?? ''} ${team?.symplename ?? ''}'.toUpperCase();
  if (key.contains('LG') || key.contains('트윈스') || key.contains('엘지')) {
    return const _TeamMemeProfile(
      code: 'LG TWINS',
      nick: '무적 LG · 엘린이',
      stadiumName: '잠실 야구장',
      stadiumEng: 'JAMSIL BASEBALL STADIUM',
      stadiumAsset: 'assets/images/stadium/jamsil.jpg',
      softTint: Color(0xFFFDF2F6),
      yaalmotExtra: '유광잠바는 여름에도 입고 다니는 거야?',
      seungyo: [
        '무적 LG! 오늘 잠실은 우리 거',
        '신바람 야구 제대로 터졌다 🔥',
        '오늘도 트윈스 승요 출근',
        '9회말에도 심장 쫄깃 ✨',
      ],
      mukbang: [
        '잠실 매점 털고 직관 시작 🍗',
        '유광잠바 플렉스 완료 🔥',
        '티켓값보다 먹거리값이 더 나옴',
        '포카 교환 구합니다 🙏',
      ],
      bias: [
        '엘린이 때부터 평생 트윈스',
        '오늘 선발 우리 에이스 ✨',
        '수비 실화냐... 오늘도 앓이 중',
        '무적 LG 내 마음속 MVP',
      ],
      diehard: [
        '내 심장은 크림슨 레드 ❤️',
        '유광잠바 입을 계절이 온다',
        '무적 LG! 올해도 우승 가자',
        'LG TWINS × ILU 4CUT',
      ],
      stadiumMeme: '무적 LG! 오늘 잠실은 우리 거',
      stadiumSubMeme: '유광잠바 입을 계절이 온다 🔥',
    );
  }
  if (key.contains('한화') || key.contains('HANWHA') || key.contains('이글스')) {
    return const _TeamMemeProfile(
      code: 'HANWHA',
      nick: '마리한화 · 행복야구',
      stadiumName: '대전 한화생명 볼파크',
      stadiumEng: 'DAEJEON BALLPARK',
      stadiumAsset: 'assets/images/stadium/daejeon.jpg',
      softTint: Color(0xFFFFF4ED),
      yaalmotExtra: '왜 이기든 지든 "행복합니다" 노래 불러?',
      seungyo: [
        '나는 행복합니다... 한화라서 🥹',
        '마리한화 중독은 약도 없음',
        '이글스 불꽃 투혼 가보자고 🔥',
        '오늘 직관 승요 대성공!',
      ],
      mukbang: [
        '대전 빵지순례 + 직관 먹방 🥖',
        '성심당 들렀다 야구장 출근',
        '오렌지 굿즈 또 질렀다 🧡',
        '치맥 앞에서는 모두가 행복',
      ],
      bias: [
        '불꽃 이글스 내 최애 등판 ✨',
        '안타 하나만 제발... 🥹',
        '수비 하나에 심장 멎는 중',
        '수리만큼 귀여운 우리 선수',
      ],
      diehard: [
        '나는 행복합니다 한화 팬이라서 🧡',
        '마리한화 평생 함께해',
        '올해는 진짜 불꽃 가을야구!',
        'HANWHA × ILU 4CUT',
      ],
      stadiumMeme: '나는 행복합니다... 한화라서 🥹',
      stadiumSubMeme: '대전 빵지순례 + 직관 풀코스 🥖',
    );
  }
  if (key.contains('KIA') || key.contains('기아') || key.contains('타이거즈')) {
    return const _TeamMemeProfile(
      code: 'KIA TIGERS',
      nick: '최강 기아 · 갸린이',
      stadiumName: '광주-기아 챔피언스 필드',
      stadiumEng: 'CHAMPIONS FIELD',
      stadiumAsset: 'assets/images/stadium/kia.jpg',
      softTint: Color(0xFFFFF1F2),
      yaalmotExtra: '타율보다 응원가 춤이 더 바빠 보여!',
      seungyo: [
        '최강 KIA! 오늘도 삐끼삐끼 추자',
        '챔필 승요 도장 꾹 찍고 감 ✨',
        '호랑이 기운이 솟아나요 🐯',
        '9회말 역전 극장 상영 중',
      ],
      mukbang: [
        '챔필 먹거리 도장깨기 🍗',
        '갸레기 출동! 배불러야 응원됨',
        '어흥 유니폼 이번 시즌만 3벌째',
        '포카 뽑기 대성공 🐯',
      ],
      bias: [
        '갸린이 시절부터 찐호랑이 ❤️',
        '오늘 최애 홈런 예약 완료 ✨',
        '수비 미쳤다 오늘도 반함',
        '내 마음속 영원한 MVP',
      ],
      diehard: [
        '최강 기아! 타이거즈 포에버 🐯',
        '챔피언스 필드 출근도장 완료',
        '올해 우승 트로피 우리 거!',
        'KIA TIGERS × ILU 4CUT',
      ],
      stadiumMeme: '최강 KIA! 챔필 승요 출근 🐯',
      stadiumSubMeme: '오늘도 삐끼삐끼 추고 가자 ✨',
    );
  }
  if (key.contains('삼성') || key.contains('SAMSUNG') || key.contains('라이온즈')) {
    return const _TeamMemeProfile(
      code: 'SAMSUNG',
      nick: '푸른 피 · 삼린이',
      stadiumName: '대구 삼성 라이온즈 파크',
      stadiumEng: 'LIONS PARK',
      stadiumAsset: 'assets/images/stadium/lionspark.jpg',
      softTint: Color(0xFFEFF6FF),
      yaalmotExtra: '삼성 팬들은 왜 다 파란색만 입고 와?',
      seungyo: [
        '라팍 승요 오늘도 출근 완료 💙',
        '푸른 사자 군단 역전 가보자고!',
        '9회말 2아웃부터가 진짜다',
        '오늘 라팍 분위기 미쳤다 ✨',
      ],
      mukbang: [
        '라팍 먹방 + 블루존 인증샷 💙',
        '대구 3대 치킨 다 먹고 감 🍗',
        '올드 유니폼 플렉스 성공',
        '포카 예절샷 찍기 딱 좋음',
      ],
      bias: [
        '삼린이 출신 평생 라이온즈 💙',
        '오늘 선발 우리 푸른 에이스 ✨',
        '최애 안타 하나만 제발...',
        '블레오만큼 사랑스러운 팀',
      ],
      diehard: [
        '내 혈관엔 푸른 피가 흐른다 💙',
        '왕조 라이온즈 다시 가보자!',
        '라팍은 나의 제2의 집',
        'SAMSUNG × ILU 4CUT',
      ],
      stadiumMeme: '라팍 블루존 인증샷 완료 💙',
      stadiumSubMeme: '내 혈관엔 푸른 피가 흐른다!',
    );
  }
  if (key.contains('SSG') || key.contains('랜더스') || key.contains('쓱')) {
    return const _TeamMemeProfile(
      code: 'SSG LANDERS',
      nick: '쓱 · 크림새우 맛집',
      stadiumName: '인천 SSG 랜더스필드',
      stadiumEng: 'LANDERS FIELD',
      stadiumAsset: 'assets/images/stadium/landersfelid.jpg',
      softTint: Color(0xFFFFF1F2),
      yaalmotExtra: '야구장인데 왜 새우튀김을 제일 먼저 사?',
      seungyo: [
        '오늘도 쓱- 승요 예약 완료 ✨',
        '랜더스필드 9회말 역전 각 🔥',
        '쓱 승리 요정 등장!',
        '오늘 타선 폭발 실화냐',
      ],
      mukbang: [
        '랜더스필드 크림새우 안 먹으면 유죄 🍤',
        '직관 = 크림새우 + 치맥 풀코스',
        '랜디 굿즈 또 사버림 ❤️',
        '티켓값 < 먹거리값 100%',
      ],
      bias: [
        '쓱린이 감성 가득 내 최애 ✨',
        '오늘 최애 홈런 치는 날!',
        '수비 미쳤다 오늘도 입덕 연장',
        '랜디보다 귀여운 내 선수',
      ],
      diehard: [
        '오늘도 쓱-스럽게 승리하자 ❤️',
        '랜더스필드 출근도장 완료!',
        '내 마음속 1등 SSG 랜더스',
        'SSG LANDERS × ILU 4CUT',
      ],
      stadiumMeme: '랜더스필드 크림새우 국룰 🍤',
      stadiumSubMeme: '오늘도 쓱- 승요 예약 완료 ✨',
    );
  }
  if (key.contains('롯데') || key.contains('LOTTE') || key.contains('자이언츠')) {
    return const _TeamMemeProfile(
      code: 'LOTTE',
      nick: '부산 갈매기 · 사직 노래방',
      stadiumName: '부산 사직 야구장',
      stadiumEng: 'SAJIK BASEBALL STADIUM',
      stadiumAsset: 'assets/images/stadium/sajik.jpg',
      softTint: Color(0xFFEEF4FA),
      yaalmotExtra: '왜 다들 머리에 주황 봉다리를 쓰고 있어?',
      seungyo: [
        '사직 노래방 개장! 마! 이긴다 🎤',
        '부산 갈매기 오늘 승요 각 ✨',
        '아주라 외치다 목 쉬었음',
        '9회말 기적 가보자고 🔥',
      ],
      mukbang: [
        '사직 야구장 먹방 + 신문지 응원 📰',
        '주황 봉다리 쓰고 치맥 중 🍗',
        '부산 직관 먹거리는 못 참지',
        '롯린이 굿즈 풀장착 완료',
      ],
      bias: [
        '롯린이부터 지금까지 갈매기 💙',
        '오늘 내 최애 홈런 친다 ✨',
        '사직 떼창 들으면 심장 뜀',
        '영원한 내 마음속 MVP',
      ],
      diehard: [
        '마! 살아있네! 부산 갈매기 💙',
        '사직구장 떼창은 세계 최고',
        '올해도 거인 군단과 함께!',
        'LOTTE GIANTS × ILU 4CUT',
      ],
      stadiumMeme: '사직 노래방 개장! 마! 이긴다 🎤',
      stadiumSubMeme: '주황 봉다리 + 신문지 응원 완',
    );
  }
  if (key.contains('NC') || key.contains('다이노스') || key.contains('엔씨')) {
    return const _TeamMemeProfile(
      code: 'NC DINOS',
      nick: '공룡 군단 · 단디',
      stadiumName: '창원 NC파크',
      stadiumEng: 'CHANGWON NC PARK',
      stadiumAsset: 'assets/images/stadium/ncpark.jpg',
      softTint: Color(0xFFEEF3FA),
      yaalmotExtra: '공룡이 왜 야구를 이렇게 잘해?!',
      seungyo: [
        '거침없이 가자! 공룡 승요 🦕',
        '오늘 엔팍 승리 요정 나야 나',
        '9회말 역전 다이노스 가자 ✨',
        '엔팍 직관 승률 100% 도전',
      ],
      mukbang: [
        '엔팍 직관 먹방 + 단디 굿즈 🦕',
        '창원 맛집 찍고 야구장 출근',
        '단디 머리띠 안 사면 손해',
        '치맥과 함께하는 행복 직관',
      ],
      bias: [
        '단디만큼 귀여운 내 최애 ✨',
        '오늘 선발 우리 공룡 에이스',
        '호수비에 오늘도 심쿵 💙',
        '거침없이 안타 날려줘!',
      ],
      diehard: [
        '거침없이 가자! NC 다이노스 🦕',
        '내 심장엔 마린 블루 💙',
        '엔팍 출근도장 오늘도 완료',
        'NC DINOS × ILU 4CUT',
      ],
      stadiumMeme: '거침없이 가자! 엔팍 승요 🦕',
      stadiumSubMeme: '단디 굿즈 풀장착 완료 💙',
    );
  }
  if (key.contains('KT') || key.contains('위즈') || key.contains('케이티')) {
    return const _TeamMemeProfile(
      code: 'KT WIZ',
      nick: '마법사 군단 · 위즈파크',
      stadiumName: '수원 KT 위즈파크',
      stadiumEng: 'SUWON KT WIZ PARK',
      stadiumAsset: 'assets/images/stadium/wizpark.jpg',
      softTint: Color(0xFFF3F4F6),
      yaalmotExtra: '야구 보러 와서 왜 물총 맞고 있어?',
      seungyo: [
        '마법 같은 역전승! 위즈파크 승요 ✨',
        '오늘 마법사 군단 타선 폭발 🔥',
        '9회말 마법이 시작된다',
        '승리 요정 위즈파크 출근 완료',
      ],
      mukbang: [
        '위즈파크 진미통닭은 국룰 🍗',
        '치킨 먹으러 수원 온 거 맞음',
        '빅또리 굿즈 또 질렀다 🖤',
        '워터페스티벌 + 먹방 최고',
      ],
      bias: [
        '빅또리처럼 짜릿한 내 최애 ✨',
        '오늘 선발 우리 마법사 에이스',
        '수비 실화냐... 입덕 1일차',
        '내 마음속 영원한 위즈 MVP',
      ],
      diehard: [
        '마법 같은 팀, KT 위즈 🖤',
        '위즈파크 출근도장 완료!',
        '올해도 마법의 가을야구 가자',
        'KT WIZ × ILU 4CUT',
      ],
      stadiumMeme: '위즈파크 진미통닭은 국룰 🍗',
      stadiumSubMeme: '마법 같은 역전승 가보자고 ✨',
    );
  }
  if (key.contains('키움') || key.contains('KIWOOM') || key.contains('히어로즈')) {
    return const _TeamMemeProfile(
      code: 'KIWOOM',
      nick: '영웅 군단 · 고척돔 쾌적러',
      stadiumName: '서울 고척 스카이돔',
      stadiumEng: 'GOCHEOK SKY DOME',
      stadiumAsset: 'assets/images/stadium/gocheok.jpg',
      softTint: Color(0xFFF9EEF0),
      yaalmotExtra: '여기만 왜 야외가 아니고 시원한 실내야?',
      seungyo: [
        '비 와도 끄떡없는 고척 승요! ❄️',
        '영웅 군단 오늘 역전승 각 🔥',
        '에어컨 아래서 쾌적하게 승리 ✨',
        '9회말 히어로 등장 예정',
      ],
      mukbang: [
        '고척돔 크림새우 먹방 중 🍤',
        '시원한 돔구장 치맥이 최고 ❄️',
        '버건디 유니폼 또 샀어?',
        '턱돌이 굿즈 플렉스 완료',
      ],
      bias: [
        '우승 반지 끼는 날까지 영웅 앓이 💍',
        '오늘 최애 홈런 치고 반짝 ✨',
        '수비 미쳤다... 평생 키움',
        '버건디가 제일 잘 어울리는 내 선수',
      ],
      diehard: [
        '내 심장은 버건디 영웅 군단 ❤️',
        '비 와도 우천취소 없는 고척 최고',
        '히어로즈와 함께라면 어디든!',
        'KIWOOM × ILU 4CUT',
      ],
      stadiumMeme: '비 와도 끄떡없는 고척 승요 ❄️',
      stadiumSubMeme: '에어컨 아래 크림새우 먹는 중 🍤',
    );
  }
  // Default: 두산 베어스
  return const _TeamMemeProfile(
    code: 'DOOSAN',
    nick: '먹산 · 미라클 두산',
    stadiumName: '잠실 야구장',
    stadiumEng: 'JAMSIL BASEBALL STADIUM',
    stadiumAsset: 'assets/images/stadium/jamsil.jpg',
    softTint: Color(0xFFEEF2F8),
    yaalmotExtra: '두산 팬은 다 배고파서 먹산이야?',
    seungyo: [
      '미라클 두산 오늘도 가보자고!',
      '9회말 역전승 각 🔥',
      '오늘 잠실 승요는 나야 나',
      '허슬두에 오늘도 반함 ✨',
    ],
    mukbang: ['먹산 출근 완료 🍗', '먹으러 잠실 온 거 맞음', '야구장 직관 먹방 풀코스', '허슬두 유니폼 또 샀어?'],
    bias: [
      '미라클 두산 에이스 등판 ✨',
      '오늘 최애 홈런 치는 날',
      '수비 미쳤다... 평생 두산',
      '철웅이만큼 귀여운 내 최애',
    ],
    diehard: [
      '먹산이라 불러도 좋아 💙',
      '내 혈관엔 두산 네이비가 흐른다',
      '미라클 두산, 올해도 가을야구',
      'DOOSAN × ILU 4CUT',
    ],
    stadiumMeme: '먹산 잠실 출근 완료 🍗',
    stadiumSubMeme: '미라클 두산 오늘도 가보자고!',
  );
}

class FourCutStudioResult {
  final File compositeFile;
  final List<File?> cutPhotos;
  final FourCutLayout layout;
  final FourCutFrameDesign design;
  final FourCutTheme theme;
  final WordmarkMode wordmarkMode;
  final String sticker;
  final String comment;

  const FourCutStudioResult({
    required this.compositeFile,
    required this.cutPhotos,
    required this.layout,
    this.design = FourCutFrameDesign.classic,
    required this.theme,
    required this.wordmarkMode,
    required this.sticker,
    required this.comment,
  });

  Map<String, dynamic> toConfigMap() => {
    'layout': layout.name,
    'design': design.name,
    'theme': theme.name,
    'wordmarkMode': wordmarkMode.name,
    'sticker': sticker,
    'comment': comment,
  };
}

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

  final List<File?> _photos = List<File?>.filled(6, null);
  final List<bool> _loadingSlots = List<bool>.filled(6, false);
  _PositionCharacter _positionChar = _PositionCharacter.pitcher;
  _JerseyTopperMode _jerseyTopperMode = _JerseyTopperMode.both;
  bool _loadingDialogVisible = false;
  TeamModel? _selectedTeam;
  TeamModel? _opponentTeam;
  bool _pickingOpponent = false;
  WordmarkMode _wordmarkMode = WordmarkMode.english;
  _TopBadgeStyle _badgeStyle = _TopBadgeStyle.english;
  FourCutLayout _layout = FourCutLayout.grid;
  FourCutFrameDesign _design = FourCutFrameDesign.classic;
  FourCutTheme _theme = FourCutTheme.team;
  String _selectedSticker = '🧚‍♀️ 승요 등판';
  int _activeTab = 0; // 0: 프레임, 1: 컬러·구단, 2: 스티커·문구
  bool _isExporting = false;
  List<DakkuLayer> _dakkuLayers = [];
  String? _selectedDakkuLayerId;
  int _dakkuTabIdx = 0; // 0: 야구어록, 1: 구장푸드, 2: 실밥마테

  // 내 배경사진 DIY 상태
  static const String _customPresetsPrefKey = 'four_cut_custom_photo_presets_v1';
  File? _customBgFile;
  double _customBgBlur = 4.0;
  double _customBgZoom = 1.05;
  _CustomPhotoTint _customBgTint = _CustomPhotoTint.glass;
  double _customBgTintOpacity = 0.55;
  _CustomCutBorder _customCutBorder = _CustomCutBorder.white;
  List<_CustomPhotoPreset> _savedCustomPresets = [];
  String? _opponentName;
  String? _dateText;
  String? _myScore;
  String? _oppScore;

  static const List<String> _stickers = [
    '',
    '🧚‍♀️ 승요 등판',
    '🍗 직관 먹방',
    '💖 최애 앓이',
    '📸 포카 인증',
    '🩹 졌잘싸',
    '🎉 끝내기 승!',
    '⚾ 오늘도 출근',
    '🌅 낭만 야구장',
    '✨ 가을야구',
  ];

  static const List<String> _quickComments = [
    '가을야구 직관 완승 💙',
    '오늘도 승요 인증 🔥',
    '직관은 역시 직관이야 ⚾',
    '패요지만 너무 재밌었다 😭',
  ];

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: '직관기록_야구네컷',
      screenClass: 'BaseballFourCutStudioPage',
    );
    FirebaseAnalytics.instance.logEvent(
      name: 'intuition_four_cut_view',
      parameters: {'from_upload': widget.returnFileOnConfirm ? 1 : 0},
    );
    _selectedTeam = widget.initialTeam;
    _opponentName = widget.opponentName;
    _dateText = widget.dateText;
    _myScore = widget.myScore;
    _oppScore = widget.oppScore;
    if (widget.initialLayout != null) _layout = widget.initialLayout!;
    if (widget.initialDesign != null) _design = widget.initialDesign!;
    if (widget.initialTheme != null) _theme = widget.initialTheme!;
    if (widget.initialWordmarkMode != null) {
      _wordmarkMode = widget.initialWordmarkMode!;
      _badgeStyle = switch (_wordmarkMode) {
        WordmarkMode.english => _TopBadgeStyle.english,
        WordmarkMode.korean => _TopBadgeStyle.korean,
        WordmarkMode.hidden => _TopBadgeStyle.hidden,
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
    _commentController = TextEditingController(
      text: widget.initialComment ?? '가을야구 직관 완승 💙',
    );
    _loadCustomPhotoPresets();
    if (widget.initialCutPhotos != null) {
      for (int i = 0; i < 6 && i < widget.initialCutPhotos!.length; i++) {
        _photos[i] = widget.initialCutPhotos![i];
      }
    }
    if (widget.initialCutPhotoUrls != null &&
        widget.initialCutPhotoUrls!.isNotEmpty) {
      _preloadCutPhotoUrls(widget.initialCutPhotoUrls!);
    } else if (widget.hasLegacyCompositeOnly) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        toastification.show(
          context: context,
          type: ToastificationType.info,
          alignment: Alignment.topCenter,
          autoCloseDuration: const Duration(seconds: 3),
          title: const Text('이전 기록은 개별 원본 컷이 없어 사진을 다시 선택해 주세요'),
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
      for (int i = 0; i < 4 && i < urls.length; i++) {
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
    super.dispose();
  }

  Future<void> _loadCustomPhotoPresets() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_customPresetsPrefKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as List<dynamic>;
      final valid = <_CustomPhotoPreset>[];
      for (final item in decoded) {
        final preset = _CustomPhotoPreset.fromJson(
          Map<String, dynamic>.from(item as Map),
        );
        if (preset.imagePath.isNotEmpty && File(preset.imagePath).existsSync()) {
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

  void _applyCustomPresetState(_CustomPhotoPreset p) {
    final file = File(p.imagePath);
    if (!file.existsSync()) return;
    _customBgFile = file;
    _customBgBlur = p.blur.clamp(0.0, 12.0);
    _customBgZoom = p.zoom.clamp(1.0, 1.6);
    _customBgTint =
        _CustomPhotoTint.values[p.tintIndex.clamp(
          0,
          _CustomPhotoTint.values.length - 1,
        )];
    _customBgTintOpacity = p.tintOpacity.clamp(0.15, 0.85);
    _customCutBorder =
        _CustomCutBorder.values[p.borderIndex.clamp(
          0,
          _CustomCutBorder.values.length - 1,
        )];
    _layout =
        FourCutLayout.values[p.layoutIndex.clamp(
          0,
          FourCutLayout.values.length - 1,
        )];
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
      toastification.show(
        context: context,
        type: ToastificationType.info,
        alignment: Alignment.topCenter,
        autoCloseDuration: const Duration(seconds: 3),
        title: const Text('무료는 DIY 보관함 1개까지 저장할 수 있어요'),
        description: const Text('ILU PRO에서는 무제한으로 저장할 수 있어요!'),
      );
      return;
    }
    if (_customBgFile == null || !_customBgFile!.existsSync()) {
      toastification.show(
        context: context,
        type: ToastificationType.warning,
        alignment: Alignment.topCenter,
        autoCloseDuration: const Duration(seconds: 2),
        title: const Text('먼저 내 갤러리에서 배경사진을 선택해 주세요'),
      );
      return;
    }
    final nextNum = _savedCustomPresets.length + 1;
    final preset = _CustomPhotoPreset(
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
    toastification.show(
      context: context,
      type: ToastificationType.success,
      alignment: Alignment.topCenter,
      autoCloseDuration: const Duration(seconds: 2),
      title: Text('[${preset.name}]을 보관함에 저장했어요'),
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
      _customBgTint = _CustomPhotoTint.glass;
      _customBgTintOpacity = 0.55;
      _customCutBorder = _CustomCutBorder.white;
    });
    toastification.show(
      context: context,
      type: ToastificationType.info,
      alignment: Alignment.topCenter,
      autoCloseDuration: const Duration(seconds: 2),
      title: const Text('배경 DIY 설정을 기본값으로 초기화했어요'),
    );
  }

  int get _filledPhotoCount =>
      _photos.take(_layout.cutCount).where((f) => f != null).length;

  Future<void> _pickSinglePhoto(int index) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: context.borderColor,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text(
                  '카메라로 직접 촬영',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                onTap: () => Navigator.pop(sheetCtx, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text(
                  '앨범에서 사진 선택',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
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
      });
    } finally {
      _hideLoadingDialog();
    }
  }

  Future<void> _openGuidedCamera({required int initialIndex}) async {
    final accentColor =
        context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
    final result = await Navigator.push<List<File?>>(
      context,
      MaterialPageRoute(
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
      }
    });
  }

  Future<File?> _renderFourCutToFile() async {
    final boundary =
        _captureKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null) return null;

    final image = await boundary.toImage(pixelRatio: 3.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) return null;

    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/ilu_fourcut_${DateTime.now().millisecondsSinceEpoch}.png',
    );
    await file.writeAsBytes(byteData.buffer.asUint8List());
    return file;
  }

  Future<void> _saveFourCutToPhotobook() async {
    if (_isExporting) return;
    final tbProvider = context.read<TicketBookProvider>();
    if (!tbProvider.canAddPhoto) {
      toastification.show(
        context: context,
        type: ToastificationType.info,
        title: const Text('무료 포토북 저장 한도에 도달했습니다'),
        description: const Text('ILU PRO로 무제한 포토북 저장이 가능합니다.'),
      );
      return;
    }
    setState(() {
      _selectedDakkuLayerId = null;
      _isExporting = true;
    });
    await Future.delayed(const Duration(milliseconds: 50));
    File? file;
    try {
      file = await _renderFourCutToFile();
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
    if (file == null || !mounted) return;

    final now = DateTime.now();
    final dateStr =
        '${now.year}.${now.month.toString().padLeft(2, '0')}.${now.day.toString().padLeft(2, '0')}';
    final ok = await tbProvider.addTicket(
      imageFile: file,
      date: dateStr,
      bookType: 'photo',
      slotIndex: tbProvider.nextEmptyPhotoSlotIndex,
      memo: _commentController.text.trim().isNotEmpty
          ? _commentController.text.trim()
          : '야구 네컷 직관 기록',
    );
    if (!mounted) return;
    toastification.show(
      context: context,
      type: ok ? ToastificationType.success : ToastificationType.error,
      title: Text(ok ? '포토북에 야구 네컷을 담았어요!' : '포토북 저장에 실패했습니다'),
      autoCloseDuration: const Duration(seconds: 2),
    );
  }

  Future<void> _handleExternalShare() async {
    if (_isExporting) return;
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
      parameters: {'layout': _layout.name, 'theme': _theme.name},
    );
    await showIluWatermarkShareSheet(
      context: context,
      watermarkSubtitle: '1루부터 홈까지 · ILU 네컷스튜디오',
      shareText: '📸 나의 야구네컷 직관기록 #ILU',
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

  Future<void> _handleConfirm() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final file = await _renderFourCutToFile();
      if (file == null || !mounted) return;

      FirebaseAnalytics.instance.logEvent(
        name: 'intuition_four_cut_create',
        parameters: {
          'layout': _layout.name,
          'theme': _theme.name,
          'wordmark': _wordmarkMode.name,
          'sticker': _selectedSticker,
          'team': _selectedTeam?.symplename ?? 'none',
          'mode': widget.returnFileOnConfirm
              ? 'attach_to_record'
              : 'save_gallery',
        },
      );
      DevAnalyticsService.instance.logUsage(
        category: 'four_cut',
        key: '${_layout.name}_${_theme.name}',
        label: '${_layout.label} · ${_theme.label}',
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
          ),
        );
        return;
      }

      await Gal.putImage(file.path);
      if (!mounted) return;
      toastification.show(
        context: context,
        type: ToastificationType.success,
        alignment: Alignment.bottomCenter,
        autoCloseDuration: const Duration(seconds: 2),
        title: const Text('직관 네컷이 갤러리에 저장되었어요!'),
      );
    } catch (e) {
      if (!mounted) return;
      toastification.show(
        context: context,
        type: ToastificationType.error,
        alignment: Alignment.bottomCenter,
        autoCloseDuration: const Duration(seconds: 2),
        title: const Text('네컷 이미지 생성에 실패했습니다.'),
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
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
      });
    }
  }

  String _buildMetaLine() {
    final teamName = _selectedTeam?.symplename ?? '삼성';
    final opp = (_opponentName?.trim().isNotEmpty ?? false)
        ? _opponentName!.trim()
        : '상대팀';
    final myS = (_myScore?.trim().isNotEmpty ?? false)
        ? _myScore!.trim()
        : '6';
    final oppS = (_oppScore?.trim().isNotEmpty ?? false)
        ? _oppScore!.trim()
        : '1';
    final date = (_dateText?.trim().isNotEmpty ?? false)
        ? _dateText!.trim()
        : '2026.11.01';
    return '$teamName $myS : $oppS $opp · $date';
  }

  String _buildResultBadge() {
    final my = int.tryParse(_myScore?.trim() ?? '');
    final opp = int.tryParse(_oppScore?.trim() ?? '');
    if (my != null && opp != null) {
      if (my > opp) return 'WIN';
      if (my < opp) return 'LOSE';
      return 'DRAW';
    }
    return 'WIN';
  }

  @override
  Widget build(BuildContext context) {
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

    return Scaffold(
      backgroundColor: const Color(0xFF0B1120),
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B1120),
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, size: 22),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Flexible(
              child: Text(
                '직관 네컷 스튜디오',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: _filledPhotoCount == _layout.cutCount
                    ? const Color(0xFF10B981).withValues(alpha: 0.22)
                    : Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: _filledPhotoCount == _layout.cutCount
                      ? const Color(0xFF34D399)
                      : Colors.white.withValues(alpha: 0.18),
                ),
              ),
              child: Text(
                '$_filledPhotoCount/${_layout.cutCount}',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: _filledPhotoCount == _layout.cutCount
                      ? const Color(0xFF6EE7B7)
                      : Colors.white70,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: '경기 일정 불러오기',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            onPressed: _isExporting
                ? null
                : () => _pickScheduleForFourCut(accentColor),
            icon: const Icon(
              Icons.calendar_month_outlined,
              color: Colors.white,
              size: 20,
            ),
          ),
          IconButton(
            tooltip: '외부 공유',
            onPressed: _isExporting ? null : _handleExternalShare,
            icon: const Icon(
              Icons.ios_share_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: _isExporting ? null : _handleConfirm,
              style: TextButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 7,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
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
                      widget.returnFileOnConfirm ? '적용하기' : '저장하기',
                      style: const TextStyle(
                        fontSize: 13,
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
                // 구단 컬러 은은한 스튜디오 스포트라이트 배경
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0, -0.15),
                        radius: 0.95,
                        colors: [
                          accentColor.withValues(alpha: 0.24),
                          const Color(0xFF0B1120),
                        ],
                      ),
                    ),
                  ),
                ),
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
                                    setState(() => _selectedDakkuLayerId = id);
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
                // 하단 플로팅 사진 액션 바
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 10,
                  child: Row(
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
                      if (_filledPhotoCount > 0) ...[
                        const SizedBox(width: 8),
                        _buildStageActionPill(
                          icon: Icons.auto_stories_outlined,
                          label: '포토북 담기',
                          onTap: _saveFourCutToPhotobook,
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
              ],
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
    );
  }

  Widget _buildStageActionPill({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? accentColor,
  }) {
    return Material(
      color: Colors.white.withValues(alpha: 0.12),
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
                  : Colors.white.withValues(alpha: 0.18),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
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
      padding: EdgeInsets.only(bottom: math.max(bottomInset, 10)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 핸들 + 탭 바
          const SizedBox(height: 8),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: context.borderColor,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 8),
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
                    icon: Icons.palette_outlined,
                    label: '컬러 · 구단',
                    accentColor: accentColor,
                  ),
                  _buildDockTab(
                    index: 2,
                    icon: Icons.auto_awesome_outlined,
                    label: '스티커·문구',
                    accentColor: accentColor,
                  ),
                  _buildDockTab(
                    index: 3,
                    icon: Icons.wallpaper_rounded,
                    label: '배경 DIY',
                    accentColor: accentColor,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 선택된 탭 컨텐츠
          SizedBox(
            height: 186,
            child: IndexedStack(
              index: _activeTab,
              children: [
                _buildLayoutTab(team, accentColor),
                _buildThemeAndTeamTab(team, availableTeams, accentColor),
                _buildStickerAndCommentTab(accentColor),
                _buildDiyTab(accentColor),
              ],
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
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() {
          _activeTab = index;
          if (index == 3) {
            _design = FourCutFrameDesign.customPhoto;
          }
        }),
        child: AnimatedContainer(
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
                              '${_layout.label} · ${_layout.subLabel}',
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
                        Text(
                          _design.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: context.textSecondary,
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
              children: _JerseyTopperMode.values.map((m) {
                final sel = _jerseyTopperMode == m;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: m != _JerseyTopperMode.away ? 5 : 0,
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
          ] else if (_design == FourCutFrameDesign.signaturePosition) ...[
            const SizedBox(height: 8),
            Row(
              children: _PositionCharacter.values.map((pos) {
                final sel = _positionChar == pos;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: pos != _PositionCharacter.catcher ? 6 : 0,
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
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 3.1,
            ),
            itemCount: FourCutLayout.values.length,
            itemBuilder: (_, idx) {
              final item = FourCutLayout.values[idx];
              final selected = _layout == item;
              return GestureDetector(
                onTap: () => setState(() => _layout = item),
                child: Container(
                  decoration: BoxDecoration(
                    color: selected ? accentColor : context.cardColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: selected ? accentColor : context.borderColor,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildGridMiniIcon(
                        item,
                        color: selected ? Colors.white : context.textSecondary,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: selected
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: selected
                                ? Colors.white
                                : context.textPrimary,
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
    );
  }

  Widget _buildDiyTab(Color accentColor) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCustomPhotoControls(accentColor),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 3.1,
            ),
            itemCount: FourCutLayout.values.length,
            itemBuilder: (_, idx) {
              final item = FourCutLayout.values[idx];
              final selected = _layout == item;
              return GestureDetector(
                onTap: () => setState(() {
                  _layout = item;
                  _design = FourCutFrameDesign.customPhoto;
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: selected
                        ? accentColor.withValues(alpha: 0.12)
                        : context.bgColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: selected ? accentColor : context.borderColor,
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildGridMiniIcon(
                        item,
                        color: selected ? accentColor : context.textSecondary,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: selected
                                ? accentColor
                                : context.textPrimary,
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
                      Icon(Icons.bookmark_add_rounded, size: 14, color: Colors.white),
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

          // 2. 블러 & 확대 슬라이더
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
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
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
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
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
          const SizedBox(height: 6),

          // 3. 5종 틴트 + 농도 슬라이더
          Row(
            children: _CustomPhotoTint.values.map((t) {
              final sel = _customBgTint == t;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: t != _CustomPhotoTint.none ? 4 : 0,
                  ),
                  child: GestureDetector(
                    onTap: () => setState(() => _customBgTint = t),
                    child: Container(
                      height: 27,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: sel ? accentColor : context.cardColor,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: sel ? accentColor : context.borderColor,
                        ),
                      ),
                      child: Text(
                        t.label,
                        style: TextStyle(
                          fontSize: 10,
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
          if (_customBgTint != _CustomPhotoTint.none) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  '틴트 농도 ${(_customBgTintOpacity * 100).round()}%',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: context.textSecondary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 2.5,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                      overlayShape: SliderComponentShape.noOverlay,
                    ),
                    child: Slider(
                      value: _customBgTintOpacity,
                      min: 0.15,
                      max: 0.85,
                      divisions: 14,
                      activeColor: accentColor,
                      onChanged: (v) => setState(() => _customBgTintOpacity = v),
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 6),

          // 4. 컷 테두리 4종
          Row(
            children: _CustomCutBorder.values.map((b) {
              final sel = _customCutBorder == b;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: b != _CustomCutBorder.none ? 4 : 0,
                  ),
                  child: GestureDetector(
                    onTap: () => setState(() => _customCutBorder = b),
                    child: Container(
                      height: 26,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: sel
                            ? accentColor.withValues(alpha: 0.14)
                            : context.cardColor,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: sel ? accentColor : context.borderColor,
                        ),
                      ),
                      child: Text(
                        b.label,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: sel ? accentColor : context.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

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
                  final isCurrent = _customBgFile?.path == p.imagePath &&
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
                                final tint = _CustomPhotoTint
                                    .values[p.tintIndex.clamp(
                                      0,
                                      _CustomPhotoTint.values.length - 1,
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
                                                padding: const EdgeInsets.all(8),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFFEEF2F6),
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
    final profile = _resolveTeamMemeProfile(team);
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
      (id: 'all', label: '전체'),
      (id: 'meme', label: '야구 밈'),
      (id: 'stadium', label: '구장 뷰'),
      (id: 'special', label: '다꾸·시즌'),
      (id: 'basic', label: '기본'),
    ];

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
                final designs = FourCutFrameDesign.values
                    .where((d) => d != FourCutFrameDesign.customPhoto)
                    .toList();
                final filtered = selectedCat == 'all'
                    ? designs
                    : designs.where((d) => d.category == selectedCat).toList();

                return Container(
                  height: MediaQuery.of(sheetCtx).size.height * 0.88,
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
                        const SizedBox(height: 10),
                        Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFFCBD5E1),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        // 상단 헤더 + STEP 1 그리드 먼저 고르기
                        Container(
                          padding: const EdgeInsets.fromLTRB(16, 10, 14, 12),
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
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: profile.softTint,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 7,
                                          height: 7,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: accentColor,
                                          ),
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          profile.nick.split(' · ').first,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: accentColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    onPressed: () => Navigator.pop(sheetCtx),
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
                                      borderRadius: BorderRadius.circular(999),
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
                                physics: const NeverScrollableScrollPhysics(),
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
                                    onTap: () =>
                                        setSheetState(() => pendingLayout = g),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSel
                                            ? profile.softTint
                                            : const Color(0xFFF8FAFC),
                                        borderRadius: BorderRadius.circular(11),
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
                                                : const Color(0xFF94A3B8),
                                          ),
                                          const SizedBox(width: 6),
                                          Flexible(
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  g.label,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: Color(0xFF111827),
                                                  ),
                                                ),
                                                Text(
                                                  g.subLabel,
                                                  style: const TextStyle(
                                                    fontSize: 9,
                                                    color: Color(0xFF64748B),
                                                  ),
                                                ),
                                              ],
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
                                      borderRadius: BorderRadius.circular(999),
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
                              Row(
                                children: categories.map((cat) {
                                  final isActive = selectedCat == cat.id;
                                  return Expanded(
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        right: cat.id != 'basic' ? 6 : 0,
                                      ),
                                      child: GestureDetector(
                                        onTap: () => setSheetState(
                                          () => selectedCat = cat.id,
                                        ),
                                        child: Container(
                                          height: 31,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: isActive
                                                ? accentColor
                                                : Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            border: Border.all(
                                              color: isActive
                                                  ? accentColor
                                                  : const Color(0xFFE2E8F0),
                                            ),
                                          ),
                                          child: Text(
                                            cat.label,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: isActive
                                                  ? Colors.white
                                                  : const Color(0xFF64748B),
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

                        if (pendingDesign == FourCutFrameDesign.splitRival &&
                            allTeams.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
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
                                      final isOpp = pendingOpp?.name == ot.name;
                                      return GestureDetector(
                                        onTap: () => setSheetState(
                                          () => pendingOpp = ot,
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isOpp
                                                ? ot.color
                                                : Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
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
                            padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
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
                              return GestureDetector(
                                onTap: () =>
                                    setSheetState(() => pendingDesign = item),
                                onLongPress: () => _showFrameZoomDialog(
                                  sheetCtx,
                                  team: team,
                                  layout: pendingLayout,
                                  design: item,
                                  oppTeam: pendingOpp,
                                  accentColor: accentColor,
                                  onSelect: () =>
                                      setSheetState(() => pendingDesign = item),
                                ),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 150),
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
                                                color: const Color(0xFFE9EEF5),
                                                borderRadius:
                                                    BorderRadius.circular(11),
                                              ),
                                              padding: const EdgeInsets.all(8),
                                              child: FittedBox(
                                                fit: BoxFit.contain,
                                                child: IgnorePointer(
                                                  child: _buildFourCutFrame(
                                                    team,
                                                    overrideLayout: pendingLayout,
                                                    overrideDesign: item,
                                                    overrideOppTeam: pendingOpp,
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
                                                    fontWeight: FontWeight.w800,
                                                    color: Color(0xFF111827),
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
                                          const SizedBox(height: 2),
                                          Text(
                                            item.description,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              color: Color(0xFF64748B),
                                              height: 1.25,
                                            ),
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
                                            onSelect: () => setSheetState(
                                              () => pendingDesign = item,
                                            ),
                                          ),
                                          child: Container(
                                            width: 24,
                                            height: 24,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Colors.white.withValues(
                                                alpha: 0.92,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.14),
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
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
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

    if (result != null && mounted) {
      setState(() {
        _layout = result.layout;
        _design = result.design;
        _opponentTeam = result.oppTeam;
      });
    }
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
                      Text(
                        design.description,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Colors.white70,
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
                        onSelect();
                        Navigator.pop(dlgCtx);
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
    final profile = _resolveTeamMemeProfile(team);
    final pastelColor = profile.softTint;
    final swatchColors = {
      FourCutTheme.team: accentColor,
      FourCutTheme.pastel: pastelColor,
      FourCutTheme.white: Colors.white,
      FourCutTheme.cream: const Color(0xFFF6F1E7),
      FourCutTheme.dark: const Color(0xFF111827),
    };
    final isSplitRival = _design == FourCutFrameDesign.splitRival;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. 인화지 베이스 톤 5종 (고정 컬러 프레임 선택 시 자동 숨김)
          if (_design.supportsBaseTone) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: FourCutTheme.values.map((t) {
                final selected = _theme == t;
                final swatch = swatchColors[t]!;
                final isLightSwatch =
                    t == FourCutTheme.white ||
                    t == FourCutTheme.cream ||
                    t == FourCutTheme.pastel;
                return GestureDetector(
                  onTap: () => setState(() => _theme = t),
                  child: Column(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: swatch,
                          border: Border.all(
                            color: selected ? accentColor : context.borderColor,
                            width: selected ? 2.5 : 1,
                          ),
                          boxShadow: selected
                              ? [
                                  BoxShadow(
                                    color: accentColor.withValues(alpha: 0.3),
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
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
          ],

          // 2. 구단 선택 (로고리스 5x2 고정 그리드 · 가로 스크롤 없음)
          if (isSplitRival)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '구단 선택',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: context.textSecondary,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: context.bgColor,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: context.borderColor),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildTargetPill('내 팀', !_pickingOpponent, () {
                          setState(() => _pickingOpponent = false);
                        }),
                        _buildTargetPill('상대 팀', _pickingOpponent, () {
                          setState(() => _pickingOpponent = true);
                        }),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 2.15,
            ),
            itemCount: availableTeams.length,
            itemBuilder: (context, idx) {
              final t = availableTeams[idx];
              final isMy = (team?.symplename ?? '') == t.symplename;
              final isOpp =
                  isSplitRival &&
                  (_opponentTeam?.symplename ?? '') == t.symplename;
              final active = isMy || isOpp;
              final activeColor = isOpp && !isMy ? t.color : t.color;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    if (isSplitRival && _pickingOpponent) {
                      _opponentTeam = t;
                    } else {
                      _selectedTeam = t;
                      final spec = JerseyTeamSpec.resolve(t.name, t.color);
                      _jerseyNameCtrl.text = spec.defName;
                      _jerseyNumCtrl.text = spec.defNum;
                    }
                  });
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: active
                        ? activeColor.withValues(alpha: 0.14)
                        : context.bgColor,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: active ? activeColor : context.borderColor,
                      width: active ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 7.5,
                        height: 7.5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: t.color,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          t.symplename,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: active ? activeColor : context.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),

          // 3. 상단 표기 스타일 4종 (영문 / 한글 / 별명 / 숨김)
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: context.bgColor,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: context.borderColor),
            ),
            child: Row(
              children: [
                _buildBadgeStyleSegment(
                  '영문',
                  _TopBadgeStyle.english,
                  accentColor,
                ),
                _buildBadgeStyleSegment(
                  '한글',
                  _TopBadgeStyle.korean,
                  accentColor,
                ),
                _buildBadgeStyleSegment(
                  '별명',
                  _TopBadgeStyle.nickname,
                  accentColor,
                ),
                _buildBadgeStyleSegment(
                  '숨김',
                  _TopBadgeStyle.hidden,
                  accentColor,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTargetPill(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: active ? const Color(0xFF111827) : context.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildBadgeStyleSegment(
    String label,
    _TopBadgeStyle style,
    Color accentColor,
  ) {
    final selected = _badgeStyle == style;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _badgeStyle = style;
            _wordmarkMode = switch (style) {
              _TopBadgeStyle.english ||
              _TopBadgeStyle.nickname => WordmarkMode.english,
              _TopBadgeStyle.korean => WordmarkMode.korean,
              _TopBadgeStyle.hidden => WordmarkMode.hidden,
            };
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6.5),
          decoration: BoxDecoration(
            color: selected ? accentColor : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : context.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStickerAndCommentTab(Color accentColor) {
    final team = _selectedTeam ?? context.read<TeamProvider>().selectedTeam;
    final profile = _resolveTeamMemeProfile(team);
    final primaryNick = profile.nick.split(' · ').first;
    final teamComments = ['$primaryNick 출근 완료 ✨', ..._quickComments];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 한 줄 코멘트 입력창 (지우기 버튼 포함)
          TextField(
            controller: _commentController,
            maxLength: 24,
            onChanged: (_) => setState(() {}),
            style: TextStyle(fontSize: 13, color: context.textPrimary),
            decoration: InputDecoration(
              hintText: '한 줄 코멘트를 입력하세요 (최대 24자)',
              prefixIcon: Icon(
                Icons.edit_note_rounded,
                size: 20,
                color: accentColor,
              ),
              suffixIcon: _commentController.text.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _commentController.clear();
                        setState(() {});
                      },
                      icon: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: context.textSecondary,
                      ),
                    )
                  : null,
              filled: true,
              fillColor: context.bgColor,
              counterText: '',
              isDense: true,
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
                borderSide: BorderSide(color: accentColor, width: 1.5),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 9,
              ),
            ),
          ),
          const SizedBox(height: 8),

          // 추천 문구 퀵칩 (가로 스크롤 없이 Wrap)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: teamComments.map((text) {
              return GestureDetector(
                onTap: () {
                  _commentController.text = text;
                  setState(() {});
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: context.bgColor,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Text(
                    text,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: context.textSecondary,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),

          // 감성 스티커 배지 (가로 스크롤 없이 Wrap)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _stickers.map((s) {
              final selected = _selectedSticker == s;
              return GestureDetector(
                onTap: () => setState(() => _selectedSticker = s),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? accentColor : context.bgColor,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: selected ? accentColor : context.borderColor,
                    ),
                  ),
                  child: Text(
                    s.isEmpty ? '스티커 없음' : s,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : context.textPrimary,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          _buildFourCutDakkuTray(accentColor),
        ],
      ),
    );
  }

  Widget _buildFourCutDakkuTray(Color accentColor) {
    const tabs = ['야구어록', '구장푸드', '실밥마테'];
    final items = switch (_dakkuTabIdx) {
      0 => DakkuStickerCatalog.quotes,
      1 => DakkuStickerCatalog.foods,
      _ => DakkuStickerCatalog.tapes,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '네컷 자유 야구 다꾸 (${_dakkuLayers.length}개)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: context.textPrimary,
              ),
            ),
            if (_dakkuLayers.isNotEmpty)
              GestureDetector(
                onTap: () => setState(() {
                  _dakkuLayers = [];
                  _selectedDakkuLayerId = null;
                }),
                child: Text(
                  '스티커 비우기',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: List.generate(tabs.length, (i) {
            final sel = _dakkuTabIdx == i;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _dakkuTabIdx = i),
                child: Container(
                  margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: sel ? accentColor : context.bgColor,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: sel ? accentColor : context.borderColor,
                    ),
                  ),
                  child: Text(
                    tabs[i],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: sel ? Colors.white : context.textPrimary,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 50,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 7),
            itemBuilder: (_, idx) {
              final item = items[idx];
              return GestureDetector(
                onTap: () {
                  final nextZ = _dakkuLayers.isEmpty
                      ? 1
                      : (_dakkuLayers.map((e) => e.zIndex).reduce(math.max) +
                            1);
                  final layer = DakkuLayer(
                    id: 'fc_${DateTime.now().microsecondsSinceEpoch}',
                    type: item.type,
                    presetId: item.id,
                    nx: 0.5,
                    ny: 0.5,
                    rotation: item.type == DakkuLayerType.tape ? -0.14 : 0.0,
                    zIndex: nextZ,
                    isPro: item.isPro,
                  );
                  setState(() {
                    _dakkuLayers = [..._dakkuLayers, layer];
                    _selectedDakkuLayerId = layer.id;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: context.bgColor,
                    borderRadius: BorderRadius.circular(10),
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
                          fontSize: 10.5,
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
                            color: accentColor,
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

  Widget _buildFourCutFrame(
    TeamModel? team, {
    FourCutLayout? overrideLayout,
    FourCutFrameDesign? overrideDesign,
    TeamModel? overrideOppTeam,
    _CustomPhotoPreset? overrideCustomPreset,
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
    final _CustomPhotoTint customBgTint = overrideCustomPreset != null
        ? _CustomPhotoTint.values[overrideCustomPreset.tintIndex.clamp(
            0,
            _CustomPhotoTint.values.length - 1,
          )]
        : _customBgTint;
    final double customBgTintOpacity =
        overrideCustomPreset?.tintOpacity ?? _customBgTintOpacity;
    final teamColor = team?.color ?? const Color(0xFF074CA1);
    final oppColor = oppTeam?.color ?? const Color(0xFF9E0E31);
    final profile = _resolveTeamMemeProfile(team);
    final oppProfile = _resolveTeamMemeProfile(oppTeam);
    final isMemeDesign = design.isMeme;
    final isStadiumDesign = design.isStadium;
    final isSpecialDesign = design.isSpecialTheme;
    final isLightFrame = design == FourCutFrameDesign.customPhoto
        ? (customBgTint == _CustomPhotoTint.glass ||
              customBgTint == _CustomPhotoTint.cream)
        : !design.supportsBaseTone
        ? true
        : isMemeDesign
        ? _theme != FourCutTheme.dark
        : isStadiumDesign
        ? (design == FourCutFrameDesign.stadiumGlass &&
              _theme != FourCutTheme.dark)
        : isSpecialDesign
        ? (design == FourCutFrameDesign.customJersey
              ? (_theme == FourCutTheme.white ||
                    _theme == FourCutTheme.cream ||
                    _theme == FourCutTheme.pastel)
              : (design != FourCutFrameDesign.nightLights &&
                    _theme != FourCutTheme.dark))
        : (_theme == FourCutTheme.white ||
              _theme == FourCutTheme.cream ||
              _theme == FourCutTheme.pastel);
    final fgColor = isLightFrame ? const Color(0xFF111827) : Colors.white;
    final isStrip = layout.isNarrowStrip;

    BoxDecoration frameDecoration;
    if (isMemeDesign) {
      final isTinted =
          design == FourCutFrameDesign.bias ||
          design == FourCutFrameDesign.diehard;
      final Color memeBg = _theme == FourCutTheme.dark
          ? const Color(0xFF111827)
          : _theme == FourCutTheme.cream
          ? const Color(0xFFF6F1E7)
          : (_theme == FourCutTheme.pastel ||
                (isTinted && _theme == FourCutTheme.team))
          ? profile.softTint
          : Colors.white;
      frameDecoration = BoxDecoration(
        color: memeBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isTinted
              ? teamColor.withValues(alpha: 0.22)
              : const Color(0xFFE5E7EB),
        ),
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
            color: const Color(0xFF111827),
            borderRadius: BorderRadius.circular(10),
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
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(teamColor, Colors.white, 0.14) ?? teamColor,
                teamColor,
                Color.lerp(teamColor, Colors.black, 0.35) ?? teamColor,
              ],
            ),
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
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF171F30), Color(0xFF090D16)],
            ),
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
          frameDecoration = BoxDecoration(
            color: const Color(0xFFF6F1E7),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE7E0D3)),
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
      }
    }

    final frameWidth = isStrip ? 196.0 : (layout.isLandscape ? 356.0 : 292.0);
    final watermarkPath =
        team?.logoPath ?? 'assets/images/korean_logo/lions.png';
    final showPhotoismStitches =
        isMemeDesign || design == FourCutFrameDesign.stadiumHybrid;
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
                      : const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFFFDE68A),
                                Color(0xFFFCA5A5),
                                Color(0xFF93C5FD),
                              ],
                            ),
                          ),
                        ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: switch (customBgTint) {
                    _CustomPhotoTint.glass => Colors.white.withValues(
                      alpha: customBgTintOpacity,
                    ),
                    _CustomPhotoTint.cream => const Color(
                      0xFFFDF6E8,
                    ).withValues(alpha: customBgTintOpacity),
                    _CustomPhotoTint.team => teamColor.withValues(
                      alpha: customBgTintOpacity,
                    ),
                    _CustomPhotoTint.dark => const Color(
                      0xFF0F172A,
                    ).withValues(alpha: customBgTintOpacity),
                    _CustomPhotoTint.none => Colors.transparent,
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
                painter: _SignaturePinstripePainter(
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
                painter: _GridPaperPainter(tapeColor: teamColor),
              ),
            ),
          ..._buildSpecialDecoOverlays(design),
          if (showPhotoismStitches)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _PhotoismStitchPainter(isStrip: isStrip),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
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
                      if (!isStrip)
                        Text(
                          _dateText ?? '2026.11.01',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: fgColor.withValues(alpha: 0.72),
                          ),
                        ),
                    ],
                  ),
                const SizedBox(height: 9),

                // 4컷 사진 영역 + 말풍선 밈 오버레이 (컷 경계·가장자리만 사용)
                _buildMemeOverlayStack(
                  child: _buildCutsStage(
                    isLightFrame,
                    fgColor,
                    overrideLayout: layout,
                    overrideDesign: design,
                  ),
                  profile: profile,
                  teamColor: teamColor,
                  isStrip: isStrip,
                  design: design,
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
                          child: CustomPaint(painter: _ReceiptBarcodePainter()),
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
                // 하단 푸터 (로고리스 테마에서는 공식 로고 워터마크 미표시)
                const SizedBox(height: 9),
                Stack(
                  children: [
                    if (!showLogoFreeHeader)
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                        ),
                        const SizedBox(height: 4),
                        if (isStrip) ...[
                          Text(
                            _commentController.text.trim().isEmpty
                                ? ' '
                                : _commentController.text.trim(),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: fgColor,
                            ),
                          ),
                          if (_selectedSticker.isNotEmpty) ...[
                            const SizedBox(height: 5),
                            _buildStickerPill(),
                          ],
                        ] else
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _commentController.text.trim().isEmpty
                                      ? ' '
                                      : _commentController.text.trim(),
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
                                const SizedBox(width: 6),
                                _buildStickerPill(),
                              ],
                            ],
                          ),
                        const SizedBox(height: 8),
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
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'ILU BASEBALL FOUR-CUT',
                                    style: TextStyle(
                                      fontSize: isStrip ? 8.5 : 9.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.6,
                                      color: fgColor.withValues(alpha: 0.85),
                                    ),
                                  ),
                                ],
                              ),
                              if (!isStrip)
                                Text(
                                  'ILU APP',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: fgColor.withValues(alpha: 0.65),
                                  ),
                                ),
                            ],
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
        !isStrip && _jerseyTopperMode == _JerseyTopperMode.both;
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
                        painter: _JerseyTopperPainter(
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
                        painter: _JerseyTopperPainter(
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
                        painter: _JerseyTopperPainter(
                          spec: jerseySpec,
                          isAway: _jerseyTopperMode == _JerseyTopperMode.away,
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

  Widget _buildCutsStage(
    bool isLightFrame,
    Color fgColor, {
    FourCutLayout? overrideLayout,
    FourCutFrameDesign? overrideDesign,
  }) {
    final layout = overrideLayout ?? _layout;
    final design = overrideDesign ?? _design;
    final radius = design.isMeme
        ? 2.0
        : design.isStadium || design == FourCutFrameDesign.signaturePosition
        ? 4.0
        : 9.0;

    switch (layout) {
      case FourCutLayout.strip1x3:
        return Column(
          children: [
            for (int i = 0; i < 3; i++) ...[
              _buildCutSlot(i, height: 112, radius: design.isMeme ? 2.0 : 6.0),
              if (i < 2) const SizedBox(height: 6),
            ],
          ],
        );
      case FourCutLayout.strip:
        return Column(
          children: [
            for (int i = 0; i < 4; i++) ...[
              _buildCutSlot(i, height: 92, radius: design.isMeme ? 2.0 : 8.0),
              if (i < 3) const SizedBox(height: 6),
            ],
          ],
        );
      case FourCutLayout.grid:
        return _build2x2Grid(height: 174, gap: 7, radius: radius);
      case FourCutLayout.grid2x3:
        return Column(
          children: [
            for (int r = 0; r < 3; r++) ...[
              Row(
                children: [
                  Expanded(
                    child: _buildCutSlot(r * 2, height: 112, radius: radius),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _buildCutSlot(
                      r * 2 + 1,
                      height: 112,
                      radius: radius,
                    ),
                  ),
                ],
              ),
              if (r < 2) const SizedBox(height: 6),
            ],
          ],
        );
      case FourCutLayout.landscape2x2:
        return _build2x2Grid(height: 112, gap: 6, radius: radius);
      case FourCutLayout.landscape1plus3:
        return SizedBox(
          height: 204,
          child: Row(
            children: [
              Expanded(
                flex: 10,
                child: _buildCutSlot(0, height: 204, radius: radius),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 12,
                child: Column(
                  children: [
                    Expanded(flex: 11, child: _buildCutSlot(1, radius: radius)),
                    const SizedBox(height: 6),
                    Expanded(
                      flex: 10,
                      child: Row(
                        children: [
                          Expanded(child: _buildCutSlot(2, radius: radius)),
                          const SizedBox(width: 6),
                          Expanded(child: _buildCutSlot(3, radius: radius)),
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
  }

  Widget _build2x2Grid({
    required double height,
    required double gap,
    required double radius,
  }) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildCutSlot(0, height: height, radius: radius),
            ),
            SizedBox(width: gap),
            Expanded(
              child: _buildCutSlot(1, height: height, radius: radius),
            ),
          ],
        ),
        SizedBox(height: gap),
        Row(
          children: [
            Expanded(
              child: _buildCutSlot(2, height: height, radius: radius),
            ),
            SizedBox(width: gap),
            Expanded(
              child: _buildCutSlot(3, height: height, radius: radius),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCutSlot(int index, {double? height, double radius = 9}) {
    final file = _photos[index];
    const placeholders = [
      '경기장 전경',
      '유니폼 인증',
      '치맥 타임',
      '승리 세리머니',
      '응원가 떼창',
      '직관 베스트',
    ];
    final bool useCustomBorder = _design == FourCutFrameDesign.customPhoto;
    final Color customTeamCol =
        _selectedTeam?.color ?? const Color(0xFF131D36);
    final BoxBorder? slotBorder = useCustomBorder
        ? switch (_customCutBorder) {
            _CustomCutBorder.white => Border.all(
              color: Colors.white,
              width: 2.5,
            ),
            _CustomCutBorder.shadow => Border.all(
              color: Colors.white.withValues(alpha: 0.9),
              width: 1.4,
            ),
            _CustomCutBorder.team => Border.all(
              color: customTeamCol,
              width: 2.5,
            ),
            _CustomCutBorder.none => null,
          }
        : (file == null
              ? Border.all(
                  color: Colors.white.withValues(alpha: 0.16),
                  width: 1,
                )
              : null);
    final bool hasCustomShadow =
        useCustomBorder && _customCutBorder == _CustomCutBorder.shadow;
    return GestureDetector(
      onTap: () => _pickSinglePhoto(index),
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
            gradient: file == null
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                  )
                : null,
          ),
          foregroundDecoration: slotBorder != null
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
              Image.file(file, fit: BoxFit.cover)
            else if (_loadingSlots[index])
              const Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white70,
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
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                      child: const Icon(
                        Icons.add_a_photo_outlined,
                        size: 16,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      placeholders[index],
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            Positioned(
              top: 5,
              left: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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
          ],
        ),
        ),
      ),
    );
  }

  List<Widget> _buildSpecialDecoOverlays(FourCutFrameDesign design) {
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
        return const [
          Positioned(
            top: 8,
            right: 12,
            child: Text('🌸', style: TextStyle(fontSize: 16)),
          ),
          Positioned(
            bottom: 34,
            left: 10,
            child: Text('🌸', style: TextStyle(fontSize: 15)),
          ),
          Positioned(
            bottom: 36,
            right: 12,
            child: Text('🌷', style: TextStyle(fontSize: 15)),
          ),
        ];
      case FourCutFrameDesign.summerWater:
        return const [
          Positioned(
            top: 8,
            right: 12,
            child: Text('💦', style: TextStyle(fontSize: 16)),
          ),
          Positioned(
            bottom: 34,
            left: 10,
            child: Text('🧊', style: TextStyle(fontSize: 15)),
          ),
          Positioned(
            bottom: 36,
            right: 12,
            child: Text('🍉', style: TextStyle(fontSize: 15)),
          ),
        ];
      case FourCutFrameDesign.autumnPostseason:
        return const [
          Positioned(
            top: 8,
            right: 12,
            child: Text('🍁', style: TextStyle(fontSize: 16)),
          ),
          Positioned(
            bottom: 34,
            left: 10,
            child: Text('🏆', style: TextStyle(fontSize: 15)),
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
    required _TeamMemeProfile profile,
    required _TeamMemeProfile oppProfile,
    required String teamKor,
    required Color teamColor,
    required Color oppColor,
    required bool isStrip,
    required FourCutFrameDesign design,
  }) {
    final primaryNick = profile.nick.split(' · ').first;
    final String leftLabel;
    switch (design) {
      case FourCutFrameDesign.receipt:
        leftLabel = 'ILU BASEBALL RECEIPT';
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
            : 'ILU × $primaryNick';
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
                color: design.isStadium
                    ? const Color(0xFF111827)
                    : Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        if (_badgeStyle != _TopBadgeStyle.hidden ||
            design == FourCutFrameDesign.splitRival)
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: isStrip ? 6 : 8,
              vertical: 3.5,
            ),
            decoration: BoxDecoration(
              color: design.isStadium
                  ? Colors.white.withValues(alpha: 0.92)
                  : profile.softTint,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: teamColor,
                  ),
                ),
                const SizedBox(width: 4),
                if (design == FourCutFrameDesign.splitRival) ...[
                  const Text(
                    'VS',
                    style: TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: oppColor,
                    ),
                  ),
                ] else
                  Text(
                    switch (_badgeStyle) {
                      _TopBadgeStyle.english => profile.code,
                      _TopBadgeStyle.korean => teamKor,
                      _TopBadgeStyle.nickname => primaryNick,
                      _TopBadgeStyle.hidden => '',
                    },
                    style: TextStyle(
                      fontSize: isStrip ? 8 : 9,
                      fontWeight: FontWeight.w800,
                      color: teamColor,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildMemeOverlayStack({
    required Widget child,
    required _TeamMemeProfile profile,
    required Color teamColor,
    required bool isStrip,
    required FourCutFrameDesign design,
  }) {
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
              alignment: Alignment.center,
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
}

class _PhotoismStitchPainter extends CustomPainter {
  final bool isStrip;
  const _PhotoismStitchPainter({required this.isStrip});

  @override
  void paint(Canvas canvas, Size size) {
    // 우상단 실밥 아크
    _drawRealisticArc(
      canvas,
      Offset(size.width * (isStrip ? 0.54 : 0.62), -6),
      Offset(size.width * 0.80, 18),
      Offset(size.width + 6, 36),
      count: isStrip ? 5 : 6,
    );
    // 우측 중단 실밥 아크
    _drawRealisticArc(
      canvas,
      Offset(size.width + 4, size.height * 0.28),
      Offset(size.width - 10, size.height * 0.40),
      Offset(size.width + 2, size.height * 0.52),
      count: 5,
    );
    // 좌하단 실밥 아크
    _drawRealisticArc(
      canvas,
      Offset(-4, size.height * 0.72),
      Offset(12, size.height * 0.82),
      Offset(4, size.height * 0.92),
      count: 5,
    );
  }

  void _drawRealisticArc(
    Canvas canvas,
    Offset p0,
    Offset p1,
    Offset p2, {
    required int count,
  }) {
    final seamPath = Path()
      ..moveTo(p0.dx, p0.dy)
      ..quadraticBezierTo(p1.dx, p1.dy, p2.dx, p2.dy);

    final grooveBlurPaint = Paint()
      ..color = const Color(0xFF94A3B8).withValues(alpha: 0.34)
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.8);
    canvas.drawPath(seamPath, grooveBlurPaint);

    final grooveLinePaint = Paint()
      ..color = const Color(0xFF64748B).withValues(alpha: 0.36)
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(seamPath, grooveLinePaint);

    final puncturePaint = Paint()..color = const Color(0xFF450A0A);
    final fillPaint = Paint()
      ..color = const Color(0xFFEF4444)
      ..style = PaintingStyle.fill;
    final outlinePaint = Paint()
      ..color = const Color(0xFF991B1B)
      ..strokeWidth = 0.6
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    final highlightPaint = Paint()
      ..color = const Color(0xFFFECACA).withValues(alpha: 0.92)
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (int i = 1; i <= count; i++) {
      final t = i / (count + 1);
      final mt = 1 - t;
      final pt = Offset(
        mt * mt * p0.dx + 2 * mt * t * p1.dx + t * t * p2.dx,
        mt * mt * p0.dy + 2 * mt * t * p1.dy + t * t * p2.dy,
      );
      final dx = 2 * mt * (p1.dx - p0.dx) + 2 * t * (p2.dx - p1.dx);
      final dy = 2 * mt * (p1.dy - p0.dy) + 2 * t * (p2.dy - p1.dy);
      final len = math.sqrt(dx * dx + dy * dy);
      final tan = len > 0 ? Offset(dx / len, dy / len) : const Offset(1, 0);
      final norm = Offset(-tan.dy, tan.dx);

      for (final side in const [-1.0, 1.0]) {
        const threadLen = 11.5;
        const back = -4.6;
        final tip = Offset(
          pt.dx + norm.dx * side * threadLen + tan.dx * back,
          pt.dy + norm.dy * side * threadLen + tan.dy * back,
        );
        final c1 = Offset(
          pt.dx + norm.dx * side * (threadLen * 0.58) + tan.dx * (back * 0.12),
          pt.dy + norm.dy * side * (threadLen * 0.58) + tan.dy * (back * 0.12),
        );
        final c2 = Offset(
          pt.dx + norm.dx * side * (threadLen * 0.52) + tan.dx * (back * 0.72),
          pt.dy + norm.dy * side * (threadLen * 0.52) + tan.dy * (back * 0.72),
        );

        canvas.drawCircle(tip, 1.25, puncturePaint);

        final threadPath = Path()
          ..moveTo(pt.dx, pt.dy)
          ..quadraticBezierTo(c1.dx, c1.dy, tip.dx, tip.dy)
          ..quadraticBezierTo(c2.dx, c2.dy, pt.dx, pt.dy)
          ..close();
        canvas.drawPath(threadPath, fillPaint);
        canvas.drawPath(threadPath, outlinePaint);

        final hStart = Offset(
          pt.dx + norm.dx * side * 1.8,
          pt.dy + norm.dy * side * 1.8,
        );
        final hEnd = Offset(
          tip.dx - norm.dx * side * 1.8 - tan.dx * 0.6,
          tip.dy - norm.dy * side * 1.8 - tan.dy * 0.6,
        );
        final hPath = Path()
          ..moveTo(hStart.dx, hStart.dy)
          ..quadraticBezierTo(c1.dx, c1.dy, hEnd.dx, hEnd.dy);
        canvas.drawPath(hPath, highlightPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PhotoismStitchPainter oldDelegate) =>
      oldDelegate.isStrip != isStrip;
}

class _GridPaperPainter extends CustomPainter {
  final Color tapeColor;
  const _GridPaperPainter({required this.tapeColor});

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0xFF94A3B8).withValues(alpha: 0.16)
      ..strokeWidth = 0.8;
    for (double x = 0; x < size.width; x += 16) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += 16) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final tapePaint = Paint()..color = tapeColor.withValues(alpha: 0.72);
    canvas.save();
    canvas.translate(16, 44);
    canvas.rotate(-0.4);
    canvas.drawRect(const Rect.fromLTWH(-20, -5, 40, 10), tapePaint);
    canvas.restore();

    canvas.save();
    canvas.translate(size.width - 16, 44);
    canvas.rotate(0.4);
    canvas.drawRect(const Rect.fromLTWH(-20, -5, 40, 10), tapePaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GridPaperPainter oldDelegate) =>
      oldDelegate.tapeColor != tapeColor;
}

class _ReceiptBarcodePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF111827).withValues(alpha: 0.84);
    const widths = [2.0, 1.0, 3.0, 1.5, 2.5, 1.0, 2.0, 3.5, 1.0, 2.0];
    double x = 0;
    int i = 0;
    while (x < size.width) {
      final w = widths[i % widths.length];
      canvas.drawRect(Rect.fromLTWH(x, 0, w, size.height), paint);
      x += w + (i.isEven ? 2.0 : 3.2);
      i++;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SignaturePinstripePainter extends CustomPainter {
  final Color stripeColor;
  const _SignaturePinstripePainter({required this.stripeColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = stripeColor
      ..strokeWidth = 6;
    for (double x = 8; x < size.width; x += 14) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePinstripePainter oldDelegate) =>
      oldDelegate.stripeColor != stripeColor;
}

class _JerseyTopperPainter extends CustomPainter {
  final JerseyTeamSpec spec;
  final bool isAway;
  final String jerseyName;
  final String jerseyNumber;

  const _JerseyTopperPainter({
    required this.spec,
    required this.isAway,
    required this.jerseyName,
    required this.jerseyNumber,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final base = isAway ? spec.awayBase : spec.homeBase;
    final trim = isAway ? spec.awayTrim : spec.homeTrim;
    final nameCol = isAway ? spec.aNameCol : spec.hNameCol;
    final numFill = isAway ? spec.aNumFill : spec.hNumFill;
    final numStroke = isAway ? spec.aNumStroke : spec.hNumStroke;

    final path = Path()
      ..moveTo(w * 0.28, h * 0.10)
      ..lineTo(w * 0.10, h * 0.23)
      ..lineTo(w * 0.03, h * 0.48)
      ..lineTo(w * 0.19, h * 0.53)
      ..lineTo(w * 0.22, h * 0.36)
      ..lineTo(w * 0.22, h * 0.95)
      ..lineTo(w * 0.78, h * 0.95)
      ..lineTo(w * 0.78, h * 0.36)
      ..lineTo(w * 0.81, h * 0.53)
      ..lineTo(w * 0.97, h * 0.48)
      ..lineTo(w * 0.90, h * 0.23)
      ..lineTo(w * 0.72, h * 0.10)
      ..quadraticBezierTo(w * 0.50, h * 0.21, w * 0.28, h * 0.10)
      ..close();

    // Die-cut white sticker border
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.0
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(path, Paint()..color = base);
    canvas.drawPath(
      path,
      Paint()
        ..color = trim
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeJoin = StrokeJoin.round,
    );

    // Collar & sleeve trims
    final collarPath = Path()
      ..moveTo(w * 0.28, h * 0.10)
      ..quadraticBezierTo(w * 0.50, h * 0.21, w * 0.72, h * 0.10);
    canvas.drawPath(
      collarPath,
      Paint()
        ..color = trim
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round,
    );

    // Player Name
    final nameTp = TextPainter(
      text: TextSpan(
        text: jerseyName,
        style: TextStyle(
          color: nameCol,
          fontSize: w * 0.095,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.4,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(maxWidth: w * 0.52);
    nameTp.paint(canvas, Offset((w - nameTp.width) / 2, h * 0.28));

    // Jersey Number (stroke + fill)
    final numStyle = TextStyle(
      fontSize: w * 0.30,
      fontWeight: FontWeight.w900,
      height: 1.0,
    );
    if (spec.numStrokeW > 0) {
      final strokeTp = TextPainter(
        text: TextSpan(
          text: jerseyNumber,
          style: numStyle.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.6
              ..color = numStroke,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      strokeTp.paint(canvas, Offset((w - strokeTp.width) / 2, h * 0.47));
    }
    final fillTp = TextPainter(
      text: TextSpan(
        text: jerseyNumber,
        style: numStyle.copyWith(color: numFill),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    fillTp.paint(canvas, Offset((w - fillTp.width) / 2, h * 0.47));
  }

  @override
  bool shouldRepaint(covariant _JerseyTopperPainter oldDelegate) =>
      oldDelegate.spec.name != spec.name ||
      oldDelegate.isAway != isAway ||
      oldDelegate.jerseyName != jerseyName ||
      oldDelegate.jerseyNumber != jerseyNumber;
}
