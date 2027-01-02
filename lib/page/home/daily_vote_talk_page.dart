import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lockerroom/provider/profile_provider.dart';
import 'package:lockerroom/provider/tab_provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/provider/upload_provider.dart';
import 'package:lockerroom/provider/user_provider.dart';
import 'package:lockerroom/services/daily_routine_service.dart';
import 'package:lockerroom/widgets/ilu_delete_confirm_dialog.dart';
import 'package:lockerroom/widgets/ilu_user_avatar.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DailyVoteTalkPage extends StatefulWidget {
  final String pollId;
  final String question;
  final String optA;
  final String optB;
  final int initialCountA;
  final int initialCountB;
  final int? initialVotedIdx;

  const DailyVoteTalkPage({
    super.key,
    required this.pollId,
    required this.question,
    required this.optA,
    required this.optB,
    required this.initialCountA,
    required this.initialCountB,
    this.initialVotedIdx,
  });

  @override
  State<DailyVoteTalkPage> createState() => _DailyVoteTalkPageState();
}

class _DailyVoteTalkPageState extends State<DailyVoteTalkPage> {
  final TextEditingController _commentCtrl = TextEditingController();
  int? _votedIdx;
  int _filterChoice = -1; // -1: 전체, 0: A, 1: B
  bool _submittingVote = false;
  bool _submittingComment = false;

  String get _prefKey {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    return 'ilu_daily_poll_vote_${uid}_${widget.pollId}';
  }

  DocumentReference<Map<String, dynamic>> get _pollDoc => FirebaseFirestore
      .instance
      .collection('daily_polls')
      .doc(widget.pollId);

  CollectionReference<Map<String, dynamic>> get _commentsCol =>
      _pollDoc.collection('comments');

  @override
  void initState() {
    super.initState();
    _votedIdx = widget.initialVotedIdx;
    if (_votedIdx == null) {
      _loadSavedVote();
    }
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSavedVote() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt(_prefKey);
    if (mounted && saved != null) {
      setState(() => _votedIdx = saved);
    }
  }

  Future<void> _vote(int idx) async {
    if (_submittingVote || _votedIdx == idx) return;
    final prev = _votedIdx;
    setState(() {
      _submittingVote = true;
      _votedIdx = idx;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefKey, idx);
      final updates = <String, dynamic>{
        'question': widget.question,
        'optA': widget.optA,
        'optB': widget.optB,
      };
      if (prev == null) {
        updates['countA'] = FieldValue.increment(idx == 0 ? 1 : 0);
        updates['countB'] = FieldValue.increment(idx == 1 ? 1 : 0);
      } else {
        updates['countA'] = FieldValue.increment(idx == 0 ? 1 : -1);
        updates['countB'] = FieldValue.increment(idx == 1 ? 1 : -1);
      }
      await _pollDoc.set(updates, SetOptions(merge: true));
      await DailyRoutineService.instance.markLoungeDone();
    } catch (_) {
      if (mounted) {
        setState(() => _votedIdx = prev);
        LiquidGlassToast.show(context, '투표를 반영하지 못했어요.');
      }
    } finally {
      if (mounted) setState(() => _submittingVote = false);
    }
  }

  Future<void> _submitComment() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty || _submittingComment) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      LiquidGlassToast.show(context, '로그인 후 참여할 수 있어요.');
      return;
    }

    setState(() => _submittingComment = true);
    try {
      final userProvider = context.read<UserProvider>();
      final profileProvider = context.read<ProfileProvider>();
      final teamName =
          context.read<TeamProvider>().selectedTeam?.symplename ?? 'ILU';
      final profileImage = profileProvider.userProfiles[uid] ?? '';

      await _commentsCol.add({
        'uid': uid,
        'nickname': userProvider.nickname ?? '야구팬',
        'profileImage': profileImage,
        'team': teamName,
        'choice': _votedIdx,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
      });
      _commentCtrl.clear();
      if (mounted) {
        FocusScope.of(context).unfocus();
        LiquidGlassToast.show(context, '한마디를 남겼어요.');
      }
    } catch (_) {
      if (mounted) {
        LiquidGlassToast.show(context, '의견을 등록하지 못했어요.');
      }
    } finally {
      if (mounted) setState(() => _submittingComment = false);
    }
  }

  void _openShareSheet({
    required int countA,
    required int countB,
    required int pctA,
    required int pctB,
  }) {
    final captionCtrl = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? const Color(0xFF1B2232) : Colors.white;
    final subtle = isDark ? const Color(0xFF252E42) : const Color(0xFFF4F6FA);
    final border = isDark ? const Color(0xFF2A3347) : const Color(0xFFE5E9F2);
    final textPrimary = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final textSecondary =
        isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    final textMuted = isDark ? const Color(0xFF7C8AA5) : const Color(0xFF94A3B8);
    final accentColor =
        context.read<TeamProvider>().selectedTeam?.color ??
        const Color(0xFF131230);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final bottomInset = MediaQuery.of(sheetCtx).viewInsets.bottom;
        return Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 26),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(26),
              ),
              border: Border.all(color: border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '오늘의 투표를 라운지에 공유',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: subtle,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DAILY VOTE · ${countA + countB}명 참여',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: textMuted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.question,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'A. ${widget.optA} ($pctA%)  ·  B. ${widget.optB} ($pctB%)',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: textSecondary,
                        ),
                      ),
                      if (_votedIdx != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          '내 선택: ${_votedIdx == 0 ? "A. ${widget.optA}" : "B. ${widget.optB}"}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: accentColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: captionCtrl,
                  maxLines: 3,
                  maxLength: 200,
                  style: TextStyle(fontSize: 13, color: textPrimary),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '한마디를 덧붙여 라운지 팬들과 이야기해보세요!',
                    hintStyle: TextStyle(fontSize: 12.5, color: textMuted),
                    filled: true,
                    fillColor: subtle,
                    contentPadding: const EdgeInsets.all(12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: border),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: textSecondary,
                          side: BorderSide(color: border),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          '취소',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: () {
                          final userNote = captionCtrl.text.trim();
                          Navigator.of(sheetCtx).pop();
                          _shareToLounge(
                            userNote: userNote,
                            pctA: pctA,
                            pctB: pctB,
                            total: countA + countB,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accentColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          '라운지에 올리기',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ).whenComplete(captionCtrl.dispose);
  }

  void _shareToLounge({
    required String userNote,
    required int pctA,
    required int pctB,
    required int total,
  }) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      LiquidGlassToast.show(
        context,
        '로그인 후 라운지에 공유할 수 있어요.',
        type: LiquidGlassToastType.warning,
      );
      return;
    }

    final myPickLine = _votedIdx == null
        ? ''
        : '\n내 선택: ${_votedIdx == 0 ? "A. ${widget.optA}" : "B. ${widget.optB}"}';
    final summary =
        '📊 오늘의 투표 ($total명 참여)\n"${widget.question}"\nA. ${widget.optA} ($pctA%) / B. ${widget.optB} ($pctB%)$myPickLine';
    final postText = userNote.isNotEmpty ? '$userNote\n\n$summary' : summary;

    final userProvider = context.read<UserProvider>();
    final uploadProvider = context.read<UploadProvider>();
    uploadProvider.setImages([]);
    uploadProvider.startBackgroundPost(
      userId: uid,
      userNickName: userProvider.nickname ?? '야구팬',
      name: userProvider.name ?? '',
      text: postText,
      hashtags: const ['오늘의투표'],
    );
    DailyRoutineService.instance.markLoungeDone();
    context.read<TabProvider>().setSelectedIndex(1);
    final nav = Navigator.of(context, rootNavigator: true);
    nav.popUntil((route) => route.isFirst);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (nav.context.mounted) {
        LiquidGlassToast.show(nav.context, '오늘의 투표를 라운지에 공유했어요!');
      }
    });
  }

  Future<void> _deleteComment(String commentId) async {
    final confirmed = await showIluDeleteConfirmDialog(
      context,
      title: '대화를 삭제할까요?',
      message: '작성한 한마디가 삭제돼요.\n삭제한 내용은 되돌릴 수 없어요.',
    );
    if (!confirmed || !mounted) return;
    try {
      await _commentsCol.doc(commentId).delete();
      if (mounted) {
        LiquidGlassToast.show(context, '대화를 삭제했어요.');
      }
    } catch (_) {
      if (mounted) {
        LiquidGlassToast.show(context, '대화를 삭제하지 못했어요.');
      }
    }
  }

  String _formatTime(Timestamp? ts) {
    if (ts == null) return '방금';
    final dt = ts.toDate();
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return '방금';
    if (diff.inMinutes < 60) return '${diff.inMinutes}분 전';
    if (diff.inHours < 24) return '${diff.inHours}시간 전';
    return DateFormat('HH:mm').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF111622) : const Color(0xFFF9FAFC);
    final surface = isDark ? const Color(0xFF1B2232) : Colors.white;
    final subtle = isDark ? const Color(0xFF252E42) : const Color(0xFFF4F6FA);
    final border = isDark ? const Color(0xFF2A3347) : const Color(0xFFE5E9F2);
    final textPrimary = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final textSecondary =
        isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    final textMuted = isDark ? const Color(0xFF7C8AA5) : const Color(0xFF94A3B8);
    final accentColor =
        context.read<TeamProvider>().selectedTeam?.color ??
        const Color(0xFF131230);

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _pollDoc.snapshots(),
      builder: (context, pollSnap) {
        final pollData = pollSnap.data?.data();
        final rawA = (pollData?['countA'] as num?)?.toInt() ??
            widget.initialCountA;
        final rawB = (pollData?['countB'] as num?)?.toInt() ??
            widget.initialCountB;
        final countA = rawA < 0 ? 0 : rawA;
        final countB = rawB < 0 ? 0 : rawB;
        final total = countA + countB;
        final pctA = total == 0 ? 50 : ((countA / total) * 100).round();
        final pctB = total == 0 ? 50 : 100 - pctA;

        return Scaffold(
          backgroundColor: bgColor,
          body: SafeArea(
            child: Column(
              children: [
                // 헤더
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                  decoration: BoxDecoration(
                    color: surface,
                    border: Border(bottom: BorderSide(color: border)),
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: subtle,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.chevron_left_rounded,
                            size: 22,
                            color: textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '오늘의 투표 토크',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            color: textPrimary,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => _openShareSheet(
                          countA: countA,
                          countB: countB,
                          pctA: pctA,
                          pctB: pctB,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: subtle,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: border),
                          ),
                          child: Text(
                            '라운지 공유',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 본문 (투표 카드 + 필터 + 댓글 스레드)
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: surface,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: border),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: isDark ? 0.14 : 0.03,
                                      ),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'DAILY VOTE',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 1.0,
                                            color: textMuted,
                                          ),
                                        ),
                                        Text(
                                          '$total명 참여 중',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      widget.question,
                                      style: TextStyle(
                                        fontSize: 16,
                                        height: 1.38,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.3,
                                        color: textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    _buildOptionBar(
                                      idx: 0,
                                      label: 'A. ${widget.optA}',
                                      pct: pctA,
                                      selected: _votedIdx == 0,
                                      color: accentColor,
                                      subtle: subtle,
                                      border: border,
                                      textPrimary: textPrimary,
                                      textSecondary: textSecondary,
                                    ),
                                    const SizedBox(height: 8),
                                    _buildOptionBar(
                                      idx: 1,
                                      label: 'B. ${widget.optB}',
                                      pct: pctB,
                                      selected: _votedIdx == 1,
                                      color: const Color(0xFFE11D48),
                                      subtle: subtle,
                                      border: border,
                                      textPrimary: textPrimary,
                                      textSecondary: textSecondary,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  _buildFilterChip(
                                    label: '전체',
                                    value: -1,
                                    surface: surface,
                                    border: border,
                                    textSecondary: textSecondary,
                                    accentColor: accentColor,
                                  ),
                                  const SizedBox(width: 6),
                                  _buildFilterChip(
                                    label: 'A 선택',
                                    value: 0,
                                    surface: surface,
                                    border: border,
                                    textSecondary: textSecondary,
                                    accentColor: accentColor,
                                  ),
                                  const SizedBox(width: 6),
                                  _buildFilterChip(
                                    label: 'B 선택',
                                    value: 1,
                                    surface: surface,
                                    border: border,
                                    textSecondary: textSecondary,
                                    accentColor: const Color(0xFFE11D48),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: _commentsCol
                            .orderBy('createdAt', descending: true)
                            .limit(100)
                            .snapshots(),
                        builder: (context, snap) {
                          final docs = snap.data?.docs ?? const [];
                          final filtered = docs.where((d) {
                            if (_filterChoice == -1) return true;
                            final c = (d.data()['choice'] as num?)?.toInt();
                            return c == _filterChoice;
                          }).toList();

                          if (snap.connectionState == ConnectionState.waiting &&
                              docs.isEmpty) {
                            return const SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.all(32),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              ),
                            );
                          }

                          if (filtered.isEmpty) {
                            return SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 42,
                                ),
                                child: Text(
                                  '아직 이야기가 없어요.\n왜 그 선택지를 골랐는지 첫 한마디를 남겨보세요!',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.6,
                                    fontWeight: FontWeight.w600,
                                    color: textMuted,
                                  ),
                                ),
                              ),
                            );
                          }

                          return SliverPadding(
                            padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                            sliver: SliverList.builder(
                              itemCount: filtered.length,
                              itemBuilder: (context, i) {
                                final doc = filtered[i];
                                final data = doc.data();
                                final uid = (data['uid'] as String?) ?? '';
                                final currentUid =
                                    FirebaseAuth.instance.currentUser?.uid ?? '';
                                final isMine =
                                    currentUid.isNotEmpty && uid == currentUid;
                                final nick =
                                    (data['nickname'] as String?) ?? '야구팬';
                                final img =
                                    (data['profileImage'] as String?) ?? '';
                                final team = (data['team'] as String?) ?? 'ILU';
                                final choice = (data['choice'] as num?)?.toInt();
                                final text = (data['text'] as String?) ?? '';
                                final ts = data['createdAt'] as Timestamp?;
                                final teamColor =
                                    context
                                        .read<TeamProvider>()
                                        .findTeamByName(team)
                                        ?.color ??
                                    const Color(0xFF475569);

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 13,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: surface,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: border),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          ClipOval(
                                            child: SizedBox(
                                              width: 24,
                                              height: 24,
                                              child: img.isNotEmpty
                                                  ? Image.network(
                                                      img,
                                                      fit: BoxFit.cover,
                                                      errorBuilder: (_, _, _) =>
                                                          IluInitialAvatar(
                                                            name: nick,
                                                            size: 24,
                                                            userId: uid,
                                                            teamColor: teamColor,
                                                          ),
                                                    )
                                                  : IluInitialAvatar(
                                                      name: nick,
                                                      size: 24,
                                                      userId: uid,
                                                      teamColor: teamColor,
                                                    ),
                                            ),
                                          ),
                                          const SizedBox(width: 7),
                                          Text(
                                            nick,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                              color: textPrimary,
                                            ),
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            team,
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: teamColor,
                                            ),
                                          ),
                                          if (choice == 0 || choice == 1) ...[
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 6,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: (choice == 0
                                                        ? accentColor
                                                        : const Color(
                                                            0xFFE11D48,
                                                          ))
                                                    .withValues(
                                                  alpha: isDark ? 0.22 : 0.10,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                choice == 0 ? 'A 선택' : 'B 선택',
                                                style: TextStyle(
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: choice == 0
                                                      ? (isDark
                                                          ? Colors.white
                                                          : accentColor)
                                                      : const Color(0xFFE11D48),
                                                ),
                                              ),
                                            ),
                                          ],
                                          const Spacer(),
                                          Text(
                                            _formatTime(ts),
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              color: textMuted,
                                            ),
                                          ),
                                          if (isMine) ...[
                                            const SizedBox(width: 6),
                                            GestureDetector(
                                              onTap: () =>
                                                  _deleteComment(doc.id),
                                              behavior: HitTestBehavior.opaque,
                                              child: Padding(
                                                padding: const EdgeInsets.all(2),
                                                child: Icon(
                                                  Icons.delete_outline_rounded,
                                                  size: 16,
                                                  color: textMuted,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        text,
                                        style: TextStyle(
                                          fontSize: 13,
                                          height: 1.48,
                                          color: textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                // 하단 고정 입력창
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                  decoration: BoxDecoration(
                    color: surface,
                    border: Border(top: BorderSide(color: border)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _commentCtrl,
                          maxLength: 100,
                          style: TextStyle(fontSize: 13, color: textPrimary),
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: '왜 그렇게 골랐는지 가볍게 남겨봐요!',
                            hintStyle: TextStyle(
                              fontSize: 12.5,
                              color: textMuted,
                            ),
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            filled: true,
                            fillColor: subtle,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: border),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: border),
                            ),
                          ),
                          onSubmitted: (_) => _submitComment(),
                        ),
                      ),
                      const SizedBox(width: 7),
                      ElevatedButton(
                        onPressed: _submittingComment ? null : _submitComment,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accentColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          '남기기',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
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
    );
  }

  Widget _buildOptionBar({
    required int idx,
    required String label,
    required int pct,
    required bool selected,
    required Color color,
    required Color subtle,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return GestureDetector(
      onTap: () => _vote(idx),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            color: subtle,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? color : border,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: (pct / 100).clamp(0.0, 1.0),
                  child: Container(color: color.withValues(alpha: 0.11)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$pct%',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: selected ? color : textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required int value,
    required Color surface,
    required Color border,
    required Color textSecondary,
    required Color accentColor,
  }) {
    final isActive = _filterChoice == value;
    return GestureDetector(
      onTap: () => setState(() => _filterChoice = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? accentColor : surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: isActive ? accentColor : border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: isActive ? Colors.white : textSecondary,
          ),
        ),
      ),
    );
  }
}
