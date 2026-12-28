import 'dart:math';

import 'package:lockerroom/data/jersey_number_data.dart';
import 'package:lockerroom/data/team_mock_exam_official_data.dart';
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
  final List<
      ({String q, String a, List<String> d, String exp, String diff, String? img})
  >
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
        q: '다음 사진은 2026년 두산 베어스가 포스트시즌 진출을 확정한 순간의 전광판이다. 이날의 날짜로 옳은 것은?',
        a: '9월 30일',
        d: ['9월 28일', '10월 2일', '10월 5일'],
        exp: '두산 베어스는 2026년 9월 30일 포스트시즌 진출을 확정지었어요!',
        diff: 'medium',
        img: 'assets/quiz/doosan_ps_2026.jpg',
      ),
      (
        q: '2026 정규시즌에서 5위를 기록한 두산의 포스트시즌 진출 마지노선 성적(승-무-패)은?',
        a: '73승 5무 66패',
        d: ['78승 1무 65패', '65승 5무 74패', '79승 2무 63패'],
        exp: '두산 베어스는 2026 정규시즌 73승 5무 66패(승률 0.525)로 5위를 차지했어요.',
        diff: 'hard',
        img: null,
      ),
      (
        q: '2026년 10월 14일 잠실야구장에서 열린 와일드카드 결정전 1차전(마지막 잠실 더비 PS)에서 두산은 LG에 몇 대 몇으로 패했나요?',
        a: '1 : 4',
        d: ['2 : 3', '3 : 5', '0 : 2'],
        exp: '2026년 10월 14일 와일드카드 1차전에서 두산은 LG에 1:4로 패하며 가을야구를 마감했어요.',
        diff: 'hard',
        img: null,
      ),
      (
        q: '2026시즌 철거를 앞둔 잠실야구장의 마지막 정규시즌 경기(vs 롯데)에서 두산이 기록한 최종 스코어는?',
        a: '4 : 7 패',
        d: ['5 : 4 승', '3 : 6 패', '2 : 1 승'],
        exp: '잠실야구장 정규시즌 고별전에서 두산은 롯데에 4:7로 패했어요.',
        diff: 'hard',
        img: null,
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
        img: null,
      ),
      (
        q: '2026시즌 LG 트윈스에서 15승으로 KT 고영표와 함께 공동 다승왕에 오른 투수는?',
        a: '임찬규',
        d: ['손주영', '최원태', '유영찬'],
        exp: '임찬규 선수는 2026시즌 15승을 거두며 고영표와 공동 다승왕을 차지했어요.',
        diff: 'medium',
        img: null,
      ),
      (
        q: '2026 정규시즌에서 4위로 포스트시즌에 진출한 LG 트윈스의 시즌 최종 승률은?',
        a: '0.545',
        d: ['0.556', '0.525', '0.589'],
        exp: 'LG는 2026시즌 78승 1무 65패(승률 0.545)로 정규시즌 4위를 기록했어요.',
        diff: 'hard',
        img: null,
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
        img: null,
      ),
      (
        q: '2026 한국시리즈에서 20타수 10안타(0.500) 6타점으로 MVP(97표 중 72표)와 정규시즌 타격왕(0.371)을 모두 거머쥔 삼성 선수는?',
        a: '구자욱',
        d: ['강민호', '김영웅', '김지찬'],
        exp: '캡틴 구자욱은 2026년 타격왕(0.371)과 한국시리즈 MVP를 동시 석권했어요.',
        diff: 'medium',
        img: null,
      ),
      (
        q: '2026시즌 35세이브로 KBO 세이브왕에 오른 삼성 라이온즈 마무리 투수는?',
        a: '김재윤',
        d: ['오승환', '원태인', '백정현'],
        exp: '김재윤 선수는 2026시즌 35세이브를 기록하며 세이브 1위에 올랐어요.',
        diff: 'medium',
        img: null,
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
        img: null,
      ),
      (
        q: '2026 정규시즌에서 79승 2무 63패로 KIA 타이거즈가 기록한 최종 순위는?',
        a: '3위',
        d: ['1위', '2위', '4위'],
        exp: 'KIA는 2026시즌 79승 2무 63패(승률 0.556)로 정규시즌 3위를 기록했어요.',
        diff: 'medium',
        img: null,
      ),
      (
        q: '2026 정규시즌에서 3위를 차지한 KIA 타이거즈의 최종 승률로 옳은 것은?',
        a: '0.556',
        d: ['0.545', '0.589', '0.525'],
        exp: 'KIA 타이거즈는 2026 정규시즌 79승 2무 63패, 승률 0.556을 기록했어요.',
        diff: 'hard',
        img: null,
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
        img: null,
      ),
      (
        q: '2026시즌 종료 후 스토브리그에서 한화 이글스가 노시환 선수와 체결한 초대형 다년 계약 규모는?',
        a: '11년 307억 원',
        d: ['10년 310억 원', '8년 308억 원', '6년 180억 원'],
        exp: '한화는 2026년 스토브리그에서 노시환 선수와 11년 307억 원의 초장기 계약을 맺었어요.',
        diff: 'hard',
        img: null,
      ),
      (
        q: '2026시즌 한화 이글스가 홈경기에서 기록한 폭발적인 매진율은?',
        a: '71.8%',
        d: ['52.4%', '61.5%', '48.9%'],
        exp: '한화는 2026시즌 홈경기 매진율 71.8%를 기록하며 압도적인 티켓 파워를 보여줬어요.',
        diff: 'hard',
        img: null,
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
        img: null,
      ),
      (
        q: '2026시즌 7위 롯데와 8위 NC의 최종 승수 차이는?',
        a: '0승 (동일한 64승)',
        d: ['1승', '2승', '3승'],
        exp: '롯데(64승 3무 77패)와 NC(64승 2무 78패)는 승수는 같았지만 무승부 1개 차이로 순위가 갈렸어요.',
        diff: 'hard',
        img: null,
      ),
      (
        q: '2026시즌 철거를 앞둔 잠실야구장의 마지막 정규시즌 경기(vs 두산)에서 롯데가 거둔 승리 스코어는?',
        a: '7 : 4',
        d: ['5 : 3', '8 : 7', '4 : 1'],
        exp: '롯데 자이언츠는 2026년 잠실야구장 정규시즌 고별전에서 두산을 7:4로 꺾었어요.',
        diff: 'hard',
        img: null,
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
        img: null,
      ),
      (
        q: '2026시즌 종료 후 스토브리그에서 SSG 랜더스가 FA 시장에서 영입한 구자욱 선수의 계약 규모는?',
        a: '8년 308억 원',
        d: ['11년 307억 원', '10년 310억 원', '6년 190억 원'],
        exp: 'SSG는 2026년 스토브리그에서 구자욱 선수를 8년 308억 원에 영입하는 초대형 투자를 단행했어요.',
        diff: 'hard',
        img: null,
      ),
      (
        q: '2026 정규시즌에서 6위로 시즌을 마감한 SSG 랜더스의 최종 승률은?',
        a: '0.468',
        d: ['0.454', '0.525', '0.451'],
        exp: 'SSG 랜더스의 2026 정규시즌 최종 승률은 0.468이에요.',
        diff: 'hard',
        img: null,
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
        img: null,
      ),
      (
        q: '2026 한국시리즈 1차전(수원)에서 KT 위즈가 삼성 라이온즈를 꺾은 최종 스코어는?',
        a: '8 : 7',
        d: ['3 : 2', '5 : 4', '10 : 5'],
        exp: 'KT는 2026 한국시리즈 1차전에서 삼성을 8:7로 꺾으며 기선 제압에 성공했어요.',
        diff: 'hard',
        img: null,
      ),
      (
        q: '2026시즌 15승을 거두며 LG 임찬규와 공동 다승왕에 오른 KT 에이스 투수는?',
        a: '고영표',
        d: ['소형준', '엄상백', '박영현'],
        exp: '고영표 선수는 2026시즌 15승으로 공동 다승왕에 올랐어요.',
        diff: 'medium',
        img: null,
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
        q: '2026년 8월 25일 잠실 LG전 연장 10회 5:4로 패하며 KBO 최초 연장 사이클링 히트(오스틴 딘)를 허용한 상대 팀은?',
        a: 'NC 다이노스',
        d: ['롯데 자이언츠', '한화 이글스', '두산 베어스'],
        exp: '2026년 8월 25일 잠실 LG vs NC전에서 사상 최초 연장전 사이클링 히트가 나왔어요.',
        diff: 'hard',
        img: null,
      ),
      (
        q: '2026 정규시즌에서 NC 다이노스가 기록한 최종 순위와 승률은?',
        a: '8위 (0.451)',
        d: ['7위 (0.454)', '6위 (0.468)', '9위 (0.407)'],
        exp: 'NC는 2026시즌 64승 2무 78패(승률 0.451)로 8위를 기록했어요.',
        diff: 'hard',
        img: null,
      ),
      (
        q: '2026시즌 NC 다이노스가 핵심 내야수 김주원 선수와 체결한 비FA 다년 계약 규모는?',
        a: '10년 310억 원',
        d: ['11년 307억 원', '8년 308억 원', '7년 160억 원'],
        exp: 'NC는 2026시즌 김주원 선수와 10년 310억 원의 초대형 비FA 다년 계약을 체결했어요.',
        diff: 'hard',
        img: null,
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
        img: null,
      ),
      (
        q: '2026년 정규시즌에서 키움 히어로즈의 최종 승률로 옳은 것은?',
        a: '0.357',
        d: ['0.407', '0.451', '0.388'],
        exp: '키움 히어로즈의 2026시즌 최종 승률은 0.357이에요.',
        diff: 'hard',
        img: null,
      ),
      (
        q: '2026시즌 고척스카이돔에서 열린 한화와의 시즌 최종전에서 키움이 거둔 역전승 스코어는?',
        a: '5 : 3',
        d: ['7 : 4', '4 : 1', '8 : 7'],
        exp: '키움은 2026시즌 고척돔 최종전에서 한화를 5:3으로 꺾으며 홈 팬들에게 마지막 승리를 안겼어요.',
        diff: 'hard',
        img: null,
      ),
    ],
  ),
];

/// 사용자 제공 2026시즌 두산 베어스 전용 심화 모의고사 20문항 (5지선다)
final List<QuizQuestionModel> kDoosan2026OfficialQuestions = [
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_01',
    category: '모의고사',
    question: '2026시즌 두산 베어스의 정규시즌 최종 순위는?',
    options: const ['3위', '4위', '5위', '6위', '7위'],
    correctIndex: 2,
    difficulty: 'easy',
    explanation: '2026시즌 두산 베어스의 정규시즌 최종 순위는 5위입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_02',
    category: '모의고사',
    question: '2026시즌 두산 베어스의 최종 정규시즌 성적으로 옳은 것은?',
    options: const [
      '68승 6무 70패',
      '70승 4무 70패',
      '73승 5무 66패',
      '75승 3무 66패',
      '76승 2무 66패',
    ],
    correctIndex: 2,
    difficulty: 'medium',
    explanation: '2026시즌 두산 베어스의 정규시즌 최종 성적은 73승 5무 66패입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_03',
    category: '모의고사',
    question: '2026시즌 두산의 팀 평균자책점은?',
    options: const ['3.42', '3.86', '4.12', '4.31', '4.52'],
    correctIndex: 1,
    difficulty: 'hard',
    explanation: '2026시즌 두산 베어스의 팀 평균자책점은 3.86입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_04',
    category: '모의고사',
    question: '2026시즌 두산의 팀 홈런 개수는?',
    options: const ['94개', '104개', '114개', '124개', '134개'],
    correctIndex: 2,
    difficulty: 'medium',
    explanation: '2026시즌 두산 베어스의 팀 홈런은 114개입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_05',
    category: '모의고사',
    question: '2026시즌 두산의 팀 도루 개수는?',
    options: const ['97개', '107개', '117개', '127개', '137개'],
    correctIndex: 2,
    difficulty: 'hard',
    explanation: '2026시즌 두산 베어스의 팀 도루는 117개입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_06',
    category: '모의고사',
    question: '2026시즌 두산 투수 중 가장 많은 승리를 기록한 선수는?',
    options: const ['곽빈', '최민석', '벤자민', '잭로그', '김택연'],
    correctIndex: 1,
    difficulty: 'easy',
    explanation: '2026시즌 두산 베어스 최다승 투수는 최민석입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_07',
    category: '모의고사',
    question: '2026시즌 두산에서 가장 많은 탈삼진을 기록한 투수는?',
    options: const ['최민석', '벤자민', '잭로그', '곽빈', '이영하'],
    correctIndex: 3,
    difficulty: 'medium',
    explanation: '2026시즌 두산 베어스 최다 탈삼진 투수는 곽빈입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_08',
    category: '모의고사',
    question: '2026시즌 두산에서 가장 많은 세이브를 기록한 투수는?',
    options: const ['김택연', '이병헌', '이영하', '김정우', '곽빈'],
    correctIndex: 2,
    difficulty: 'medium',
    explanation: '2026시즌 두산 베어스 최다 세이브 투수는 이영하입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_09',
    category: '모의고사',
    question: '2026시즌 두산 투수 중 평균자책점 1위를 기록한 선수는?',
    options: const ['최민석', '곽빈', '벤자민', '잭로그', '김택연'],
    correctIndex: 1,
    difficulty: 'hard',
    explanation: '2026시즌 두산 베어스 평균자책점 1위 투수는 곽빈입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_10',
    category: '모의고사',
    question: '2026시즌 곽빈의 정규시즌 탈삼진 개수는?',
    options: const ['167개', '177개', '187개', '197개', '207개'],
    correctIndex: 3,
    difficulty: 'hard',
    explanation: '2026시즌 곽빈의 정규시즌 탈삼진은 197개입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_11',
    category: '모의고사',
    question: '2026시즌 두산의 팀 타율은?',
    options: const ['0.247', '0.257', '0.267', '0.277', '0.287'],
    correctIndex: 2,
    difficulty: 'medium',
    explanation: '2026시즌 두산 베어스의 팀 타율은 0.267입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_12',
    category: '모의고사',
    question: '2026시즌 두산의 팀 득점은 몇 점인가?',
    options: const ['628점', '658점', '688점', '718점', '748점'],
    correctIndex: 2,
    difficulty: 'hard',
    explanation: '2026시즌 두산 베어스의 팀 득점은 688점입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_13',
    category: '모의고사',
    question: '2026시즌 두산의 팀 평균자책점 리그 순위는?',
    options: const ['1위', '3위', '5위', '7위', '9위'],
    correctIndex: 0,
    difficulty: 'hard',
    explanation: '2026시즌 두산 베어스의 팀 평균자책점 리그 순위는 1위입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_14',
    category: '모의고사',
    question: '2026시즌 두산의 팀 WHIP는?',
    options: const ['1.15', '1.25', '1.35', '1.45', '1.55'],
    correctIndex: 2,
    difficulty: 'hard',
    explanation: '2026시즌 두산 베어스의 팀 WHIP는 1.35입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_15',
    category: '모의고사',
    question: '2026시즌 두산의 정규시즌 최종 승률은?',
    options: const ['0.485', '0.500', '0.525', '0.545', '0.565'],
    correctIndex: 2,
    difficulty: 'medium',
    explanation: '2026시즌 두산 베어스의 정규시즌 최종 승률은 0.525입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_16',
    category: '모의고사',
    question: '2026시즌 두산 베어스의 감독은?',
    options: const ['이승엽', '김태형', '김원형', '류지현', '염경엽'],
    correctIndex: 2,
    difficulty: 'easy',
    explanation: '2026시즌 두산 베어스 감독은 김원형입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_17',
    category: '모의고사',
    question: '2026 KBO 시상식에서 두산 소속으로 투수 부문 평균자책점상과 탈삼진상을 받은 선수는?',
    options: const ['최민석', '곽빈', '벤자민', '잭로그', '이영하'],
    correctIndex: 1,
    difficulty: 'medium',
    explanation: '2026 KBO 시상식에서 곽빈 선수가 평균자책점상과 탈삼진상을 수상했습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_18',
    category: '모의고사',
    question: '2026 KBO 페어플레이상을 수상한 두산 선수는?',
    options: const ['양의지', '허경민', '정수빈', '김재환', '강승호'],
    correctIndex: 2,
    difficulty: 'medium',
    explanation: '2026 KBO 페어플레이상은 정수빈 선수가 수상했습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_19',
    category: '모의고사',
    question: '2026년 12월, 두산에서 8시즌 동안 활약한 뒤 SSG 랜더스로 이적한 선수는?',
    options: const ['이병헌', '김명신', '김택연', '최원준', '홍건희'],
    correctIndex: 1,
    difficulty: 'hard',
    explanation: '김명신 선수는 2026년 12월 SSG 랜더스로 이적했습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_20',
    category: '모의고사',
    question: '2026년 두산과 6개월 만에 결별한 뒤 방출 소식이 전해진 베테랑 타자는?',
    options: const ['김현수', '박건우', '손아섭', '민병헌', '박용택'],
    correctIndex: 2,
    difficulty: 'hard',
    explanation: '손아섭 선수는 2026년 두산과 6개월 만에 결별했습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_21',
    category: '모의고사',
    question: '2026년 9월 23일 잠실 KIA전, 두산은 9회 말 극적인 끝내기 안타로 3-2 승리를 거뒀다. 끝내기 안타를 기록한 선수는?',
    options: const ['박준순', '안재석', '양의지', '김민석', '정수빈'],
    correctIndex: 1,
    difficulty: 'medium',
    explanation: '9회말 2사 2루 찬스에서 안재석 선수가 우익수 앞 끝내기 적시타로 3-2 승리를 이끌었습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_22',
    category: '모의고사',
    question: '2026년 7월 30일 인천 SSG전, 두산은 불펜의 호투와 타선의 집중력으로 5-3 역전승을 거뒀다. 이날 두산의 최종 안타 개수는?',
    options: const ['8개', '9개', '10개', '12개', '14개'],
    correctIndex: 3,
    difficulty: 'hard',
    explanation: '2026년 7월 30일 인천 SSG전에서 두산은 총 12안타를 기록하며 5-3으로 역전승했습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_23',
    category: '모의고사',
    question: '2026년 8월 27일 수원 KT전, 두산은 양의지의 동점 3점 홈런으로 승부를 원점으로 돌렸지만 연장전에서 패했다. 두산의 최종 스코어는?',
    options: const ['2-3', '3-4', '4-5', '5-6', '6-7'],
    correctIndex: 2,
    difficulty: 'hard',
    explanation: '양의지 선수의 8회초 동점 3점 홈런으로 4-4가 되었으나, 연장 11회말 끝내기 홈런을 허용하며 4-5로 패했습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_24',
    category: '모의고사',
    question: '2026시즌 두산이 정규시즌 동안 가장 높은 승률을 기록한 상대 팀은?',
    options: const ['롯데', 'KIA', 'NC', '키움', '삼성'],
    correctIndex: 2,
    difficulty: 'medium',
    explanation: '2026시즌 두산은 NC 다이노스를 상대로 12승 4패로 가장 높은 상대 승률을 기록했습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_25',
    category: '모의고사',
    question: '2026 KBO 골든글러브 투수 부문을 수상한 두산 베어스 선수는?',
    options: const ['최민석', '곽빈', '김택연', '이영하', '잭로그'],
    correctIndex: 1,
    difficulty: 'easy',
    explanation: '2026 KBO 골든글러브 투수 부문의 주인공은 두산 베어스 곽빈 선수입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_26',
    category: '모의고사',
    question:
        '다음 경기 상황을 읽고, (가) 선수와 관련 있는 별명을 고르시오.\n\n[3:7로 뒤처진 두산 베어스는 9회 초 공격에서 반격에 나섰다. 먼저 1점을 만회하며 4:7로 점수 차를 좁혔고, 이어 1사 만루 찬스에서 타석에 들어선 (가)는 삼성 배찬승의 공을 받아쳐 좌중간 담장을 넘기는 역전 만루 홈런을 터뜨렸다. 이 홈런으로 두산은 순식간에 8:7로 경기를 뒤집었고, 이어 정수빈의 솔로 홈런까지 더해 9:7 역전승을 거뒀다.]',
    options: const ['캉승호옹', '오랑이', '뜨빔', '순이', '워터박'],
    correctIndex: 0,
    difficulty: 'hard',
    explanation: '9회 초 역전 만루 홈런의 주인공은 강승호 선수로, 별명은 "캉승호옹"입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_27',
    category: '모의고사',
    question: '2026시즌 두산 베어스에서 팀 내 가장 많은 타석을 소화한 선수를 고르시오.',
    options: const ['양의지', '정수빈', '김민석', '박찬호', '안재석'],
    correctIndex: 3,
    difficulty: 'medium',
    explanation: '2026시즌 두산 베어스 팀 내 최다 타석 선수는 박찬호입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_28',
    category: '모의고사',
    question: '2026시즌 두산 베어스에서 팀 내 구원투수 WAR 1위를 기록한 선수를 고르시오.',
    options: const ['이영하', '김정우', '박치국', '김택연', '타카다'],
    correctIndex: 1,
    difficulty: 'hard',
    explanation: '2026시즌 두산 베어스 구원투수 WAR 1위는 김정우 선수입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_29',
    category: '모의고사',
    question: '2026시즌 두산 베어스에서 팀 내 희생번트 성공 1위를 기록한 선수와 성공 횟수를 올바르게 연결한 것을 고르시오.',
    options: const [
      '조수행 · 10회',
      '정수빈 · 14회',
      '박찬호 · 11회',
      '박지훈 · 12회',
      '김민석 · 13회',
    ],
    correctIndex: 3,
    difficulty: 'hard',
    explanation: '2026시즌 두산 베어스 희생번트 성공 1위는 박지훈(12회) 선수입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_30',
    category: '모의고사',
    question: '2026시즌 두산 베어스에서 팀 내 수비 이닝 1위와 2위는 각각 박찬호와 정수빈이 기록했다. 그렇다면 수비 이닝 3위를 기록한 선수는 누구인지 고르시오.',
    options: const ['양의지', '박준순', '강승호', '안재석', '양석환'],
    correctIndex: 3,
    difficulty: 'hard',
    explanation: '2026시즌 두산 베어스 팀 내 수비 이닝 3위는 안재석 선수입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_31',
    category: '모의고사',
    question: '2026시즌 두산 베어스에서 두 자릿수 홈런(10홈런 이상)을 기록한 선수 3명을 모두 올바르게 나열한 것을 고르시오.',
    options: const [
      '양의지 · 강승호 · 박준순',
      '안재석 · 카메론 · 양석환',
      '양의지 · 안재석 · 박준순',
      '박준순 · 양석환 · 강승호',
      '양의지 · 카메론 · 양석환',
    ],
    correctIndex: 2,
    difficulty: 'hard',
    explanation: '2026시즌 두산 두 자릿수 홈런 3인방은 양의지 · 안재석 · 박준순입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_32',
    category: '모의고사',
    question: '2026시즌 두산 베어스 곽빈이 기록한 9이닝당 탈삼진(K/9) 수치와 KBO리그 역대 규정이닝 달성 투수 중 순위를 올바르게 연결한 것을 고르시오.',
    options: const [
      '10.78개 · 역대 5위',
      '11.24개 · 역대 3위',
      '10.93개 · 역대 2위',
      '11.01개 · 역대 3위',
      '11.36개 · 역대 4위',
    ],
    correctIndex: 3,
    difficulty: 'hard',
    explanation: '2026시즌 곽빈의 9이닝당 탈삼진은 11.01개로 KBO 역대 규정이닝 투수 3위 기록입니다.',
    teamName: '두산베어스',
  ),
];

/// 내 응원팀(또는 대한민국 대표팀) 전용 모의고사 생성
/// - KBO 구단: 공식 문제 풀의 절반(16문항) + 구단 응원가 3문항 = 19문항
/// - 대한민국 대표팀: 공식 문제 풀의 절반(16문항) + 2026 대표팀 선수 응원가 3문항 = 19문항
List<QuizQuestionModel> buildTeamOnlyMockExam(
  String teamName, {
  List<QuizQuestionModel> extraTeamQuestions = const [],
}) {
  final rng = Random();
  final directOfficialPool = kOfficial2026MockExamsByTeam[teamName];
  if (teamName == '대한민국' &&
      directOfficialPool != null &&
      directOfficialPool.isNotEmpty) {
    final pool = List<QuizQuestionModel>.from(directOfficialPool)..shuffle(rng);
    final takeCount = (pool.length ~/ 2).clamp(1, pool.length);
    final selectedOfficial = pool.take(takeCount).map((q) {
      final answerText = q.options[q.correctIndex];
      final shuffledOptions = List<String>.from(q.options)..shuffle(rng);
      final newCorrectIndex = shuffledOptions.indexOf(answerText);
      return QuizQuestionModel(
        quizId: q.quizId,
        category: q.category,
        question: q.question,
        options: shuffledOptions,
        correctIndex: newCorrectIndex >= 0 ? newCorrectIndex : q.correctIndex,
        difficulty: q.difficulty,
        explanation: q.explanation,
        teamName: q.teamName,
        imageUrl: q.imageUrl,
        audioPath: q.audioPath,
      );
    }).toList();

    final cheerPool = extraTeamQuestions
        .where((q) => q.teamName == '대한민국')
        .toList()
      ..shuffle(rng);
    final seenIds = <String>{};
    final selectedCheer = <QuizQuestionModel>[];
    for (final q in cheerPool) {
      if (selectedCheer.length >= 3) break;
      if (seenIds.add(q.quizId)) {
        selectedCheer.add(q);
      }
    }

    return [...selectedOfficial, ...selectedCheer]..shuffle(rng);
  }
  final profile = _kProfiles.firstWhere(
    (p) => p.team == teamName,
    orElse: () => _kProfiles.first,
  );
  final officialPool = profile.team == '두산베어스'
      ? kDoosan2026OfficialQuestions
      : kOfficial2026MockExamsByTeam[profile.team];
  if (officialPool != null && officialPool.isNotEmpty) {
    final pool = List<QuizQuestionModel>.from(officialPool)..shuffle(rng);
    // 전체 문제 풀의 절반(나누기 2)만큼 랜덤 출제 (현재 32문항 -> 16문항)
    final takeCount = (pool.length ~/ 2).clamp(1, pool.length);
    final selectedOfficial = pool.take(takeCount).map((q) {
      // PDF 원본의 정답 번호 편중(①번 다수)을 방지하기 위해 보기 순서를 섞어 출제
      final answerText = q.options[q.correctIndex];
      final shuffledOptions = List<String>.from(q.options)..shuffle(rng);
      final newCorrectIndex = shuffledOptions.indexOf(answerText);
      return QuizQuestionModel(
        quizId: q.quizId,
        category: q.category,
        question: q.question,
        options: shuffledOptions,
        correctIndex: newCorrectIndex >= 0 ? newCorrectIndex : q.correctIndex,
        difficulty: q.difficulty,
        explanation: q.explanation,
        teamName: q.teamName,
        imageUrl: q.imageUrl,
        audioPath: q.audioPath,
      );
    }).toList();

    // 해당 구단 응원가 문제 최대 3문항을 중복 없이 랜덤 추출하여 혼합
    final cheerPool = extraTeamQuestions
        .where((q) => q.teamName == profile.team)
        .toList()
      ..shuffle(rng);
    final seenIds = <String>{};
    final selectedCheer = <QuizQuestionModel>[];
    for (final q in cheerPool) {
      if (selectedCheer.length >= 3) break;
      if (seenIds.add(q.quizId)) {
        selectedCheer.add(q);
      }
    }

    final combined = [...selectedOfficial, ...selectedCheer]..shuffle(rng);
    return combined;
  }
  final others = _kProfiles.where((p) => p.team != profile.team).toList();

    QuizQuestionModel makeQ({
    required String idSuffix,
    required String question,
    required String answer,
    required List<String> distractorPool,
    required String explanation,
    String difficulty = 'medium',
    String? imageUrl,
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
      imageUrl: imageUrl,
    );
  }

  // 1) 2026 시즌 기준 구단 기본/성적 문항 10문항 (과거 연도/역사 제외)
  final teamTrivia = <QuizQuestionModel>[
    makeQ(
      idSuffix: 'stadium',
      question: '2026시즌 ${profile.displayName}의 홈구장으로 옳은 것은?',
      answer: profile.stadium,
      distractorPool: others.map((e) => e.stadium).toList(),
      explanation: '2026시즌 ${profile.displayName}의 홈구장은 ${profile.stadium}이에요.',
      difficulty: 'easy',
    ),
    makeQ(
      idSuffix: 'city',
      question: '2026시즌 ${profile.displayName}의 연고지로 옳은 것은?',
      answer: profile.city,
      distractorPool: ['서울', '부산', '대구', '광주', '대전', '인천', '수원', '창원'],
      explanation: '${profile.displayName}은(는) ${profile.city}를 연고로 두고 있어요.',
      difficulty: 'easy',
    ),
    makeQ(
      idSuffix: 's2026_winpct_only',
      question: '2026 KBO 정규시즌 ${profile.displayName}의 최종 승률로 옳은 것은?',
      answer: profile.season2026WinPct,
      distractorPool: others.map((e) => e.season2026WinPct).toList(),
      explanation: '2026시즌 ${profile.displayName}의 최종 승률은 ${profile.season2026WinPct}이에요.',
      difficulty: 'hard',
    ),
    makeQ(
      idSuffix: 's2026_rank_only',
      question: '2026 KBO 정규시즌에서 ${profile.displayName}이(가) 기록한 최종 순위는?',
      answer: profile.season2026Rank,
      distractorPool: others.map((e) => e.season2026Rank).toList(),
      explanation: '2026시즌 ${profile.displayName}은(는) 최종 ${profile.season2026Rank}(${profile.season2026Record})를 기록했어요.',
      difficulty: 'medium',
    ),
    makeQ(
      idSuffix: 'mascot',
      question: '2026시즌 ${profile.displayName}의 대표 마스코트로 옳은 것은?',
      answer: profile.mascot,
      distractorPool: others.map((e) => e.mascot).toList(),
      explanation: '${profile.displayName}의 대표 마스코트는 ${profile.mascot}예요.',
      difficulty: 'easy',
    ),
    makeQ(
      idSuffix: 's2026_record_only',
      question: '2026 KBO 정규시즌 ${profile.displayName}의 최종 전적(승-무-패)은?',
      answer: profile.season2026Record,
      distractorPool: others.map((e) => e.season2026Record).toList(),
      explanation: '2026시즌 ${profile.displayName}의 최종 전적은 ${profile.season2026Record}예요.',
      difficulty: 'hard',
    ),
    makeQ(
      idSuffix: 'slogan',
      question: '2026시즌 ${profile.displayName} 팬들이 즐겨 쓰는 대표 구호·응원 문구는?',
      answer: profile.slogan,
      distractorPool: others.map((e) => e.slogan).toList(),
      explanation: '${profile.displayName} 하면 떠오르는 대표 응원 구호는 "${profile.slogan}"!',
      difficulty: 'easy',
    ),
    makeQ(
      idSuffix: 's2026_wins_only',
      question: '2026 KBO 정규시즌에서 ${profile.displayName}이(가) 거둔 총 승수는?',
      answer: '${RegExp(r'(\d+)승').firstMatch(profile.season2026Record)?.group(1) ?? ''}승',
      distractorPool: others
          .map((e) => '${RegExp(r'(\d+)승').firstMatch(e.season2026Record)?.group(1) ?? ''}승')
          .toList(),
      explanation: '2026시즌 ${profile.displayName}은(는) ${profile.season2026Record}(승률 ${profile.season2026WinPct})를 기록했어요.',
      difficulty: 'hard',
    ),
    makeQ(
      idSuffix: 'color',
      question: '2026시즌 ${profile.displayName}을(를) 상징하는 대표 팀 컬러는?',
      answer: profile.teamColorName,
      distractorPool: ['네이비', '버건디/레드', '블루', '오렌지', '마린 블루', '블랙', '민트'],
      explanation: '${profile.displayName}의 상징 컬러는 ${profile.teamColorName} 톤이에요.',
      difficulty: 'easy',
    ),
    makeQ(
      idSuffix: 'spot',
      question: '2026시즌 ${profile.displayName} 직관러들이 자주 찾는 대표 응원 구역은?',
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
      idSuffix: 's2026_losses_only',
      question: '2026 KBO 정규시즌에서 ${profile.displayName}이(가) 기록한 총 패수는?',
      answer: '${RegExp(r'(\d+)패').firstMatch(profile.season2026Record)?.group(1) ?? ''}패',
      distractorPool: others
          .map((e) => '${RegExp(r'(\d+)패').firstMatch(e.season2026Record)?.group(1) ?? ''}패')
          .toList(),
      explanation: '2026시즌 ${profile.displayName}의 최종 성적은 ${profile.season2026Record}예요.',
      difficulty: 'hard',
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
        imageUrl: s.img,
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
