import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lockerroom/model/attendance_model.dart';
import 'package:lockerroom/model/four_cut_item.dart';
import 'package:lockerroom/model/schedule_model.dart';
import 'package:lockerroom/model/seat_view_model.dart';
import 'package:lockerroom/provider/schdule_Provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/services/schedule_service.dart';
import 'package:provider/provider.dart';

class IntutionRecordProvider extends ChangeNotifier {
  final TextEditingController myScoreController = TextEditingController();
  final TextEditingController oppScoreContreller = TextEditingController();
  final TextEditingController memoController = TextEditingController();
  final TextEditingController ticketPriceController = TextEditingController();
  final TextEditingController seatController = TextEditingController();
  final TextEditingController foodCostController = TextEditingController();
  final TextEditingController goodsCostController = TextEditingController();

  final List<String> _foodItems = [];
  final Map<String, int> _foodPrices = {};
  final List<String> _goodsItems = [];
  final Map<String, int> _goodsPrices = {};
  bool _shareSeatView = true;
  bool _shareToFeed = false;
  bool _isFourCut = false;
  List<File?> _fourCutPhotos = [null, null, null, null, null, null];
  Map<String, dynamic>? _fourCutConfig;
  String? _linkedFourCutId;
  String? _linkedFourCutCompositeUrl;
  List<String> _linkedFourCutSourceUrls = const [];

  List<String> get foodItems => List.unmodifiable(_foodItems);
  Map<String, int> get foodPrices => Map.unmodifiable(_foodPrices);
  List<String> get goodsItems => List.unmodifiable(_goodsItems);
  Map<String, int> get goodsPrices => Map.unmodifiable(_goodsPrices);
  bool get shareSeatView => _shareSeatView;
  bool get shareToFeed => _shareToFeed;
  bool get isFourCut => _isFourCut;
  List<File?> get fourCutPhotos => List<File?>.unmodifiable(_fourCutPhotos);
  Map<String, dynamic>? get fourCutConfig => _fourCutConfig;
  String? get linkedFourCutId => _linkedFourCutId;
  String? get linkedFourCutCompositeUrl => _linkedFourCutCompositeUrl;

  void setShareSeatView(bool value) {
    _shareSeatView = value;
    notifyListeners();
  }

  void setShareToFeed(bool value) {
    _shareToFeed = value;
    notifyListeners();
  }

  void setIsFourCut(bool value) {
    _isFourCut = value;
    notifyListeners();
  }

  void setFourCutData({
    required List<File?> cutPhotos,
    Map<String, dynamic>? config,
  }) {
    _fourCutPhotos = List<File?>.generate(
      6,
      (i) => i < cutPhotos.length ? cutPhotos[i] : null,
    );
    _fourCutConfig = config;
    _linkedFourCutId = null;
    _linkedFourCutCompositeUrl = null;
    _linkedFourCutSourceUrls = const [];
    notifyListeners();
  }

  /// 독립 네컷 저장 뷰([FourCutItem])에서 불러와 직관기록에 연결
  void setLinkedFourCutItem(FourCutItem item) {
    _isFourCut = true;
    _images = [];
    _fourCutPhotos = [null, null, null, null, null, null];
    _fourCutConfig = Map<String, dynamic>.from(item.config);
    _linkedFourCutId = item.id;
    _linkedFourCutCompositeUrl = item.compositeUrl;
    _linkedFourCutSourceUrls = List<String>.from(item.sourceUrls);
    notifyListeners();
  }

  void clearLinkedFourCut() {
    _linkedFourCutId = null;
    _linkedFourCutCompositeUrl = null;
    _linkedFourCutSourceUrls = const [];
    notifyListeners();
  }

  Future<List<String>> _uploadFourCutSources(String uid) async {
    final urls = List<String>.filled(6, '');
    for (int i = 0; i < 6 && i < _fourCutPhotos.length; i++) {
      final f = _fourCutPhotos[i];
      if (f == null) continue;
      try {
        final fileName = '${DateTime.now().millisecondsSinceEpoch}_cut_$i.jpg';
        final ref = FirebaseStorage.instance.ref().child(
          'intution_records/$uid/$fileName',
        );
        final snap = await ref.putFile(f);
        urls[i] = await snap.ref.getDownloadURL();
      } catch (e) {
        print('네컷 원본 컷 업로드 실패 ($i): $e');
      }
    }
    return urls;
  }

  void toggleFoodItem(String item) =>
      _toggleCostItem(_foodItems, _foodPrices, foodCostController, item);

  void addFoodItem(String item) => _addCostItem(_foodItems, item);

  void setFoodItemPrice(String item, int price) => _setCostItemPrice(
    _foodItems,
    _foodPrices,
    foodCostController,
    item,
    price,
  );

  void toggleGoodsItem(String item) =>
      _toggleCostItem(_goodsItems, _goodsPrices, goodsCostController, item);

  void addGoodsItem(String item) => _addCostItem(_goodsItems, item);

  void setGoodsItemPrice(String item, int price) => _setCostItemPrice(
    _goodsItems,
    _goodsPrices,
    goodsCostController,
    item,
    price,
  );

  void _toggleCostItem(
    List<String> items,
    Map<String, int> prices,
    TextEditingController controller,
    String item,
  ) {
    if (items.contains(item)) {
      items.remove(item);
      prices.remove(item);
      _syncCostFromItems(items, prices, controller);
    } else {
      items.add(item);
    }
    notifyListeners();
  }

  void _addCostItem(List<String> items, String item) {
    final trimmed = item.trim();
    if (trimmed.isNotEmpty && !items.contains(trimmed)) {
      items.add(trimmed);
      notifyListeners();
    }
  }

  void _setCostItemPrice(
    List<String> items,
    Map<String, int> prices,
    TextEditingController controller,
    String item,
    int price,
  ) {
    if (price > 0) {
      prices[item] = price;
    } else {
      prices.remove(item);
    }
    _syncCostFromItems(items, prices, controller);
    notifyListeners();
  }

  void _syncCostFromItems(
    List<String> items,
    Map<String, int> prices,
    TextEditingController controller,
  ) {
    if (prices.isEmpty) {
      if (items.isNotEmpty) {
        controller.text = '';
      }
      return;
    }
    final total = prices.values.fold<int>(0, (acc, v) => acc + v);
    controller.text = total > 0 ? '$total' : '';
  }

  bool _isLoading = false;
  bool _saving = false;

  ScheduleModel? _todayGame;
  String? _myTeamSymple;
  String? _oppTeamSymple;
  String? _todayStr;
  String? _selectedTeamSympleForRecord;
  String? _selectedGameIdForRecord;
  List<ScheduleModel>? _availableGamesForDate;
  List<File> _images = [];
  int _saveProgress = 0;
  String _saveStatusText = '';

  int get saveProgress => _saveProgress;
  String get saveStatusText => _saveStatusText;

  List<File> get image => _images;
  bool get isLoding => _isLoading;
  bool get saving => _saving;
  ScheduleModel? get todayGame => _todayGame;
  String? get myTeamSymple => _myTeamSymple;
  String? get oppTeamSymple => _oppTeamSymple;
  String? get todayStr => _todayStr;
  String? get selectedTeamSympleForRecord => _selectedTeamSympleForRecord;
  String? get selectedGameIdForRecord => _selectedGameIdForRecord;
  List<ScheduleModel>? get availableGamesForDate => _availableGamesForDate;
  List<ScheduleModel> get gamesForSelectedTeam {
    final teamSymple = _selectedTeamSympleForRecord ?? _myTeamSymple;
    if (teamSymple == null || _availableGamesForDate == null) {
      return const <ScheduleModel>[];
    }
    final games =
        _availableGamesForDate!
            .where(
              (game) =>
                  game.homeTeam == teamSymple || game.awayTeam == teamSymple,
            )
            .toList()
          ..sort((a, b) => a.dateTimeKst.compareTo(b.dateTimeKst));
    return List.unmodifiable(games);
  }

  @override
  void dispose() {
    myScoreController.dispose();
    oppScoreContreller.dispose();
    memoController.dispose();
    ticketPriceController.dispose();
    seatController.dispose();
    foodCostController.dispose();
    goodsCostController.dispose();
    super.dispose();
  }

  String _yyyyMmDd(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y.$m.$d';
  }

  DateTime? _parseYyyyMmDd(String? value) {
    if (value == null || value.isEmpty) return null;
    final parts = value.split('.');
    if (parts.length != 3) return null;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return null;
    return DateTime(year, month, day);
  }

  String? _normalizeToCsvTeamName(BuildContext context, String saved) {
    final tp = context.read<TeamProvider>();
    final teams = tp.getTeam('team');
    for (final t in teams) {
      if (t.symplename == saved || t.name == saved) {
        return t.symplename;
      }
    }
    return null;
  }

  Future<void> init(BuildContext context) async {
    _isLoading = true;
    notifyListeners();

    // 컨트롤러 초기화 - 페이지 진입 시마다 빈 상태로 시작
    myScoreController.clear();
    oppScoreContreller.clear();
    memoController.clear();

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    // 응원팀 불러오기
    final teamProvider = context.read<TeamProvider>();
    if (teamProvider.team == null) {
      await teamProvider.loadTeam(user.uid);
    }
    final savedTeam = teamProvider.team;
    final symple = savedTeam == null
        ? null
        : _normalizeToCsvTeamName(context, savedTeam);
    final today = _yyyyMmDd(DateTime.now());
    ScheduleModel? match;

    if (symple != null) {
      // ScheduleProvider에서 이미 로드된 데이터를 우선 사용
      final scheduleProvider = context.read<ScheduleProvider>();
      List<ScheduleModel> schedules;

      if (scheduleProvider.loaded) {
        schedules = scheduleProvider.allSchedules;
      } else {
        schedules = await ScheduleService().loadSchedules();
      }

      final todays = schedules
          .where((s) => _yyyyMmDd(s.dateTimeKst) == today)
          .toList();

      todays.sort((a, b) => a.dateTimeKst.compareTo(b.dateTimeKst));

      final filtered = todays.where(
        (s) => s.homeTeam == symple || s.awayTeam == symple,
      );

      final filteredList = filtered.toList()
        ..sort((a, b) => a.dateTimeKst.compareTo(b.dateTimeKst));

      match = filteredList.isNotEmpty ? filteredList.first : null;
    }

    // 기존기록 있으면 불러오기 (모델 사용)
    if (match != null) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('attendances')
          .doc(match.gameId)
          .get();
      if (doc.exists) {
        final attendance = AttendanceModel.fromDoc(doc);
        myScoreController.text = attendance.myScore.toString();
        oppScoreContreller.text = attendance.opponentScore.toString();
        if (attendance.memo != null && attendance.memo!.isNotEmpty) {
          memoController.text = attendance.memo!;
        }
      } else {
        // 종료된 경기 체크 (종료 또는 FINAL)
        final statusUpper = match.status.toUpperCase();
        final isCompleted =
            match.status == '종료' || statusUpper.startsWith('FINAL');
        if (isCompleted) {
          // 기존기록이 없고 종료된 경기면 실제 경기 결과를 자동으로 업데이트
          if (match.homeTeam == symple) {
            // 응원팀이 홈팀인 경우
            myScoreController.text = match.homeScore.toString();
            oppScoreContreller.text = match.awayScore.toString();
          } else {
            // 응원팀이 원정팀인 경우
            myScoreController.text = match.awayScore.toString();
            oppScoreContreller.text = match.homeScore.toString();
          }
        }
      }
    }

    _todayStr = today;
    _myTeamSymple = symple;
    _todayGame = match;
    _selectedGameIdForRecord = match?.gameId;
    _oppTeamSymple = (match != null && symple != null)
        ? (match.homeTeam == symple ? match.awayTeam : match.homeTeam)
        : null;

    // 초기에는 선택한 팀을 null로 설정하여 응원팀이 기본으로 표시되도록
    _selectedTeamSympleForRecord = null;

    // 오늘 날짜의 모든 경기 가져오기 (context 전달해서 캐시 사용)
    final todayDate = DateTime.now();
    await loadGamesByDate(todayDate, context: context);

    _isLoading = false;
    notifyListeners();
  }

  // 선택한 날짜의 모든 경기 가져오기
  Future<void> loadGamesByDate(DateTime date, {BuildContext? context}) async {
    final String dateStr = _yyyyMmDd(date);

    List<ScheduleModel> schedules;
    if (context != null) {
      final sp = context.read<ScheduleProvider>();
      schedules = sp.loaded
          ? sp.allSchedules
          : await ScheduleService().loadSchedules();
    } else {
      schedules = await ScheduleService().loadSchedules();
    }

    final gamesForDate =
        schedules.where((s) => _yyyyMmDd(s.dateTimeKst) == dateStr).toList()
          ..sort((a, b) => a.dateTimeKst.compareTo(b.dateTimeKst));
    _availableGamesForDate = gamesForDate;
    notifyListeners();
  }

  // 기록할 팀 선택하기
  Future<void> selectTeamForRecord(
    BuildContext context,
    String teamSymple, {
    String? gameId,
  }) async {
    final prevTeam = _selectedTeamSympleForRecord ?? _myTeamSymple;
    final prevGameId = _selectedGameIdForRecord ?? _todayGame?.gameId;
    final prevMyScore = myScoreController.text;
    final prevOppScore = oppScoreContreller.text;
    final prevMemo = memoController.text;

    _selectedTeamSympleForRecord = teamSymple;

    if (_todayStr == null) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (_availableGamesForDate == null) {
      final targetDate = _parseYyyyMmDd(_todayStr);
      if (targetDate != null) {
        await loadGamesByDate(targetDate);
      }
    }

    List<ScheduleModel> matches = const <ScheduleModel>[];
    if (_availableGamesForDate != null) {
      matches =
          _availableGamesForDate!
              .where(
                (s) => s.homeTeam == teamSymple || s.awayTeam == teamSymple,
              )
              .toList()
            ..sort((a, b) => a.dateTimeKst.compareTo(b.dateTimeKst));
    }

    ScheduleModel? match;
    if (matches.isNotEmpty) {
      if (gameId != null) {
        match = matches.firstWhere(
          (g) => g.gameId == gameId,
          orElse: () => matches.first,
        );
      } else if (_selectedGameIdForRecord != null) {
        match = matches.firstWhere(
          (g) => g.gameId == _selectedGameIdForRecord,
          orElse: () => matches.first,
        );
      } else {
        match = matches.first;
      }
    }
    _selectedGameIdForRecord = match?.gameId;

    if (match != null) {
      final isSameGameTeamSwap =
          prevGameId == match.gameId &&
          prevTeam != null &&
          prevTeam != teamSymple;

      if (isSameGameTeamSwap &&
          (prevMyScore.isNotEmpty || prevOppScore.isNotEmpty)) {
        myScoreController.text = prevOppScore;
        oppScoreContreller.text = prevMyScore;
        memoController.text = prevMemo;
      } else {
        // 점수 입력값 초기화
        myScoreController.clear();
        oppScoreContreller.clear();
        memoController.clear();

        // 기존 기록 확인
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('attendances')
            .doc(match.gameId)
            .get();

        if (doc.exists) {
          final attendance = AttendanceModel.fromDoc(doc);
          myScoreController.text = attendance.myScore.toString();
          oppScoreContreller.text = attendance.opponentScore.toString();
          if (attendance.memo != null && attendance.memo!.isNotEmpty) {
            memoController.text = attendance.memo!;
          }
        } else {
          // 종료된 경기 체크 (종료 또는 FINAL)
          final statusUpper = match.status.toUpperCase();
          final isCompleted =
              match.status == '종료' || statusUpper.startsWith('FINAL');
          if (isCompleted) {
            // 기존기록이 없고 종료된 경기면 실제 경기 결과를 자동으로 업데이트
            if (match.homeTeam == teamSymple) {
              // 선택한 팀이 홈팀인 경우
              myScoreController.text = match.homeScore.toString();
              oppScoreContreller.text = match.awayScore.toString();
            } else {
              // 선택한 팀이 원정팀인 경우
              myScoreController.text = match.awayScore.toString();
              oppScoreContreller.text = match.homeScore.toString();
            }
          }
        }
      }

      _todayGame = match;
      _oppTeamSymple = (match.homeTeam == teamSymple
          ? match.awayTeam
          : match.homeTeam);
    } else {
      _todayGame = null;
      _oppTeamSymple = null;
      _selectedGameIdForRecord = null;
    }

    notifyListeners();
  }

  // 선택한 날짜로 경기 정보 갱신
  Future<void> loadByDate(BuildContext context, DateTime date) async {
    _isLoading = true;
    notifyListeners();

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    // 응원팀 캐시 확인, 없으면 로드
    final teamProvider = context.read<TeamProvider>();
    if (teamProvider.team == null) {
      await teamProvider.loadTeam(user.uid);
    }

    _myTeamSymple ??= (teamProvider.team == null
        ? null
        : _normalizeToCsvTeamName(context, teamProvider.team!));

    final String dateStr = _yyyyMmDd(date);
    ScheduleModel? match;

    // 선택한 팀이 있으면 그 팀의 경기, 없으면 응원팀의 경기
    final teamToUse = _selectedTeamSympleForRecord ?? _myTeamSymple;

    if (teamToUse != null) {
      final sp = context.read<ScheduleProvider>();
      final schedules = sp.loaded
          ? sp.allSchedules
          : await ScheduleService().loadSchedules();

      final inDay =
          schedules.where((s) => _yyyyMmDd(s.dateTimeKst) == dateStr).toList()
            ..sort((a, b) => a.dateTimeKst.compareTo(b.dateTimeKst));
      final filtered = inDay.where(
        (s) => s.homeTeam == teamToUse || s.awayTeam == teamToUse,
      );
      final filteredList = filtered.toList()
        ..sort((a, b) => a.dateTimeKst.compareTo(b.dateTimeKst));
      match = filteredList.isNotEmpty ? filteredList.first : null;
    }

    // 점수 입력값 초기화 후 기존 기록 프리필 (모델 사용)
    myScoreController.clear();
    oppScoreContreller.clear();
    memoController.clear();
    if (match != null) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('attendances')
          .doc(match.gameId)
          .get();
      if (doc.exists) {
        final attendance = AttendanceModel.fromDoc(doc);
        myScoreController.text = attendance.myScore.toString();
        oppScoreContreller.text = attendance.opponentScore.toString();
        if (attendance.memo != null && attendance.memo!.isNotEmpty) {
          memoController.text = attendance.memo!;
        }
      } else {
        // 종료된 경기 체크 (종료 또는 FINAL)
        final teamToUse = _selectedTeamSympleForRecord ?? _myTeamSymple;
        if (teamToUse != null) {
          final statusUpper = match.status.toUpperCase();
          final isCompleted =
              match.status == '종료' || statusUpper.startsWith('FINAL');
          if (isCompleted) {
            // 기존기록이 없고 종료된 경기면 실제 경기 결과를 자동으로 업데이트
            if (match.homeTeam == teamToUse) {
              // 선택한 팀이 홈팀인 경우
              myScoreController.text = match.homeScore.toString();
              oppScoreContreller.text = match.awayScore.toString();
            } else {
              // 선택한 팀이 원정팀인 경우
              myScoreController.text = match.awayScore.toString();
              oppScoreContreller.text = match.homeScore.toString();
            }
          }
        }
      }
    }

    _todayStr = dateStr;
    _todayGame = match;
    _selectedGameIdForRecord = match?.gameId;
    final teamToUseForOpp = _selectedTeamSympleForRecord ?? _myTeamSymple;
    if (teamToUseForOpp != null && match != null) {
      _oppTeamSymple = (match.homeTeam == teamToUseForOpp
          ? match.awayTeam
          : match.homeTeam);
    } else {
      _oppTeamSymple = null;
    }
    _isLoading = false;
    notifyListeners();
  }

  String? validateScore(String? v) {
    if (v == null || v.trim().isEmpty) return '필수 입력';
    final n = int.tryParse(v);
    if (n == null || n < 0 || n > 99) return '0~99 사이 숫자';
    return null;
  }

  Future<bool> save(BuildContext context) async {
    // 선택한 팀이 있으면 그 팀 사용, 없으면 응원팀 사용
    final teamToUse = _selectedTeamSympleForRecord ?? _myTeamSymple;
    if (_todayGame == null || teamToUse == null || _todayStr == null)
      return false;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;

    if (validateScore(myScoreController.text) != null ||
        validateScore(oppScoreContreller.text) != null) {
      return false;
    }

    final myScore = int.parse(myScoreController.text);
    final oppScore = int.parse(oppScoreContreller.text);
    final g = _todayGame!;

    _saving = true;
    _saveProgress = 0;
    _saveStatusText = '직관기록 저장 중...';
    notifyListeners();

    try {
      // 여러 이미지 업로드
      List<String> imageUrls = [];
      if (_images.isNotEmpty) {
        for (int i = 0; i < _images.length; i++) {
          StreamSubscription<TaskSnapshot>? subscription;
          try {
            final fileName =
                '${DateTime.now().millisecondsSinceEpoch}_${i}_${_images[i].path.split('/').last}';
            final ref = FirebaseStorage.instance.ref().child(
              'intution_records/${user.uid}/$fileName',
            );

            final task = ref.putFile(_images[i]);

            // 실시간 바이트 전송률 리스너
            subscription = task.snapshotEvents.listen((snapshot) {
              if (snapshot.totalBytes > 0) {
                final fileProgress =
                    snapshot.bytesTransferred / snapshot.totalBytes;
                final overallProgress =
                    ((i + fileProgress) / _images.length * 85).toInt();
                _saveProgress = overallProgress.clamp(0, 85);
                notifyListeners();
              }
            });

            final snapshot = await task;
            await subscription.cancel();
            final url = await snapshot.ref.getDownloadURL();
            imageUrls.add(url);
          } catch (e) {
            await subscription?.cancel();
            print('직관 이미지 업로드 실패 (index $i): $e');
          }
        }
      }

      final hasRemoteLinkedFourCut =
          _isFourCut &&
          _linkedFourCutCompositeUrl != null &&
          _linkedFourCutCompositeUrl!.isNotEmpty &&
          imageUrls.isEmpty;
      if (hasRemoteLinkedFourCut) {
        imageUrls.add(_linkedFourCutCompositeUrl!);
      }

      _saveProgress = imageUrls.isNotEmpty ? 90 : 50;
      notifyListeners();

      // 모델 생성 및 저장
      final teamToUse = _selectedTeamSympleForRecord ?? _myTeamSymple!;
      final oppTeam =
          _oppTeamSymple ?? (g.homeTeam == teamToUse ? g.awayTeam : g.homeTeam);

      final fourCutUrls = _isFourCut && _fourCutPhotos.any((f) => f != null)
          ? await _uploadFourCutSources(user.uid)
          : (_isFourCut ? _linkedFourCutSourceUrls : const <String>[]);

      final attendance = AttendanceModel(
        gameId: g.gameId,
        season: g.season,
        date: _yyyyMmDd(g.dateTimeKst),
        time:
            '${g.dateTimeKst.hour.toString().padLeft(2, '0')}:${g.dateTimeKst.minute.toString().padLeft(2, '0')}',
        stadium: g.stadium,
        homeTeam: g.homeTeam,
        awayTeam: g.awayTeam,
        myTeam: teamToUse,
        oppTeam: oppTeam,
        myScore: myScore,
        opponentScore: oppScore,
        imageUrls: imageUrls,
        memo: memoController.text.trim().isNotEmpty
            ? memoController.text.trim()
            : null,
        ticketPrice:
            int.tryParse(
              ticketPriceController.text.replaceAll(',', '').trim(),
            ) ??
            0,
        seat: seatController.text.trim().isNotEmpty
            ? seatController.text.trim()
            : null,
        foodCost:
            int.tryParse(foodCostController.text.replaceAll(',', '').trim()) ??
            0,
        foodItems: List<String>.from(_foodItems),
        foodPrices: Map<String, int>.from(_foodPrices),
        goodsCost:
            int.tryParse(goodsCostController.text.replaceAll(',', '').trim()) ??
            0,
        goodsItems: List<String>.from(_goodsItems),
        goodsPrices: Map<String, int>.from(_goodsPrices),
        isFourCut: _isFourCut,
        fourCutSourceUrls: fourCutUrls,
        fourCutConfig: _isFourCut ? _fourCutConfig : null,
        linkedFourCutId: _isFourCut ? _linkedFourCutId : null,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('attendances')
          .doc(g.gameId)
          .set(attendance.toMap(), SetOptions(merge: true));

      if (_isFourCut && _linkedFourCutId != null && _linkedFourCutId!.isNotEmpty) {
        try {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .collection('four_cuts')
              .doc(_linkedFourCutId)
              .update({
                'linkedAttendanceId': g.gameId,
                'updatedAt': FieldValue.serverTimestamp(),
              });
        } catch (e) {
          print('네컷 보관함 연결 업데이트 실패: $e');
        }
      }

      // 좌석 시야 게시판 공유 토글이 켜져 있고 좌석·사진이 있으면 공용 seat_views에도 등록
      if (_shareSeatView &&
          imageUrls.isNotEmpty &&
          seatController.text.trim().isNotEmpty) {
        final seatStr = seatController.text.trim();
        final seatView = SeatViewModel(
          id: '',
          userId: user.uid,
          userNickName: user.displayName ?? '야구팬',
          userProfileImage: user.photoURL,
          stadium: SeatViewModel.normalizeStadium(g.stadium),
          zone: SeatViewModel.inferZone(seatStr),
          seatText: seatStr,
          blockNumber: SeatViewModel.extractBlock(seatStr),
          imageUrls: imageUrls,
          review: memoController.text.trim(),
          tags: const [],
          likedBy: const [],
          createdAt: DateTime.now(),
        );
        final seatData = seatView.toMap()..['gameId'] = g.gameId;
        await FirebaseFirestore.instance.collection('seat_views').add(seatData);
      }

      // 피드 공유 토글이 켜져 있으면 posts 컬렉션에도 직관 인증 글 등록
      if (_shareToFeed) {
        await shareAttendanceToFeed(attendance);
      }

      _saveProgress = 100;
      _saveStatusText = '저장 완료!';
      notifyListeners();

      // 100% 잠깐 보여주고 사라지게
      await Future.delayed(const Duration(milliseconds: 800));

      // 저장 완료 후 초기화
      myScoreController.clear();
      oppScoreContreller.clear();
      memoController.clear();
      ticketPriceController.clear();
      seatController.clear();
      foodCostController.clear();
      _foodItems.clear();
      _foodPrices.clear();
      goodsCostController.clear();
      _goodsItems.clear();
      _goodsPrices.clear();
      _shareToFeed = false;
      _selectedImage = null;
      _images = [];
      notifyListeners();

      return true;
    } catch (_) {
      return false;
    } finally {
      _saving = false;
      _saveProgress = 0;
      _saveStatusText = '';
      notifyListeners();
    }
  }

  /// 직관기록을 피드(`posts` 컬렉션)에 직관 인증 글로 공유
  Future<bool> shareAttendanceToFeed(AttendanceModel attendance) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return false;

      String userNickName = user.displayName ?? '야구팬';
      String userName = '';
      try {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        final uData = userDoc.data();
        if (uData != null) {
          final nick = (uData['userNickName'] ?? uData['nickName'] ?? '')
              .toString()
              .trim();
          if (nick.isNotEmpty) userNickName = nick;
          userName = (uData['name'] ?? '').toString().trim();
        }
      } catch (_) {}

      final String resultLabel = attendance.myScore > attendance.opponentScore
          ? '승리'
          : (attendance.myScore < attendance.opponentScore ? '패배' : '무승부');
      final memoText = attendance.memo?.trim() ?? '';
      final postText = memoText.isNotEmpty
          ? memoText
          : '${attendance.stadium} 직관 ${attendance.myScore}:${attendance.opponentScore} $resultLabel 기록! ⚾';

      await FirebaseFirestore.instance.collection('posts').add({
        'userId': user.uid,
        'userNickName': userNickName,
        'name': userName,
        'text': postText,
        'mediaUrls': attendance.imageUrls,
        'meetupId': null,
        'attendanceSummary': {
          'gameId': attendance.gameId,
          'ownerId': user.uid,
          'myTeam': attendance.myTeam,
          'oppTeam': attendance.oppTeam,
          'myScore': attendance.myScore,
          'opponentScore': attendance.opponentScore,
          'stadium': attendance.stadium,
          'date': attendance.date,
          'seat': attendance.seat,
        },
        'likesCount': 0,
        'likedBy': <String>[],
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  File? _selectedImage;
  bool _shouldDeleteImage = false;
  final ImagePicker _picker = ImagePicker();

  File? get selectedImage => _selectedImage;
  bool get shouldDeleteImage => _shouldDeleteImage;

  bool _isImagePicking = false;
  bool get isImagePicking => _isImagePicking;

  Future<void> pickImage() async {
    _isImagePicking = true;
    notifyListeners();

    try {
      final pickedFile = await _picker.pickMultiImage();
      if (pickedFile.isNotEmpty) {
        // 최대 3장으로 제한
        final limitedFiles = pickedFile
            .take(3)
            .map((e) => File(e.path))
            .toList();
        setImages(limitedFiles);
        _shouldDeleteImage = false;
      }
    } catch (e) {
      print('이미지 선택 실패: $e');
    } finally {
      _isImagePicking = false;
      notifyListeners();
    }
  }

  void setImages(List<File> newImages) {
    _images = newImages;
    notifyListeners();
  }

  void removeImage() {
    _selectedImage = null;
    _shouldDeleteImage = true;
    notifyListeners();
  }

  // 특정 인덱스의 이미지 삭제
  void removeImageAt(int index) {
    if (index >= 0 && index < _images.length) {
      _images.removeAt(index);
      notifyListeners();
    }
  }

  // 대표 사진 설정 (선택한 이미지를 0번 인덱스로 이동)
  void setRepresentativeImage(int index) {
    if (index > 0 && index < _images.length) {
      final selected = _images.removeAt(index);
      _images.insert(0, selected);
      notifyListeners();
    }
  }

  void resetState() {
    _isLoading = false;
    _saving = false;
    _selectedImage = null;
    _shouldDeleteImage = false;
    _isFourCut = false;
    _fourCutPhotos = [null, null, null, null, null, null];
    _fourCutConfig = null;
    _linkedFourCutId = null;
    _linkedFourCutCompositeUrl = null;
    _linkedFourCutSourceUrls = const [];
    notifyListeners();
  }

  // 팀 선택 리셋 (응원팀으로 되돌리기)
  void resetTeamSelection() {
    _selectedTeamSympleForRecord = null;
    _selectedGameIdForRecord = null;
    notifyListeners();
  }

  // 직관기록 수정 업데이트
  Future<bool> updateRecord({
    required String gameId,
    required int newMyscore,
    required int newOppScore,
    String? newMemo,
    String? newSeat,
    int? newTicketPrice,
    int? newFoodCost,
    List<String>? newFoodItems,
    Map<String, int>? newFoodPrices,
    int? newGoodsCost,
    List<String>? newGoodsItems,
    Map<String, int>? newGoodsPrices,
    List<File>? newImages,
    List<String>? oldImageUrls,
    bool? newIsPublic,
  }) async {
    _saving = true;
    _saveProgress = 0;
    _saveStatusText = '직관기록 저장 중...';
    _isLoading = true;
    notifyListeners();

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        return false;
      }

      // 새 이미지가 있으면 기존 이미지 스토리지에서 삭제
      if (newImages != null && newImages.isNotEmpty && oldImageUrls != null) {
        for (final url in oldImageUrls) {
          try {
            await FirebaseStorage.instance.refFromURL(url).delete();
          } catch (e) {
            print('기존 이미지 삭제 실패: $e');
          }
        }
      }

      // 새 이미지들이 있으면 업로드
      List<String> imageUrls = [];
      if (newImages != null && newImages.isNotEmpty) {
        for (int i = 0; i < newImages.length; i++) {
          StreamSubscription<TaskSnapshot>? subscription;
          try {
            final fileName =
                '${DateTime.now().millisecondsSinceEpoch}_${i}_${newImages[i].path.split('/').last}';
            final ref = FirebaseStorage.instance.ref().child(
              'intution_records/${user.uid}/$fileName',
            );

            final task = ref.putFile(newImages[i]);

            subscription = task.snapshotEvents.listen((snapshot) {
              if (snapshot.totalBytes > 0) {
                final fileProgress =
                    snapshot.bytesTransferred / snapshot.totalBytes;
                final overallProgress =
                    ((i + fileProgress) / newImages.length * 85).toInt();
                _saveProgress = overallProgress.clamp(0, 85);
                notifyListeners();
              }
            });

            final snapshot = await task;
            await subscription.cancel();
            final url = await snapshot.ref.getDownloadURL();
            imageUrls.add(url);
          } catch (e) {
            await subscription?.cancel();
            print('직관 이미지 업로드 실패 (index $i): $e');
          }
        }
      }

      _saveProgress = (newImages != null && newImages.isNotEmpty) ? 90 : 50;
      notifyListeners();

      // 업데이트할 데이터 준비
      final updateData = <String, dynamic>{
        'myScore': newMyscore,
        'opponentScore': newOppScore,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (newMemo != null) {
        final trimmedMemo = newMemo.trim();
        updateData['memo'] = trimmedMemo.isNotEmpty ? trimmedMemo : null;
        print('메모 업데이트 시도: $trimmedMemo');
      }

      if (newSeat != null) {
        final trimmedSeat = newSeat.trim();
        updateData['seat'] = trimmedSeat.isNotEmpty ? trimmedSeat : null;
      }

      if (newTicketPrice != null) {
        updateData['ticketPrice'] = newTicketPrice;
      }

      if (newFoodCost != null) {
        updateData['foodCost'] = newFoodCost;
      }

      if (newFoodItems != null) {
        updateData['foodItems'] = newFoodItems;
      }

      if (newFoodPrices != null) {
        updateData['foodPrices'] = newFoodPrices;
      }

      if (newGoodsCost != null) {
        updateData['goodsCost'] = newGoodsCost;
      }

      if (newGoodsItems != null) {
        updateData['goodsItems'] = newGoodsItems;
      }

      if (newGoodsPrices != null) {
        updateData['goodsPrices'] = newGoodsPrices;
      }

      if (imageUrls.isNotEmpty) {
        updateData['imageUrls'] = imageUrls;
      }

      if (_isFourCut && _fourCutPhotos.any((f) => f != null)) {
        updateData['fourCutSourceUrls'] = await _uploadFourCutSources(user.uid);
        if (_fourCutConfig != null) {
          updateData['fourCutConfig'] = _fourCutConfig;
        }
      }

      if (newIsPublic != null) {
        updateData['isPublic'] = newIsPublic;
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('attendances')
          .doc(gameId)
          .update(updateData);

      _saveProgress = 100;
      _saveStatusText = '저장 완료!';
      notifyListeners();

      // 100% 잠깐 보여주고 사라지게
      await Future.delayed(const Duration(milliseconds: 800));

      // 업데이트 성공 후 이미지 리스트 초기화
      _images = [];
      _shouldDeleteImage = false;
      return true;
    } catch (e) {
      print('직관기록 업데이트 실패: $e');
      _shouldDeleteImage = false;
      return false;
    } finally {
      _saving = false;
      _saveProgress = 0;
      _saveStatusText = '';
      _isLoading = false;
      notifyListeners();
    }
  }

  // 직관기록 삭제
  Future<bool> deleteRecord(AttendanceModel attendance) async {
    try {
      _isLoading = true;
      notifyListeners();

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // 이미지들이 있으면 Storage에서 삭제 (단, 독립 네컷 저장 뷰로 연결된 URL은 보존)
      final hasLinkedFourCut =
          attendance.linkedFourCutId != null &&
          attendance.linkedFourCutId!.isNotEmpty;
      final urlsToDelete = <String>{
        ...attendance.imageUrls,
        ...attendance.fourCutSourceUrls,
      }.where((u) => u.trim().isNotEmpty && (!hasLinkedFourCut || !u.contains('four_cuts')));
      for (final imageUrl in urlsToDelete) {
        try {
          await FirebaseStorage.instance.refFromURL(imageUrl).delete();
          print('직관 이미지 삭제: $imageUrl');
        } catch (e) {
          print('이미지 삭제 실패 $imageUrl: $e');
          // 이미지 삭제 실패해도 Firestore 문서 삭제는 계속 진행
        }
      }

      if (hasLinkedFourCut) {
        try {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .collection('four_cuts')
              .doc(attendance.linkedFourCutId!)
              .update({
                'linkedAttendanceId': FieldValue.delete(),
                'updatedAt': FieldValue.serverTimestamp(),
              });
        } catch (_) {}
      }

      // 피드에 공유된 직관 인증 글 자동 삭제
      try {
        final sharedPosts = await FirebaseFirestore.instance
            .collection('posts')
            .where('userId', isEqualTo: user.uid)
            .where('attendanceSummary.gameId', isEqualTo: attendance.gameId)
            .get();
        for (final doc in sharedPosts.docs) {
          await doc.reference.delete();
        }
      } catch (e) {
        print('공유된 피드 글 자동 삭제 실패: $e');
      }

      // 좌석 시야 게시판에 공유된 글 자동 삭제 (gameId 기준 + 기존 이미지 URL 폴백)
      try {
        final seatDocsToDelete = <String, DocumentReference>{};
        final byGameId = await FirebaseFirestore.instance
            .collection('seat_views')
            .where('userId', isEqualTo: user.uid)
            .where('gameId', isEqualTo: attendance.gameId)
            .get();
        for (final doc in byGameId.docs) {
          seatDocsToDelete[doc.id] = doc.reference;
        }
        if (attendance.imageUrls.isNotEmpty) {
          final byImage = await FirebaseFirestore.instance
              .collection('seat_views')
              .where('userId', isEqualTo: user.uid)
              .where('imageUrls', arrayContains: attendance.imageUrls.first)
              .get();
          for (final doc in byImage.docs) {
            seatDocsToDelete[doc.id] = doc.reference;
          }
        }
        for (final ref in seatDocsToDelete.values) {
          await ref.delete();
        }
      } catch (e) {
        print('공유된 좌석 시야 자동 삭제 실패: $e');
      }

      // Firestore에서 문서 삭제
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('attendances')
          .doc(attendance.gameId)
          .delete();

      print('직관기록 삭제 완료: ${attendance.gameId}');

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      print('직관기록 삭제 실패: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // 특정 경기를 선택 상태로 변경
  void setSelectedGame(ScheduleModel game) {
    _todayGame = game;
    _selectedGameIdForRecord = game.gameId;

    // 내 응원팀이 홈팀인지 원정팀인지 판별하여 상대팀 자동설정
    final myTeam = _selectedTeamSympleForRecord ?? _myTeamSymple;
    if (myTeam != null) {
      if (game.homeTeam == myTeam) {
        _oppTeamSymple = game.awayTeam;
      } else if (game.awayTeam == myTeam) {
        _oppTeamSymple = game.homeTeam;
      } else {
        // 응원팀 경기가 아닌 책없쾌인 경우 (홈팀을 기본으로 선택)
        _selectedTeamSympleForRecord = game.homeTeam;
        _oppTeamSymple = game.awayTeam;
      }
    }

    notifyListeners();
  }

  // 티켓 스캔 데이터 적용 메서드
  void applyScannedTicketData({
    required ScheduleModel matchedGame,
    required DateTime gameDate,
    int? ticketPrice,
    String? seat,
    File? ticketImageFile,
    required BuildContext context,
  }) async {
    // 날짜 & 경기선택
    await loadGamesByDate(gameDate, context: context);
    // 스캔된 경기 선택
    setSelectedGame(matchedGame);

    // 티켓가격 입력 (없으면 0원 처리)
    ticketPriceController.text = '${ticketPrice ?? 0}';

    // 좌석명 입력 (매핑없이 텍스트 그댇로)
    if (seat != null && seat.isNotEmpty) {
      seatController.text = seat;
    }

    // 종료된 경기는 점수 자동 입력
    final statusUpper = matchedGame.status.toUpperCase();
    final isCompleted =
        matchedGame.status == '종료' || statusUpper.startsWith('FINAL');
    if (isCompleted) {
      final myTeam = _selectedTeamSympleForRecord ?? _myTeamSymple;
      final isHome = matchedGame.homeTeam == myTeam;
      myScoreController.text =
          '${isHome ? matchedGame.homeScore : matchedGame.awayScore}';
      oppScoreContreller.text =
          '${isHome ? matchedGame.awayScore : matchedGame.homeScore}';
    }

    // 스캔한 티켓 사진을 이미지 목록에 추가
    if (ticketImageFile != null && !_images.contains(ticketImageFile)) {
      _images.add(ticketImageFile);
    }
    notifyListeners();
  }
}
