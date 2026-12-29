import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/feature_announcement_model.dart';
import 'package:lockerroom/page/notice/feature_announcement_admin_page.dart';
import 'package:lockerroom/page/notice/notice_page.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/widgets/feature_announcement_dialog.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';
import 'package:provider/provider.dart';

class _UnifiedNoticeItem {
  final bool isFeature;
  final String title;
  final DateTime? createdAt;
  final String badgeLabel;
  final List<String> tags;
  final FeatureAnnouncementModel? announcement;
  final QueryDocumentSnapshot<Map<String, dynamic>>? noticeDoc;

  const _UnifiedNoticeItem({
    required this.isFeature,
    required this.title,
    required this.createdAt,
    required this.badgeLabel,
    this.tags = const [],
    this.announcement,
    this.noticeDoc,
  });
}

class NoticeListPage extends StatefulWidget {
  const NoticeListPage({super.key});

  @override
  State<NoticeListPage> createState() => _NoticeListPageState();
}

class _NoticeListPageState extends State<NoticeListPage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // 'all' | 'feature' | 'notice'
  String _filter = 'all';

  String _formatDateTime(DateTime? datetime) {
    if (datetime == null) return '날짜 없음';
    return DateFormat('yyyy-MM-dd').format(datetime);
  }

  bool _isAdmin() {
    final user = _auth.currentUser;
    if (user == null) return false;
    const adminEmails = ['kdw0032@gmail.com'];
    return adminEmails.contains(user.email);
  }

  Widget _buildIluTitle(String text, Color color) {
    if (!text.contains('ilu')) {
      return Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 15,
          height: 1.38,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
          color: color,
        ),
      );
    }
    final parts = text.split('ilu');
    final spans = <InlineSpan>[];
    for (var i = 0; i < parts.length; i++) {
      if (parts[i].isNotEmpty) {
        spans.add(TextSpan(text: parts[i]));
      }
      if (i < parts.length - 1) {
        spans.add(
          const TextSpan(
            text: 'ilu',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
            ),
          ),
        );
      }
    }
    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontSize: 15,
          height: 1.38,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
          color: color,
        ),
        children: spans,
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }

  Future<void> _openNoticeDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
    final data = doc.data();
    final timestamp = data['createdAt'] as Timestamp?;
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        settings: const RouteSettings(name: '공지사항_상세'),
        builder: (context) => NoticePage(
          initialTitle: data['title'],
          initialContent: data['content'],
          noticeId: doc.id,
          isAdmin: _isAdmin(),
          createdAt: timestamp?.toDate(),
        ),
      ),
    );

    if (result == null || !mounted) return;
    if (result['delete'] == true) {
      try {
        await _firestore.collection('notices').doc(doc.id).delete();
        if (mounted) {
          LiquidGlassToast.show(
            context,
            '공지사항이 삭제되었습니다.',
            type: LiquidGlassToastType.success,
            duration: const Duration(seconds: 3),
          );
        }
      } catch (_) {
        if (mounted) {
          LiquidGlassToast.show(
            context,
            '공지사항 삭제에 실패했습니다.',
            type: LiquidGlassToastType.error,
            duration: const Duration(seconds: 3),
          );
        }
      }
    } else {
      try {
        await _firestore.collection('notices').doc(doc.id).update({
          'title': result['title'],
          'content': result['content'],
          'updatedAt': FieldValue.serverTimestamp(),
        });
        if (mounted) {
          LiquidGlassToast.show(
            context,
            '공지사항이 수정되었습니다.',
            type: LiquidGlassToastType.success,
            duration: const Duration(seconds: 3),
          );
        }
      } catch (_) {
        if (mounted) {
          LiquidGlassToast.show(
            context,
            '공지사항 수정에 실패했습니다.',
            type: LiquidGlassToastType.error,
            duration: const Duration(seconds: 3),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0B1220) : const Color(0xFFF9FAFC);
    final cardBg = isDark ? const Color(0xFF151D2E) : Colors.white;
    final border = isDark ? const Color(0xFF24324F) : const Color(0xFFE8ECF2);
    final ink = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF14161A);
    final sub = isDark ? const Color(0xFFA3B1C6) : const Color(0xFF5B6472);
    final muted = isDark ? const Color(0xFF7C8BA3) : const Color(0xFF8A93A2);
    final chipBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF3F5F9);
    final teamColor =
        context.watch<TeamProvider>().selectedTeam?.color ??
        const Color(0xFF131230);
    final accent =
        (isDark && teamColor.computeLuminance() < 0.22) ? Colors.white : teamColor;
    final accentTint = accent.withValues(alpha: isDark ? 0.14 : 0.08);
    final coral = isDark ? const Color(0xFFFB7185) : const Color(0xFFE11D48);
    final coralSoft =
        isDark ? const Color(0xFFE11D48).withValues(alpha: 0.18) : const Color(0xFFFFF1F2);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: bg,
        title: Text(
          '공지사항',
          style: TextStyle(
            color: ink,
            fontSize: 18,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.3,
          ),
        ),
        centerTitle: true,
        foregroundColor: ink,
        actions: [
          if (_isAdmin()) ...[
            IconButton(
              tooltip: '신규 기능 안내 관리',
              icon: const Icon(Icons.campaign_outlined),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    settings: const RouteSettings(name: '기능공지_관리'),
                    builder: (_) => const FeatureAnnouncementAdminPage(),
                  ),
                );
              },
            ),
            IconButton(
              tooltip: '일반 공지 작성',
              icon: const Icon(Icons.add),
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(settings: const RouteSettings(name: '공지사항_상세'), builder: (context) => const NoticePage()),
                );
                if (result != null) {
                  await _firestore.collection('notices').add({
                    'title': result['title'],
                    'content': result['content'],
                    'createdAt': FieldValue.serverTimestamp(),
                  });
                }
              },
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          // 상단 필터 칩
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: [
                for (final entry in const [
                  ('all', '전체'),
                  ('feature', '새 기능'),
                  ('notice', '공지 · 업데이트'),
                ]) ...[
                  GestureDetector(
                    onTap: () => setState(() => _filter = entry.$1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      margin: const EdgeInsets.only(right: 7),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: _filter == entry.$1 ? ink : cardBg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: _filter == entry.$1 ? ink : border,
                        ),
                      ),
                      child: Text(
                        entry.$2,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: _filter == entry.$1 ? bg : sub,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // 통합 공지 리스트 (feature_announcements + notices)
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _firestore
                  .collection('notices')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, noticeSnap) {
                return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _firestore
                      .collection('feature_announcements')
                      .snapshots(),
                  builder: (context, featureSnap) {
                    if (noticeSnap.hasError && featureSnap.hasError) {
                      return Center(
                        child: Text(
                          '공지사항을 불러오지 못했어요.',
                          style: TextStyle(color: RED_DANGER_TEXT_50, fontSize: 15),
                        ),
                      );
                    }

                    if (noticeSnap.connectionState == ConnectionState.waiting &&
                        featureSnap.connectionState == ConnectionState.waiting) {
                      return Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: accent,
                        ),
                      );
                    }

                    final unified = <_UnifiedNoticeItem>[];

                    // 1) 신규 기능 안내 (활성 상태만)
                    if (featureSnap.hasData) {
                      for (final doc in featureSnap.data!.docs) {
                        final model = FeatureAnnouncementModel.fromFirestore(doc);
                        if (!model.isActive) continue;
                        final tags = model.features
                            .map((f) => f.tabLabel.trim())
                            .where((t) => t.isNotEmpty)
                            .toList();
                        unified.add(
                          _UnifiedNoticeItem(
                            isFeature: true,
                            title: model.title.trim().isNotEmpty
                                ? model.title.trim()
                                : '새 기능 안내',
                            createdAt: model.createdAt,
                            badgeLabel: model.badge.trim().isNotEmpty
                                ? model.badge.trim().toUpperCase()
                                : 'NEW UPDATE',
                            tags: tags,
                            announcement: model,
                          ),
                        );
                      }
                    }

                    // 2) 일반 공지 / 업데이트
                    if (noticeSnap.hasData) {
                      for (final doc in noticeSnap.data!.docs) {
                        final data = doc.data();
                        final title = (data['title'] ?? '제목 없음').toString();
                        final ts = data['createdAt'] as Timestamp?;
                        final isUpdate =
                            title.contains('업데이트') || title.contains('버전');
                        unified.add(
                          _UnifiedNoticeItem(
                            isFeature: false,
                            title: title,
                            createdAt: ts?.toDate(),
                            badgeLabel: isUpdate ? '업데이트' : '공지',
                            noticeDoc: doc,
                          ),
                        );
                      }
                    }

                    // 최신순 정렬
                    unified.sort((a, b) {
                      final at = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
                      final bt = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
                      return bt.compareTo(at);
                    });

                    final filtered = unified.where((item) {
                      if (_filter == 'feature') return item.isFeature;
                      if (_filter == 'notice') return !item.isFeature;
                      return true;
                    }).toList();

                    if (filtered.isEmpty) {
                      return Center(
                        child: Text(
                          _filter == 'feature'
                              ? '등록된 새 기능 안내가 없어요.'
                              : '작성된 공지사항이 없어요.',
                          style: TextStyle(
                            color: muted,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 28),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        final isUpdate = item.badgeLabel == '업데이트';
                        final badgeBg = item.isFeature
                            ? coralSoft
                            : (isUpdate ? accentTint : chipBg);
                        final badgeFg = item.isFeature
                            ? coral
                            : (isUpdate ? accent : sub);

                        return GestureDetector(
                          onTap: () {
                            if (item.isFeature && item.announcement != null) {
                              FeatureAnnouncementDialog.show(
                                context,
                                announcement: item.announcement!,
                              );
                            } else if (item.noticeDoc != null) {
                              _openNoticeDoc(item.noticeDoc!);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: item.isFeature
                                    ? (isDark
                                          ? Colors.white.withValues(alpha: 0.18)
                                          : const Color(0xFF131230).withValues(
                                              alpha: 0.16,
                                            ))
                                    : border,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8.5,
                                        vertical: 3.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: badgeBg,
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        item.badgeLabel,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 0.4,
                                          color: badgeFg,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      _formatDateTime(item.createdAt),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: muted,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: _buildIluTitle(item.title, ink),
                                    ),
                                    if (!item.isFeature) ...[
                                      const SizedBox(width: 8),
                                      Icon(
                                        Icons.chevron_right_rounded,
                                        size: 20,
                                        color: muted,
                                      ),
                                    ],
                                  ],
                                ),
                                if (item.isFeature) ...[
                                  const SizedBox(height: 11),
                                  Container(
                                    padding: const EdgeInsets.only(top: 10),
                                    decoration: BoxDecoration(
                                      border: Border(
                                        top: BorderSide(color: border),
                                      ),
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        Expanded(
                                          child: Wrap(
                                            spacing: 5,
                                            runSpacing: 5,
                                            children: item.tags
                                                .map(
                                                  (tag) => Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 8,
                                                          vertical: 3.5,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: chipBg,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            8,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      tag,
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: sub,
                                                      ),
                                                    ),
                                                  ),
                                                )
                                                .toList(),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          '카드 보기 →',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w900,
                                            color: accent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
