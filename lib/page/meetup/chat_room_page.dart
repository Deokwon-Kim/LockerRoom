import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';

import 'package:intl/intl.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart';
import 'package:flutter_chat_types/flutter_chat_types.dart' as types;
import 'package:flutter_chat_core/flutter_chat_core.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/meetup_model.dart';
import 'package:lockerroom/model/user_model.dart';
import 'package:lockerroom/widgets/ilu_date_picker_sheet.dart';
import 'package:lockerroom/widgets/ilu_delete_confirm_dialog.dart';

import 'package:lockerroom/page/meetup/chat_info_page.dart';
import 'package:lockerroom/page/meetup/chat_search_page.dart';
import 'package:lockerroom/page/meetup/custom_link_preview.dart';
import 'package:lockerroom/page/meetup/poll_detail_page.dart';
import 'package:lockerroom/provider/chat_provider.dart';
import 'package:lockerroom/provider/meetup_provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/provider/user_provider.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_analytics/firebase_analytics.dart';

import 'package:lockerroom/page/feed/fullscreen_image_viewer.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';

class ChatRoomPage extends StatefulWidget {
  /// 현재 사용자가 보고 있는 채팅방 ID (같은 방의 인앱 알림 중복 노출 방지용)
  static String? activeMeetupId;

  final String meetupId;
  final String meetupTitle;
  final MeetupModel meetup;
  final UserModel? user;

  const ChatRoomPage({
    super.key,
    required this.meetupId,
    required this.meetupTitle,
    required this.meetup,
    this.user,
  });

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  final Map<String, GlobalKey> _messageKeys = {};
  late types.User _user;
  late InMemoryChatController _chatController;
  Message? _replyMessage;
  Message? _editingMessage;
  final TextEditingController _textController = TextEditingController();
  List<Message> _serverMessages = [];
  final List<Message> _pendingMessages = [];
  bool _isPreparingMedia = false;
  String _preparingMediaLabel = '사진 불러오는 중...';
  List<UserModel> _participantsInfos = [];
  MeetupModel? _latestMeetup;
  bool _isDeletedOverlayShown = false;

  StreamSubscription? _meetupSubscription;
  StreamSubscription? _messagesSubscription;
  StreamSubscription? _participantsSubscription;

  @override
  void initState() {
    super.initState();
    ChatRoomPage.activeMeetupId = widget.meetupId;
    final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
    _user = types.User(id: currentUserId);
    _chatController = InMemoryChatController();

    // 부모 위젯 빌드 완료 후 시스템 메시지 전송 (중복 전송 방지를 위해 프레임 대기)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final userProvider = context.read<UserProvider>();
      final myNickName =
          userProvider.nickname ??
          FirebaseAuth.instance.currentUser?.displayName ??
          '누군가';

      context.read<ChatProvider>().sendEntryMessageOnce(
        widget.meetupId,
        _user.id,
        myNickName,
      );
    });

    // 메시지 스트림 구독 시작
    // 메시지 스트림 구독 시작
    _messagesSubscription = context
        .read<ChatProvider>()
        .getMessagesStream(widget.meetupId)
        .listen(
          (messages) {
            if (mounted) {
              _serverMessages = messages.map(_convertMessage).toList();

              // 서버에서 온 이미지 메시지와 동일한 사용자의 pending 이미지 메시지 제거 (중복 방지)
              final serverImageIds = _serverMessages
                  .where((m) => m is ImageMessage)
                  .map((m) => m.authorId)
                  .toSet();
              _pendingMessages.removeWhere(
                (m) =>
                    m is ImageMessage &&
                    m.id.startsWith('temp-') &&
                    serverImageIds.contains(m.authorId),
              );

              _updateDisplayMessages();

              // 채팅방에 있는 동안 들어오는 메시지들은 모두 읽음 처리
              context.read<ChatProvider>().markAsRead(
                widget.meetupId,
                _user.id,
              );
            }
          },
          onError: (e) {
            debugPrint('채팅 메시지 구독 오류: $e');
            // 나가기 시 permission-denied 발생 가능
          },
        );
    _loadParticipantInfos();

    _setupParticipantsListener();
    _setupMeetupListener();
  }

  void _setupMeetupListener() {
    _meetupSubscription = context
        .read<MeetupProvider>()
        .getMeetupStream(widget.meetupId)
        .listen(
          (updated) {
            if (!mounted) return;
            if (updated == null) {
              _handleMeetupDeleted();
              return;
            }
            final currentUserId = FirebaseAuth.instance.currentUser?.uid;
            final isHost = updated.userId == currentUserId;
            final isParticipant = updated.participants.contains(
              currentUserId,
            );

            final meetupProvider = context.read<MeetupProvider>();
            final isLeaving = meetupProvider.isLeaving(widget.meetupId);

            if (!isHost && !isParticipant && !isLeaving) {
              // 모임에서 제외됨 (강제 퇴장 등)
              Navigator.of(context).popUntil(
                (route) =>
                    route.settings.name == 'MeetupDetailPage' ||
                    route.isFirst,
              );
              LiquidGlassToast.show(context, '모임에서 제외되었습니다.', type: LiquidGlassToastType.warning, duration: const Duration(seconds: 3));
              return;
            }

            setState(() {
              _latestMeetup = updated;
            });
          },
          onError: (e) {
            debugPrint('채팅 모임 정보 구독 오류: $e');
          },
        );
  }

  Future<void> _handleMeetupDeleted() async {
    if (_isDeletedOverlayShown || !mounted) return;
    _isDeletedOverlayShown = true;

    _messagesSubscription?.cancel();
    _participantsSubscription?.cancel();
    _meetupSubscription?.cancel();

    FocusManager.instance.primaryFocus?.unfocus();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor =
        context.read<TeamProvider>().selectedTeam?.color ??
        const Color(0xFF0F172A);
    final surfaceColor = isDark ? const Color(0xFF1B2232) : Colors.white;
    final borderColor =
        isDark ? const Color(0xFF2A3347) : const Color(0xFFE5E9F2);
    final titleColor = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final bodyColor = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    final iconBgColor =
        isDark
            ? const Color(0xFFE11D48).withValues(alpha: 0.16)
            : const Color(0xFFFFF1F2);
    final iconFgColor =
        isDark ? const Color(0xFFFB7185) : const Color(0xFFE11D48);

    await showDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: false,
      barrierColor:
          isDark
              ? const Color(0xFF030712).withValues(alpha: 0.68)
              : const Color(0xFF0F172A).withValues(alpha: 0.42),
      builder: (dialogContext) {
        return PopScope(
          canPop: false,
          child: Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            insetPadding: const EdgeInsets.symmetric(horizontal: 24),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(22, 28, 22, 22),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: borderColor),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.16),
                    blurRadius: 32,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: iconBgColor,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(
                      Icons.event_busy_rounded,
                      size: 26,
                      color: iconFgColor,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '모임이 삭제되었어요',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: titleColor,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '방장이 이 직관 모임을 정리했어요.\n아쉽지만 다른 모임에서 함께 응원해 봐요!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.55,
                      fontWeight: FontWeight.w500,
                      color: bodyColor,
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(dialogContext, rootNavigator: true).pop();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accentColor,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        '확인했어요',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).popUntil((route) => route.isFirst);
  }

  void _setupParticipantsListener() {
    _participantsSubscription = context
        .read<MeetupProvider>()
        .getChatParticipantIdsStream(widget.meetupId)
        .listen(
          (ids) async {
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
            debugPrint('채팅 참여자 ID 구독 오류: $e');
          },
        );
  }

  Future<void> _loadParticipantInfos() async {
    final meetupProvider = context.read<MeetupProvider>();

    final latestMeetup = await meetupProvider.getMeetupById(widget.meetupId);
    if (latestMeetup == null) return;

    final infos = await meetupProvider.getParticipantsInfo(
      latestMeetup.participants,
    );
    if (mounted) {
      setState(() {
        _participantsInfos = infos;
      });
    }
  }

  @override
  void dispose() {
    if (ChatRoomPage.activeMeetupId == widget.meetupId) {
      ChatRoomPage.activeMeetupId = null;
    }
    _participantsSubscription?.cancel();
    _messagesSubscription?.cancel();
    _chatController.dispose();
    _textController.dispose();
    _meetupSubscription?.cancel();
    super.dispose();
  }

  void _updateDisplayMessages() {
    if (!mounted) return;

    final allMessages = [..._serverMessages, ..._pendingMessages];

    final ids = <String>{};
    final uniqueMessages = allMessages.where((m) => ids.add(m.id)).toList();

    uniqueMessages.sort((a, b) {
      final aTime = a.createdAt?.millisecondsSinceEpoch ?? 0;
      final bTime = b.createdAt?.millisecondsSinceEpoch ?? 0;
      return aTime.compareTo(bTime);
    });

    // 메시지 업데이트 시 컨트롤러를 재생성하여 SliverAnimatedList 에러 방지
    _chatController.dispose();
    _chatController = InMemoryChatController();
    _chatController.setMessages(uniqueMessages);

    if (mounted) setState(() {});
  }

  void _handleSendPressed(String text) {
    if (_editingMessage != null) {
      final oldMessage = _editingMessage!;
      // 1. Firestore 업데이트 시작
      context.read<ChatProvider>().updateMessage(
        widget.meetupId,
        oldMessage.id,
        text,
      );

      // 2. 로컬 컨트롤러 즉시 업데이트 (Optimistic UI)
      if (oldMessage is TextMessage) {
        final newMessage = oldMessage.copyWith(
          text: text,
          updatedAt: DateTime.now(),
        );
        _chatController.updateMessage(oldMessage, newMessage);
      }

      setState(() {
        _editingMessage = null;
      });
      _textController.clear();
      return;
    }

    final textMessage = types.TextMessage(
      author: _user,
      createdAt: DateTime.now().millisecondsSinceEpoch,
      id: '',
      text: text,
      metadata: _replyMessage != null
          ? {
              'replyToId': _replyMessage!.id,
              'replyText': _replyMessage is TextMessage
                  ? (_replyMessage as TextMessage).text
                  : '이미지',
              'replyAuthorId': _replyMessage!.authorId,
            }
          : null,
    );
    context.read<ChatProvider>().sendMessage(widget.meetupId, textMessage);

    // Firebase Analytics 이벤트 기록
    FirebaseAnalytics.instance.logEvent(
      name: 'chat_sent',
      parameters: {
        'meetup_id': widget.meetup.id,
        'has_reply': _replyMessage != null ? 1 : 0,
      },
    );

    setState(() {
      _replyMessage = null;
    });
    _textController.clear();
  }

  // 카메라로 바로 전송
  void _handleCameraSend() async {
    final chatProvider = context.read<ChatProvider>();
    if (mounted) {
      setState(() {
        _isPreparingMedia = true;
        _preparingMediaLabel = '사진 준비 중...';
      });
    }
    XFile? imageResult;
    try {
      imageResult = await ImagePicker().pickImage(source: ImageSource.camera);
    } finally {
      if (mounted) setState(() => _isPreparingMedia = false);
    }
    if (imageResult != null) {
      final file = File(imageResult.path);

      // 즉시 화면에 보여주기 위한 임시 메시지 생성 (Optimistic UI)
      final tempMessage = Message.image(
        id: 'temp-${DateTime.now().microsecondsSinceEpoch}',
        authorId: _user.id,
        source: file.path,
        size: 0,
        createdAt: DateTime.now(),
        metadata: {'isLocal': true},
      );

      _pendingMessages.add(tempMessage);
      _updateDisplayMessages();
      // 압축/업로드 시작 전 임시 말풍선을 먼저 한 프레임 그리도록 양보
      await Future.delayed(Duration.zero);

      // 실제 업로드 시작 (단일 파일을 리스트로 감싸서 전달)
      try {
        await chatProvider.sendImageMessages(widget.meetupId, _user.id, [file]);

        // Firebase Analytics 이벤트 기록
        FirebaseAnalytics.instance.logEvent(
          name: 'chat_image_sent',
          parameters: {'meetup_id': widget.meetupId, 'source': 'camera'},
        );
      } catch (e) {
        debugPrint('카메라 업로드 실패: $e');
      } finally {
        if (mounted) {
          _pendingMessages.removeWhere((m) => m.id == tempMessage.id);
          _updateDisplayMessages();
        }
      }
    }
  }

  // 이미지 선택 및 전송
  void _handleImageSelection() async {
    final chatProvider = context.read<ChatProvider>();
    if (mounted) {
      setState(() {
        _isPreparingMedia = true;
        _preparingMediaLabel = '사진 불러오는 중...';
      });
    }
    List<XFile> result = [];
    try {
      result = await ImagePicker().pickMultiImage(limit: 10);
    } finally {
      if (mounted) setState(() => _isPreparingMedia = false);
    }
    if (result.isNotEmpty) {
      final files = result.map((res) => File(res.path)).toList();

      // 여러 장을 1개의 묶음 임시 메시지로 즉시 표시
      final tempMessage = Message.image(
        id: 'temp-${DateTime.now().microsecondsSinceEpoch}',
        authorId: _user.id,
        source: files.first.path,
        size: 0,
        createdAt: DateTime.now(),
        metadata: {
          'isLocal': true,
          if (files.length > 1)
            'imageUrls': files.map((f) => f.path).toList(),
        },
      );

      _pendingMessages.add(tempMessage);
      _updateDisplayMessages();
      // 압축/업로드 시작 전 임시 말풍선을 먼저 한 프레임 그리도록 양보
      await Future.delayed(Duration.zero);

      // 실제 업로드 시작
      try {
        await chatProvider.sendImageMessages(widget.meetupId, _user.id, files);

        // Firebase Analytics 이벤트 기록
        FirebaseAnalytics.instance.logEvent(
          name: 'chat_image_sent',
          parameters: {
            'meetup_id': widget.meetupId,
            'source': 'gallery',
            'count': files.length,
          },
        );
      } catch (e) {
        debugPrint('업로드 실패: $e');
      } finally {
        if (mounted) {
          _pendingMessages.removeWhere((m) => m.id == tempMessage.id);
          _updateDisplayMessages();
        }
      }
    }
  }

  void _handlePollCreate(
    String question,
    List<String> options,
    DateTime deadLine,
    bool allowMultiple,
  ) {
    // 백그라운드에서 Firebase에 저장
    context.read<ChatProvider>().sendPollMessage(
      widget.meetupId,
      _user.id,
      question,
      options,
      deadLine,
      allowMultiple,
    );

    // Firebase Analytics 이벤트 기록
    FirebaseAnalytics.instance.logEvent(
      name: 'poll_created',
      parameters: {
        'meetup_id': widget.meetupId,
        'option_count': options.length,
      },
    );
  }

  void _showAttachmentMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        final isDark = sheetContext.isDarkMode;
        final sheetBg = isDark ? const Color(0xFF162138) : Colors.white;
        final cardBg = isDark
            ? const Color(0xFF0D1526)
            : const Color(0xFFF4F6FA);
        final ruleColor = isDark
            ? const Color(0xFF24324F)
            : const Color(0xFFE2E8F0);
        final fg = isDark ? Colors.white : const Color(0xFF0D1526);
        final muted = isDark
            ? const Color(0xFF94A3B8)
            : const Color(0xFF64748B);
        final handleColor = isDark
            ? const Color(0xFF334155)
            : const Color(0xFFCBD5E1);
        final bottomPad = MediaQuery.of(sheetContext).padding.bottom;

        final camBg = isDark
            ? const Color(0xFF3B82F6).withValues(alpha: 0.16)
            : const Color(0xFFEEF4FF);
        final camFg = isDark
            ? const Color(0xFF93C5FD)
            : const Color(0xFF2563EB);
        final imgBg = isDark
            ? const Color(0xFF22C55E).withValues(alpha: 0.16)
            : const Color(0xFFEEF7F1);
        final imgFg = isDark
            ? const Color(0xFF86EFAC)
            : const Color(0xFF1F7A4C);
        final voteBg = isDark
            ? const Color(0xFFE05A4E).withValues(alpha: 0.16)
            : const Color(0xFFFDF2F1);
        final voteFg = isDark
            ? const Color(0xFFFCA5A5)
            : const Color(0xFFC9473B);

        Widget menuCard({
          required IconData icon,
          required Color iconBg,
          required Color iconFg,
          required String label,
          required String hint,
          required VoidCallback onTap,
        }) {
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                Navigator.pop(sheetContext);
                onTap();
              },
              child: Container(
                padding: const EdgeInsets.fromLTRB(8, 16, 8, 14),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: ruleColor),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: iconBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(icon, color: iconFg, size: 22),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: fg,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return Container(
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(20, 10, 20, bottomPad + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: handleColor,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '보내기',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.35,
                            color: fg,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '사진을 찍거나 투표를 열어보세요',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(sheetContext),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: cardBg,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: muted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  menuCard(
                    icon: Icons.camera_alt_outlined,
                    iconBg: camBg,
                    iconFg: camFg,
                    label: '카메라',
                    hint: '바로 촬영',
                    onTap: _handleCameraSend,
                  ),
                  const SizedBox(width: 10),
                  menuCard(
                    icon: Icons.image_outlined,
                    iconBg: imgBg,
                    iconFg: imgFg,
                    label: '사진',
                    hint: '앨범 선택',
                    onTap: _handleImageSelection,
                  ),
                  const SizedBox(width: 10),
                  menuCard(
                    icon: Icons.how_to_vote_outlined,
                    iconBg: voteBg,
                    iconFg: voteFg,
                    label: '투표',
                    hint: '의견 모으기',
                    onTap: _showPollCreateSheet,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showPollCreateSheet() {
    final questionController = TextEditingController();
    final teamProvider = context.read<TeamProvider>();
    final optionControllers = [
      TextEditingController(),
      TextEditingController(),
    ];
    DateTime selectedDeadLine = DateTime.now().add(Duration(hours: 24));
    bool allowMultiple = false;

    showModalBottomSheet(
      backgroundColor: BACKGROUND_COLOR,
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 0,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '투표 만들기',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              TextField(
                cursorColor: teamProvider.selectedTeam?.color,
                controller: questionController,
                decoration: InputDecoration(
                  hintText: '질문을 입력하세요',
                  hintStyle: TextStyle(color: GRAYSCALE_LABEL_400),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: GRAYSCALE_LABEL_400),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: teamProvider.selectedTeam?.color ?? BUTTON,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 15),
              ...optionControllers.asMap().entries.map((entry) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TextField(
                    controller: entry.value,
                    decoration: InputDecoration(
                      hintText: '항목 ${entry.key + 1}',
                      hintStyle: TextStyle(color: GRAYSCALE_LABEL_400),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: GRAYSCALE_LABEL_400),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(
                          color: teamProvider.selectedTeam?.color ?? BUTTON,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                );
              }),
              SwitchListTile(
                activeColor: teamProvider.selectedTeam?.color,
                inactiveThumbColor: teamProvider.selectedTeam?.color,
                hoverColor: teamProvider.selectedTeam?.color,
                title: Text('복수 투표 허용'),
                value: allowMultiple,
                onChanged: (val) => setSheetState(() => allowMultiple = val),
              ),
              ListTile(
                title: Text('마감 시간 설정'),
                subtitle: Text(
                  DateFormat('yyyy.MM.dd HH:mm').format(selectedDeadLine),
                ),
                trailing: Icon(
                  Icons.calendar_today,
                  color: teamProvider.selectedTeam?.color,
                ),
                onTap: () async {
                  final now = DateTime.now();
                  final date = await showIluDatePickerSheet(
                    context: context,
                    initialDate: DateTime(now.year, now.month, now.day + 1),
                    firstDate: DateTime(now.year, now.month, now.day + 1),
                    lastDate: DateTime(2030),
                  );
                  if (date != null) {
                    final time = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.now(),
                      builder: (context, child) {
                        final base = Theme.of(context);
                        return Localizations.override(
                          context: context,
                          locale: const Locale('ko', 'KR'),
                          child: Theme(
                            data: base.copyWith(
                              timePickerTheme: TimePickerThemeData(
                                backgroundColor: BACKGROUND_COLOR,
                                dialBackgroundColor: BACKGROUND_COLOR,
                                // 1. 시간/분 박스의 배경색과 텍스트색 (ColorScheme보다 우선순위 높음)
                                hourMinuteColor: teamProvider
                                    .selectedTeam
                                    ?.color
                                    .withOpacity(0.1), // 박스 배경
                                hourMinuteTextColor: Colors.black, // 박스 안 글자색
                                // 2. 오전/오후(AM/PM) 선택 박스 설정
                                dayPeriodColor: teamProvider.selectedTeam?.color
                                    .withOpacity(0.1), // 선택된 AM/PM 배경
                                dayPeriodTextColor: teamProvider
                                    .selectedTeam
                                    ?.color, // AM/PM 글자색
                                dayPeriodBorderSide: BorderSide(
                                  color: teamProvider.selectedTeam!.color,
                                ), // 테두리
                                // 3. 시계판 숫자 디자인
                                dialTextColor: WidgetStateColor.resolveWith((
                                  states,
                                ) {
                                  if (states.contains(WidgetState.selected))
                                    return Colors.white;
                                  return Colors.black;
                                }), // 시계판 숫자 색상
                                dialHandColor: teamProvider
                                    .selectedTeam
                                    ?.color, // 시계 바늘 색상 (primary와 별도로 지정 시)
                                // 4. 대화상자 모양
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                              colorScheme: base.colorScheme.copyWith(
                                primary:
                                    teamProvider.selectedTeam?.color, // 팀 컬러 적용
                                surface: BACKGROUND_COLOR,
                                onSurface: Colors.black,
                                onPrimary: Colors.white,
                              ),
                              textButtonTheme: TextButtonThemeData(
                                style: TextButton.styleFrom(
                                  foregroundColor:
                                      teamProvider.selectedTeam?.color,
                                ), // 팀 컬러 적용
                              ),
                            ),
                            child: child!,
                          ),
                        );
                      },
                    );
                    if (time != null) {
                      setSheetState(() {
                        selectedDeadLine = DateTime(
                          date.year,
                          date.month,
                          date.day,
                          time.hour,
                          time.minute,
                        );
                      });
                    }
                  }
                },
              ),
              if (optionControllers.length < 5)
                TextButton.icon(
                  onPressed: () => setSheetState(() {
                    optionControllers.add(TextEditingController());
                  }),
                  icon: Icon(
                    Icons.add,
                    color: teamProvider.selectedTeam?.color,
                  ),
                  label: Text(
                    '항목 추가',
                    style: TextStyle(color: teamProvider.selectedTeam?.color),
                  ),
                ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () {
                  final question = questionController.text.trim();
                  final options = optionControllers
                      .map((c) => c.text.trim())
                      .where((t) => t.isNotEmpty)
                      .toList();

                  if (question.isNotEmpty && options.length >= 2) {
                    Navigator.pop(context);
                    _handlePollCreate(
                      question,
                      options,
                      selectedDeadLine,
                      allowMultiple,
                    );
                  }
                },
                child: Container(
                  alignment: Alignment.center,
                  width: double.infinity,
                  height: 50,
                  decoration: BoxDecoration(
                    color: teamProvider.selectedTeam?.color,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '등록하기',
                    style: TextStyle(color: WHITE, fontWeight: FontWeight.bold),
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // types.Message를 core.Message로 변환
  Message _convertMessage(types.Message typesMsg) {
    if (typesMsg is types.TextMessage) {
      return Message.text(
        id: typesMsg.id,
        authorId: typesMsg.author.id,
        text: typesMsg.text,
        createdAt: DateTime.fromMillisecondsSinceEpoch(typesMsg.createdAt ?? 0),
        updatedAt: typesMsg.updatedAt != null
            ? DateTime.fromMillisecondsSinceEpoch(typesMsg.updatedAt!)
            : null,
        metadata: typesMsg.metadata,
      );
    } else if (typesMsg is types.ImageMessage) {
      return Message.image(
        id: typesMsg.id,
        authorId: typesMsg.author.id,
        source: typesMsg.uri,
        size: typesMsg.size.toInt(),
        createdAt: DateTime.fromMillisecondsSinceEpoch(typesMsg.createdAt ?? 0),
        updatedAt: typesMsg.updatedAt != null
            ? DateTime.fromMillisecondsSinceEpoch(typesMsg.updatedAt!)
            : null,
        metadata: typesMsg.metadata,
      );
    } else if (typesMsg is types.CustomMessage) {
      return Message.text(
        id: typesMsg.id,
        authorId: typesMsg.author.id,
        text: '',
        createdAt: DateTime.fromMillisecondsSinceEpoch(typesMsg.createdAt ?? 0),
        updatedAt: typesMsg.updatedAt != null
            ? DateTime.fromMillisecondsSinceEpoch(typesMsg.updatedAt!)
            : null,
        metadata: typesMsg.metadata,
      );
    }
    // 기본값으로 텍스트 메시지 반환
    return Message.text(
      id: typesMsg.id,
      authorId: typesMsg.author.id,
      text: '',
      createdAt: DateTime.fromMillisecondsSinceEpoch(typesMsg.createdAt ?? 0),
      updatedAt: typesMsg.updatedAt != null
          ? DateTime.fromMillisecondsSinceEpoch(typesMsg.updatedAt!)
          : null,
      metadata: typesMsg.metadata,
    );
  }

  // void _scrollToMessage(String _messageId) {
  //   final key = _messageKeys[_messageId];
  //   if (key?.currentContext != null) {
  //     Scrollable.ensureVisible(
  //       key!.currentContext!,
  //       duration: Duration(milliseconds: 500),
  //       curve: Curves.easeInOut,
  //       alignment: 0.5,
  //     );
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    final chatProvider = context.read<ChatProvider>();
    final selectedTeam = context.watch<TeamProvider>().selectedTeam;
    final meetup = _latestMeetup ?? widget.meetup;

    // 공지사항 작성자 찾기
    UserModel? announcementAuthor;
    if (meetup.announcementAuthorId != null) {
      try {
        announcementAuthor = _participantsInfos.firstWhere(
          (u) => u.uid == meetup.announcementAuthorId,
        );
      } catch (_) {
        // 참여자 목록에 없는 경우 (드문 경우)
      }
    }

    final isDark = context.isDarkMode;
    final teamColor = selectedTeam?.color ?? BUTTON;
    final readableTeam = context.readableColor(teamColor);
    final chatBg = isDark ? context.bgColor : const Color(0xFFF6F8FB);
    final memberCount = meetup.participants.length;

    return Scaffold(
      backgroundColor: chatBg,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: Container(
          decoration: BoxDecoration(
            color: context.cardColor,
            border: Border(bottom: BorderSide(color: context.borderColor)),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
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
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                widget.meetupTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.3,
                                  color: context.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? WHITE.withValues(alpha: 0.12)
                                    : const Color(0xFFEAEFF5),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '$memberCount명',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: readableTeam,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (meetup.gameDate.isNotEmpty ||
                            meetup.stadium.isNotEmpty)
                          Text(
                            [
                              if (meetup.gameDate.isNotEmpty) meetup.gameDate,
                              if (meetup.gameTime.isNotEmpty) meetup.gameTime,
                              if (meetup.stadium.isNotEmpty) meetup.stadium,
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: context.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          settings: const RouteSettings(name: '채팅_검색'),
                          builder: (context) => ChatSearchPage(
                            messages: [..._serverMessages, ..._pendingMessages],
                            participants: _participantsInfos,
                          ),
                        ),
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
                        CupertinoIcons.search,
                        size: 17,
                        color: context.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          settings: const RouteSettings(name: '채팅_정보'),
                          builder: (context) =>
                              ChatInfoPage(meetup: widget.meetup),
                        ),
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
                        Icons.menu_rounded,
                        size: 19,
                        color: context.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),

      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: Column(
          children: [
            _buildAnnouncementBar(meetup, announcementAuthor),
            Expanded(
              child: Chat(
                key: ValueKey(
                  _serverMessages.length.toString() +
                      _serverMessages.map((m) => m.id).join() +
                      _serverMessages.map((m) => m.metadata.toString()).join(),
                ),
                currentUserId: _user.id,
                chatController: _chatController,
                resolveUser: (id) => chatProvider.resolveUser(id),
                onMessageSend: _handleSendPressed,
                onAttachmentTap: _showAttachmentMenu,
                onMessageLongPress:
                    (context, message, {required index, required details}) =>
                        _onMessageLongPress(message),
                decoration: BoxDecoration(color: chatBg),
                theme: ChatTheme.light().copyWith(
                  colors: ChatColors.light().copyWith(
                    primary: teamColor,
                    surface: chatBg,
                  ),
                ),
                builders: Builders(
                  chatMessageBuilder:
                      (
                        context,
                        message,
                        index,
                        animation,
                        child, {
                        isRemoved,
                        required isSentByMe,
                        groupStatus,
                      }) {
                        if (!_messageKeys.containsKey(message.id)) {
                          _messageKeys[message.id] = GlobalKey();
                        }

                        final messageKey = _messageKeys[message.id];

                        final bool isSystem =
                            message.metadata?['isSystem'] == true;

                        if (isSystem) {
                          return Center(
                            child: Container(
                              margin: EdgeInsets.symmetric(vertical: 10),
                              padding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.grey[200],
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                (message as TextMessage).text,
                                style: TextStyle(fontSize: 12, color: BLACK),
                              ),
                            ),
                          );
                        }
                        bool showDateDivider = false;
                        final messages = _chatController.messages;
                        if (index == 0) {
                          showDateDivider = true;
                        } else if (index < messages.length) {
                          final previousMessage = messages[index - 1];
                          if (!_isSameDay(
                            message.createdAt ?? DateTime.now(),
                            previousMessage.createdAt ?? DateTime.now(),
                          )) {
                            showDateDivider = true;
                          }
                        }

                        final bool isImageMsg = message is ImageMessage;
                        return FadeTransition(
                          key: messageKey,
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.08),
                              end: Offset.zero,
                            ).animate(
                              CurvedAnimation(
                                parent: animation,
                                curve: Curves.easeOutCubic,
                              ),
                            ),
                            child: Dismissible(
                              key: ValueKey('dismissible_${message.id}'),
                              direction: DismissDirection.horizontal,
                              confirmDismiss: (direction) async {
                                setState(() {
                                  _replyMessage = message;
                                });
                                return false;
                              },
                              background: Container(
                                alignment: Alignment.centerLeft,
                                padding: const EdgeInsets.only(left: 20),
                                child: Icon(
                                  Icons.reply_rounded,
                                  color: context.textSecondary,
                                ),
                              ),
                              child: Column(
                                children: [
                                  if (showDateDivider)
                                    _buildDateDivider(
                                      message.createdAt ?? DateTime.now(),
                                    ),
                                  ChatMessage(
                                    message: message,
                                    index: index,
                                    animation: animation,
                                    isRemoved: isRemoved,
                                    groupStatus: groupStatus,
                                    verticalPadding: 10,
                                    verticalGroupedPadding: 6,
                                    leadingWidget: isSentByMe
                                        ? _buildTimeWidget(message.createdAt)
                                        : null,
                                    trailingWidget: !isSentByMe
                                        ? _buildTimeWidget(message.createdAt)
                                        : null,
                                    headerWidget:
                                        (!isSentByMe &&
                                            (groupStatus?.isFirst != false))
                                        ? Padding(
                                            padding: const EdgeInsets.only(
                                              left: 12,
                                              bottom: 4,
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Avatar(
                                                  userId: message.authorId,
                                                  size: 32,
                                                ),
                                                const SizedBox(width: 8),
                                                Username(
                                                  userId: message.authorId,
                                                  style: TextStyle(
                                                    color:
                                                        context.textSecondary,
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          )
                                        : null,
                                    topWidget: _buildReplySource(
                                      message,
                                      isSentByMe,
                                    ),
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        left: isSentByMe ? 5.0 : 44.0,
                                        right: isSentByMe ? 12.0 : 5.0,
                                      ),
                                      child: isImageMsg
                                          ? child
                                          : Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 8,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: isSentByMe
                                                    ? teamColor
                                                    : context.cardColor,
                                                border: isSentByMe
                                                    ? null
                                                    : Border.all(
                                                        color:
                                                            context.borderColor,
                                                      ),
                                                borderRadius: BorderRadius.only(
                                                  topLeft:
                                                      const Radius.circular(15),
                                                  topRight:
                                                      const Radius.circular(15),
                                                  bottomLeft: Radius.circular(
                                                    isSentByMe ? 15 : 4,
                                                  ),
                                                  bottomRight: Radius.circular(
                                                    isSentByMe ? 4 : 15,
                                                  ),
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: const Color(
                                                      0xFF0F172A,
                                                    ).withValues(alpha: 0.05),
                                                    blurRadius: 10,
                                                    offset: const Offset(0, 3),
                                                  ),
                                                ],
                                              ),
                                              child: child,
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                  textMessageBuilder:
                      (
                        context,
                        message,
                        index, {
                        required isSentByMe,
                        groupStatus,
                      }) {
                        // 텍스트 메시지이지만 metadata에 투표 정보가 있으면 투표 위젯 렌더링
                        if (message.metadata?['question'] != null) {
                          final metadata = message.metadata!;
                          return _buildPollPreview(
                            messageId: message.id,
                            question: metadata['question'] as String,
                            options: List<String>.from(
                              metadata['options'] ?? [],
                            ),
                            votes: Map<String, dynamic>.from(
                              metadata['votes'] ?? {},
                            ),
                            deadLine: metadata['deadLine'] as Timestamp?,
                            authorId: (message as dynamic).authorId,
                            createdAt: (message as dynamic).createdAt,
                          );
                        }

                        final String? url = _extractUrl(message.text);
                        final bool isOnlyUrl =
                            url != null && message.text.trim() == url;

                        return Column(
                          crossAxisAlignment: isSentByMe
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          children: [
                            if (!isOnlyUrl)
                              SimpleTextMessage(
                                message: message,
                                index: index,
                                showTime: false,
                                padding: EdgeInsets.zero,
                                sentBackgroundColor: Colors.transparent,
                                receivedBackgroundColor: Colors.transparent,
                                sentTextStyle: const TextStyle(
                                  color: WHITE,
                                  fontSize: 13.5,
                                  height: 1.42,
                                  fontWeight: FontWeight.w500,
                                ),
                                receivedTextStyle: TextStyle(
                                  color: context.textPrimary,
                                  fontSize: 13.5,
                                  height: 1.42,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            if (url != null)
                              if (url.isNotEmpty)
                                CustomLinkPreview(
                                  text: url,
                                  meetupId: widget.meetupId,
                                  messageId: message.id,
                                  metadata: message.metadata,
                                ),
                          ],
                        );
                      },
                  imageMessageBuilder:
                      (
                        context,
                        message,
                        index, {
                        required isSentByMe,
                        groupStatus,
                      }) {
                        final bool isLocal =
                            message.metadata?['isLocal'] == true;
                        final rawBundle = message.metadata?['imageUrls'];
                        final List<String> urls = rawBundle is List && rawBundle.isNotEmpty
                            ? rawBundle.map((e) => e.toString()).toList()
                            : [message.source];
                        return _buildImageOrBundleMessage(
                          urls: urls,
                          isLocal: isLocal,
                          isSentByMe: isSentByMe,
                          accentColor: teamColor,
                        );
                      },
                  composerBuilder: (context) => _buildCustomComposer(
                    accentColor: selectedTeam?.color ?? ORANGE_PRIMARY_500,
                  ),
                  emptyChatListBuilder: (context) => EmptyChatList(
                    text: '아직 메시지가 없습니다',
                    textStyle: TextStyle(
                      color: context.textMuted,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomComposer({required Color accentColor}) {
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final bottomPad = keyboardOpen
        ? 8.0
        : (bottomInset > 0 ? (bottomInset * 0.72).clamp(20.0, 28.0) : 10.0);
    final topWidget = _editingMessage != null
        ? _buildEditPreview()
        : (_replyMessage != null ? _buildReplyPreview() : null);

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Material(
        color: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isPreparingMedia)
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: context.cardColor,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: context.borderColor),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.8,
                            color: accentColor,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          _preparingMediaLabel,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: context.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (topWidget != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                child: LiquidGlassSurface(
                  borderRadius: 18,
                  child: topWidget,
                ),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(14, 4, 14, bottomPad),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2, right: 8),
                    child: LiquidGlassCircleButton(
                      size: 42,
                      onTap: _showAttachmentMenu,
                      child: const Icon(
                        Icons.add_rounded,
                        color: Color(0xFF1E293B),
                        size: 22,
                      ),
                    ),
                  ),
                  Expanded(
                    child: LiquidGlassSurface(
                      borderRadius: 26,
                      padding: const EdgeInsets.fromLTRB(15, 4, 5, 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _textController,
                              cursorColor: accentColor,
                              minLines: 1,
                              maxLines: 4,
                              keyboardType: TextInputType.multiline,
                              textInputAction: TextInputAction.newline,
                              textCapitalization: TextCapitalization.sentences,
                              style: const TextStyle(
                                fontSize: 14,
                                color: BLACK,
                                height: 1.4,
                              ),
                              decoration: const InputDecoration(
                                hintText: '메시지를 입력하세요',
                                hintStyle: TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 13.5,
                                ),
                                isDense: true,
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          ValueListenableBuilder<TextEditingValue>(
                            valueListenable: _textController,
                            builder: (context, value, _) {
                              final canSend = value.text.trim().isNotEmpty;
                              return GestureDetector(
                                onTap: canSend
                                    ? () {
                                        final text =
                                            _textController.text.trim();
                                        if (text.isEmpty) return;
                                        _handleSendPressed(text);
                                        _textController.clear();
                                      }
                                    : null,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  width: 34,
                                  height: 34,
                                  margin: const EdgeInsets.only(bottom: 1),
                                  decoration: BoxDecoration(
                                    color: canSend
                                        ? accentColor
                                        : WHITE.withValues(alpha: 0.35),
                                    border: canSend
                                        ? null
                                        : Border.all(
                                            color: WHITE.withValues(
                                              alpha: 0.72,
                                            ),
                                          ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.arrow_upward_rounded,
                                    color: canSend
                                        ? WHITE
                                        : const Color(0xFF64748B),
                                    size: 18,
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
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
  }

  Widget _buildImageOrBundleMessage({
    required List<String> urls,
    required bool isLocal,
    required bool isSentByMe,
    required Color accentColor,
  }) {
    final borderDecor = BoxDecoration(
      color: context.cardColor,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: context.borderColor),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.06),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ],
    );

    if (urls.length == 1) {
      return Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 214,
            decoration: borderDecor,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(17),
              child: _buildChatImageCell(
                url: urls.first,
                urls: urls,
                index: 0,
                isLocal: isLocal,
                accentColor: accentColor,
              ),
            ),
          ),
          if (isLocal)
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  color: BLACK.withValues(alpha: 0.36),
                  borderRadius: BorderRadius.circular(18),
                ),
                alignment: Alignment.center,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: BLACK.withValues(alpha: 0.56),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.8,
                          color: WHITE,
                        ),
                      ),
                      SizedBox(width: 6),
                      Text(
                        '전송 중',
                        style: TextStyle(
                          color: WHITE,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    }

    const double bundleW = 228;
    const double gap = 2.5;
    final extraCount = urls.length > 4 ? urls.length - 4 : 0;

    Widget gridContent;
    if (urls.length == 2) {
      gridContent = SizedBox(
        width: bundleW,
        height: 140,
        child: Row(
          children: [
            Expanded(
              child: _buildChatImageCell(
                url: urls[0],
                urls: urls,
                index: 0,
                isLocal: isLocal,
                accentColor: accentColor,
                height: 140,
              ),
            ),
            const SizedBox(width: gap),
            Expanded(
              child: _buildChatImageCell(
                url: urls[1],
                urls: urls,
                index: 1,
                isLocal: isLocal,
                accentColor: accentColor,
                height: 140,
              ),
            ),
          ],
        ),
      );
    } else if (urls.length == 3) {
      gridContent = SizedBox(
        width: bundleW,
        height: 186,
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: _buildChatImageCell(
                url: urls[0],
                urls: urls,
                index: 0,
                isLocal: isLocal,
                accentColor: accentColor,
                height: 186,
              ),
            ),
            const SizedBox(width: gap),
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  Expanded(
                    child: _buildChatImageCell(
                      url: urls[1],
                      urls: urls,
                      index: 1,
                      isLocal: isLocal,
                      accentColor: accentColor,
                      height: 92,
                    ),
                  ),
                  const SizedBox(height: gap),
                  Expanded(
                    child: _buildChatImageCell(
                      url: urls[2],
                      urls: urls,
                      index: 2,
                      isLocal: isLocal,
                      accentColor: accentColor,
                      height: 92,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    } else {
      gridContent = SizedBox(
        width: bundleW,
        height: 198,
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: _buildChatImageCell(
                      url: urls[0],
                      urls: urls,
                      index: 0,
                      isLocal: isLocal,
                      accentColor: accentColor,
                      height: 98,
                    ),
                  ),
                  const SizedBox(width: gap),
                  Expanded(
                    child: _buildChatImageCell(
                      url: urls[1],
                      urls: urls,
                      index: 1,
                      isLocal: isLocal,
                      accentColor: accentColor,
                      height: 98,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: gap),
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: _buildChatImageCell(
                      url: urls[2],
                      urls: urls,
                      index: 2,
                      isLocal: isLocal,
                      accentColor: accentColor,
                      height: 98,
                    ),
                  ),
                  const SizedBox(width: gap),
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _buildChatImageCell(
                          url: urls[3],
                          urls: urls,
                          index: 3,
                          isLocal: isLocal,
                          accentColor: accentColor,
                          height: 98,
                        ),
                        if (extraCount > 0)
                          IgnorePointer(
                            child: Container(
                              color: const Color(
                                0xFF0F172A,
                              ).withValues(alpha: 0.56),
                              alignment: Alignment.center,
                              child: Text(
                                '+$extraCount',
                                style: const TextStyle(
                                  color: WHITE,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: isSentByMe
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              decoration: borderDecor,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(17),
                child: gridContent,
              ),
            ),
            if (isLocal)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    color: BLACK.withValues(alpha: 0.30),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Center(
                    child: CircularProgressIndicator(color: WHITE),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 3),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: context.isDarkMode
                ? WHITE.withValues(alpha: 0.12)
                : const Color(0xFFE9EEF5),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '사진 ${urls.length}장',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: context.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChatImageCell({
    required String url,
    required List<String> urls,
    required int index,
    required bool isLocal,
    required Color accentColor,
    double? height,
  }) {
    return GestureDetector(
      onTap: isLocal
          ? null
          : () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  settings: const RouteSettings(name: '이미지_뷰어'),
                  builder: (_) => FullscreenImageViewer(
                    imageUrls: urls,
                    initialIndex: index,
                  ),
                ),
              );
            },
      child: isLocal
          ? Image.file(
              File(url),
              height: height,
              width: double.infinity,
              fit: BoxFit.cover,
              cacheWidth: 420,
            )
          : Image.network(
              url,
              height: height,
              width: double.infinity,
              fit: BoxFit.cover,
              cacheWidth: 420,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Container(
                  height: height ?? 160,
                  color: context.surfaceAltColor,
                  child: Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: accentColor,
                    ),
                  ),
                );
              },
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  height: height ?? 160,
                  color: context.surfaceAltColor,
                  child: const Center(
                    child: Icon(
                      Icons.image_not_supported_outlined,
                      color: GRAYSCALE_LABEL_400,
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildDateDivider(DateTime date) {
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: context.isDarkMode
              ? WHITE.withValues(alpha: 0.10)
              : const Color(0xFFE9EEF5),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          DateFormat('yyyy년 MM월 dd일 (E)', 'ko').format(date),
          style: TextStyle(
            color: context.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
        date1.month == date2.month &&
        date1.day == date2.day;
  }

  void _onMessageLongPress(Message message) {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        actions: [
          if (message is TextMessage)
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.pop(context);
                context.read<MeetupProvider>().updateAnnouncement(
                  widget.meetupId,
                  {
                    'text': message.text,
                    'id': message.id,
                    'authorId': message.authorId,
                  },
                );
              },
              child: Text('공지 등록', style: TextStyle(color: BLACK)),
            ),

          if (message.authorId == _user.id) ...[
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.pop(context);
                final coreMessage = _chatController.messages.firstWhere(
                  (m) => m.id == message.id,
                );
                if (coreMessage is TextMessage) {
                  setState(() {
                    _editingMessage = coreMessage;
                    _textController.text = coreMessage.text;
                  });
                }
              },
              child: const Text('수정', style: TextStyle(color: BLACK)),
            ),
            CupertinoActionSheetAction(
              isDestructiveAction: true,
              onPressed: () {
                Navigator.pop(context);
                _showDeleteConfirmDialog(message.id);
              },
              child: const Text('삭제'),
            ),
          ] else if (widget.meetup.userId == _user.id) ...[
            CupertinoActionSheetAction(
              isDestructiveAction: true,
              onPressed: () {
                Navigator.pop(context);
                _showDeleteConfirmDialog(message.id);
              },
              child: const Text('삭제 (방장 권한)'),
            ),
          ],
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('취소', style: TextStyle(color: BLACK)),
        ),
      ),
    );
  }

  Future<void> _showDeleteConfirmDialog(String messageId) async {
    final confirmed = await showIluDeleteConfirmDialog(
      context,
      title: '메시지를 삭제할까요?',
      message: '삭제한 메시지는 복구할 수 없어요.',
    );
    if (!confirmed || !mounted) return;
    context.read<ChatProvider>().deleteMessage(
      widget.meetupId,
      messageId,
    );
  }

  Widget _buildEditPreview() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: WHITE,
        border: Border(top: BorderSide(color: GRAYSCALE_LABEL_300, width: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.edit, size: 20, color: ORANGE_PRIMARY_500),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              '메시지 수정 중...',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: ORANGE_PRIMARY_500,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 20, color: GRAYSCALE_LABEL_500),
            onPressed: () {
              setState(() {
                _editingMessage = null;
                _textController.clear();
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTimeWidget(DateTime? time) {
    if (time == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Text(
        DateFormat('HH:mm').format(time),
        style: TextStyle(
          color: context.textMuted,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildReplyPreview() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: WHITE,
        border: Border(top: BorderSide(color: GRAYSCALE_LABEL_300, width: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.reply, size: 20, color: GRAYSCALE_LABEL_500),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '답장 보내는 중...',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: ORANGE_PRIMARY_500,
                  ),
                ),
                Text(
                  _replyMessage is TextMessage
                      ? (_replyMessage as TextMessage).text
                      : '이미지 메시지',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: GRAYSCALE_LABEL_500,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 20, color: GRAYSCALE_LABEL_500),
            onPressed: () => setState(() => _replyMessage = null),
          ),
        ],
      ),
    );
  }

  Widget? _buildReplySource(Message message, bool isSentByMe) {
    final replyToId = message.metadata?['replyToId'];
    if (replyToId == null) return null;

    final replyText = message.metadata?['replyText'] ?? '';
    final replyAuthorId = message.metadata?['replyAuthorId'];

    return GestureDetector(
      onTap: () {
        _chatController.scrollToMessage(replyToId);
      },
      child: Padding(
        padding: const EdgeInsets.only(top: 10, left: 5, bottom: 6),
        child: Column(
          crossAxisAlignment: isSentByMe
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isSentByMe)
                  Text('회원', style: TextStyle(color: WHITE, fontSize: 10))
                else if (replyAuthorId != null)
                  Username(
                    userId: replyAuthorId,
                    style: TextStyle(color: WHITE, fontSize: 10),
                  ),
                Text('님이 보낸 답장', style: TextStyle(color: WHITE, fontSize: 10)),
              ],
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(isSentByMe ? 16 : 4),
                border: isSentByMe
                    ? null
                    : const Border(
                        left: BorderSide(color: GRAYSCALE_LABEL_300, width: 3),
                      ),
              ),
              child: Text(
                replyText,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: BLACK, fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnnouncementBar(MeetupModel? meetup, UserModel? user) {
    final String? profileImageUrl = user?.profileImage;
    final bool hasProfileImage =
        profileImageUrl != null && profileImageUrl.isNotEmpty;

    if (meetup?.noticeMessageId == null) return const SizedBox.shrink();

    // 공지 메시지 찾기
    Message? noticeMessage;
    // 1. 서버 메시지에서 찾기
    try {
      noticeMessage = _serverMessages.firstWhere(
        (m) => m.id == meetup!.noticeMessageId,
      );
    } catch (_) {}

    // 2. 없으면 pending에서 찾기
    if (noticeMessage == null) {
      try {
        noticeMessage = _pendingMessages.firstWhere(
          (m) => m.id == meetup!.noticeMessageId,
        );
      } catch (_) {}
    }

    if (noticeMessage == null) return const SizedBox.shrink();

    // 메시지 내용 추출
    String content = '';
    bool isPoll = false;

    // 투표 메시지인지 확인 (metadata에 question이 있는지)
    if (noticeMessage.metadata?['question'] != null) {
      isPoll = true;
      final questionText = noticeMessage.metadata!['question'];
      content = '[투표] $questionText';
      print('DEBUG: Poll notice - question: $questionText'); // 디버깅용
    } else {
      // 텍스트 메시지 처리 - dynamic으로 접근하여 text 속성 확인
      try {
        if (noticeMessage is types.TextMessage) {
          content = (noticeMessage as types.TextMessage).text;
        } else {
          // types.TextMessage가 아닌 경우, dynamic으로 text 속성에 접근 시도
          final dynamic msg = noticeMessage;
          if (msg.text != null) {
            content = msg.text;
          } else {
            content = '[메시지]';
          }
        }
      } catch (e) {
        print('DEBUG: Failed to extract text - ${noticeMessage.runtimeType}');
        content = '[알 수 없는 메시지]';
      }
    }

    print('DEBUG: Announcement content: $content, isPoll: $isPoll'); // 디버깅용

    return InkWell(
      onTap: () {
        if (isPoll && noticeMessage?.metadata?['question'] != null) {
          // 투표인 경우 PollDetailPage로 이동
          final metadata = noticeMessage!.metadata!;
          Navigator.push(
            context,
            MaterialPageRoute(
              settings: const RouteSettings(name: '투표_상세'),
              builder: (context) => PollDetailPage(
                meetupId: widget.meetupId,
                messageId: noticeMessage!.id,
                question: metadata['question'] as String,
                options: List<String>.from(metadata['options'] ?? []),
                votes: Map<String, dynamic>.from(metadata['votes'] ?? {}),
                deadLine: metadata['deadLine'] as Timestamp?,
                authorId: (noticeMessage as dynamic).authorId,
                createdAt: (noticeMessage as dynamic).createdAt,
              ),
            ),
          );
          // } else {
          //   // 일반 메시지인 경우 해당 메시지로 스크롤
          //   _chatController.scrollToMessage(noticeMessage!.id);

          // 또는 상세 내용을 바텀시트로 보여줌 (스크롤 실패 대비 또는 가독성용)
          showModalBottomSheet(
            backgroundColor: BACKGROUND_COLOR,
            showDragHandle: true,
            context: context,
            builder: (BuildContext context) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.only(bottom: 30),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ListTile(
                      leading: CircleAvatar(
                        backgroundImage: hasProfileImage
                            ? NetworkImage(profileImageUrl)
                            : null,
                        child: !hasProfileImage
                            ? const Icon(Icons.person, color: Colors.white)
                            : null,
                        backgroundColor: hasProfileImage
                            ? Colors.transparent
                            : GRAYSCALE_LABEL_300,
                      ),
                      title: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.userNickName ?? '알수없음',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (widget.meetup.announcementCreatedAt != null)
                            Text(
                              DateFormat('yyyy년 MM월 dd일 (E)', 'ko').format(
                                DateTime.parse(
                                  widget.meetup.announcementCreatedAt
                                      .toString(),
                                ),
                              ),
                              style: const TextStyle(
                                fontSize: 13,
                                color: GRAYSCALE_LABEL_700,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                        ],
                      ),
                      trailing: TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                          _chatController.scrollToMessage(noticeMessage!.id);
                        },
                        child: const Text('메시지 보기'),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        content,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        }
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: WHITE.withOpacity(0.95),
          border: Border(
            bottom: BorderSide(color: GRAYSCALE_LABEL_300, width: 0.5),
          ),
        ),
        child: Row(
          children: [
            Icon(
              isPoll ? Icons.how_to_vote : Icons.campaign,
              color: ORANGE_PRIMARY_500,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                content,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: BLACK,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),

            IconButton(
              padding: EdgeInsets.zero,
              constraints: BoxConstraints(),
              onPressed: () => context.read<MeetupProvider>().clearAnnouncement(
                widget.meetupId,
              ),
              icon: Icon(Icons.close, size: 18, color: GRAYSCALE_LABEL_500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPollPreview({
    required String messageId,
    required String question,
    required List<String> options,
    required Map<String, dynamic> votes,
    required Timestamp? deadLine,
    required String authorId,
    required DateTime? createdAt,
  }) {
    final now = DateTime.now();
    final endTime = deadLine?.toDate() ?? now;
    final isExpired = now.isAfter(endTime);
    final remainingTime = endTime.difference(now);

    int totalVotes = 0;
    votes.forEach((key, value) {
      totalVotes += (value as List).length;
    });

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            settings: const RouteSettings(name: '투표_상세'),
            builder: (context) => PollDetailPage(
              meetupId: widget.meetupId,
              messageId: messageId,
              question: question,
              options: options,
              votes: votes,
              deadLine: deadLine,
              authorId: authorId,
              createdAt: createdAt,
            ),
          ),
        );
      },
      child: Container(
        width: 250,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: WHITE,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.how_to_vote, color: BLACK, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    question,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: BLACK,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // 옵션 리스트 표시 (상위 3개만 표시하거나 전체 표시)
            ...options.map((option) {
              final voters = votes[option] ?? [];
              final percent = totalVotes > 0
                  ? (voters.length / totalVotes).toDouble()
                  : 0.0;
              final isMyVote = voters.contains(_user.id);
              final selectedTeam = context.read<TeamProvider>().selectedTeam;
              final teamColor = selectedTeam?.color ?? ORANGE_PRIMARY_500;

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          option,
                          style: TextStyle(
                            fontSize: 13,
                            color: isMyVote ? teamColor : BLACK,
                            fontWeight: isMyVote
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        Text(
                          '${voters.length}명',
                          style: const TextStyle(
                            fontSize: 11,
                            color: GRAYSCALE_LABEL_500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: percent,
                        minHeight: 6,
                        backgroundColor: GRAYSCALE_LABEL_50,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isMyVote ? teamColor : GRAYSCALE_LABEL_300,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            const Divider(height: 20),
            Text(
              '총 $totalVotes명 참여',
              style: const TextStyle(fontSize: 13, color: GRAYSCALE_LABEL_500),
            ),
            SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  isExpired ? Icons.lock : Icons.timer,
                  size: 14,
                  color: isExpired ? GRAYSCALE_LABEL_400 : ORANGE_PRIMARY_500,
                ),
                SizedBox(width: 4),
                Text(
                  isExpired ? '마감됨' : _formatRemaining(remainingTime),
                  style: TextStyle(
                    fontSize: 12,
                    color: isExpired ? GRAYSCALE_LABEL_400 : ORANGE_PRIMARY_500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatRemaining(Duration duration) {
    if (duration.inHours > 0) {
      return '${duration.inHours}시간 남음';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes}분 남음';
    } else {
      return '곧 마감';
    }
  }

  String? _extractUrl(String text) {
    final urlPattern = RegExp(r'(https?://[^\s,]+)', caseSensitive: false);
    final match = urlPattern.firstMatch(text);
    return match?.group(0);
  }
}
