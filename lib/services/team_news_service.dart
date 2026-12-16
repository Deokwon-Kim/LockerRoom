import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:lockerroom/model/team_news_model.dart';

class TeamNewsService {
  static const Map<String, String> _teamQueryMap = {
    '두산': '두산 베어스 야구',
    '삼성': '삼성 라이온즈 야구',
    '롯데': '롯데 자이언츠 야구',
    '기아': 'KIA 타이거즈 야구',
    'kia': 'KIA 타이거즈 야구',
    'lg': 'LG 트윈스 야구',
    'ssg': 'SSG 랜더스 야구',
    'sk': 'SSG 랜더스 야구',
    '한화': '한화 이글스 야구',
    '키움': '키움 히어로즈 야구',
    '넥센': '키움 히어로즈 야구',
    'nc': 'NC 다이노스 야구',
    'kt': 'KT 위즈 야구',
  };

  Future<List<TeamNewsModel>> fetchTeamNews(
    String teamSymple, {
    int limit = 25,
  }) async {
    final key = teamSymple.trim().toLowerCase();
    final query = _teamQueryMap[key] ?? '$teamSymple 프로야구 KBO';
    final uri = Uri.https('news.google.com', '/rss/search', {
      'q': query,
      'hl': 'ko',
      'gl': 'KR',
      'ceid': 'KR:ko',
    });

    final response = await http
        .get(
          uri,
          headers: const {
            'User-Agent': 'Mozilla/5.0 (compatible; ILUApp/1.0)',
            'Accept': 'application/rss+xml, application/xml, text/xml',
          },
        )
        .timeout(const Duration(seconds: 8));

    if (response.statusCode != 200) {
      throw HttpException('뉴스를 불러오지 못했습니다 (${response.statusCode})');
    }

    final xmlBody = utf8.decode(response.bodyBytes, allowMalformed: true);
    return _parseRssItems(xmlBody, teamSymple, limit: limit);
  }

  List<TeamNewsModel> _parseRssItems(
    String xml,
    String teamSymple, {
    required int limit,
  }) {
    final itemRegex = RegExp(r'<item>([\s\S]*?)<\/item>');
    final items = <TeamNewsModel>[];
    final seenTitles = <String>{};

    for (final match in itemRegex.allMatches(xml)) {
      final block = match.group(1) ?? '';
      final rawTitle = _extractTag(block, 'title');
      final link = _extractTag(block, 'link');
      final pubDateRaw = _extractTag(block, 'pubDate');
      final sourceTag = _extractTag(block, 'source');

      if (rawTitle.isEmpty || link.isEmpty) continue;

      final cleanRawTitle = _unescapeXml(rawTitle).trim();
      String title = cleanRawTitle;
      String source = _unescapeXml(sourceTag).trim();

      // Google News RSS 제목은 보통 "기사 제목 - 언론사" 형식
      final dashIndex = cleanRawTitle.lastIndexOf(' - ');
      if (dashIndex > 0) {
        title = cleanRawTitle.substring(0, dashIndex).trim();
        if (source.isEmpty) {
          source = cleanRawTitle.substring(dashIndex + 3).trim();
        }
      }
      if (source.isEmpty) source = '야구 뉴스';

      final dedupKey = title.replaceAll(RegExp(r'\s+'), '');
      if (dedupKey.isEmpty || !seenTitles.add(dedupKey)) continue;
      if (_shouldExcludeTitle(title)) continue;
      if (_isOtherTeamOnlyHeadline(title, teamSymple)) continue;

      final publishedAt = _parseRssItemsDateOrNow(pubDateRaw);

      items.add(
        TeamNewsModel(
          id: '${link.hashCode}_${publishedAt.millisecondsSinceEpoch}',
          teamSymple: teamSymple,
          title: title,
          source: source,
          url: link.trim(),
          publishedAt: publishedAt,
          category: TeamNewsModel.classifyTitle(title),
        ),
      );
    }

    items.sort((a, b) {
      final aOfficial = _isOfficialHeadline(a.title) ? 1 : 0;
      final bOfficial = _isOfficialHeadline(b.title) ? 1 : 0;
      if (aOfficial != bOfficial) return bOfficial - aOfficial;
      final aMyTeam = _mentionsSelectedTeam(a.title, teamSymple) ? 1 : 0;
      final bMyTeam = _mentionsSelectedTeam(b.title, teamSymple) ? 1 : 0;
      if (aMyTeam != bMyTeam) return bMyTeam - aMyTeam;
      return b.publishedAt.compareTo(a.publishedAt);
    });
    if (items.length > limit) {
      return items.sublist(0, limit);
    }
    return items;
  }

  DateTime _parseRssItemsDateOrNow(String pubDateRaw) {
    return _parseRfc822Date(pubDateRaw) ?? DateTime.now();
  }

  static const Map<String, List<String>> _teamAliases = {
    '두산': ['두산', '베어스'],
    '삼성': ['삼성', '라이온즈'],
    '롯데': ['롯데', '자이언츠'],
    '기아': ['kia', '기아', '타이거즈'],
    'kia': ['kia', '기아', '타이거즈'],
    'lg': ['lg', '트윈스', '엘지'],
    'ssg': ['ssg', '랜더스', '에스에스지'],
    'sk': ['ssg', '랜더스', '에스에스지'],
    '한화': ['한화', '이글스'],
    '키움': ['키움', '히어로즈'],
    '넥센': ['키움', '히어로즈'],
    'nc': ['nc', '다이노스', '엔씨'],
    'kt': ['kt', '위즈', '케이티'],
  };

  static bool _containsAlias(String lowerTitle, String alias) {
    final isAscii = RegExp(r'^[a-z]+$').hasMatch(alias);
    if (isAscii) {
      return RegExp('(^|[^a-z])$alias([^a-z]|\$)').hasMatch(lowerTitle);
    }
    return lowerTitle.contains(alias);
  }

  static bool _mentionsSelectedTeam(String title, String teamSymple) {
    final key = teamSymple.trim().toLowerCase();
    final aliases = _teamAliases[key] ?? [key];
    final lowerTitle = title.toLowerCase();
    return aliases.any((alias) => _containsAlias(lowerTitle, alias));
  }

  static bool _isOtherTeamOnlyHeadline(String title, String teamSymple) {
    if (_mentionsSelectedTeam(title, teamSymple)) return false;
    final key = teamSymple.trim().toLowerCase();
    final myAliases = (_teamAliases[key] ?? [key]).toSet();
    final lowerTitle = title.toLowerCase();
    for (final entry in _teamAliases.entries) {
      final hasOtherAlias = entry.value.any(
        (alias) =>
            !myAliases.contains(alias) && _containsAlias(lowerTitle, alias),
      );
      if (hasOtherAlias) return true;
    }
    return false;
  }

  static const List<String> _excludeKeywords = [
    '루머',
    '소문',
    '찌라시',
    '유력',
    '가상',
    '예상',
    '전망',
    '만약',
    '이 선수',
    '놀랍게도',
    '충격',
    '경악',
    '알고 보니',
    '퍼지고',
    '포토',
    '[포토]',
    '[사진]',
    '영상',
    '유퀴즈',
    '라디오스타',
    '나혼산',
    '최강야구',
    '불꽃야구',
    '유튜브',
    '인스타',
    '과거',
    '당시',
    '시절',
    '추억',
    '비하인드',
    '고백',
    '심경',
    '예능',
    '토크쇼',
    '시구',
    '화보',
    '다시보기',
    '썰',
    '근황',
    '그때',
    '년 전',
    '개월 전',
    '레전드',
    '전설',
    '역대',
    '돌아보',
    '털어놨다',
    '밝혔다',
    '속내',
    '비화',
    '가능성',
    '될까',
    '할까',
  ];

  static bool _shouldExcludeTitle(String title) {
    if (title.contains('?')) return true;
    if (_excludeKeywords.any((kw) => title.contains(kw))) return true;
    if (RegExp(r'\b(19\d{2}|200\d|201\d|202[0-5])\b').hasMatch(title)) {
      return true;
    }
    return false;
  }

  static bool _isOfficialHeadline(String title) {
    const officialCues = [
      '[오피셜]',
      '오피셜',
      '공식 발표',
      '공식발표',
      '계약 체결',
      '영입 발표',
      '트레이드',
      '웨이버 공시',
      '감독 선임',
      '은퇴 선언',
    ];
    return officialCues.any((kw) => title.contains(kw));
  }

  String _extractTag(String block, String tag) {
    final regex = RegExp(
      '<$tag(?:\\s+[^>]*)?>([\\s\\S]*?)<\\/$tag>',
      caseSensitive: false,
    );
    final match = regex.firstMatch(block);
    if (match == null) return '';
    var value = (match.group(1) ?? '').trim();
    if (value.startsWith('<![CDATA[') && value.endsWith(']]>')) {
      value = value.substring(9, value.length - 3);
    }
    return value;
  }

  String _unescapeXml(String input) {
    return input
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&nbsp;', ' ');
  }

  DateTime? _parseRfc822Date(String raw) {
    if (raw.isEmpty) return null;
    try {
      return HttpDate.parse(raw).toLocal();
    } catch (_) {
      return DateTime.tryParse(raw)?.toLocal();
    }
  }
}
