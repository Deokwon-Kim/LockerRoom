import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/cupertino.dart';
// import 'package:lockerroom/model/comment_model.dart';
import 'package:lockerroom/model/post_model.dart';
import 'package:lockerroom/services/daily_routine_service.dart';
import 'package:lockerroom/model/user_model.dart';

class FeedProvider extends ChangeNotifier {
  final _postCollection = FirebaseFirestore.instance.collection('posts');
  final _commentCollection = FirebaseFirestore.instance.collection('comments');
  // --- 전체 피드 ---
  List<PostModel> _postsStream = [];
  List<PostModel> get postsStream => _postsStream;
  // 필터의 기준이 되는 전체 스냅샷 원본 목록
  List<PostModel> _allPosts = [];
  List<PostModel> _filteredPosts = [];
  List<UserModel> _allUsers = [];
  List<UserModel> _filteredUsers = [];
  String _query = '';

  List<PostModel> get filteredPosts => _filteredPosts;
  List<UserModel> get filteredUsers => _filteredUsers;

  StreamSubscription? _sub;
  StreamSubscription? _savedSub;
  bool isLoading = true;
  final Set<String> _savedPostIds = {};

  Set<String> get savedPostIds => Set.unmodifiable(_savedPostIds);
  bool isSaved(String postId) => _savedPostIds.contains(postId);
  List<PostModel> get savedPosts =>
      _allPosts.where((p) => _savedPostIds.contains(p.id)).toList();
  int get savedPostCount =>
      _allPosts.where((p) => _savedPostIds.contains(p.id)).length;

  // 전체 피드 구독
  void postStream(String userId) {
    _subscribeSavedPosts(userId);
    _sub?.cancel();
    _sub = _postCollection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen(
          (snap) {
            _allPosts = snap.docs.map((doc) => PostModel.fromDoc(doc)).toList();
            _applyFilter();
            isLoading = false;
            notifyListeners();
          },
          onError: (e) {
            print('피드 구독 에러: $e');
            isLoading = false;
            notifyListeners();
          },
        );
  }

  void setQuery(String query) {
    _query = query.toLowerCase();
    _applyFilter();
  }

  Set<String> _blockedUserIds = <String>{};
  Set<String> _blockedByUserIds = <String>{};

  void setBlockedUsers(Set<String> ids) {
    _blockedUserIds = ids;
    _applyFilter();
    _applyRecentPostsFilter();
  }

  void setBlockedByUsers(Set<String> ids) {
    _blockedByUserIds = ids;
    _applyFilter();
    _applyRecentPostsFilter();
  }

  void _applyFilter() {
    if (_query.isEmpty) {
      _filteredPosts = _allPosts
          .where(
            (p) =>
                !_blockedUserIds.contains(p.userId) &&
                !_blockedByUserIds.contains(p.userId),
          )
          .toList();
      _filteredUsers = [];
    } else {
      final normalizedTagQuery = _query.startsWith('#')
          ? _query.substring(1).trim()
          : _query;
      _filteredPosts = _allPosts.where((post) {
        if (_blockedUserIds.contains(post.userId)) return false;
        if (_blockedByUserIds.contains(post.userId)) return false;
        final matchesText = post.text.toLowerCase().contains(_query);
        final matchesTag = normalizedTagQuery.isNotEmpty &&
            post.hashtags.any(
              (tag) => tag.toLowerCase().contains(normalizedTagQuery),
            );
        return matchesText || matchesTag;
      }).toList();

      _filteredUsers = _allUsers.where((user) {
        if (_blockedUserIds.contains(user.uid)) return false;
        if (_blockedByUserIds.contains(user.uid)) return false;
        return user.userNickName.toLowerCase().contains(_query);
      }).toList();
    }
    notifyListeners();
  }

  PostModel? getPostById(String postId) {
    try {
      return _allPosts.firstWhere((p) => p.id == postId);
    } catch (e) {
      return null;
    }
  }

  void updateLocalPost(PostModel updatedPost) {
    int index = _allPosts.indexWhere((p) => p.id == updatedPost.id);
    if (index != -1) {
      _allPosts[index] = updatedPost;
    }

    index = _filteredPosts.indexWhere((p) => p.id == updatedPost.id);
    if (index != -1) {
      _filteredPosts[index] = updatedPost;
    }

    notifyListeners();
  }

  Future<void> loadAllUsers() async {
    final snapshot = await FirebaseFirestore.instance.collection('users').get();
    _allUsers = snapshot.docs.map((doc) => UserModel.fromDoc(doc)).toList();
    notifyListeners();
  }

  // --- 최근 5개 피드 ---
  List<PostModel> _allRecentPosts = [];
  List<PostModel> _posts = [];
  List<PostModel> get posts => _posts;
  StreamSubscription? _subB;

  FeedProvider();

  void listenRecentPosts() {
    _subB?.cancel();
    _subB = _postCollection
        .orderBy('createdAt', descending: true)
        .limit(5)
        .snapshots()
        .listen(
          (snap) {
            _allRecentPosts = snap.docs
                .map((doc) => PostModel.fromDoc(doc))
                .toList();
            _applyRecentPostsFilter();
            isLoading = false;
            notifyListeners();
          },
          onError: (e) {
            isLoading = false;
            notifyListeners();
          },
        );
  }

  // 좋아요한 게시물 구독
  StreamSubscription? _likedPostsSub;
  List<PostModel> _likedPosts = [];
  List<PostModel> get likedPosts => _likedPosts;

  void subscribeLikedPosts() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    DailyRoutineService.instance.markLoungeDone();

    _likedPostsSub?.cancel();
    _likedPostsSub = _postCollection
        .where('likedBy', arrayContains: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen(
          (snap) {
            _likedPosts = snap.docs
                .map((doc) => PostModel.fromDoc(doc))
                .toList();
            notifyListeners();
          },
          onError: (e) {
            print('좋아요 게시물 구독 에러: $e');
          },
        );
  }

  // 좋아요 게시물 구독 취소
  void cancelLikedPostsSubscription() {
    _likedPostsSub?.cancel();
    _likedPostsSub = null;
  }

  void _applyRecentPostsFilter() {
    _posts = _allRecentPosts
        .where(
          (p) =>
              !_blockedUserIds.contains(p.userId) &&
              !_blockedByUserIds.contains(p.userId),
        )
        .toList();
  }

  void cancelSubscription() {
    _sub?.cancel();
    _sub = null;
  }

  void cancelFeedSubscripton() {
    _sub?.cancel();
    _sub = null;
  }

  void cancelRecentPostSubscription() {
    _subB?.cancel();
    _subB = null;
  }

  void cancelAllSubscriptions() {
    _sub?.cancel();
    _subB?.cancel();
    _likedPostsSub?.cancel();
    _sub = null;
    _subB = null;
    _postsStream = [];
    _allPosts = [];
  }

  @override
  void dispose() {
    _sub?.cancel();
    _subB?.cancel();
    _likedPostsSub?.cancel();
    _savedSub?.cancel();
    super.dispose();
  }

  Future<void> toggleLikeAndNotify({
    required String postId,
    required PostModel post,
    required String currentUserId,
    required String postOwnerId,
  }) async {
    // 좋아요 반영
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    DailyRoutineService.instance.markLoungeDone();

    final postRef = _postCollection.doc(post.id);

    bool shouldNotify = false;
    await FirebaseFirestore.instance.runTransaction((tx) async {
      final snap = await tx.get(postRef);
      if (!snap.exists) return;

      final data = snap.data() as Map<String, dynamic>;
      final currentLikes = (data['likesCount'] ?? 0) as int;
      final likedByList = List<String>.from(data['likedBy'] ?? const []);

      final isLiked = likedByList.contains(uid);
      if (isLiked) {
        likedByList.remove(uid);
      } else {
        likedByList.add(uid);
        shouldNotify = true;
      }

      final newLikes = isLiked
          ? (currentLikes > 0 ? currentLikes - 1 : 0)
          : currentLikes + 1;

      tx.update(postRef, {'likedBy': likedByList, 'likesCount': newLikes});
    });
    notifyListeners();

    if (!shouldNotify) return;
    // 알림 대상 결정
    final targetUserId = postOwnerId;

    // 게시글 작성자면 알림없음
    if (targetUserId == currentUserId) return;

    // 알림 내용 미리보기
    final preview = (post.text.length > 40
        ? '${post.text.substring(0, 40)}...'
        : post.text);

    // Firestore에 알림 문서 추가
    await FirebaseFirestore.instance.collection('notifications').add({
      'type': 'feedLike',
      'postId': postId,
      'fromUserId': currentUserId,
      'toUserId': targetUserId,
      'preview': preview,
      'createdAt': FieldValue.serverTimestamp(),
      'isRead': false,
    });
  }

  // 조회수 증가
  Future<void> incrementViewCount(String postId) async {
    try {
      await _postCollection.doc(postId).update({
        'viewCount': FieldValue.increment(1),
      });
    } catch (e) {
      print('조회수 증가 에러: $e');
    }
  }

  // 현재 로그인 한 유저에 게시물만 불러오기
  Stream<List<PostModel>> listenMyPosts() {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return const Stream.empty();
    return _postCollection
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => PostModel.fromDoc(doc)).toList(),
        );
  }

  // Feed작성자의 게시물 불러오기
  Stream<List<PostModel>> listenUserPosts(String userId) {
    return _postCollection
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => PostModel.fromDoc(doc)).toList());
  }

  // 특정 사용자의 게시물 개수를 실시간으로 스트리밍
  Stream<int> listenUserPostCount(String userId) {
    return _postCollection
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) => snapshot.size);
  }

  // 게시글 삭제 시 해당 게시글의 모든 댓글도 함께 삭제
  Future<void> deletePost(PostModel post) async {
    for (final url in post.mediaUrls) {
      try {
        await FirebaseStorage.instance.refFromURL(url).delete();
      } catch (_) {
        // 이미 삭제되었거나 접근 불가한 미디어 파일이 있어도 게시글 삭제 진행
      }
    }
    final firestore = FirebaseFirestore.instance;
    final postRef = _postCollection.doc(post.id);

    // 해당 게시글의 댓글 모두 조회
    final commentsSnap = await _commentCollection
        .where('postId', isEqualTo: post.id)
        .get();

    // Firestore batch로 일괄 삭제 (500개 제한 고려)
    WriteBatch batch = firestore.batch();
    batch.delete(postRef);

    int ops = 1;
    for (final doc in commentsSnap.docs) {
      batch.delete(doc.reference);
      ops++;
      if (ops >= 450) {
        // 여유를 두고 커밋
        await batch.commit();
        batch = firestore.batch();
        ops = 0;
      }
    }

    await batch.commit();
  }

  Future<void> reportPostAndNotify({
    required PostModel post,
    required String reporterUserId,
    required String reporterUserName,
    required String reason,
  }) async {
    await FirebaseFirestore.instance.collection('feed_reports').add({
      'type': 'feed_post',
      'postId': post.id,
      'reportedUserId': post.userId,
      'reportedUserName': post.userName,
      'reporterUserId': reporterUserId,
      'reporterUserName': reporterUserName,
      'postText': post.text,
      'reason': reason,
      'createdAt': FieldValue.serverTimestamp(),
      'status': 'pending', // pending, reviewed, closed
    });

    // 알림 대상 결정
    final targetUserId = 'Wxi2XKOWJYQeCSD9eY9wunyew1U2';

    // 알림 내용 미리보기
    final preview = reason.length > 40 ? '${reason.substring(0, 40)}...' : null;

    // Firestore에 알림문서 추가
    await FirebaseFirestore.instance.collection('notifications').add({
      'type': 'report',
      'postId': post.id,
      'reportedUserId': post.userId,
      'reportedUserName': post.userName,
      'reporterUserId': reporterUserId,
      'reporterUserName': reporterUserName,
      'toUserId': targetUserId,
      'postText': post.text,
      'reason': reason,
      'preview': preview,
      'createdAt': FieldValue.serverTimestamp(),
      'status': 'pending',
    });
  }

  // 피드 신고 기능
  Future<void> reportPost({
    required PostModel post,
    required String reporterUserId,
    required String reporterUserName,
    required String reason,
  }) async {
    try {
      await FirebaseFirestore.instance.collection('feed_reports').add({
        'type': 'feed_post',
        'postId': post.id,
        'reportedUserId': post.userId,
        'reportedUserName': post.userName,
        'reporterUserId': reporterUserId,
        'reporterUserName': reporterUserName,
        'postText': post.text,
        'reason': reason,
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'pending', // pending, reviewed, closed
      });
    } catch (e) {
      rethrow;
    }
  }

  void _subscribeSavedPosts(String userId) {
    _savedSub?.cancel();
    if (userId.isEmpty) {
      _savedPostIds.clear();
      return;
    }
    _savedSub = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('saved_posts')
        .snapshots()
        .listen(
          (snap) {
            _savedPostIds
              ..clear()
              ..addAll(snap.docs.map((d) => d.id));
            notifyListeners();
          },
          onError: (e) {
            debugPrint('저장한 게시물 구독 에러: $e');
          },
        );
  }

  /// 게시물 북마크(저장) 토글: 저장되면 true, 해제되면 false 반환
  Future<bool> toggleSavePost({
    required String postId,
    required String userId,
  }) async {
    final wasSaved = _savedPostIds.contains(postId);
    if (wasSaved) {
      _savedPostIds.remove(postId);
    } else {
      _savedPostIds.add(postId);
    }
    notifyListeners();

    final docRef = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('saved_posts')
        .doc(postId);

    try {
      if (wasSaved) {
        await docRef.delete();
      } else {
        await docRef.set({
          'postId': postId,
          'savedAt': FieldValue.serverTimestamp(),
        });
      }
      return !wasSaved;
    } catch (e) {
      if (wasSaved) {
        _savedPostIds.add(postId);
      } else {
        _savedPostIds.remove(postId);
      }
      notifyListeners();
      rethrow;
    }
  }
}
