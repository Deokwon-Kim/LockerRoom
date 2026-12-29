import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/attendance_model.dart';
import 'package:lockerroom/page/intution_record/_record_card.dart';
import 'package:lockerroom/page/intution_record/_ticket_stub_tile.dart';
import 'package:lockerroom/page/intution_record/intution_record_detail_page.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:provider/provider.dart';

class AllUsersIntutionRecordPage extends StatefulWidget {
  const AllUsersIntutionRecordPage({super.key});

  @override
  State<AllUsersIntutionRecordPage> createState() =>
      _AllUsersIntutionRecordPageState();
}

class _AllUsersIntutionRecordPageState
    extends State<AllUsersIntutionRecordPage> {
  bool _isTicketGridMode = true;

  DateTime? _toDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  List<String> _parseImageUrls(Map<String, dynamic> data) {
    if (data['imageUrls'] != null && data['imageUrls'] is List) {
      return List<String>.from(data['imageUrls']);
    } else if (data['imageUrl'] != null &&
        data['imageUrl'].toString().isNotEmpty) {
      return [data['imageUrl'].toString()];
    }
    return [];
  }

  AttendanceModel _toAttendance(Map<String, dynamic> data) {
    return AttendanceModel(
      gameId: data['gameId'],
      season: data['season'],
      date: data['date'],
      time: data['time'],
      stadium: data['stadium'],
      homeTeam: data['homeTeam'],
      awayTeam: data['awayTeam'],
      myTeam: data['myTeam'],
      oppTeam: data['oppTeam'],
      myScore: data['myScore'],
      opponentScore: data['opponentScore'],
      imageUrls: _parseImageUrls(data),
      memo: data['memo'],
      createdAt: _toDateTime(data['createdAt']),
      updatedAt: _toDateTime(data['updatedAt']),
    );
  }

  String _shortUid(String uid) {
    if (uid.length <= 8) return uid;
    return '${uid.substring(0, 8)}…';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final borderColor = isDark
        ? const Color(0xFF24324F)
        : const Color(0xFFE2E8F0);

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: context.bgColor,
        foregroundColor: context.textPrimary,
        title: Text(
          '전체 유저 직관기록',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: context.textPrimary,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: FutureBuilder<QuerySnapshot>(
        future: FirebaseFirestore.instance
            .collectionGroup('attendances')
            .orderBy('createdAt', descending: true)
            .get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final user = FirebaseAuth.instance.currentUser;
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Text(
                  '데이터를 불러오는 중 오류가 발생했습니다.\n\n현재 로그인 계정: ${user?.email ?? "이메일 없음"} (${user?.uid ?? "비로그인"})\n\n에러 내용:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),
            );
          }

          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return Center(
              child: Text(
                '저장된 직관 기록이 없습니다',
                style: TextStyle(color: context.textSecondary),
              ),
            );
          }

          final uniqueUsers = <String>{};
          int fourCutCount = 0;
          for (final doc in docs) {
            final userId = doc.reference.parent.parent?.id;
            if (userId != null) uniqueUsers.add(userId);
            final raw = doc.data() as Map<String, dynamic>;
            if (_toAttendance(raw).isFourCut) fourCutCount++;
          }

          return Column(
            children: [
              // 요약 카드 (현재 직관기록 페이지 톤)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: context.cardColor,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      _StatCol(
                        label: '누적 기록',
                        value: '${docs.length}',
                        valueColor: context.textPrimary,
                      ),
                      _StatDivider(color: borderColor),
                      _StatCol(
                        label: '참여 유저',
                        value: '${uniqueUsers.length}',
                        valueColor: const Color(0xFF074CA1),
                      ),
                      _StatDivider(color: borderColor),
                      _StatCol(
                        label: '네컷 기록',
                        value: '$fourCutCount',
                        valueColor: const Color(0xFFC9473B),
                      ),
                    ],
                  ),
                ),
              ),

              // 뷰 전환 바 (티켓형 / 카드형)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _ViewModeChip(
                      label: '티켓형',
                      icon: Icons.confirmation_number_outlined,
                      selected: _isTicketGridMode,
                      onTap: () => setState(() => _isTicketGridMode = true),
                    ),
                    const SizedBox(width: 6),
                    _ViewModeChip(
                      label: '카드형',
                      icon: Icons.view_agenda_outlined,
                      selected: !_isTicketGridMode,
                      onTap: () => setState(() => _isTicketGridMode = false),
                    ),
                  ],
                ),
              ),

              // 콘텐츠 영역
              Expanded(
                child: _isTicketGridMode
                    ? GridView.builder(
                        physics: const ClampingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: docs.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 0.50,
                            ),
                        itemBuilder: (context, i) {
                          final d = docs[i].data() as Map<String, dynamic>;
                          final attendance = _toAttendance(d);
                          final userId =
                              docs[i].reference.parent.parent?.id ?? '알수없음';
                          final myTeam = d['myTeam'] ?? '';
                          final oppTeam = d['oppTeam'] ?? '';
                          final myScore = d['myScore'] ?? 0;
                          final oppScore = d['opponentScore'] ?? 0;
                          final isWin = myScore > oppScore;
                          final ticketNumber = docs.length - i;

                          final tp = Provider.of<TeamProvider>(
                            context,
                            listen: false,
                          );
                          final team = tp.findTeamByName(myTeam);
                          final color = team?.color ?? GRAYSCALE_LABEL_500;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(
                                  left: 2,
                                  bottom: 4,
                                ),
                                child: Text(
                                  'UID · ${_shortUid(userId)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: context.textMuted,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: attendance.isFourCut
                                    ? Align(
                                        alignment: Alignment.topCenter,
                                        child: FourCutGridCard(
                                          attendance: attendance,
                                          recordedTeam: team,
                                          recordedTeamColor: color,
                                          onTap: () => _openPreview(
                                            context: context,
                                            data: d,
                                            attendance: attendance,
                                            team: team,
                                            color: color,
                                            ticketNumber: ticketNumber,
                                            isWin: isWin,
                                            myScore: myScore,
                                            oppScore: oppScore,
                                            myTeam: myTeam,
                                            oppTeam: oppTeam,
                                          ),
                                        ),
                                      )
                                    : TicketStubTile(
                                        data: d,
                                        attendance: attendance,
                                        recordedTeam: team,
                                        recordedTeamColor: color,
                                        ticketNumber: ticketNumber,
                                        isWin: isWin,
                                        myScore: myScore,
                                        oppScore: oppScore,
                                        myTeam: myTeam,
                                        oppTeam: oppTeam,
                                        onTap: () => _openPreview(
                                          context: context,
                                          data: d,
                                          attendance: attendance,
                                          team: team,
                                          color: color,
                                          ticketNumber: ticketNumber,
                                          isWin: isWin,
                                          myScore: myScore,
                                          oppScore: oppScore,
                                          myTeam: myTeam,
                                          oppTeam: oppTeam,
                                        ),
                                      ),
                              ),
                            ],
                          );
                        },
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(0, 4, 0, 24),
                        itemCount: docs.length,
                        itemBuilder: (context, i) {
                          final d = docs[i].data() as Map<String, dynamic>;
                          final attendance = _toAttendance(d);
                          final userId =
                              docs[i].reference.parent.parent?.id ?? '알수없음';
                          final myTeam = d['myTeam'] ?? '';
                          final oppTeam = d['oppTeam'] ?? '';
                          final myScore = d['myScore'] ?? 0;
                          final oppScore = d['opponentScore'] ?? 0;
                          final isWin = myScore > oppScore;

                          final tp = Provider.of<TeamProvider>(
                            context,
                            listen: false,
                          );
                          final team = tp.findTeamByName(myTeam);
                          final color = team?.color ?? GRAYSCALE_LABEL_500;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: 8,
                                  left: 20,
                                  bottom: 2,
                                ),
                                child: Text(
                                  'UID · $userId',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: context.textMuted,
                                  ),
                                ),
                              ),
                              RecordCard(
                                data: d,
                                attendance: attendance,
                                recordedTeam: team,
                                recordedTeamColor: color,
                                isWin: isWin,
                                myScore: myScore,
                                oppScore: oppScore,
                                myTeam: myTeam,
                                oppTeam: oppTeam,
                              ),
                              const SizedBox(height: 8),
                            ],
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openPreview({
    required BuildContext context,
    required Map<String, dynamic> data,
    required AttendanceModel attendance,
    required dynamic team,
    required Color color,
    required int ticketNumber,
    required bool isWin,
    required int myScore,
    required int oppScore,
    required String myTeam,
    required String oppTeam,
  }) {
    final navigator = Navigator.of(context);
    if (attendance.isFourCut) {
      showDialog(
        context: context,
        builder: (dialogContext) => FourCutPreviewDialog(
          attendance: attendance,
          recordedTeam: team,
          recordedTeamColor: color,
          onOpenDetail: () {
            Navigator.pop(dialogContext);
            navigator.push(
              MaterialPageRoute(
                settings: const RouteSettings(name: '직관기록_상세'),
                builder: (_) => IntutionRecordDetailPage(
                  gameId: attendance.gameId,
                  attendanceModel: attendance,
                ),
              ),
            );
          },
          onDelete: () => Navigator.pop(dialogContext),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (dialogContext) => VerticalTicketPreviewDialog(
        data: data,
        attendance: attendance,
        recordedTeam: team,
        recordedTeamColor: color,
        ticketNumber: ticketNumber,
        isWin: isWin,
        myScore: myScore,
        oppScore: oppScore,
        myTeam: myTeam,
        oppTeam: oppTeam,
        onOpenDetail: () {
          Navigator.pop(dialogContext);
          navigator.push(
            MaterialPageRoute(
              settings: const RouteSettings(name: '직관기록_상세'),
              builder: (_) => IntutionRecordDetailPage(
                gameId: attendance.gameId,
                attendanceModel: attendance,
              ),
            ),
          );
        },
        onDelete: () => Navigator.pop(dialogContext),
      ),
    );
  }
}

class _StatCol extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _StatCol({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: context.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: valueColor,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  final Color color;
  const _StatDivider({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 28, color: color);
  }
}

class _ViewModeChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ViewModeChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final bg = selected
        ? (isDark ? Colors.white : const Color(0xFF0D1526))
        : context.cardColor;
    final fg = selected
        ? (isDark ? const Color(0xFF0D1526) : Colors.white)
        : context.textSecondary;
    final border = selected
        ? bg
        : (isDark ? const Color(0xFF24324F) : const Color(0xFFE2E8F0));

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
