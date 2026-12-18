import 'package:csv/csv.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:lockerroom/model/schedule_model.dart';

class ScheduleService {
  static const String defaultAssetPath =
      'assets/schedules/kbo_2025_results.csv';
  static const List<String> defaultAssetPaths = [
    'assets/schedules/kbo_2010_results.csv',
    'assets/schedules/kbo_2011_results.csv',
    'assets/schedules/kbo_2012_results.csv',
    'assets/schedules/kbo_2013_results.csv',
    'assets/schedules/kbo_2014_results.csv',
    'assets/schedules/kbo_2015_results.csv',
    'assets/schedules/kbo_2016_results.csv',
    'assets/schedules/kbo_2017_results.csv',
    'assets/schedules/kbo_2018_results.csv',
    'assets/schedules/kbo_2019_results.csv',
    'assets/schedules/kbo_2020_results.csv',
    'assets/schedules/kbo_2021_results.csv',
    'assets/schedules/kbo_2022_results.csv',
    'assets/schedules/kbo_2023.csv',
    'assets/schedules/kbo_2024.csv',
    'assets/schedules/kbo_2025_results.csv',
    'assets/schedules/kbo_2026.csv',
    'assets/schedules/kbo_2027.csv',
  ];

  static List<ScheduleModel>? _cachedSchedules;

  Future<List<ScheduleModel>> loadSchedules({
    String assetPath = defaultAssetPath,
    List<String>? assetPaths,
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh &&
        _cachedSchedules != null &&
        (assetPaths == null || assetPaths.isEmpty)) {
      return _cachedSchedules!;
    }

    final List<String> targets = (assetPaths == null || assetPaths.isEmpty)
        ? defaultAssetPaths
        : assetPaths;

    final List<ScheduleModel> all = [];
    for (final path in targets) {
      final List<ScheduleModel> one = await _loadSingleCsv(path);
      all.addAll(one);
    }

    if (assetPaths == null || assetPaths.isEmpty) {
      _cachedSchedules = all;
    }

    return all;
  }

  Future<List<ScheduleModel>> _loadSingleCsv(String assetPath) async {
    final String raw = await rootBundle.loadString(assetPath, cache: true);
    final List<List<dynamic>> rows = const CsvToListConverter(
      eol: '\n',
    ).convert(raw);
    if (rows.isEmpty) return [];

    // Assume first row is header (BOM 제거 포함)
    final List<String> header = rows.first
        .map((e) => e.toString().replaceAll('\uFEFF', '').trim())
        .toList();
    final int idxSeason = header.indexOf('season');
    final int idxGameId = header.indexOf('game_id');
    final int idxDate = header.indexOf('date');
    final int idxTime = header.indexOf('time');
    final int idxWeekday = header.indexOf('weekday');
    final int idxHomeTeam = header.indexOf('home_team');
    final int idxAwayTeam = header.indexOf('away_team');
    final int idxStadium = header.indexOf('stadium');
    final int idxStatus = header.indexOf('status');
    final int idxBroadcast = header.indexOf('broadcast');
    final int idxDoubleHeader = header.indexOf('doubleheader_no');
    final int idxNote = header.indexOf('note');
    final int idxGameType = header.indexOf('gametype');
    final int idxScore = header.indexOf('score');

    String normalizeToHHmm(String rawTime) {
      final t = rawTime.trim();
      if (t.isEmpty) return '00:00';

      final ampmRe = RegExp(r'^(오전|오후)\s*(\d{1,2})(?::(\d{1,2}))?');
      final ampmM = ampmRe.firstMatch(t);
      if (ampmM != null) {
        final ampm = ampmM.group(1)!; // 오전/오후
        int hour = int.tryParse(ampmM.group(2)!) ?? 0;
        int minute = int.tryParse(ampmM.group(3) ?? '0') ?? 0;
        if (ampm == '오후' && hour < 12) hour += 12;
        if (ampm == '오전' && hour == 12) hour = 0;
        return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
      }

      final hmRe = RegExp(r'^(\d{1,2})(?::(\d{1,2}))?');
      final hmM = hmRe.firstMatch(t);
      if (hmM != null) {
        int hour = int.tryParse(hmM.group(1)!) ?? 0;
        int minute = int.tryParse(hmM.group(2) ?? '0') ?? 0;
        if (hour >= 24) hour = 0;
        return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
      }

      return '00:00';
    }

    DateTime parseKst(String date, String time) {
      final String hhmm = normalizeToHHmm(time); // ← 여기로 변경
      final String isoLocal = '${date.trim()}T$hhmm:00'; // 초는 00 유지
      return DateTime.parse(isoLocal);
    }

    int _parseIntOrZero(String? s) {
      if (s == null) return 0;
      final v = int.tryParse(s.trim());
      return v ?? 0;
    }

    (int away, int home) _parseScore(String? raw) {
      if (raw == null) return (0, 0);
      final t = raw.trim();
      if (t.isEmpty) return (0, 0);
      final parts = t.split('-');
      if (parts.length == 2) {
        final away = _parseIntOrZero(parts[0]);
        final home = _parseIntOrZero(parts[1]);
        return (away, home);
      }
      return (0, 0);
    }

    final List<ScheduleModel> schedules = [];
    for (int i = 1; i < rows.length; i++) {
      final List<dynamic> r = rows[i];
      if (r.isEmpty) continue;
      try {
        int awayScore = 0;
        int homeScore = 0;
        bool doubleHeaderUsedAsScore = false;
        // score 컬럼이 있으면 사용, 없으면 doubleheader_no 위치 확인
        String? scoreStr;
        if (idxScore >= 0 && idxScore < r.length) {
          scoreStr = r[idxScore]?.toString();
        } else if (idxDoubleHeader >= 0 && idxDoubleHeader < r.length) {
          // score가 없을 때 doubleheader_no 위치의 값이 score일 수 있음
          final doubleHeaderValue = r[idxDoubleHeader]?.toString();
          if (doubleHeaderValue != null &&
              doubleHeaderValue.isNotEmpty &&
              doubleHeaderValue.contains('-')) {
            scoreStr = doubleHeaderValue;
            doubleHeaderUsedAsScore = true;
          }
        }
        if (scoreStr != null) {
          final parsed = _parseScore(scoreStr);
          awayScore = parsed.$1;
          homeScore = parsed.$2;
        }
        // 필수 필드들이 존재하는지 확인
        if (idxGameId < 0 ||
            idxGameId >= r.length ||
            idxDate < 0 ||
            idxDate >= r.length ||
            idxTime < 0 ||
            idxTime >= r.length ||
            idxHomeTeam < 0 ||
            idxHomeTeam >= r.length ||
            idxAwayTeam < 0 ||
            idxAwayTeam >= r.length ||
            idxStadium < 0 ||
            idxStadium >= r.length ||
            idxStatus < 0 ||
            idxStatus >= r.length) {
          continue; // 필수 필드가 없으면 스킵
        }

        final int parsedSeason = (idxSeason >= 0 && idxSeason < r.length)
            ? (int.tryParse(r[idxSeason].toString()) ?? 2025)
            : (DateTime.tryParse(r[idxDate].toString())?.year ?? 2025);

        schedules.add(
          ScheduleModel(
            season: parsedSeason,
            gameId: r[idxGameId].toString().trim(),
            dateTimeKst: parseKst(r[idxDate].toString(), r[idxTime].toString()),
            weekday: idxWeekday >= 0 && idxWeekday < r.length
                ? r[idxWeekday]?.toString()
                : null,
            homeTeam: r[idxHomeTeam].toString(),
            awayTeam: r[idxAwayTeam].toString(),
            stadium: r[idxStadium].toString(),
            status: r[idxStatus].toString(),
            broadcast: idxBroadcast >= 0 && idxBroadcast < r.length
                ? r[idxBroadcast]?.toString()
                : null,
            doubleHeaderNo:
                (idxDoubleHeader >= 0 &&
                    idxDoubleHeader < r.length &&
                    !doubleHeaderUsedAsScore)
                ? r[idxDoubleHeader]?.toString()
                : null,
            note: idxNote >= 0 && idxNote < r.length
                ? r[idxNote]?.toString()
                : null,
            gameType: idxGameType >= 0 && idxGameType < r.length
                ? r[idxGameType]?.toString() ?? ''
                : '',
            homeScore: homeScore,
            awayScore: awayScore,
          ),
        );
      } catch (_) {
        // skip bad row
      }
    }
    return schedules;
  }
}
