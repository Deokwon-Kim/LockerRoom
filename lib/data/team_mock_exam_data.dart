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
    question: '2026년 두산 베어스가 정규시즌을 마친 최종 순위는?',
    options: const ['1위', '3위', '5위', '8위'],
    correctIndex: 2,
    difficulty: 'easy',
    explanation: '2026 정규시즌 5위로 가을야구 막차(와일드카드)에 탑승했습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_02',
    category: '모의고사',
    question: '2026년 두산 베어스의 새 사령탑으로 부임해 첫 시즌을 이끈 감독은?',
    options: const ['김원형', '이강철', '염경엽', '이범호'],
    correctIndex: 0,
    difficulty: 'easy',
    explanation: '김원형 감독이 2026년 두산 베어스 새 사령탑으로 부임했습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_03',
    category: '모의고사',
    question: '2026년 두산 베어스(및 LG 트윈스)가 함께 홈구장으로 사용한 서울의 야구장은?',
    options: const ['고척스카이돔', '잠실야구장', '수원KT위즈파크', '인천SSG랜더스필드'],
    correctIndex: 1,
    difficulty: 'easy',
    explanation: '두산 베어스와 LG 트윈스는 서울 잠실야구장을 공동 홈으로 사용합니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_04',
    category: '모의고사',
    question: '2026년 KBO 리그 투수 부문 타이틀을 휩쓸며 \'투수 골든글러브\'를 수상한 두산 베어스 에이스는?',
    options: const ['원태인', '고영표', '곽빈', '구창모'],
    correctIndex: 2,
    difficulty: 'easy',
    explanation: '에이스 곽빈이 투수 부문 골든글러브를 수상했습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_05',
    category: '모의고사',
    question: '2026년 두산 베어스의 전신으로 잘 알려진, 서울을 연고로 했던 원년 구단 이름은?',
    options: const ['MBC 청룡', '해태 타이거즈', 'OB 베어스', '빙그레 이글스'],
    correctIndex: 2,
    difficulty: 'easy',
    explanation: '두산 베어스의 전신은 원년 구단 OB 베어스입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_06',
    category: '모의고사',
    question: '정규시즌 5위를 기록한 두산 베어스가 2026년 가을야구에서 진출한 첫 번째 무대는?',
    options: const ['와일드카드 결정전', '준플레이오프', '플레이오프', '한국시리즈'],
    correctIndex: 0,
    difficulty: 'easy',
    explanation: '정규시즌 5위 팀은 4위 팀과 와일드카드 결정전을 치릅니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_07',
    category: '모의고사',
    question: '2026년 10월 열린 와일드카드 결정전에서 두산 베어스가 맞붙은 \'한 지붕 라이벌\' 구단은?',
    options: const ['롯데 자이언츠', 'LG 트윈스', '삼성 라이온즈', '한화 이글스'],
    correctIndex: 1,
    difficulty: 'easy',
    explanation: '4위 LG 트윈스와 잠실 와일드카드 결정전에서 맞붙었습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_08',
    category: '모의고사',
    question: '같은 서울 잠실야구장을 홈으로 쓰는 두산 베어스와 LG 트윈스의 맞대결을 부르는 별칭은?',
    options: const ['영호남 더비', '엘롯라시코', '잠실 더비', '수인선 더비'],
    correctIndex: 2,
    difficulty: 'easy',
    explanation: '같은 잠실구장을 쓰는 두 팀의 대결은 \'잠실 더비\'라 불립니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_09',
    category: '모의고사',
    question: '2026년 두산 베어스 에이스 곽빈이 리그 1위에 오르지 않은 투수 부문은?',
    options: const ['평균자책점(방어율) 1위', '탈삼진 1위', 'WHIP 1위', '세이브 1위'],
    correctIndex: 3,
    difficulty: 'easy',
    explanation: '곽빈은 선발 투수로 평균자책점·탈삼진·WHIP 1위(3관왕)를 차지했습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_10',
    category: '모의고사',
    question: '2026년 정규시즌에서 두산 에이스 곽빈이 거둔 최종 승수는 몇 승인가?',
    options: const ['5승', '11승', '18승', '22승'],
    correctIndex: 1,
    difficulty: 'easy',
    explanation: '곽빈은 2026년 정규시즌 11승(7패)을 기록했습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_11',
    category: '모의고사',
    question: '2026년 11월 도쿄돔에서 열린 APBC 결승전(일본전)에서 대타로 나와 대한민국의 유일한 1득점을 올린 두산 선수는?',
    options: const ['안재석', '양의지', '허경민', '정수빈'],
    correctIndex: 0,
    difficulty: 'easy',
    explanation: 'APBC 결승 7회초 대타 안재석이 적시타로 팀의 유일한 1점을 올렸습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_12',
    category: '모의고사',
    question: '2026년 두산 베어스의 상징적인 팀 컬러(유니폼 메인 색상) 조합은?',
    options: const ['네이비 · 레드', '그린 · 옐로우', '오렌지 · 블랙', '퍼플 · 화이트'],
    correctIndex: 0,
    difficulty: 'easy',
    explanation: '두산 베어스의 상징 컬러는 네이비와 레드입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_13',
    category: '모의고사',
    question: '2026년 정규시즌 두산 베어스 에이스 곽빈이 기록한 평균자책점(ERA)은 몇 점대였는가?',
    options: const ['1점대', '2점대', '3점대', '4점대'],
    correctIndex: 1,
    difficulty: 'medium',
    explanation: '곽빈은 평균자책점 2.24(2점대)로 리그 1위를 차지했습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_14',
    category: '모의고사',
    question: '2026년 시즌을 앞두고 KIA 타이거즈에서 FA로 두산 베어스 유니폼을 입은 국가대표 유격수는?',
    options: const ['오지환', '박성한', '박찬호', '김주원'],
    correctIndex: 2,
    difficulty: 'medium',
    explanation: '2026시즌을 앞두고 KIA에서 FA로 두산에 합류한 유격수는 박찬호입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_15',
    category: '모의고사',
    question: '2026년 두산 베어스의 안방을 지키며 투수진 리드와 중심 타선 역할을 도맡은 베테랑 포수는?',
    options: const ['강민호', '양의지', '박동원', '최재훈'],
    correctIndex: 1,
    difficulty: 'medium',
    explanation: '베테랑 포수 양의지가 두산의 안방과 중심 타선을 든든하게 지켰습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_16',
    category: '모의고사',
    question: '2026년 두산 베어스의 넓은 잠실 외야 중견수를 책임지며 \'잠실 아이돌\'로 불리는 베테랑 외야수는?',
    options: const ['박해민', '최지훈', '황성빈', '정수빈'],
    correctIndex: 3,
    difficulty: 'medium',
    explanation: '정수빈이 넓은 잠실 외야의 중견수 자리를 지키며 활약했습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_17',
    category: '모의고사',
    question: '2026년 두산 베어스 불펜의 뒷문을 책임지며 강속구를 뿌리는 젊은 마무리 투수는?',
    options: const ['박영현', '김재윤', '김택연', '조병현'],
    correctIndex: 2,
    difficulty: 'medium',
    explanation: '젊은 강속구 투수 김택연이 두산 불펜의 뒷문을 책임졌습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_18',
    category: '모의고사',
    question: '2026년 두산 베어스 외야진에서 3할대 타율을 기록하며 팀 내 타자 기여도 2위에 오른 젊은 외야수는?',
    options: const ['김민석', '조수행', '김인태', '전다민'],
    correctIndex: 0,
    difficulty: 'medium',
    explanation: '김민석은 2026시즌 타율 0.310을 기록하며 양의지에 이어 팀 내 타자 기여도 2위에 올랐습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_19',
    category: '모의고사',
    question: '2026년 8월 23일 롯데 자이언츠전에서 7이닝 1피안타 8탈삼진 무실점의 완벽한 투구로 팀 승리를 이끈 두산 선발 투수는?',
    options: const ['콜 어빈', '최승용', '곽빈', '김택연'],
    correctIndex: 2,
    difficulty: 'medium',
    explanation: '8월 23일 롯데전에서 곽빈이 7이닝 1피안타 8탈삼진 무실점 호투로 3-1 승리를 이끌었습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_20',
    category: '모의고사',
    question: '2026년 9월 3일 라이벌 LG 트윈스전에서 두산이 투수전 끝에 0-1로 석패한 주된 이유는?',
    options: const ['불펜이 9회말 역전 만루 홈런을 허용해서', '선발 곽빈의 7이닝 1실점 역투에도 타선이 무득점에 그쳐서', '내야 수비 실책으로 결승점을 내줘서', '연장 12회 승부치기에서 밀어내기 볼넷을 내줘서'],
    correctIndex: 1,
    difficulty: 'medium',
    explanation: '타선이 무득점에 그치면서 0-1로 아쉽게 패했습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_21',
    category: '모의고사',
    question: '2026년 두산 베어스 타선에서 3할대 타율과 팀 내 홈런 2위를 기록하며 맹활약한 젊은 내야수는?',
    options: const ['이유찬', '강승호', '오명진', '박준순'],
    correctIndex: 3,
    difficulty: 'medium',
    explanation: '박준순은 2026시즌 타율 0.302, 16홈런(팀 내 2위)으로 맹활약했습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_22',
    category: '모의고사',
    question: '2026년 10월 14일 잠실야구장에서 열린 와일드카드 결정전 1차전에서 두산 베어스가 맞붙은 결과는?',
    options: const ['연장 승부 끝에 승리해 2차전으로 향했다', '1차전에서 패배하며 가을야구를 마감했다', '무승부를 기록하며 탈락했다', '우천 취소로 다음 날로 순연되었다'],
    correctIndex: 1,
    difficulty: 'medium',
    explanation: '10월 14일 와일드카드 1차전에서 LG에 패하며 아쉽게 가을야구를 마감했습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_23',
    category: '모의고사',
    question: '2026년 와일드카드 결정전 1차전 1회말, 두산 마운드가 선제 결승 투런 홈런을 허용한 LG 외국인 타자는?',
    options: const ['르윈 디아즈', '빅터 레이예스', '오스틴 딘', '맷 데이비슨'],
    correctIndex: 2,
    difficulty: 'medium',
    explanation: '1회말 LG 오스틴 딘에게 선제 결승 투런 홈런을 맞았습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_24',
    category: '모의고사',
    question: '정규시즌 5위로 와일드카드 결정전에 나선 두산이 준플레이오프에 가기 위해서는 몇 경기를 모두 이겨야 했는가?',
    options: const ['1경기만 이기면 진출', '1·2차전 2경기를 모두 이겨야 진출', '3경기를 이겨야 진출', '4경기를 이겨야 진출'],
    correctIndex: 1,
    difficulty: 'medium',
    explanation: '5위 팀은 4위 팀에게 1승 어드밴티지가 주어지므로 2경기를 모두 이겨야 합니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_25',
    category: '모의고사',
    question: '2026년 정규시즌에서 두산 베어스가 기록한 최종 순위와 포스트시즌 진출 라운드로 바르게 짝지어진 것은?',
    options: const ['정규 3위 — 플레이오프', '정규 4위 — 준플레이오프', '정규 5위 — 와일드카드 결정전', '정규 6위 — 포스트시즌 탈락'],
    correctIndex: 2,
    difficulty: 'hard',
    explanation: '정규시즌 5위로 와일드카드 결정전에 진출했습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_26',
    category: '모의고사',
    question: '2026년 시즌 종료 후 두산 베어스 선수 중 투수 골든글러브와 KBO 수비상(투수 부문)을 동시에 거머쥔 선수는?',
    options: const ['김택연', '곽빈', '최승용', '양의지'],
    correctIndex: 1,
    difficulty: 'hard',
    explanation: '에이스 곽빈이 투수 골든글러브와 KBO 수비상을 동시에 수상했습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_27',
    category: '모의고사',
    question: '2026년 8월 11일 한화 이글스전에서 6이닝 동안 두 자릿수 탈삼진을 기록하며 무실점 호투를 펼친 두산 투수의 탈삼진 개수는?',
    options: const ['8개', '9개', '10개', '12개'],
    correctIndex: 2,
    difficulty: 'hard',
    explanation: '8월 11일 한화전에서 곽빈이 6이닝 10탈삼진 무실점 호투를 펼쳤습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_28',
    category: '모의고사',
    question: '2026년 정규시즌 곽빈이 상대 구단별 승수에서 각각 2승씩을 챙기며 유독 강한 모습을 보인 두 팀은?',
    options: const ['LG 트윈스 · 한화 이글스', '삼성 라이온즈 · 키움 히어로즈', 'SSG 랜더스 · KIA 타이거즈', 'NC 다이노스 · kt wiz'],
    correctIndex: 2,
    difficulty: 'hard',
    explanation: '곽빈은 SSG전과 KIA전에서 각각 2승씩을 거두며 강한 면모를 보였습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_29',
    category: '모의고사',
    question: '2026년 정규시즌 곽빈이 9이닝 이상 상대하며 가장 낮은 평균자책점을 기록해 \'천적\'으로 군림한 구단은?',
    options: const ['삼성 라이온즈', 'kt wiz', 'KIA 타이거즈', '롯데 자이언츠'],
    correctIndex: 1,
    difficulty: 'hard',
    explanation: '곽빈은 정규시즌 1위 kt wiz를 상대로 12이닝 평균자책점 0.75로 가장 강했습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_30',
    category: '모의고사',
    question: '2026년 정규시즌에서 두산 베어스 투수진의 에이스 곽빈이 한 경기 10탈삼진 이상을 기록한 횟수는 총 몇 번인가?',
    options: const ['2번', '3번', '4번', '6번'],
    correctIndex: 2,
    difficulty: 'hard',
    explanation: '곽빈은 2026년 정규시즌 한 경기 10탈삼진 이상을 총 4차례 기록했습니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_31',
    category: '모의고사',
    question: '2026년 시즌은 두산 베어스라는 구단 명칭으로 KBO 리그에 참가한 몇 번째 시즌이었는가?',
    options: const ['25번째 시즌', '26번째 시즌', '27번째 시즌', '28번째 시즌'],
    correctIndex: 3,
    difficulty: 'hard',
    explanation: '2026년은 두산 베어스 28번째(OB 베어스 포함 45번째) 시즌입니다.',
    teamName: '두산베어스',
  ),
  QuizQuestionModel(
    quizId: 'mock_doosan_2026_32',
    category: '모의고사',
    question: '2026년 두산 베어스 시즌을 한 줄로 가장 알맞게 요약한 것은?',
    options: const ['정규시즌 4위로 와일드카드 결정전에 진출해 두산을 꺾고 준PO에 올랐다.', '김원형 감독 첫해 곽빈의 3관왕 활약과 주축 선수들의 조화로 5위 가을야구에 진출했으나 와일드카드에서 LG에 패했다.', '후반기 대반등으로 6위로 마감하며 아쉽게 가을야구 진출에 실패했다.', '정규시즌 3위로 플레이오프에 직행했으나 삼성에 아쉽게 패했다.'],
    correctIndex: 1,
    difficulty: 'hard',
    explanation: '김원형 감독 부임 첫해 곽빈의 맹활약과 5위 가을야구로 시즌을 마쳤습니다.',
    teamName: '두산베어스',
  ),
];

/// 모의고사 원점수 만점 (수능 탐구영역 기준 50점 만점, 랭킹 환산 ×2 = 100점)
const int kMockExamMaxRawScore = 50;

/// 모의고사 문항별 배점 계산 (2 / 3 / 4점)
/// - 응원가 듣기 문항: 2점
/// - 필기 난이도 하(easy): 2점 / 중(medium): 3점 / 상(hard): 4점
int mockExamQuestionPoints(QuizQuestionModel q) {
  final isCheer = q.audioPath != null && q.audioPath!.isNotEmpty;
  if (isCheer) return 2;
  switch (q.difficulty) {
    case 'easy':
      return 2;
    case 'hard':
      return 4;
    case 'medium':
    default:
      return 3;
  }
}

/// 보기 순서를 무작위로 섞은 문항 사본 반환
QuizQuestionModel _shuffleOptions(QuizQuestionModel q, Random rng) {
  if (q.options.isEmpty || q.correctIndex < 0 || q.correctIndex >= q.options.length) {
    return q;
  }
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
}

/// 난이도 비율을 고정(하 7 · 중 6 · 상 3 · 응원가 3 = 19문항 / 50점 만점)하고
/// 하 → 중 → 상 흐름 중간에 응원가 듣기 문항을 자연스럽게 배치한다.
List<QuizQuestionModel> _buildBalancedMockExam({
  required List<QuizQuestionModel> officialPool,
  required List<QuizQuestionModel> cheerPool,
  required Random rng,
}) {
  final easyPool = officialPool.where((q) => q.difficulty == 'easy').toList()
    ..shuffle(rng);
  final medPool = officialPool.where((q) => q.difficulty == 'medium').toList()
    ..shuffle(rng);
  final hardPool = officialPool.where((q) => q.difficulty == 'hard').toList()
    ..shuffle(rng);

  final selectedEasy = easyPool.take(7).map((q) => _shuffleOptions(q, rng)).toList();
  final selectedMed = medPool.take(6).map((q) => _shuffleOptions(q, rng)).toList();
  final selectedHard = hardPool.take(3).map((q) => _shuffleOptions(q, rng)).toList();

  final usedIds = <String>{
    ...selectedEasy.map((q) => q.quizId),
    ...selectedMed.map((q) => q.quizId),
    ...selectedHard.map((q) => q.quizId),
  };

  // 목표 필기 16문항 미달 시(예외 방어) 잔여 풀에서 보충
  var writtenCount = selectedEasy.length + selectedMed.length + selectedHard.length;
  if (writtenCount < 16) {
    final remainder = officialPool
        .where((q) => !usedIds.contains(q.quizId))
        .toList()
      ..shuffle(rng);
    for (final q in remainder) {
      if (writtenCount >= 16) break;
      final copy = _shuffleOptions(q, rng);
      if (copy.difficulty == 'easy') {
        selectedEasy.add(copy);
      } else if (copy.difficulty == 'hard') {
        selectedHard.add(copy);
      } else {
        selectedMed.add(copy);
      }
      usedIds.add(copy.quizId);
      writtenCount++;
    }
  }

  final shuffledCheer = List<QuizQuestionModel>.from(cheerPool)..shuffle(rng);
  final seenCheer = <String>{};
  final selectedCheer = <QuizQuestionModel>[];
  for (final q in shuffledCheer) {
    if (selectedCheer.length >= 3) break;
    if (seenCheer.add(q.quizId)) {
      selectedCheer.add(q);
    }
  }

  // 배치: 하(5) -> 응원가(1) -> 하(2) -> 중(4) -> 응원가(1) -> 중(2) -> 상(2) -> 응원가(1) -> 상(1)
  final result = <QuizQuestionModel>[];
  final e1 = selectedEasy.length > 5 ? 5 : selectedEasy.length;
  result.addAll(selectedEasy.take(e1));
  if (selectedCheer.isNotEmpty) result.add(selectedCheer[0]);
  result.addAll(selectedEasy.skip(e1));

  final m1 = selectedMed.length > 4 ? 4 : selectedMed.length;
  result.addAll(selectedMed.take(m1));
  if (selectedCheer.length > 1) result.add(selectedCheer[1]);
  result.addAll(selectedMed.skip(m1));

  final h1 = selectedHard.length > 2 ? 2 : selectedHard.length;
  result.addAll(selectedHard.take(h1));
  if (selectedCheer.length > 2) result.add(selectedCheer[2]);
  result.addAll(selectedHard.skip(h1));

  return result;
}

/// 내 응원팀(또는 대한민국 대표팀) 전용 모의고사 생성
/// - 하(2점) × 7 + 중(3점) × 6 + 상(4점) × 3 + 응원가(2점) × 3 = 19문항 / 50점 만점 (×2 = 100점)
List<QuizQuestionModel> buildTeamOnlyMockExam(
  String teamName, {
  List<QuizQuestionModel> extraTeamQuestions = const [],
}) {
  final rng = Random();
  final directOfficialPool = kOfficial2026MockExamsByTeam[teamName];
  if (teamName == '대한민국' &&
      directOfficialPool != null &&
      directOfficialPool.isNotEmpty) {
    final cheerPool =
        extraTeamQuestions.where((q) => q.teamName == '대한민국').toList();
    return _buildBalancedMockExam(
      officialPool: directOfficialPool,
      cheerPool: cheerPool,
      rng: rng,
    );
  }
  final profile = _kProfiles.firstWhere(
    (p) => p.team == teamName,
    orElse: () => _kProfiles.first,
  );
  final officialPool = profile.team == '두산베어스'
      ? kDoosan2026OfficialQuestions
      : kOfficial2026MockExamsByTeam[profile.team];
  if (officialPool != null && officialPool.isNotEmpty) {
    final cheerPool =
        extraTeamQuestions.where((q) => q.teamName == profile.team).toList();
    return _buildBalancedMockExam(
      officialPool: officialPool,
      cheerPool: cheerPool,
      rng: rng,
    );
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
