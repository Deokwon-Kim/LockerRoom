import 'dart:io';

import 'package:flutter/material.dart';
import 'package:lockerroom/model/team_model.dart';
import 'package:lockerroom/page/intution_record/widgets/four_cut_photo_editor_widgets.dart';
import 'package:lockerroom/widgets/team_wordmark.dart';

enum FourCutLayout {
  strip1x3('1×3 스트립', isPro: false),
  strip('1×4 스트립', isPro: false),
  grid('2×2 그리드', isPro: false),
  gridStaggered('스태거드 2×2', isPro: false),
  grid2x3('2×3 그리드', isPro: true),
  landscape2x2('가로 2×2', isPro: false),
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
      case FourCutLayout.gridStaggered:
        return '지그재그 4컷';
      case FourCutLayout.grid2x3:
        return '6컷 세로';
      case FourCutLayout.landscape2x2:
        return '4컷 가로';
      case FourCutLayout.landscape1plus3:
        return '비대칭 4컷';
    }
  }
}

enum FourCutTier { free, adFree, pro }

enum FourCutFrameDesign {
  classic('inning film · 탑'),
  classicBottom('inning film · 바텀'),
  edgeSide('inning film · 사이드'),
  polaroidShort('inning film · 폴라'),
  centerBar('inning film · 센터바'),
  stampCorner('inning film · 스탬프'),
  yaalmot('야알못 팩폭'),
  seungyo('직관 승요'),
  mukbang('먹방·굿즈'),
  bias('최애 앓이'),
  diehard('찐팬 어록'),
  chatMeme('야구톡 밈'),
  againStadium('또 야구장?'),
  openingMeme('개막 팩폭'),
  noWalkMeme('볼넷 금지'),
  viewerHardMeme('보는 내가 고생'),
  unfairBaseball('야구는 불공평해'),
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
  winter('겨울 눈꽃'),
  christmas('크리스마스'),
  christmasSanta('산타 에디션'),
  christmasSantaRed('레드 산타'),
  christmasSleigh('산타 썰매'),
  springCherryPhoto('봄날의 벚꽃'),
  summerOceanPhoto('에메랄드 바다'),
  summerWavePhoto('터콰이즈 파도'),
  autumnMaplePhoto('가을 단풍'),
  winterForestPhoto('설경 숲'),
  winterSparklePhoto('햇살 눈보라'),
  holidayGoldTreePhoto('골드 트리'),
  halloweenNightPhoto('할로윈 파티'),
  fireworksNightPhoto('불꽃놀이'),
  openingDay('개막전'),
  allStar('올스타전'),
  championship('우승·한국시리즈'),
  rainyDay('우천취소'),
  rainyMoodPhoto('비 내리는 날'),
  extraInnings('연장전·더블헤더'),
  biasBirthday('생일'),
  bestieTwin('직관 메이트'),
  awayTrip('원정 보딩패스'),
  foodieSnack('야구장 먹방'),
  luckyCharm('승요 부적'),
  coquetteRibbon('발레코어 리본'),
  retroFilm('레트로 필름'),
  newspaperHero('신문 호외'),
  cherryPicnic('체리 피크닉'),
  starryFireworks('별밤 불꽃놀이'),
  y2kHologram('Y2K 홀로그램'),
  sweetValentine('발렌타인'),
  spookyHalloween('할로윈 나이트'),
  newYearCamp('새해·캠프'),
  lineScore('레트로 전광판'),
  ticketStub('종이 직관 티켓'),
  infieldDiamond('그라운드 다이아몬드'),
  dugoutLineup('선발 라인업'),
  lockerRoom('라커룸 네임플레이트'),
  splitRival('타팀 반반'),
  loserCare('패요 위로'),
  signaturePosition('포지션 시그니처'),
  customJersey('최애 유니폼'),
  customPhoto('내 배경 DIY');

  final String label;
  const FourCutFrameDesign(this.label);

  bool get isSimpleInningFilm =>
      this == classic ||
      this == classicBottom ||
      this == edgeSide ||
      this == polaroidShort ||
      this == centerBar ||
      this == stampCorner;

  bool get isEditorialSpecial =>
      this == openingDay ||
      this == championship ||
      this == springCherry ||
      this == awayTrip ||
      this == retroFilm ||
      this == newspaperHero;

  bool get isMeme =>
      this == yaalmot ||
      this == seungyo ||
      this == mukbang ||
      this == bias ||
      this == diehard ||
      this == chatMeme ||
      this == againStadium ||
      this == openingMeme ||
      this == noWalkMeme ||
      this == viewerHardMeme ||
      this == unfairBaseball;

  bool get isStadium =>
      this == stadiumGlass || this == stadiumCrisp || this == stadiumHybrid;

  bool get isEventCollection =>
      this == openingDay ||
      this == allStar ||
      this == championship ||
      this == rainyDay ||
      this == rainyMoodPhoto ||
      this == extraInnings;

  bool get isFanCollection =>
      this == biasBirthday ||
      this == bestieTwin ||
      this == awayTrip ||
      this == foodieSnack ||
      this == luckyCharm;

  bool get isAestheticCollection =>
      this == coquetteRibbon ||
      this == retroFilm ||
      this == newspaperHero ||
      this == cherryPicnic ||
      this == starryFireworks ||
      this == y2kHologram;

  bool get isHolidayCollection =>
      this == sweetValentine || this == spookyHalloween || this == newYearCamp;

  bool get isBaseballObjectSeries =>
      this == lineScore ||
      this == ticketStub ||
      this == infieldDiamond ||
      this == dugoutLineup ||
      this == lockerRoom;

  /// 경기 일정 연동(상대팀·날짜·스코어·구장)을 실제로 사용하는 프레임 여부
  bool get supportsScheduleSync =>
      this == lineScore ||
      this == ticketStub ||
      this == infieldDiamond ||
      this == awayTrip ||
      this == receipt;

  FourCutTier get tier {
    switch (this) {
      case FourCutFrameDesign.receipt:
      case FourCutFrameDesign.signaturePosition:
      case FourCutFrameDesign.customJersey:
      case FourCutFrameDesign.customPhoto:
      case FourCutFrameDesign.newspaperHero:
      case FourCutFrameDesign.starryFireworks:
      case FourCutFrameDesign.dugoutLineup:
      case FourCutFrameDesign.lockerRoom:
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
      case FourCutFrameDesign.fireworksNightPhoto:
      case FourCutFrameDesign.rainyMoodPhoto:
        return FourCutTier.pro;
      case FourCutFrameDesign.stadiumHybrid:
      case FourCutFrameDesign.washiDiary:
      case FourCutFrameDesign.nightLights:
      case FourCutFrameDesign.splitRival:
      case FourCutFrameDesign.extraInnings:
      case FourCutFrameDesign.cherryPicnic:
      case FourCutFrameDesign.sweetValentine:
      case FourCutFrameDesign.lineScore:
      case FourCutFrameDesign.infieldDiamond:
      case FourCutFrameDesign.rainyDay:
      case FourCutFrameDesign.retroFilm:
      case FourCutFrameDesign.y2kHologram:
      case FourCutFrameDesign.halloweenNightPhoto:
        return FourCutTier.adFree;
      default:
        return FourCutTier.free;
    }
  }

  bool get isSpecialCollectionTheme =>
      isEventCollection ||
      isFanCollection ||
      isAestheticCollection ||
      isHolidayCollection ||
      isBaseballObjectSeries;

  SpecialFrameStyle? get specialSpec => specialCollectionSpecs[this];

  bool get isSpecialTheme =>
      this == toploader ||
      this == washiDiary ||
      this == receipt ||
      this == nightLights ||
      this == springCherry ||
      this == summerWater ||
      this == autumnPostseason ||
      this == winter ||
      this == christmas ||
      this == christmasSanta ||
      this == christmasSantaRed ||
      this == christmasSleigh ||
      this == springCherryPhoto ||
      this == summerOceanPhoto ||
      this == summerWavePhoto ||
      this == autumnMaplePhoto ||
      this == winterForestPhoto ||
      this == winterSparklePhoto ||
      this == holidayGoldTreePhoto ||
      this == halloweenNightPhoto ||
      this == fireworksNightPhoto ||
      isSpecialCollectionTheme ||
      this == splitRival ||
      this == loserCare ||
      this == signaturePosition ||
      this == customJersey ||
      this == customPhoto;

  bool get supportsBaseTone =>
      !isSpecialCollectionTheme &&
      this != splitRival &&
      this != springCherry &&
      this != summerWater &&
      this != autumnPostseason &&
      this != signaturePosition &&
      this != customPhoto;

  String get category {
    if (isSimpleInningFilm) return 'basic';
    if (isBaseballObjectSeries ||
        isStadium ||
        this == receipt ||
        this == nightLights ||
        this == splitRival ||
        this == loserCare ||
        this == customJersey) {
      return 'baseball';
    }
    if (isEventCollection ||
        isHolidayCollection ||
        this == springCherry ||
        this == summerWater ||
        this == autumnPostseason ||
        this == winter ||
        this == christmas ||
        this == christmasSanta ||
        this == christmasSantaRed ||
        this == christmasSleigh ||
        this == springCherryPhoto ||
        this == summerOceanPhoto ||
        this == summerWavePhoto ||
        this == autumnMaplePhoto ||
        this == winterForestPhoto ||
        this == winterSparklePhoto ||
        this == holidayGoldTreePhoto ||
        this == halloweenNightPhoto ||
        this == fireworksNightPhoto) {
      return 'season';
    }
    if (isAestheticCollection) return 'mood';
    if (isFanCollection) return 'intuition';
    if (isMeme) return 'meme';
    return 'basic';
  }

  String? get seasonalDefaultCaption => switch (this) {
    FourCutFrameDesign.springCherry => 'Spring Opening',
    FourCutFrameDesign.summerWater => 'Summer Ocean',
    FourCutFrameDesign.autumnPostseason => 'Autumn Classic',
    FourCutFrameDesign.winter => 'Winter Stove',
    FourCutFrameDesign.christmas => null,
    FourCutFrameDesign.christmasSanta => 'Ho Ho Baseball',
    FourCutFrameDesign.christmasSantaRed => 'Merry Christmas',
    FourCutFrameDesign.christmasSleigh => 'Santa Night',
    FourCutFrameDesign.springCherryPhoto => 'Spring Opening',
    FourCutFrameDesign.summerOceanPhoto => 'Summer Ocean',
    FourCutFrameDesign.summerWavePhoto => 'Blue Inning',
    FourCutFrameDesign.autumnMaplePhoto => 'Autumn Classic',
    FourCutFrameDesign.winterForestPhoto => 'Winter Inning',
    FourCutFrameDesign.winterSparklePhoto => 'Snowy Diary',
    FourCutFrameDesign.holidayGoldTreePhoto => 'Merry Christmas',
    FourCutFrameDesign.halloweenNightPhoto => 'Happy Halloween',
    FourCutFrameDesign.fireworksNightPhoto => 'Starry Fireworks',
    FourCutFrameDesign.openingDay => 'First Pitch',
    FourCutFrameDesign.allStar => 'All-Star Night',
    FourCutFrameDesign.championship => 'Road to Victory',
    FourCutFrameDesign.rainyDay => 'Rainy Ballpark',
    FourCutFrameDesign.rainyMoodPhoto => 'Rainy Day',
    FourCutFrameDesign.extraInnings => 'Extra Innings',
    FourCutFrameDesign.biasBirthday => 'Happy Bias Day',
    FourCutFrameDesign.bestieTwin => 'Baseball Besties',
    FourCutFrameDesign.awayTrip => 'Away Ballpark',
    FourCutFrameDesign.foodieSnack => 'Ballpark Picnic',
    FourCutFrameDesign.luckyCharm => 'Victory Fairy',
    FourCutFrameDesign.coquetteRibbon => 'Ribbon Diary',
    FourCutFrameDesign.retroFilm => "'26 11 01  ILU-400",
    FourCutFrameDesign.newspaperHero => "TODAY'S HERO",
    FourCutFrameDesign.cherryPicnic => 'Cherry Picnic',
    FourCutFrameDesign.starryFireworks => 'Starry Innings',
    FourCutFrameDesign.y2kHologram => '2000s Archive',
    FourCutFrameDesign.sweetValentine => 'Sweet Baseball',
    FourCutFrameDesign.spookyHalloween => 'Spooky Night',
    FourCutFrameDesign.newYearCamp => 'Hello 2027',
    _ => null,
  };

  String? get seasonalSubCaption => switch (this) {
    FourCutFrameDesign.springCherry => 'SPRING · 봄날의 직관',
    FourCutFrameDesign.summerWater => 'SUMMER · 여름 야구',
    FourCutFrameDesign.autumnPostseason => 'AUTUMN · 가을야구',
    FourCutFrameDesign.winter => 'WINTER · 겨울 기록',
    FourCutFrameDesign.christmas => 'HOLIDAY · 2026',
    FourCutFrameDesign.christmasSanta => 'SANTA EDITION · 2026',
    FourCutFrameDesign.christmasSantaRed => 'RED SANTA · 2026',
    FourCutFrameDesign.christmasSleigh => 'SANTA SLEIGH · 2026',
    FourCutFrameDesign.springCherryPhoto => 'SPRING PHOTO',
    FourCutFrameDesign.summerOceanPhoto => 'SUMMER OCEAN',
    FourCutFrameDesign.summerWavePhoto => 'SUMMER WAVE',
    FourCutFrameDesign.autumnMaplePhoto => 'AUTUMN MAPLE',
    FourCutFrameDesign.winterForestPhoto => 'WINTER FOREST',
    FourCutFrameDesign.winterSparklePhoto => 'SNOW SPARKLE',
    FourCutFrameDesign.holidayGoldTreePhoto => 'GOLD TREE',
    FourCutFrameDesign.halloweenNightPhoto => 'HALLOWEEN NIGHT',
    FourCutFrameDesign.fireworksNightPhoto => 'FIREWORKS NIGHT',
    FourCutFrameDesign.openingDay => 'OPENING DAY · 2027',
    FourCutFrameDesign.allStar => 'FESTIVAL · SUMMER',
    FourCutFrameDesign.championship => 'CHAMPIONSHIP · V',
    FourCutFrameDesign.rainyDay => 'RAIN DELAY · STAY COZY',
    FourCutFrameDesign.rainyMoodPhoto => 'SOFT RAIN · INNING FILM',
    FourCutFrameDesign.extraInnings => 'UNTIL THE LAST OUT',
    FourCutFrameDesign.biasBirthday => 'FOR MY FAVORITE PLAYER',
    FourCutFrameDesign.bestieTwin => 'TOGETHER AT STADIUM',
    FourCutFrameDesign.awayTrip => 'BOARDING PASS · EXPEDITION',
    FourCutFrameDesign.foodieSnack => 'SNACK & CHEER TIME',
    FourCutFrameDesign.luckyCharm => 'LUCKY CHARM · WINNING',
    FourCutFrameDesign.coquetteRibbon => 'COQUETTE · SOFT MOMENT',
    FourCutFrameDesign.retroFilm => '35MM FILM ARCHIVE',
    FourCutFrameDesign.newspaperHero => 'VOL. 2027 · SPECIAL EDITION',
    FourCutFrameDesign.cherryPicnic => 'SUNNY DAY OUTFIELD',
    FourCutFrameDesign.starryFireworks => 'FIREWORKS NIGHT · 2027',
    FourCutFrameDesign.y2kHologram => 'Y2K HOLOGRAM CLUB',
    FourCutFrameDesign.sweetValentine => 'VALENTINE · LOVE',
    FourCutFrameDesign.spookyHalloween => 'HALLOWEEN · TRICK OR HIT',
    FourCutFrameDesign.newYearCamp => 'SPRING CAMP · NEW START',
    _ => null,
  };

  String get description {
    switch (this) {
      case FourCutFrameDesign.classic:
        return '좌상단 로고 · 미니멀 기본';
      case FourCutFrameDesign.classicBottom:
        return '포토이즘 정석 하단 중앙';
      case FourCutFrameDesign.edgeSide:
        return '우측 세로 워드마크';
      case FourCutFrameDesign.polaroidShort:
        return '넉넉한 하단 + 좌하단 로고';
      case FourCutFrameDesign.centerBar:
        return '사진 사이 중앙 띠 로고';
      case FourCutFrameDesign.stampCorner:
        return '얇은 헤어라인 + 날짜 배지';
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
      case FourCutFrameDesign.chatMeme:
        return '야구톡 말풍선 · 입력창 밈';
      case FourCutFrameDesign.againStadium:
        return '님 또 야구장 가셨어요? 넹ㅎ';
      case FourCutFrameDesign.openingMeme:
        return '개막 하라 했지 개 막하라 안했는데';
      case FourCutFrameDesign.noWalkMeme:
        return '마음 · 인감도장 · 볼넷 금지';
      case FourCutFrameDesign.viewerHardMeme:
        return '보는 내가 더 고생이네';
      case FourCutFrameDesign.unfairBaseball:
        return '딥 블랙 Y2K 타이포 · 삼진 당한건 넌데';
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
      case FourCutFrameDesign.winter:
        return '아이스 블루 + 눈꽃 결정 프레임';
      case FourCutFrameDesign.christmas:
        return '포레스트 그린 + 홀리·벨·캔디·트리';
      case FourCutFrameDesign.christmasSanta:
        return '미드나잇 스노우 + 빨간 산타 & 황금 랜턴';
      case FourCutFrameDesign.christmasSantaRed:
        return '크림슨 벨벳 레드 + 산타 & 눈꽃 랜턴';
      case FourCutFrameDesign.christmasSleigh:
        return '초승달 밤하늘 + 산타 썰매 & 오두막 불빛';
      case FourCutFrameDesign.springCherryPhoto:
        return '벚꽃 사이 노을빛이 퍼지는 봄날 무드';
      case FourCutFrameDesign.summerOceanPhoto:
        return '뮤트 톤 하늘과 차분한 에메랄드 바다';
      case FourCutFrameDesign.summerWavePhoto:
        return '청량한 햇살과 부서지는 터콰이즈 파도';
      case FourCutFrameDesign.autumnMaplePhoto:
        return '붉은 단풍잎 실루엣 가을야구 에디션';
      case FourCutFrameDesign.winterForestPhoto:
        return '조용하고 깨끗한 눈 쌓인 겨울 숲';
      case FourCutFrameDesign.winterSparklePhoto:
        return '역광으로 반짝이는 눈입자 필름 감성';
      case FourCutFrameDesign.holidayGoldTreePhoto:
        return '따뜻한 골드 보케와 화이트 트리 엽서 무드';
      case FourCutFrameDesign.halloweenNightPhoto:
        return '호박 랜턴과 붉은 무드가 어우러진 할로윈 나이트';
      case FourCutFrameDesign.fireworksNightPhoto:
        return '밤하늘에 터지는 황금빛 불꽃놀이 직관 무드';
      case FourCutFrameDesign.openingDay:
        return '아이보리 골드 포일 + 티켓 스텁 포인트';
      case FourCutFrameDesign.allStar:
        return '네온 인디고 + 별빛 페스티벌 감성';
      case FourCutFrameDesign.championship:
        return '블랙 & 샴페인 골드 + 월계관 트로피';
      case FourCutFrameDesign.rainyDay:
        return '빗방울 맺힌 펜스 + 우천취소 감성 무드';
      case FourCutFrameDesign.rainyMoodPhoto:
        return '빗방울 창가 보케 + 차분한 비 오는 날';
      case FourCutFrameDesign.extraInnings:
        return '야간 전광판 도트 헤더 + 시계 무드';
      case FourCutFrameDesign.biasBirthday:
        return '가랜드 · 생일 케이크 · 파스텔';
      case FourCutFrameDesign.bestieTwin:
        return '라일락 파스텔 + 클로버·트윈 무드';
      case FourCutFrameDesign.awayTrip:
        return '절취선 + 바코드 + 여행 스탬프 감성';
      case FourCutFrameDesign.foodieSnack:
        return '버터 옐로우 + 치맥·크림새우 다꾸';
      case FourCutFrameDesign.luckyCharm:
        return '민트 그린 + 네잎클로버 행운 무드';
      case FourCutFrameDesign.coquetteRibbon:
        return '블러시 핑크 + 상단 레이스 + 실크 리본';
      case FourCutFrameDesign.retroFilm:
        return '35mm 필름 스프로킷 + 오렌지 타임스탬프';
      case FourCutFrameDesign.newspaperHero:
        return 'THE ILU DAILY 1면 헤드라인 감성';
      case FourCutFrameDesign.cherryPicnic:
        return '레드 깅엄 체크 + 체리·데이지 잔디석 무드';
      case FourCutFrameDesign.starryFireworks:
        return '딥 네이비 밤하늘 + 금빛 불꽃·별빛';
      case FourCutFrameDesign.y2kHologram:
        return '실버 오로라 그라데이션 + 픽셀 별 감성';
      case FourCutFrameDesign.sweetValentine:
        return '로즈 버건디 + 초콜릿 하트 캔디';
      case FourCutFrameDesign.spookyHalloween:
        return '딥 바이올렛 + 펌킨·고스트 포인트';
      case FourCutFrameDesign.newYearCamp:
        return '선라이즈 피치 + 2027 새 시즌 출발';
      case FourCutFrameDesign.lineScore:
        return '클래식 녹색 구장 전광판 + BSO 도트';
      case FourCutFrameDesign.ticketStub:
        return '반원 노치 절취선 + 바코드 직관 티켓';
      case FourCutFrameDesign.infieldDiamond:
        return '세이지 페이퍼 + 구단별 실측 그라운드';
      case FourCutFrameDesign.dugoutLineup:
        return '더그아웃 클립보드 + 선발 라인업 카드';
      case FourCutFrameDesign.lockerRoom:
        return '통풍구 슬릿 + 구단 컬러 네임플레이트';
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
      case FourCutFrameDesign.classicBottom:
      case FourCutFrameDesign.edgeSide:
      case FourCutFrameDesign.polaroidShort:
      case FourCutFrameDesign.centerBar:
      case FourCutFrameDesign.stampCorner:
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
      case FourCutFrameDesign.chatMeme:
        return 'NEW 밈';
      case FourCutFrameDesign.againStadium:
        return 'NEW 밈';
      case FourCutFrameDesign.openingMeme:
      case FourCutFrameDesign.noWalkMeme:
      case FourCutFrameDesign.viewerHardMeme:
      case FourCutFrameDesign.unfairBaseball:
        return 'NEW 밈';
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
      case FourCutFrameDesign.winter:
        return '겨울';
      case FourCutFrameDesign.christmas:
        return '트리';
      case FourCutFrameDesign.christmasSanta:
        return '산타';
      case FourCutFrameDesign.christmasSantaRed:
        return '레드산타';
      case FourCutFrameDesign.christmasSleigh:
        return '썰매';
      case FourCutFrameDesign.springCherryPhoto:
        return '봄꽃';
      case FourCutFrameDesign.summerOceanPhoto:
        return '바다';
      case FourCutFrameDesign.summerWavePhoto:
        return '파도';
      case FourCutFrameDesign.autumnMaplePhoto:
        return '단풍';
      case FourCutFrameDesign.winterForestPhoto:
        return '설경';
      case FourCutFrameDesign.winterSparklePhoto:
        return '눈꽃';
      case FourCutFrameDesign.holidayGoldTreePhoto:
        return '트리';
      case FourCutFrameDesign.halloweenNightPhoto:
        return '할로윈';
      case FourCutFrameDesign.fireworksNightPhoto:
        return '불꽃놀이';
      case FourCutFrameDesign.openingDay:
        return '개막';
      case FourCutFrameDesign.allStar:
        return '올스타';
      case FourCutFrameDesign.championship:
        return '우승';
      case FourCutFrameDesign.rainyDay:
        return '우취';
      case FourCutFrameDesign.rainyMoodPhoto:
        return '비';
      case FourCutFrameDesign.extraInnings:
        return '연장';
      case FourCutFrameDesign.biasBirthday:
        return '생카';
      case FourCutFrameDesign.bestieTwin:
        return '우정';
      case FourCutFrameDesign.awayTrip:
        return '원정';
      case FourCutFrameDesign.foodieSnack:
        return '먹방';
      case FourCutFrameDesign.luckyCharm:
        return '행운';
      case FourCutFrameDesign.coquetteRibbon:
        return '리본';
      case FourCutFrameDesign.retroFilm:
        return '필름';
      case FourCutFrameDesign.newspaperHero:
        return '호외';
      case FourCutFrameDesign.cherryPicnic:
        return '피크닉';
      case FourCutFrameDesign.starryFireworks:
        return '불꽃';
      case FourCutFrameDesign.y2kHologram:
        return 'Y2K';
      case FourCutFrameDesign.sweetValentine:
        return '스위트';
      case FourCutFrameDesign.spookyHalloween:
        return '할로윈';
      case FourCutFrameDesign.newYearCamp:
        return '2027';
      case FourCutFrameDesign.lineScore:
        return '전광판';
      case FourCutFrameDesign.ticketStub:
        return '티켓';
      case FourCutFrameDesign.infieldDiamond:
        return '구장';
      case FourCutFrameDesign.dugoutLineup:
        return '라인업';
      case FourCutFrameDesign.lockerRoom:
        return '라커룸';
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

enum InnerBorderStyle { none, solid, dashed, dotted }

enum SpecialFramePattern {
  none,
  gingham,
  film,
  newspaper,
  lace,
  boarding,
  scoreboard,
  fireworks,
}

class SpecialDecoItem {
  final String emoji;
  final FourCutVectorDecoType? vectorType;
  final double? top;
  final double? bottom;
  final double? left;
  final double? right;
  final Alignment? align;
  final double fontSize;
  final Color? color;

  const SpecialDecoItem(
    this.emoji, {
    this.vectorType,
    this.top,
    this.bottom,
    this.left,
    this.right,
    this.align,
    this.fontSize = 13,
    this.color,
  });
}

class SpecialFrameStyle {
  final List<Color> bgColors;
  final Color? outerBorderColor;
  final double outerBorderWidth;
  final Color innerBorderColor;
  final double innerBorderWidth;
  final InnerBorderStyle innerBorderStyle;
  final Color slotBorderColor;
  final double slotBorderWidth;
  final Color emptySlotColor;
  final Color fgColor;
  final Color? subColor;
  final bool isDark;
  final double radius;
  final double innerRadius;
  final SpecialFramePattern pattern;
  final List<SpecialDecoItem> decos;

  const SpecialFrameStyle({
    required this.bgColors,
    this.outerBorderColor,
    this.outerBorderWidth = 1.0,
    required this.innerBorderColor,
    this.innerBorderWidth = 1.2,
    this.innerBorderStyle = InnerBorderStyle.solid,
    required this.slotBorderColor,
    this.slotBorderWidth = 1.3,
    this.emptySlotColor = const Color(0xEBFFFFFF),
    required this.fgColor,
    this.subColor,
    this.isDark = false,
    this.radius = 13,
    this.innerRadius = 8,
    this.pattern = SpecialFramePattern.none,
    this.decos = const [],
  });
}

const Map<FourCutFrameDesign, SpecialFrameStyle> specialCollectionSpecs = {
  FourCutFrameDesign.openingDay: SpecialFrameStyle(
    bgColors: [Color(0xFFFFFDF7), Color(0xFFF5EFE2)],
    outerBorderColor: Color(0xFFE7DCC6),
    innerBorderColor: Color(0x73B4863E),
    slotBorderColor: Color(0xFFDFD3BC),
    emptySlotColor: Color(0xFFFFFFFF),
    fgColor: Color(0xFF131D36),
    decos: [
      SpecialDecoItem('🎟️', top: 6, left: 8),
      SpecialDecoItem('✨', top: 7, right: 9),
      SpecialDecoItem('⚾', bottom: 22, left: 8),
      SpecialDecoItem('🎉', bottom: 22, right: 8),
    ],
  ),
  FourCutFrameDesign.allStar: SpecialFrameStyle(
    bgColors: [Color(0xFF1E1B4B), Color(0xFF312E81), Color(0xFF4C1D95)],
    innerBorderColor: Color(0x8CF472B6),
    innerBorderWidth: 1.0,
    slotBorderColor: Color(0xFF67E8F9),
    emptySlotColor: Color(0xEBFFFFFF),
    fgColor: Color(0xFFFDF4FF),
    isDark: true,
    decos: [
      SpecialDecoItem('🌟', top: 6, left: 8),
      SpecialDecoItem('🎆', top: 6, right: 8),
      SpecialDecoItem('⚡', align: Alignment(-0.99, -0.06), fontSize: 11),
      SpecialDecoItem('🪩', bottom: 22, left: 8),
      SpecialDecoItem('✨', bottom: 22, right: 8),
    ],
  ),
  FourCutFrameDesign.championship: SpecialFrameStyle(
    bgColors: [Color(0xFF111827), Color(0xFF1F2937)],
    innerBorderColor: Color(0xADF6DFAF),
    innerBorderWidth: 1.4,
    slotBorderColor: Color(0x8CE2C27A),
    emptySlotColor: Color(0xEDFFFBEB),
    fgColor: Color(0xFFF6DFAF),
    isDark: true,
    decos: [
      SpecialDecoItem('✨', top: 7, left: 9),
      SpecialDecoItem('👑', top: 6, right: 9),
      SpecialDecoItem('🏆', bottom: 22, left: 8),
      SpecialDecoItem('🥂', bottom: 22, right: 8),
    ],
  ),
  FourCutFrameDesign.rainyDay: SpecialFrameStyle(
    bgColors: [Color(0xFFE0F2FE), Color(0xFFBAE6FD), Color(0xFFDBEAFE)],
    outerBorderColor: Color(0xFF93C5FD),
    innerBorderColor: Color(0x733B82F6),
    innerBorderStyle: InnerBorderStyle.dashed,
    slotBorderColor: Color(0xFFFFFFFF),
    emptySlotColor: Color(0xDBFFFFFF),
    fgColor: Color(0xFF1E3A8A),
    decos: [
      SpecialDecoItem('🌧️', top: 6, left: 8),
      SpecialDecoItem('💧', top: 7, right: 9),
      SpecialDecoItem('🫧', align: Alignment(0.99, 0.04), fontSize: 11),
      SpecialDecoItem('☂️', bottom: 22, left: 8),
      SpecialDecoItem('🌈', bottom: 22, right: 8),
    ],
  ),
  FourCutFrameDesign.extraInnings: SpecialFrameStyle(
    bgColors: [Color(0xFF0F172A), Color(0xFF1E293B)],
    innerBorderColor: Color(0x7338BDF8),
    innerBorderWidth: 1.0,
    slotBorderColor: Color(0xFF38BDF8),
    emptySlotColor: Color(0xEBF8FAFC),
    fgColor: Color(0xFFE2E8F0),
    isDark: true,
    pattern: SpecialFramePattern.scoreboard,
    decos: [
      SpecialDecoItem('🌙', top: 6, left: 8),
      SpecialDecoItem('⏱️', bottom: 22, left: 8),
      SpecialDecoItem('🔥', bottom: 22, right: 8),
    ],
  ),
  FourCutFrameDesign.biasBirthday: SpecialFrameStyle(
    bgColors: [Color(0xFFFFFDF0), Color(0xFFFEF3C7), Color(0xFFFCE7F3)],
    outerBorderColor: Color(0xFFFBCFE8),
    innerBorderColor: Color(0x73EC4899),
    innerBorderWidth: 1.3,
    innerBorderStyle: InnerBorderStyle.dashed,
    slotBorderColor: Color(0xFFF472B6),
    emptySlotColor: Color(0xFFFFFFFF),
    fgColor: Color(0xFF9D174D),
    decos: [
      SpecialDecoItem('🎀', top: 6, left: 8),
      SpecialDecoItem('💖', top: 7, right: 9),
      SpecialDecoItem('🕯️', align: Alignment(-0.99, 0.0), fontSize: 11),
      SpecialDecoItem('🎂', bottom: 22, left: 8),
      SpecialDecoItem('🍓', bottom: 22, right: 8),
    ],
  ),
  FourCutFrameDesign.bestieTwin: SpecialFrameStyle(
    bgColors: [Color(0xFFF5F3FF), Color(0xFFEDE9FE), Color(0xFFFCE7F3)],
    outerBorderColor: Color(0xFFDDD6FE),
    innerBorderColor: Color(0x5C8B5CF6),
    slotBorderColor: Color(0xFFC4B5FD),
    emptySlotColor: Color(0xFFFFFFFF),
    fgColor: Color(0xFF5B21B6),
    decos: [
      SpecialDecoItem('💜', top: 6, left: 8),
      SpecialDecoItem('🍀', top: 6, right: 8),
      SpecialDecoItem('🫧', align: Alignment(0.99, 0.08), fontSize: 11),
      SpecialDecoItem('👯‍♀️', bottom: 22, left: 8),
      SpecialDecoItem('🫶', bottom: 22, right: 8),
    ],
  ),
  FourCutFrameDesign.awayTrip: SpecialFrameStyle(
    bgColors: [Color(0xFFF8FAFC), Color(0xFFECFDF5)],
    outerBorderColor: Color(0xFFA7F3D0),
    outerBorderWidth: 1.2,
    innerBorderColor: Color(0x8010B981),
    innerBorderStyle: InnerBorderStyle.dashed,
    slotBorderColor: Color(0xFFCBD5E1),
    emptySlotColor: Color(0xFFFFFFFF),
    fgColor: Color(0xFF162B49),
    pattern: SpecialFramePattern.boarding,
    decos: [
      SpecialDecoItem('✈️', top: 6, left: 8),
      SpecialDecoItem('📍', top: 6, right: 9),
      SpecialDecoItem('🧳', bottom: 32, left: 8),
      SpecialDecoItem('🎫', bottom: 32, right: 8),
    ],
  ),
  FourCutFrameDesign.foodieSnack: SpecialFrameStyle(
    bgColors: [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
    outerBorderColor: Color(0xFFFCD34D),
    outerBorderWidth: 1.2,
    innerBorderColor: Color(0x73D97706),
    innerBorderWidth: 1.3,
    innerBorderStyle: InnerBorderStyle.dashed,
    slotBorderColor: Color(0xFFF59E0B),
    emptySlotColor: Color(0xFFFFFFFF),
    fgColor: Color(0xFF92400E),
    decos: [
      SpecialDecoItem('🍺', top: 6, left: 8),
      SpecialDecoItem('🍤', top: 6, right: 8),
      SpecialDecoItem('🍦', align: Alignment(-0.99, -0.04), fontSize: 11),
      SpecialDecoItem('🍗', bottom: 22, left: 8),
      SpecialDecoItem('🥨', bottom: 22, right: 8),
    ],
  ),
  FourCutFrameDesign.luckyCharm: SpecialFrameStyle(
    bgColors: [Color(0xFFECFDF5), Color(0xFFD1FAE5)],
    outerBorderColor: Color(0xFF6EE7B7),
    outerBorderWidth: 1.2,
    innerBorderColor: Color(0x61059669),
    slotBorderColor: Color(0xFF34D399),
    emptySlotColor: Color(0xEBFFFFFF),
    fgColor: Color(0xFF064E3B),
    decos: [
      SpecialDecoItem(
        '🍀',
        vectorType: FourCutVectorDecoType.fourLeafClover,
        top: 6,
        left: 8,
        fontSize: 18,
      ),
      SpecialDecoItem(
        '✨',
        vectorType: FourCutVectorDecoType.sparkleStar,
        top: 7,
        right: 9,
        fontSize: 16,
      ),
      SpecialDecoItem('🌈', bottom: 22, left: 8),
      SpecialDecoItem(
        '🍀',
        vectorType: FourCutVectorDecoType.fourLeafClover,
        bottom: 22,
        right: 8,
        fontSize: 17,
      ),
    ],
  ),
  FourCutFrameDesign.coquetteRibbon: SpecialFrameStyle(
    bgColors: [Color(0xFFFFF5F8), Color(0xFFFFE4EE)],
    outerBorderColor: Color(0xFFF9A8D4),
    outerBorderWidth: 1.5,
    innerBorderColor: Color(0xA6EC4899),
    innerBorderWidth: 1.6,
    innerBorderStyle: InnerBorderStyle.dotted,
    slotBorderColor: Color(0xFFF472B6),
    emptySlotColor: Color(0xFFFFFFFF),
    fgColor: Color(0xFF9D174D),
    pattern: SpecialFramePattern.lace,
    decos: [
      SpecialDecoItem(
        '🎀',
        vectorType: FourCutVectorDecoType.ribbonBow,
        top: 5,
        left: 8,
        fontSize: 20,
      ),
      SpecialDecoItem(
        '🤍',
        vectorType: FourCutVectorDecoType.pearlDot,
        top: 6,
        right: 8,
        fontSize: 15,
      ),
      SpecialDecoItem('🩷', align: Alignment(-0.99, -0.08), fontSize: 11),
      SpecialDecoItem('🦢', bottom: 22, left: 8),
      SpecialDecoItem(
        '🎀',
        vectorType: FourCutVectorDecoType.ribbonBow,
        bottom: 22,
        right: 8,
        fontSize: 19,
      ),
    ],
  ),
  FourCutFrameDesign.retroFilm: SpecialFrameStyle(
    bgColors: [Color(0xFF18181B), Color(0xFF18181B)],
    innerBorderColor: Color(0x00000000),
    innerBorderStyle: InnerBorderStyle.none,
    slotBorderColor: Color(0xFF3F3F46),
    slotBorderWidth: 1.0,
    emptySlotColor: Color(0xFFF4F4F5),
    fgColor: Color(0xFFFB923C),
    subColor: Color(0xFFA1A1AA),
    isDark: true,
    pattern: SpecialFramePattern.film,
    decos: [SpecialDecoItem('🎞️', bottom: 18, left: 18, fontSize: 12)],
  ),
  FourCutFrameDesign.newspaperHero: SpecialFrameStyle(
    bgColors: [Color(0xFFF4EFE6), Color(0xFFF4EFE6)],
    outerBorderColor: Color(0xFFD6CEC0),
    innerBorderColor: Color(0xFF44403C),
    slotBorderColor: Color(0xFF44403C),
    slotBorderWidth: 1.0,
    emptySlotColor: Color(0xFFFAF8F5),
    fgColor: Color(0xFF1C1917),
    radius: 4,
    innerRadius: 2,
    pattern: SpecialFramePattern.newspaper,
    decos: [SpecialDecoItem('✒️', bottom: 22, right: 10, fontSize: 12)],
  ),
  FourCutFrameDesign.cherryPicnic: SpecialFrameStyle(
    bgColors: [Color(0xFFFFF1F2), Color(0xFFFFF1F2)],
    outerBorderColor: Color(0xFFFDA4AF),
    outerBorderWidth: 1.2,
    innerBorderColor: Color(0xD9FFFFFF),
    innerBorderWidth: 1.5,
    slotBorderColor: Color(0xFFFB7185),
    emptySlotColor: Color(0xFFFFFFFF),
    fgColor: Color(0xFF9F1239),
    pattern: SpecialFramePattern.gingham,
    decos: [
      SpecialDecoItem(
        '🍒',
        vectorType: FourCutVectorDecoType.cherryPair,
        top: 6,
        left: 8,
        fontSize: 18,
      ),
      SpecialDecoItem(
        '🌼',
        vectorType: FourCutVectorDecoType.daisyFlower,
        top: 6,
        right: 8,
        fontSize: 17,
      ),
      SpecialDecoItem('🍓', align: Alignment(0.99, 0.04), fontSize: 11),
      SpecialDecoItem('🧺', bottom: 22, left: 8),
      SpecialDecoItem(
        '🍒',
        vectorType: FourCutVectorDecoType.cherryPair,
        bottom: 22,
        right: 8,
        fontSize: 18,
      ),
    ],
  ),
  FourCutFrameDesign.starryFireworks: SpecialFrameStyle(
    bgColors: [Color(0xFF0B1120), Color(0xFF172554)],
    innerBorderColor: Color(0x59FDE047),
    innerBorderWidth: 1.0,
    slotBorderColor: Color(0xB8FDE047),
    emptySlotColor: Color(0xE6FFFFFF),
    fgColor: Color(0xFFFEF08A),
    isDark: true,
    pattern: SpecialFramePattern.fireworks,
    decos: [
      SpecialDecoItem('🎆', top: 5, left: 7),
      SpecialDecoItem('✨', top: 7, right: 9),
      SpecialDecoItem('⭐', align: Alignment(-0.99, -0.10), fontSize: 11),
      SpecialDecoItem('🎇', bottom: 22, left: 8),
      SpecialDecoItem('🌙', bottom: 22, right: 8),
    ],
  ),
  FourCutFrameDesign.y2kHologram: SpecialFrameStyle(
    bgColors: [
      Color(0xFFE0E7FF),
      Color(0xFFFCE7F3),
      Color(0xFFCFFAFE),
      Color(0xFFF3E8FF),
    ],
    outerBorderColor: Color(0xFFFFFFFF),
    outerBorderWidth: 1.5,
    innerBorderColor: Color(0xE0FFFFFF),
    slotBorderColor: Color(0xFF818CF8),
    emptySlotColor: Color(0xE0FFFFFF),
    fgColor: Color(0xFF312E81),
    decos: [
      SpecialDecoItem('💿', top: 6, left: 8),
      SpecialDecoItem('🦋', top: 6, right: 8),
      SpecialDecoItem(
        '✦',
        align: Alignment(-0.99, 0.0),
        fontSize: 12,
        color: Color(0xFF4F46E5),
      ),
      SpecialDecoItem('🪽', bottom: 22, left: 8),
      SpecialDecoItem('📱', bottom: 22, right: 8),
    ],
  ),
  FourCutFrameDesign.sweetValentine: SpecialFrameStyle(
    bgColors: [Color(0xFF881337), Color(0xFFBE123C), Color(0xFFE11D48)],
    innerBorderColor: Color(0xA6FECDD3),
    innerBorderStyle: InnerBorderStyle.dashed,
    slotBorderColor: Color(0xFFFECDD3),
    emptySlotColor: Color(0xFFFFF5F7),
    fgColor: Color(0xFFFFF1F2),
    isDark: true,
    decos: [
      SpecialDecoItem('💝', top: 6, left: 8),
      SpecialDecoItem('🌹', top: 6, right: 8),
      SpecialDecoItem('🍫', bottom: 22, left: 8),
      SpecialDecoItem('💌', bottom: 22, right: 8),
    ],
  ),
  FourCutFrameDesign.spookyHalloween: SpecialFrameStyle(
    bgColors: [Color(0xFF2E1065), Color(0xFF4C1D95), Color(0xFF1E1B4B)],
    innerBorderColor: Color(0x8CFB923C),
    innerBorderStyle: InnerBorderStyle.dashed,
    slotBorderColor: Color(0xFFFB923C),
    emptySlotColor: Color(0xFFFAF5FF),
    fgColor: Color(0xFFFDBA74),
    isDark: true,
    decos: [
      SpecialDecoItem('🦇', top: 6, left: 8),
      SpecialDecoItem('👻', top: 6, right: 8),
      SpecialDecoItem('🕸️', align: Alignment(0.99, -0.04), fontSize: 11),
      SpecialDecoItem('🎃', bottom: 22, left: 8),
      SpecialDecoItem('🍬', bottom: 22, right: 8),
    ],
  ),
  FourCutFrameDesign.newYearCamp: SpecialFrameStyle(
    bgColors: [Color(0xFFFFF7ED), Color(0xFFFFEDD5), Color(0xFFFCE7F3)],
    outerBorderColor: Color(0xFFFDBA74),
    innerBorderColor: Color(0x59EA580C),
    slotBorderColor: Color(0xFFFB923C),
    emptySlotColor: Color(0xFFFFFFFF),
    fgColor: Color(0xFF9A3412),
    decos: [
      SpecialDecoItem('🌅', top: 6, left: 8),
      SpecialDecoItem('🌴', top: 6, right: 8),
      SpecialDecoItem('✈️', bottom: 22, left: 8),
      SpecialDecoItem('🧧', bottom: 22, right: 8),
    ],
  ),
};

enum FourCutTheme {
  white('화이트'),
  cream('크림'),
  babyPink('베이비 핑크'),
  softSky('스카이'),
  butterYellow('버터'),
  sageMint('세이지 민트'),
  softLavender('라벤더'),
  pastel('팀 파스텔'),
  team('구단 컬러'),
  dark('블랙');

  final String label;
  const FourCutTheme(this.label);

  bool get isLight => this != FourCutTheme.team && this != FourCutTheme.dark;

  Color? get fixedColor => switch (this) {
    FourCutTheme.white => Colors.white,
    FourCutTheme.cream => const Color(0xFFF7F3EB),
    FourCutTheme.babyPink => const Color(0xFFFCE7EC),
    FourCutTheme.softSky => const Color(0xFFE6F1FA),
    FourCutTheme.butterYellow => const Color(0xFFFDF6D8),
    FourCutTheme.sageMint => const Color(0xFFE6F2EC),
    FourCutTheme.softLavender => const Color(0xFFEFEAFA),
    FourCutTheme.dark => const Color(0xFF0E0E0E),
    FourCutTheme.team || FourCutTheme.pastel => null,
  };
}

enum TopBadgeStyle { english, korean, nickname, hidden }

enum PositionCharacter {
  pitcher('투수', 'assets/images/characters/pitcher.png'),
  batter('타자', 'assets/images/characters/batter.png'),
  catcher('포수', 'assets/images/characters/catcher.png');

  final String label;
  final String assetPath;
  const PositionCharacter(this.label, this.assetPath);
}

enum JerseyTopperMode {
  both('2벌 (홈+어웨이)'),
  home('1벌 (홈)'),
  away('1벌 (어웨이)');

  final String label;
  const JerseyTopperMode(this.label);
}

enum CustomPhotoTint {
  glass('화이트'),
  cream('크림'),
  team('구단컬러'),
  dark('다크'),
  none('원본');

  final String label;
  const CustomPhotoTint(this.label);
}

enum CustomCutBorder {
  white('클린 화이트'),
  shadow('섀도우'),
  team('구단 라인'),
  none('노테두리');

  final String label;
  const CustomCutBorder(this.label);
}

class CustomPhotoPreset {
  final String id;
  final String name;
  final String imagePath;
  final double blur;
  final double zoom;
  final int tintIndex;
  final double tintOpacity;
  final int borderIndex;
  final int layoutIndex;

  const CustomPhotoPreset({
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

  factory CustomPhotoPreset.fromJson(Map<String, dynamic> json) {
    return CustomPhotoPreset(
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

class TeamMemeProfile {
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

  const TeamMemeProfile({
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

TeamMemeProfile resolveTeamMemeProfile(TeamModel? team) {
  final key = '${team?.name ?? ''} ${team?.symplename ?? ''}'.toUpperCase();
  if (key.contains('LG') || key.contains('트윈스') || key.contains('엘지')) {
    return const TeamMemeProfile(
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
        'LG TWINS × ilu 4CUT',
      ],
      stadiumMeme: '무적 LG! 오늘 잠실은 우리 거',
      stadiumSubMeme: '유광잠바 입을 계절이 온다 🔥',
    );
  }
  if (key.contains('한화') || key.contains('HANWHA') || key.contains('이글스')) {
    return const TeamMemeProfile(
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
        'HANWHA × ilu 4CUT',
      ],
      stadiumMeme: '나는 행복합니다... 한화라서 🥹',
      stadiumSubMeme: '대전 빵지순례 + 직관 풀코스 🥖',
    );
  }
  if (key.contains('KIA') || key.contains('기아') || key.contains('타이거즈')) {
    return const TeamMemeProfile(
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
        'KIA TIGERS × ilu 4CUT',
      ],
      stadiumMeme: '최강 KIA! 챔필 승요 출근 🐯',
      stadiumSubMeme: '오늘도 삐끼삐끼 추고 가자 ✨',
    );
  }
  if (key.contains('삼성') || key.contains('SAMSUNG') || key.contains('라이온즈')) {
    return const TeamMemeProfile(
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
        'SAMSUNG × ilu 4CUT',
      ],
      stadiumMeme: '라팍 블루존 인증샷 완료 💙',
      stadiumSubMeme: '내 혈관엔 푸른 피가 흐른다!',
    );
  }
  if (key.contains('SSG') || key.contains('랜더스') || key.contains('쓱')) {
    return const TeamMemeProfile(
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
        'SSG LANDERS × ilu 4CUT',
      ],
      stadiumMeme: '랜더스필드 크림새우 국룰 🍤',
      stadiumSubMeme: '오늘도 쓱- 승요 예약 완료 ✨',
    );
  }
  if (key.contains('롯데') || key.contains('LOTTE') || key.contains('자이언츠')) {
    return const TeamMemeProfile(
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
        'LOTTE GIANTS × ilu 4CUT',
      ],
      stadiumMeme: '사직 노래방 개장! 마! 이긴다 🎤',
      stadiumSubMeme: '주황 봉다리 + 신문지 응원 완',
    );
  }
  if (key.contains('NC') || key.contains('다이노스') || key.contains('엔씨')) {
    return const TeamMemeProfile(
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
        'NC DINOS × ilu 4CUT',
      ],
      stadiumMeme: '거침없이 가자! 엔팍 승요 🦕',
      stadiumSubMeme: '단디 굿즈 풀장착 완료 💙',
    );
  }
  if (key.contains('KT') || key.contains('위즈') || key.contains('케이티')) {
    return const TeamMemeProfile(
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
        'KT WIZ × ilu 4CUT',
      ],
      stadiumMeme: '위즈파크 진미통닭은 국룰 🍗',
      stadiumSubMeme: '마법 같은 역전승 가보자고 ✨',
    );
  }
  if (key.contains('키움') || key.contains('KIWOOM') || key.contains('히어로즈')) {
    return const TeamMemeProfile(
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
        'KIWOOM × ilu 4CUT',
      ],
      stadiumMeme: '비 와도 끄떡없는 고척 승요 ❄️',
      stadiumSubMeme: '에어컨 아래 크림새우 먹는 중 🍤',
    );
  }
  // Default: 두산 베어스
  return const TeamMemeProfile(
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
    mukbang: ['먹산 출근 완료 🍗', '먹으러 잠실 온 거 맞음', '야구장 직관 먹방 풀코스', '유니폼 또 샀어?'],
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
      'DOOSAN × ilu 4CUT',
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
  final Map<String, dynamic>? extraConfig;

  const FourCutStudioResult({
    required this.compositeFile,
    required this.cutPhotos,
    required this.layout,
    this.design = FourCutFrameDesign.classic,
    required this.theme,
    required this.wordmarkMode,
    required this.sticker,
    required this.comment,
    this.extraConfig,
  });

  Map<String, dynamic> toConfigMap() => {
    ...?extraConfig,
    'layout': layout.name,
    'design': design.name,
    'theme': theme.name,
    'wordmarkMode': wordmarkMode.name,
    'sticker': sticker,
    'comment': comment,
  };
}


const List<({String code, String en, String ko})> kboRouteStops = [
  (code: 'SEL', en: 'JAMSIL', ko: '잠실'),
  (code: 'GCK', en: 'GOCHEOK', ko: '고척'),
  (code: 'ICN', en: 'INCHEON', ko: '인천'),
  (code: 'SWN', en: 'SUWON', ko: '수원'),
  (code: 'CJJ', en: 'DAEJEON', ko: '대전'),
  (code: 'TAE', en: 'DAEGU', ko: '대구'),
  (code: 'KWJ', en: 'GWANGJU', ko: '광주'),
  (code: 'PUS', en: 'SAJIK', ko: '사직'),
  (code: 'CNW', en: 'CHANGWON', ko: '창원'),
];

String routeLabel(String code) {
  return kboRouteStops
      .firstWhere((e) => e.code == code, orElse: () => kboRouteStops.first)
      .ko;
}

String routeEn(String code) {
  return kboRouteStops
      .firstWhere((e) => e.code == code, orElse: () => kboRouteStops.first)
      .en;
}

String? routeCodeForStadium(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final s = raw.trim();
  if (s.contains('잠실')) return 'SEL';
  if (s.contains('고척')) return 'GCK';
  if (s.contains('인천') || s.contains('문학') || s.contains('랜더스')) return 'ICN';
  if (s.contains('수원') || s.contains('위즈')) return 'SWN';
  if (s.contains('대전') || s.contains('이글스파크') || s.contains('볼파크')) {
    return 'CJJ';
  }
  if (s.contains('대구') || s.contains('라이온즈파크') || s.contains('라팍')) {
    return 'TAE';
  }
  if (s.contains('광주') || s.contains('챔피언스')) return 'KWJ';
  if (s.contains('사직') || s.contains('부산')) return 'PUS';
  if (s.contains('창원') || s.contains('엔씨파크')) return 'CNW';
  return null;
}

String? routeCodeForTeam(TeamModel? team) {
  final name = team?.symplename ?? '';
  if (name.contains('두산') || name.contains('LG')) return 'SEL';
  if (name.contains('키움')) return 'GCK';
  if (name.contains('SSG')) return 'ICN';
  if (name.contains('KT')) return 'SWN';
  if (name.contains('한화')) return 'CJJ';
  if (name.contains('삼성')) return 'TAE';
  if (name.contains('기아') || name.contains('KIA')) return 'KWJ';
  if (name.contains('롯데')) return 'PUS';
  if (name.contains('NC')) return 'CNW';
  return routeCodeForStadium(team?.stadium);
}
