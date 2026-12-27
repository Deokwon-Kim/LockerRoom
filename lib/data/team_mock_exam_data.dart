import 'dart:math';

import 'package:lockerroom/data/jersey_number_data.dart';
import 'package:lockerroom/model/quiz_question_model.dart';

class _TeamExamProfile {
  final String team; // e.g. '두산베어스'
  final String displayName; // e.g. '두산 베어스'
  final String city;
  final String stadium;
  final String foundedYear;
  final String predecessor;
  final String mascot;
  final String retiredLegend;
  final String slogan;
  final String ksTitles;
  final String teamColorName;
  final String signatureSpot;
  final String season2026Rank;
  final String season2026Record;
  final String season2026WinPct;
  final List<({String q, String a, List<String> d, String exp, String diff})>
      season2026Situations;

  const _TeamExamProfile({
    required this.team,
    required this.displayName,
    required this.city,
    required this.stadium,
    required this.foundedYear,
    required this.predecessor,
    required this.mascot,
    required this.retiredLegend,
    required this.slogan,
    required this.ksTitles,
    required this.teamColorName,
    required this.signatureSpot,
    required this.season2026Rank,
    required this.season2026Record,
    required this.season2026WinPct,
    required this.season2026Situations,
  });
}

const List<_TeamExamProfile> _kProfiles = [
  _TeamExamProfile(
    team: '두산베어스',
    displayName: '두산 베어스',
    city: '서울',
    stadium: '잠실야구장',
    foundedYear: '1982년',
    predecessor: 'OB 베어스',
    mascot: '철웅이',
    retiredLegend: '박철순 (21번)',
    slogan: '미라클 두산',
    ksTitles: '6회',
    teamColorName: '네이비',
    signatureSpot: '잠실 1루 응원석',
    season2026Rank: '5위',
    season2026Record: '73승 5무 66패',
    season2026WinPct: '0.525',
    season2026Situations: [
      (
        q: '2026 정규시즌에서 5위를 기록한 두산의 포스트시즌 진출 마지노선 성적(승-무-패)은?',
        a: '73승 5무 66패',
        d: ['78승 1무 65패', '65승 5무 74패', '79승 2무 63패'],
        exp: '두산 베어스는 2026 정규시즌 73승 5무 66패(승률 0.525)로 5위를 차지했어요.',
        diff: 'hard',
      ),
      (
        q: '2026시즌 신인왕을 차지한 포수 허인서 이전, 가장 최근에 포수 신인왕을 배출했던 두산(2010년)의 주인공은?',
        a: '양의지',
        d: ['박세혁', '장승현', '홍성흔'],
        exp: '양의지 선수가 2010년 두산 소속으로 포수 신인왕을 수상한 뒤 16년 만인 2026년 허인서 선수가 이어받았어요.',
        diff: 'medium',
      ),
      (
        q: 'KBO 역사상 유일하게 "포수" 포지션으로 사이클링 히트(2021년)를 달성한 선수는?',
        a: '양의지',
        d: ['강민호', '박동원', '이재원'],
        exp: '양의지 선수는 NC 시절인 2021년 포수 최초 사이클링 히트를 기록했어요.',
        diff: 'medium',
      ),
    ],
  ),
  _TeamExamProfile(
    team: 'LG트윈스',
    displayName: 'LG 트윈스',
    city: '서울',
    stadium: '잠실야구장',
    foundedYear: '1990년',
    predecessor: 'MBC 청룡',
    mascot: '럭키 & 스타',
    retiredLegend: '김용수 (41번)',
    slogan: '무적 LG',
    ksTitles: '3회',
    teamColorName: '버건디/레드',
    signatureSpot: '잠실 1루 유광점퍼 존',
    season2026Rank: '4위',
    season2026Record: '78승 1무 65패',
    season2026WinPct: '0.545',
    season2026Situations: [
      (
        q: '2026년 8월 25일 잠실 NC전, KBO 사상 최초로 연장전에서 사이클링 히트를 완성하고 팀의 연장 10회 5:4 끝내기 승리를 이끈 LG 타자는?',
        a: '오스틴 딘',
        d: ['홍창기', '오지환', '박해민'],
        exp: '오스틴 딘은 2026년 8월 25일 잠실 NC전에서 KBO 통산 33호이자 사상 최초 연장전 사이클링 히트를 달성했어요.',
        diff: 'hard',
      ),
      (
        q: '2026시즌 LG 트윈스에서 15승으로 KT 고영표와 함께 공동 다승왕에 오른 투수는?',
        a: '임찬규',
        d: ['손주영', '최원태', '유영찬'],
        exp: '임찬규 선수는 2026시즌 15승을 거두며 고영표와 공동 다승왕을 차지했어요.',
        diff: 'medium',
      ),
      (
        q: '2026 정규시즌에서 4위로 포스트시즌에 진출한 LG 트윈스의 시즌 최종 승률은?',
        a: '0.545',
        d: ['0.556', '0.525', '0.589'],
        exp: 'LG는 2026시즌 78승 1무 65패(승률 0.545)로 정규시즌 4위를 기록했어요.',
        diff: 'hard',
      ),
    ],
  ),
  _TeamExamProfile(
    team: '삼성라이온즈',
    displayName: '삼성 라이온즈',
    city: '대구',
    stadium: '대구삼성라이온즈파크',
    foundedYear: '1982년',
    predecessor: '삼성 라이온즈 (원년 창단)',
    mascot: '블레오 패밀리',
    retiredLegend: '이승엽 (36번)',
    slogan: '최강 삼성',
    ksTitles: '9회',
    teamColorName: '블루',
    signatureSpot: '라팍 블루존',
    season2026Rank: '2위',
    season2026Record: '83승 3무 58패',
    season2026WinPct: '0.589',
    season2026Situations: [
      (
        q: '2026 한국시리즈 2차전(수원), 연장 12회초 KT의 송구 실책을 틈타 결승 득점을 올리며 시리즈 1승 1패 균형을 맞춘 삼성 주자는?',
        a: '디아즈',
        d: ['구자욱', '김영웅', '김지찬'],
        exp: '연장 12회초 1사 1·2루 상황에서 이재현의 내야 땅볼 때 상대 실책으로 디아즈가 결승 득점을 올렸어요.',
        diff: 'hard',
      ),
      (
        q: '2026 한국시리즈에서 20타수 10안타(0.500) 6타점으로 MVP(97표 중 72표)와 정규시즌 타격왕(0.371)을 모두 거머쥔 삼성 선수는?',
        a: '구자욱',
        d: ['강민호', '김영웅', '김지찬'],
        exp: '캡틴 구자욱은 2026년 타격왕(0.371)과 한국시리즈 MVP를 동시 석권했어요.',
        diff: 'medium',
      ),
      (
        q: '2026시즌 35세이브로 KBO 세이브왕에 오른 삼성 라이온즈 마무리 투수는?',
        a: '김재윤',
        d: ['오승환', '원태인', '백정현'],
        exp: '김재윤 선수는 2026시즌 35세이브를 기록하며 세이브 1위에 올랐어요.',
        diff: 'medium',
      ),
    ],
  ),
  _TeamExamProfile(
    team: 'KIA타이거즈',
    displayName: 'KIA 타이거즈',
    city: '광주',
    stadium: '광주기아챔피언스필드',
    foundedYear: '1982년',
    predecessor: '해태 타이거즈',
    mascot: '호걸이',
    retiredLegend: '선동열 (18번)',
    slogan: '최강 KIA',
    ksTitles: '12회',
    teamColorName: '레드/블랙',
    signatureSpot: '챔필 K9/응원석',
    season2026Rank: '3위',
    season2026Record: '79승 2무 63패',
    season2026WinPct: '0.556',
    season2026Situations: [
      (
        q: '2026시즌 정규시즌 MVP와 홈런왕을 동시에 석권한 김도영 선수의 2026년 최종 홈런 개수는?',
        a: '45홈런',
        d: ['38홈런', '41홈런', '48홈런'],
        exp: '김도영 선수는 2026시즌 45홈런을 기록하며 홈런왕과 정규시즌 MVP를 동시에 차지했어요.',
        diff: 'hard',
      ),
      (
        q: '2026 정규시즌에서 79승 2무 63패로 KIA 타이거즈가 기록한 최종 순위는?',
        a: '3위',
        d: ['1위', '2위', '4위'],
        exp: 'KIA는 2026시즌 79승 2무 63패(승률 0.556)로 정규시즌 3위를 기록했어요.',
        diff: 'medium',
      ),
      (
        q: '김도영 선수가 2024년 달성한 "최소 타석(4타석) 내추럴 사이클링 히트"의 올바른 타격 순서는?',
        a: '단타 → 2루타 → 3루타 → 홈런',
        d: ['홈런 → 3루타 → 2루타 → 단타', '2루타 → 단타 → 홈런 → 3루타', '단타 → 홈런 → 2루타 → 3루타'],
        exp: '내추럴 사이클링 히트는 단타·2루타·3루타·홈런 순서대로 기록하는 희귀 기록이에요.',
        diff: 'hard',
      ),
    ],
  ),
  _TeamExamProfile(
    team: '한화이글스',
    displayName: '한화 이글스',
    city: '대전',
    stadium: '대전 한화생명 볼파크',
    foundedYear: '1986년',
    predecessor: '빙그레 이글스',
    mascot: '수리',
    retiredLegend: '송진우 (21번)',
    slogan: '최강 한화',
    ksTitles: '1회',
    teamColorName: '오렌지',
    signatureSpot: '대전 오렌지 응원석',
    season2026Rank: '9위',
    season2026Record: '57승 4무 83패',
    season2026WinPct: '0.407',
    season2026Situations: [
      (
        q: '2026시즌 2010년 양의지 이후 무려 16년 만에 포수 신인왕을 수상한 한화 이글스 선수는?',
        a: '허인서',
        d: ['최재훈', '문현빈', '김서현'],
        exp: '한화 포수 허인서 선수는 2026시즌 16년 만의 포수 신인왕에 올랐어요.',
        diff: 'medium',
      ),
      (
        q: 'KBO 역대 최연소 사이클링 히트(2004년, 만 21세)를 기록한 한화 이글스 출신 선수는?',
        a: '신종길',
        d: ['김태균', '정근우', '이용규'],
        exp: '신종길 선수가 2004년 대전 두산전에서 만 21세의 나이로 최연소 사이클링 히트를 달성했어요.',
        diff: 'hard',
      ),
      (
        q: 'KBO 역대 최고령 노히트노런(2000년, 만 34세)을 달성한 한화 레전드 투수는?',
        a: '송진우',
        d: ['정민철', '류현진', '구대성'],
        exp: '송진우 선수는 2000년 5월 18일 해태전에서 만 34세 최고령 노히트노런을 기록했어요.',
        diff: 'hard',
      ),
    ],
  ),
  _TeamExamProfile(
    team: '롯데자이언츠',
    displayName: '롯데 자이언츠',
    city: '부산',
    stadium: '사직야구장',
    foundedYear: '1982년',
    predecessor: '롯데 자이언츠 (원년 창단)',
    mascot: '누리',
    retiredLegend: '최동원 (11번)',
    slogan: '투혼 투지',
    ksTitles: '2회',
    teamColorName: '네이비/레드',
    signatureSpot: '사직 외야·봉다리 응원석',
    season2026Rank: '7위',
    season2026Record: '64승 3무 77패',
    season2026WinPct: '0.454',
    season2026Situations: [
      (
        q: '2026 정규시즌에서 롯데 자이언츠가 기록한 최종 순위와 승률의 조합으로 옳은 것은?',
        a: '7위 (0.454)',
        d: ['6위 (0.468)', '8위 (0.451)', '5위 (0.525)'],
        exp: '롯데는 2026시즌 64승 3무 77패(승률 0.454)로 NC(0.451)를 근소하게 앞서 7위를 기록했어요.',
        diff: 'hard',
      ),
      (
        q: '2026시즌 7위 롯데와 8위 NC의 최종 승수 차이는?',
        a: '0승 (동일한 64승)',
        d: ['1승', '2승', '3승'],
        exp: '롯데(64승 3무 77패)와 NC(64승 2무 78패)는 승수는 같았지만 무승부 1개 차이로 순위가 갈렸어요.',
        diff: 'hard',
      ),
      (
        q: '롯데 자이언츠의 영구결번 11번 주인공으로 한국시리즈 전설의 4승을 거둔 투수는?',
        a: '최동원',
        d: ['선동열', '염종석', '박동희'],
        exp: '무쇠팔 최동원 선수의 등번호 11번은 롯데 자이언츠의 영구결번이에요.',
        diff: 'easy',
      ),
    ],
  ),
  _TeamExamProfile(
    team: 'SSG랜더스',
    displayName: 'SSG 랜더스',
    city: '인천',
    stadium: '인천SSG랜더스필드',
    foundedYear: '2000년',
    predecessor: 'SK 와이번스',
    mascot: '랜디',
    retiredLegend: '박경완 (26번)',
    slogan: 'No Limits',
    ksTitles: '5회',
    teamColorName: '랜더스 레드',
    signatureSpot: '문학 그린존·1루 응원석',
    season2026Rank: '6위',
    season2026Record: '65승 5무 74패',
    season2026WinPct: '0.468',
    season2026Situations: [
      (
        q: '2026 정규시즌에서 SSG 랜더스가 기록한 최종 순위와 성적은?',
        a: '6위 (65승 5무 74패)',
        d: ['5위 (73승 5무 66패)', '7위 (64승 3무 77패)', '8위 (64승 2무 78패)'],
        exp: 'SSG는 2026시즌 65승 5무 74패(승률 0.468)로 6위를 기록했어요.',
        diff: 'hard',
      ),
      (
        q: 'SSG 랜더스(전신 SK 포함)가 역대 한국시리즈에서 기록한 통산 우승 횟수는?',
        a: '5회',
        d: ['3회', '4회', '6회'],
        exp: 'SK 시절 4회 + SSG 시절 1회(2022년)로 통산 5회 우승을 달성했어요.',
        diff: 'medium',
      ),
      (
        q: 'SSG 랜더스 영구결번 26번의 주인공이자 포수 명장으로 불리는 레전드는?',
        a: '박경완',
        d: ['김광현', '최정', '이만수'],
        exp: '박경완 선수의 등번호 26번은 인천 구단의 영구결번이에요.',
        diff: 'medium',
      ),
    ],
  ),
  _TeamExamProfile(
    team: 'KT위즈',
    displayName: 'KT 위즈',
    city: '수원',
    stadium: '수원KT위즈파크',
    foundedYear: '2013년',
    predecessor: '제10구단 신규 창단',
    mascot: '빅 & 또리',
    retiredLegend: '강백호·고영표(현역 프랜차이즈)',
    slogan: 'Winning KT',
    ksTitles: '1회',
    teamColorName: '블랙',
    signatureSpot: '위즈파크 워터페스티벌 존',
    season2026Rank: '1위',
    season2026Record: '90승 5무 49패',
    season2026WinPct: '0.647',
    season2026Situations: [
      (
        q: '2026 정규시즌 1위를 차지하며 90승 고지를 밟은 KT 위즈의 최종 성적은?',
        a: '90승 5무 49패',
        d: ['83승 3무 58패', '88승 4무 52패', '92승 2무 50패'],
        exp: 'KT 위즈는 2026 정규시즌 90승 5무 49패(승률 0.647)로 정규시즌 우승을 차지했어요.',
        diff: 'hard',
      ),
      (
        q: '2026 한국시리즈 1차전(수원)에서 KT 위즈가 삼성 라이온즈를 꺾은 최종 스코어는?',
        a: '8 : 7',
        d: ['3 : 2', '5 : 4', '10 : 5'],
        exp: 'KT는 2026 한국시리즈 1차전에서 삼성을 8:7로 꺾으며 기선 제압에 성공했어요.',
        diff: 'hard',
      ),
      (
        q: '2026시즌 15승을 거두며 LG 임찬규와 공동 다승왕에 오른 KT 에이스 투수는?',
        a: '고영표',
        d: ['소형준', '엄상백', '박영현'],
        exp: '고영표 선수는 2026시즌 15승으로 공동 다승왕에 올랐어요.',
        diff: 'medium',
      ),
    ],
  ),
  _TeamExamProfile(
    team: 'NC다이노스',
    displayName: 'NC 다이노스',
    city: '창원',
    stadium: '창원NC파크',
    foundedYear: '2011년',
    predecessor: '제9구단 신규 창단',
    mascot: '단디 & 쎄리',
    retiredLegend: '나성범·박민우(창단 멤버)',
    slogan: '거침없이 가자',
    ksTitles: '1회',
    teamColorName: '마린 블루',
    signatureSpot: '엔팍 콘코스·1루 응원석',
    season2026Rank: '8위',
    season2026Record: '64승 2무 78패',
    season2026WinPct: '0.451',
    season2026Situations: [
      (
        q: '2026년 8월 25일 잠실 경기에서 연장 10회 5:4로 패하며 KBO 최초 연장 사이클링 히트(오스틴 딘)를 허용한 상대 팀은?',
        a: 'NC 다이노스',
        d: ['롯데 자이언츠', '한화 이글스', '두산 베어스'],
        exp: '2026년 8월 25일 잠실 LG vs NC전에서 사상 최초 연장전 사이클링 히트가 나왔어요.',
        diff: 'hard',
      ),
      (
        q: '2026 정규시즌에서 NC 다이노스가 기록한 최종 순위와 승률은?',
        a: '8위 (0.451)',
        d: ['7위 (0.454)', '6위 (0.468)', '9위 (0.407)'],
        exp: 'NC는 2026시즌 64승 2무 78패(승률 0.451)로 8위를 기록했어요.',
        diff: 'hard',
      ),
      (
        q: '한 시즌에 개인 통산 2회 사이클링 히트(2015년)라는 진기록을 세운 NC 출신 외국인 타자는?',
        a: '에릭 테임즈',
        d: ['애런 알테어', '맷 데이비슨', '닉 마티니'],
        exp: '에릭 테임즈는 2015년 한 시즌에만 사이클링 히트를 두 차례 달성했어요.',
        diff: 'medium',
      ),
    ],
  ),
  _TeamExamProfile(
    team: '키움히어로즈',
    displayName: '키움 히어로즈',
    city: '서울',
    stadium: '고척스카이돔',
    foundedYear: '2008년',
    predecessor: '우리 히어로즈 / 넥센 히어로즈',
    mascot: '턱돌이',
    retiredLegend: '이택근·박병호(프랜차이즈)',
    slogan: '영웅 군단',
    ksTitles: '0회 (준우승 3회)',
    teamColorName: '버건디',
    signatureSpot: '고척돔 쾌적한 실내 응원석',
    season2026Rank: '10위',
    season2026Record: '50승 4무 90패',
    season2026WinPct: '0.357',
    season2026Situations: [
      (
        q: '2026 정규시즌에서 키움 히어로즈가 기록한 최종 성적(승-무-패)은?',
        a: '50승 4무 90패',
        d: ['57승 4무 83패', '64승 2무 78패', '48승 3무 93패'],
        exp: '키움은 2026시즌 50승 4무 90패(승률 0.357)로 시즌을 마감했어요.',
        diff: 'hard',
      ),
      (
        q: '2026년 정규시즌에서 키움 히어로즈의 최종 승률로 옳은 것은?',
        a: '0.357',
        d: ['0.407', '0.451', '0.388'],
        exp: '키움 히어로즈의 2026시즌 최종 승률은 0.357이에요.',
        diff: 'hard',
      ),
      (
        q: '국내 유일 돔구장인 고척스카이돔을 홈구장으로 쓰며, 히어로즈 계보의 시작 연도는?',
        a: '2008년',
        d: ['2000년', '2011년', '2013년'],
        exp: '히어로즈 구단은 2008년 창단되어 우리·넥센을 거쳐 현재 키움 히어로즈로 이어지고 있어요.',
        diff: 'medium',
      ),
    ],
  ),
];

/// 내 응원팀 전용 20문항 모의고사 생성 (등번호 10문항 + 구단 영역 10문항)
List<QuizQuestionModel> buildTeamOnlyMockExam(
  String teamName, {
  List<QuizQuestionModel> extraTeamQuestions = const [],
}) {
  final rng = Random();
  final profile = _kProfiles.firstWhere(
    (p) => p.team == teamName,
    orElse: () => _kProfiles.first,
  );
  final others = _kProfiles.where((p) => p.team != profile.team).toList();

  QuizQuestionModel makeQ({
    required String idSuffix,
    required String question,
    required String answer,
    required List<String> distractorPool,
    required String explanation,
    String difficulty = 'medium',
  }) {
    final distractors = <String>[];
    final pool = List<String>.from(distractorPool)..shuffle(rng);
    for (final d in pool) {
      if (distractors.length >= 3) break;
      if (d != answer && !distractors.contains(d)) {
        distractors.add(d);
      }
    }
    final opts = <String>[answer, ...distractors]..shuffle(rng);
    return QuizQuestionModel(
      quizId: 'mock_${profile.team}_$idSuffix',
      category: '모의고사',
      question: question,
      options: opts,
      correctIndex: opts.indexOf(answer),
      difficulty: difficulty,
      explanation: explanation,
      teamName: profile.team,
    );
  }

  // 1) 구단 전용 상식 10문항
  final teamTrivia = <QuizQuestionModel>[
    makeQ(
      idSuffix: 'stadium',
      question: '${profile.displayName}의 홈구장으로 옳은 것은?',
      answer: profile.stadium,
      distractorPool: others.map((e) => e.stadium).toList(),
      explanation: '${profile.displayName}의 홈구장은 ${profile.stadium}이에요.',
      difficulty: 'easy',
    ),
    makeQ(
      idSuffix: 'city',
      question: '${profile.displayName}의 연고지로 옳은 것은?',
      answer: profile.city,
      distractorPool: ['서울', '부산', '대구', '광주', '대전', '인천', '수원', '창원'],
      explanation: '${profile.displayName}은(는) ${profile.city}를 연고로 두고 있어요.',
      difficulty: 'easy',
    ),
    makeQ(
      idSuffix: 'founded',
      question: '${profile.displayName}의 창단(계보 시작) 연도로 옳은 것은?',
      answer: profile.foundedYear,
      distractorPool: ['1982년', '1986년', '1990년', '2000년', '2008년', '2011년', '2013년'],
      explanation: '${profile.displayName}의 역사는 ${profile.foundedYear}에 시작됐어요.',
      difficulty: 'medium',
    ),
    makeQ(
      idSuffix: 'predecessor',
      question: '${profile.displayName}의 전신(창단 계보)으로 옳은 것은?',
      answer: profile.predecessor,
      distractorPool: others.map((e) => e.predecessor).toList(),
      explanation: '${profile.displayName}의 계보는 ${profile.predecessor}에서 이어집니다.',
      difficulty: 'medium',
    ),
    makeQ(
      idSuffix: 'mascot',
      question: '${profile.displayName}의 대표 마스코트로 옳은 것은?',
      answer: profile.mascot,
      distractorPool: others.map((e) => e.mascot).toList(),
      explanation: '${profile.displayName}의 대표 마스코트는 ${profile.mascot}예요.',
      difficulty: 'easy',
    ),
    makeQ(
      idSuffix: 'legend',
      question: '${profile.displayName}을(를) 대표하는 레전드/프랜차이즈 인물은?',
      answer: profile.retiredLegend,
      distractorPool: others.map((e) => e.retiredLegend).toList(),
      explanation: '${profile.displayName}을(를) 상징하는 인물은 ${profile.retiredLegend}입니다.',
      difficulty: 'medium',
    ),
    makeQ(
      idSuffix: 'slogan',
      question: '${profile.displayName} 팬들이 즐겨 쓰는 대표 구호·응원 문구는?',
      answer: profile.slogan,
      distractorPool: others.map((e) => e.slogan).toList(),
      explanation: '${profile.displayName} 하면 떠오르는 대표 응원 구호는 "${profile.slogan}"!',
      difficulty: 'easy',
    ),
    makeQ(
      idSuffix: 'titles',
      question: '${profile.displayName}의 역대 한국시리즈 우승 기록으로 옳은 것은?',
      answer: profile.ksTitles,
      distractorPool: ['0회 (준우승 3회)', '1회', '2회', '3회', '5회', '6회', '8회', '9회', '12회'],
      explanation: '${profile.displayName}의 한국시리즈 우승 기록은 ${profile.ksTitles}입니다.',
      difficulty: 'hard',
    ),
    makeQ(
      idSuffix: 'color',
      question: '${profile.displayName}을(를) 상징하는 대표 팀 컬러는?',
      answer: profile.teamColorName,
      distractorPool: ['네이비', '버건디/레드', '블루', '오렌지', '마린 블루', '블랙', '민트'],
      explanation: '${profile.displayName}의 상징 컬러는 ${profile.teamColorName} 톤이에요.',
      difficulty: 'easy',
    ),
    makeQ(
      idSuffix: 'spot',
      question: '${profile.displayName} 직관러들이 자주 찾는 대표 응원 구역은?',
      answer: profile.signatureSpot,
      distractorPool: others.map((e) => e.signatureSpot).toList(),
      explanation: '${profile.displayName}의 대표 직관 스폿은 ${profile.signatureSpot}이에요.',
      difficulty: 'medium',
    ),
  ];

  // 2) 내 응원팀 등번호: 선수당 1문항만 출제 (번호→선수 또는 선수→번호 중 랜덤 1개 선택)
  final rawTeamJersey = buildJerseyNumberQuestions()
      .where((q) => q.teamName == profile.team)
      .toList()
    ..shuffle(rng);

  final seenPlayers = <String>{};
  final teamJersey = <QuizQuestionModel>[];
  for (final q in rawTeamJersey) {
    // quizId 포맷: jersey_n2p_{team}_{number}_{idx} 또는 jersey_p2n_{team}_{number}_{idx}
    final playerKey = q.quizId.replaceFirst(RegExp(r'^jersey_(n2p|p2n)_'), '');
    if (seenPlayers.add(playerKey)) {
      teamJersey.add(q);
    }
  }

  // 3) 등번호가 5문항이므로 20문항을 채우기 위한 추가 구단 전용 문항 5개
  final extraBuiltInTrivia = <QuizQuestionModel>[
    makeQ(
      idSuffix: 'stadium_city_match',
      question: '다음 중 ${profile.displayName}의 홈구장이 위치한 지역은?',
      answer: '${profile.city} (${profile.stadium})',
      distractorPool: others.map((e) => '${e.city} (${e.stadium})').toList(),
      explanation: '${profile.stadium}은(는) ${profile.city}에 있는 ${profile.displayName}의 홈구장이에요.',
      difficulty: 'easy',
    ),
    makeQ(
      idSuffix: 'mascot_team_match',
      question: '"${profile.mascot}" 캐릭터는 어느 구단의 마스코트일까요?',
      answer: profile.displayName,
      distractorPool: others.map((e) => e.displayName).toList(),
      explanation: '${profile.mascot}은(는) ${profile.displayName}의 마스코트예요.',
      difficulty: 'easy',
    ),
    makeQ(
      idSuffix: 'slogan_team_match',
      question: '다음 구호 "${profile.slogan}"와(과) 가장 관련 깊은 구단은?',
      answer: profile.displayName,
      distractorPool: others.map((e) => e.displayName).toList(),
      explanation: '"${profile.slogan}"는 ${profile.displayName}의 대표 응원 구호예요.',
      difficulty: 'easy',
    ),
    makeQ(
      idSuffix: 'spot_team_match',
      question: '직관러들이 "${profile.signatureSpot}"하면 떠올리는 구단은?',
      answer: profile.displayName,
      distractorPool: others.map((e) => e.displayName).toList(),
      explanation: '${profile.signatureSpot}은(는) ${profile.displayName}의 대표 응원 구역이에요.',
      difficulty: 'medium',
    ),
    makeQ(
      idSuffix: 'legend_team_match',
      question: '${profile.retiredLegend} 하면 가장 먼저 떠오르는 구단은?',
      answer: profile.displayName,
      distractorPool: others.map((e) => e.displayName).toList(),
      explanation: '${profile.retiredLegend}은(는) ${profile.displayName}을(를) 대표하는 인물이에요.',
      difficulty: 'medium',
    ),
  ];

  // 3-1) 2026시즌 실제 경기 상황 · 기록 전용 문항 (팀별 고유 3문항)
  final season2026Questions = <QuizQuestionModel>[];
  for (var si = 0; si < profile.season2026Situations.length; si++) {
    final s = profile.season2026Situations[si];
    season2026Questions.add(
      makeQ(
        idSuffix: 's2026_$si',
        question: s.q,
        answer: s.a,
        distractorPool: s.d,
        explanation: s.exp,
        difficulty: s.diff,
      ),
    );
  }
  // 2026 정규시즌 공통 심화(순위·성적·승률)
  season2026Questions.add(
    makeQ(
      idSuffix: 's2026_rank_record',
      question:
          '2026 KBO 정규시즌 ${profile.displayName}의 최종 순위와 시즌 전적(${profile.season2026WinPct})으로 옳은 것은?',
      answer: '${profile.season2026Rank} · ${profile.season2026Record}',
      distractorPool: others
          .map((e) => '${e.season2026Rank} · ${e.season2026Record}')
          .toList(),
      explanation:
          '${profile.displayName}은(는) 2026 정규시즌 ${profile.season2026Rank}(${profile.season2026Record}, 승률 ${profile.season2026WinPct})를 기록했어요.',
      difficulty: 'hard',
    ),
  );

  // 4) 내 응원팀 등번호(선수당 1회, 최대 5) -> 2026 시즌 기록·상황(우선!) -> 응원가(가사) -> 구단 상식
  final teamExtras = extraTeamQuestions
      .where((q) => q.teamName == profile.team)
      .toList()
    ..shuffle(rng);
  final seen = <String>{};
  final selected = <QuizQuestionModel>[];

  void addUnique(List<QuizQuestionModel> source, {int? limit}) {
    var added = 0;
    for (final q in source) {
      if (selected.length >= 20) break;
      if (limit != null && added >= limit) break;
      if (seen.add(q.quizId)) {
        selected.add(q);
        added++;
      }
    }
  }

  addUnique(teamJersey, limit: 5);
  addUnique(season2026Questions, limit: 4);
  addUnique(teamExtras, limit: 4);
  final triviaPool = [...teamTrivia, ...extraBuiltInTrivia]..shuffle(rng);
  addUnique(triviaPool);

  selected.shuffle(rng);
  return selected;
}
