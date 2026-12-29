import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_chat_types/flutter_chat_types.dart' as types;
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/meetup_model.dart';
import 'package:lockerroom/model/user_model.dart';
import 'package:lockerroom/page/alert/confirm_diallog.dart';
import 'package:lockerroom/page/feed/fullscreen_image_viewer.dart';
import 'package:lockerroom/page/meetup/chat_media_page.dart';
import 'package:lockerroom/page/myPage/user_detail_page.dart';
import 'package:lockerroom/provider/chat_provider.dart';
import 'package:lockerroom/provider/meetup_provider.dart';
import 'package:lockerroom/provider/profile_provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:provider/provider.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';

class ChatInfoPage extends StatefulWidget {
  final MeetupModel meetup;
  const ChatInfoPage({super.key, required this.meetup});

  @override
  State<ChatInfoPage> createState() => _ChatInfoPageState();
}

class _ChatInfoPageState extends State<ChatInfoPage> {
  MeetupModel? _latestMeetup;
  List<types.Message> _serverMessages = [];
  final List<types.Message> _pendingMessages = [];
  List<UserModel> _participantsInfos = [];
  StreamSubscription? _messagesSubscription;
  StreamSubscription? _participantsSubscription;

  @override
  void initState() {
    super.initState();
    _messagesSubscription = context
        .read<ChatProvider>()
        .getMessagesStream(widget.meetup.id)
        .listen(
          (messages) {
            if (mounted) {
              setState(() {
                _serverMessages = messages.cast<types.Message>().toList();
              });
            }
          },
          onError: (e) {
            debugPrint('채팅 정보 메시지 구독 오류: $e');
          },
        );
    _loadParticipantInfos();
    _setupParticipantsListener();
  }

  void _setupParticipantsListener() {
    _participantsSubscription = context
        .read<MeetupProvider>()
        .getChatParticipantIdsStream(widget.meetup.id)
        .listen(
          (ids) async {
            final currentUserId = FirebaseAuth.instance.currentUser?.uid;
            final isHost = widget.meetup.userId == currentUserId;
            final isParticipant = ids.contains(currentUserId);

            if (!isHost && !isParticipant && mounted) {
              Navigator.of(context).pop();
              return;
            }

            final infos = await context
                .read<MeetupProvider>()
                .getParticipantsInfo(ids);
            if (mounted) {
              setState(() {
                _participantsInfos = infos;
              });
            }
          },
          onError: (e) {
            debugPrint('채팅 정보 참여자 구독 오류: $e');
          },
        );
  }

  Future<void> _loadParticipantInfos() async {
    final meetupProvider = context.read<MeetupProvider>();

    final latestMeetup = await meetupProvider.getMeetupById(widget.meetup.id);
    if (latestMeetup == null) return;

    final infos = await meetupProvider.getParticipantsInfo(
      latestMeetup.participants,
    );
    if (mounted) {
      setState(() {
        _latestMeetup = latestMeetup;
        _participantsInfos = infos;
      });
    }
  }

  @override
  void dispose() {
    _messagesSubscription?.cancel();
    _participantsSubscription?.cancel();
    super.dispose();
  }

  /// 단일 이미지 + 묶어보낸 사진(metadata.imageUrls) 모두 수집
  List<String> _collectAllImageUrls() {
    final raw = [..._serverMessages, ..._pendingMessages]
        .whereType<types.ImageMessage>();
    final urls = <String>[];
    for (final msg in raw) {
      final bundle = msg.metadata?['imageUrls'];
      if (bundle is List && bundle.isNotEmpty) {
        for (final item in bundle) {
          final s = item?.toString() ?? '';
          if (s.isNotEmpty) urls.add(s);
        }
      } else if (msg.uri.isNotEmpty) {
        urls.add(msg.uri);
      }
    }
    return urls;
  }

  BoxDecoration _cardDecoration(BuildContext context) {
    final isDark = context.isDarkMode;
    return BoxDecoration(
      color: context.cardColor,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: context.borderColor),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: isDark ? 0.22 : 0.04),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final meetup = _latestMeetup ?? widget.meetup;
    final isDark = context.isDarkMode;
    final teamColor =
        context.watch<TeamProvider>().selectedTeam?.color ?? BUTTON;
    final readableTeam = context.readableColor(teamColor);
    final bgColor = isDark ? context.bgColor : const Color(0xFFF6F8FB);
    final allImageMessages = [..._serverMessages, ..._pendingMessages]
        .whereType<types.ImageMessage>()
        .toList();
    final allImageUrls = _collectAllImageUrls();
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final isHost = currentUserId == widget.meetup.userId;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: Container(
          decoration: BoxDecoration(
            color: context.cardColor,
            border: Border(bottom: BorderSide(color: context.borderColor)),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: isDark
                            ? WHITE.withValues(alpha: 0.10)
                            : const Color(0xFFF3F5F9),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.chevron_left_rounded,
                        size: 24,
                        color: context.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    '채팅방 정보',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      color: context.textPrimary,
                    ),
                  ),
                  StreamBuilder<bool>(
                    stream: context
                        .read<MeetupProvider>()
                        .getMuteStatusStream(widget.meetup.id),
                    builder: (context, snapshot) {
                      final isMuted = snapshot.data ?? false;
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          context.read<MeetupProvider>().toggleMeetupMute(
                            widget.meetup.id,
                            !isMuted,
                          );
                        },
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: isDark
                                ? WHITE.withValues(alpha: 0.10)
                                : const Color(0xFFF3F5F9),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isMuted
                                ? CupertinoIcons.bell_slash
                                : CupertinoIcons.bell,
                            size: 17,
                            color: isMuted
                                ? context.textMuted
                                : context.textPrimary,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          15,
          14,
          15,
          MediaQuery.of(context).padding.bottom + 28,
        ),
        children: [
          // 1. 모임 요약 카드 (솔리드 컬러 · 그라데이션 제로)
          _buildHeroCard(context, meetup, teamColor, readableTeam),
          const SizedBox(height: 12),

          // 2. 사진 모아보기 카드 (묶어보낸 사진 포함)
          if (allImageUrls.isNotEmpty) ...[
            _buildGalleryCard(
              context,
              allImageMessages,
              allImageUrls,
              teamColor,
              readableTeam,
            ),
            const SizedBox(height: 12),
          ],

          // 3. 대화 상대 카드
          _buildParticipantsCard(context, teamColor, readableTeam),
          const SizedBox(height: 12),

          // 4. 채팅방 알림 설정 카드
          _buildNotificationCard(context, teamColor),

          // 5. 모임 나가기 버튼 (방장 제외)
          if (!isHost) ...[
            const SizedBox(height: 12),
            GestureDetector(
              onTap: _showLeaveDialog,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1F2),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFFECDD3)),
                ),
                alignment: Alignment.center,
                child: const Text(
                  '채팅방 나가기',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFF43F5E),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHeroCard(
    BuildContext context,
    MeetupModel meetup,
    Color teamColor,
    Color readableTeam,
  ) {
    final isDark = context.isDarkMode;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: _cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: meetup.images.isNotEmpty
                ? SizedBox(
                    width: double.infinity,
                    height: 158,
                    child: CachedNetworkImage(
                      imageUrl: meetup.images.first,
                      fit: BoxFit.cover,
                      placeholder: (_, _) =>
                          Container(color: context.surfaceAltColor),
                      errorWidget: (_, _, _) => Container(
                        color: context.surfaceAltColor,
                        child: Icon(
                          Icons.stadium_outlined,
                          size: 36,
                          color: context.textMuted,
                        ),
                      ),
                    ),
                  )
                : Container(
                    width: double.infinity,
                    height: 132,
                    color: context.surfaceAltColor,
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.stadium_outlined,
                      size: 38,
                      color: context.textMuted,
                    ),
                  ),
          ),
          const SizedBox(height: 13),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: teamColor.withValues(alpha: isDark ? 0.24 : 0.09),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${meetup.awayTeam} vs ${meetup.homeTeam}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: readableTeam,
                  ),
                ),
              ),
              if (meetup.gameTime.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? WHITE.withValues(alpha: 0.10)
                        : const Color(0xFFF3F5F9),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    meetup.gameTime,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: context.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            meetup.title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
              color: context.textPrimary,
            ),
          ),
          if (meetup.gameDate.isNotEmpty || meetup.stadium.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              [
                if (meetup.gameDate.isNotEmpty) meetup.gameDate,
                if (meetup.stadium.isNotEmpty) meetup.stadium,
              ].join(' · '),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: context.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGalleryCard(
    BuildContext context,
    List<types.ImageMessage> galleryMessages,
    List<String> allUrls,
    Color teamColor,
    Color readableTeam,
  ) {
    final isDark = context.isDarkMode;
    final previewUrls = allUrls.take(6).toList();

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: _cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    '사진 모아보기',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: teamColor.withValues(alpha: isDark ? 0.24 : 0.09),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${allUrls.length}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: readableTeam,
                      ),
                    ),
                  ),
                ],
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      settings: const RouteSettings(name: '채팅_미디어'),
                      builder: (_) => ChatMediaPage(images: galleryMessages),
                    ),
                  );
                },
                child: Row(
                  children: [
                    Text(
                      '전체 보기',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: context.textMuted,
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 17,
                      color: context.textMuted,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: previewUrls.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 7,
              mainAxisSpacing: 7,
            ),
            itemBuilder: (context, index) {
              final url = previewUrls[index];
              final isLocal = url.startsWith('/');
              return GestureDetector(
                onTap: () {
                  if (isLocal) return;
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      settings: const RouteSettings(name: '이미지_뷰어'),
                      builder: (_) => FullscreenImageViewer(
                        imageUrls: allUrls,
                        initialIndex: index,
                      ),
                    ),
                  );
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: isLocal
                      ? Image.file(File(url), fit: BoxFit.cover)
                      : CachedNetworkImage(
                          imageUrl: url,
                          fit: BoxFit.cover,
                          memCacheWidth: 300,
                          placeholder: (_, _) =>
                              Container(color: context.surfaceAltColor),
                          errorWidget: (_, _, _) => Container(
                            color: context.surfaceAltColor,
                            child: Icon(
                              Icons.broken_image_outlined,
                              size: 20,
                              color: context.textMuted,
                            ),
                          ),
                        ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildParticipantsCard(
    BuildContext context,
    Color teamColor,
    Color readableTeam,
  ) {
    final isDark = context.isDarkMode;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: _cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '대화 상대',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: teamColor.withValues(alpha: isDark ? 0.24 : 0.09),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${_participantsInfos.length}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: readableTeam,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_participantsInfos.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                '참여자 정보를 불러오는 중이에요.',
                style: TextStyle(fontSize: 12.5, color: context.textMuted),
              ),
            )
          else
            Column(
              children: [
                for (int i = 0; i < _participantsInfos.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _buildParticipantRow(_participantsInfos[i]),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildParticipantRow(UserModel user) {
    final bool isHost = user.uid == widget.meetup.userId;
    final bool amIHost =
        FirebaseAuth.instance.currentUser?.uid == widget.meetup.userId;
    final isDark = context.isDarkMode;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            settings: const RouteSettings(name: '유저_프로필'),
            builder: (context) => UserDetailPage(userId: user.uid),
          ),
        );
      },
      child: Row(
        children: [
          ClipOval(
            child: Container(
              width: 40,
              height: 40,
              color: context.surfaceAltColor,
              child:
                  (user.profileImage != null && user.profileImage!.isNotEmpty)
                  ? CachedNetworkImage(
                      imageUrl: user.profileImage!,
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                      memCacheWidth: 120,
                      memCacheHeight: 120,
                      fadeInDuration: Duration.zero,
                      fadeOutDuration: Duration.zero,
                      placeholder: (_, _) =>
                          Icon(Icons.person, color: context.textMuted),
                      errorWidget: (_, _, _) =>
                          Icon(Icons.person, color: context.textMuted),
                    )
                  : Icon(Icons.person, color: context.textMuted),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Consumer<ProfileProvider>(
                    builder: (context, profileProvider, child) {
                      profileProvider.subscribeUserProfile(user.uid);
                      final nickname =
                          profileProvider.userNicknames[user.uid] ??
                          user.userNickName;
                      return Text(
                        nickname,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: context.textPrimary,
                        ),
                      );
                    },
                  ),
                ),
                if (isHost) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF78350F).withValues(alpha: 0.45)
                          : const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '방장',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? const Color(0xFFFCD34D)
                            : const Color(0xFFB45309),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (amIHost && !isHost)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _showKickDialog(user),
              child: const Padding(
                padding: EdgeInsets.all(6),
                child: Icon(
                  Icons.logout_rounded,
                  size: 18,
                  color: Color(0xFFF43F5E),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(BuildContext context, Color teamColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
      decoration: _cardDecoration(context),
      child: StreamBuilder<bool>(
        stream: context
            .read<MeetupProvider>()
            .getMuteStatusStream(widget.meetup.id),
        builder: (context, snapshot) {
          final isMuted = snapshot.data ?? false;
          return Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: context.surfaceAltColor,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  isMuted ? CupertinoIcons.bell_slash : CupertinoIcons.bell,
                  size: 17,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '채팅방 알림',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: context.textPrimary,
                  ),
                ),
              ),
              Switch.adaptive(
                value: !isMuted,
                activeTrackColor: teamColor,
                onChanged: (enabled) {
                  context.read<MeetupProvider>().toggleMeetupMute(
                    widget.meetup.id,
                    !enabled,
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  void _showKickDialog(UserModel user) {
    showDialog(
      context: context,
      builder: (context) => ConfirmationDialog(
        title: '사용자 강제퇴장',
        content: '${user.userNickName}님을 정말로 모임에서 퇴장시키겠습니까?',
        confirmText: '퇴장',
        onConfirm: () async {
          final success = await context.read<MeetupProvider>().kickParticipant(
            widget.meetup.id,
            user.uid,
          );
          if (success && mounted) {
            _loadParticipantInfos();
            LiquidGlassToast.show(context, '${user.userNickName}님을 퇴장조치 했습니다.', type: LiquidGlassToastType.success, duration: const Duration(seconds: 2));
          }
        },
      ),
    );
  }

  void _showLeaveDialog() {
    final navigator = Navigator.of(context);

    showDialog(
      context: context,
      builder: (context) => ConfirmationDialog(
        title: '모임 나가기',
        content: '정말 이 모임을 나가시겠습니까?\n나간 이후에는 참여자 명단에서 제외됩니다.',
        confirmText: '나가기',
        onConfirm: () async {
          final success = await context.read<MeetupProvider>().leaveMeetup(
            widget.meetup.id,
          );
          if (success && mounted) {
            LiquidGlassToast.show(context, '모임에서 나갔습니다.', type: LiquidGlassToastType.success, duration: const Duration(seconds: 2));
            navigator.popUntil(
              (route) =>
                  route.settings.name == 'MeetupDetailPage' || route.isFirst,
            );
          }
        },
      ),
    );
  }
}
