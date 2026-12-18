import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:lockerroom/model/ticket_book_model.dart';
import 'package:lockerroom/model/ticket_book_theme_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TicketBookProvider extends ChangeNotifier {
  static const int baseFreeTicketPages = 2; // 기본 무료 2페이지 (16포켓)
  static const int pocketsPerPage = 8; // 4×2
  static const int freeTicketLimit = baseFreeTicketPages * pocketsPerPage;
  static const int freePhotoLimit = 20;
  static const int freePhotoBookLimit = 2;
  static const List<String> _developerProEmails = ['kdw0032@gmail.com'];

  final List<TicketBookModel> _tickets = [];
  final List<PhotoBookAlbum> _photoBooks = [];
  String _activePhotoBookId = PhotoBookAlbum.defaultId;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  bool _isLoading = false;
  bool _isUploading = false;
  bool _isPro = false;
  int _extraTicketPages = 0;
  String? _errorMessage;
  TicketBookThemeConfig _themeConfig = const TicketBookThemeConfig();

  List<TicketBookModel> get tickets => List.unmodifiable(_tickets);
  List<TicketBookModel> get ticketItems =>
      List.unmodifiable(_tickets.where((t) => !t.isPhoto));
  List<PhotoBookAlbum> get photoBooks => _photoBooks.isEmpty
      ? [
          PhotoBookAlbum(
            id: PhotoBookAlbum.defaultId,
            title: '직관 메인 포토북',
            themeConfig: _themeConfig,
          ),
        ]
      : List.unmodifiable(_photoBooks);

  String get activePhotoBookId => _activePhotoBookId;

  PhotoBookAlbum get activePhotoBook {
    final books = photoBooks;
    return books.firstWhere(
      (b) => b.id == _activePhotoBookId,
      orElse: () => books.first,
    );
  }

  TicketBookThemeConfig get activePhotoThemeConfig =>
      activePhotoBook.themeConfig;

  int photoCountForBook(String bookId) => _tickets
      .where(
        (t) => t.isPhoto && (t.bookId ?? PhotoBookAlbum.defaultId) == bookId,
      )
      .length;

  List<TicketBookModel> get photoItems {
    final items = _tickets
        .where(
          (t) =>
              t.isPhoto &&
              (t.bookId ?? PhotoBookAlbum.defaultId) == _activePhotoBookId,
        )
        .toList();
    items.sort((a, b) {
      final aSlot = a.slotIndex;
      final bSlot = b.slotIndex;
      if (aSlot != null && bSlot != null) return aSlot.compareTo(bSlot);
      if (aSlot != null) return -1;
      if (bSlot != null) return 1;
      final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return aTime.compareTo(bTime);
    });
    return List.unmodifiable(items);
  }

  int get nextEmptyPhotoSlotIndex {
    final used = photoItems.map((e) => e.slotIndex).whereType<int>().toSet();
    int idx = 0;
    while (used.contains(idx)) {
      idx++;
    }
    return idx;
  }

  bool get isDeveloperAccount {
    final email = FirebaseAuth.instance.currentUser?.email?.toLowerCase();
    return email != null && _developerProEmails.contains(email);
  }

  bool get isPro => _isPro || isDeveloperAccount;
  int get extraTicketPages => _extraTicketPages;
  int get unlockedTicketPages => baseFreeTicketPages + _extraTicketPages;
  int get maxTicketCapacity => unlockedTicketPages * pocketsPerPage;
  bool get canAddTicket => isPro || ticketItems.length < maxTicketCapacity;
  bool get canAddPhoto =>
      _isPro || _tickets.where((t) => t.isPhoto).length < freePhotoLimit;
  bool get canCreatePhotoBook =>
      _isPro || photoBooks.length < freePhotoBookLimit;
  bool get isLoading => _isLoading;
  bool get isUploading => _isUploading;
  String? get errorMessage => _errorMessage;
  TicketBookThemeConfig get themeConfig => _themeConfig;

  Future<void> loadTheme() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    final prefs = await SharedPreferences.getInstance();
    _extraTicketPages = prefs.getInt('ticket_book_extra_pages_$uid') ?? 0;
    final raw = prefs.getString('ticket_book_theme_$uid');
    if (raw != null && raw.isNotEmpty) {
      _themeConfig = TicketBookThemeConfig.fromJsonString(raw);
    }

    final booksRaw = prefs.getString('photo_books_$uid');
    _photoBooks.clear();
    if (booksRaw != null && booksRaw.isNotEmpty) {
      try {
        final list = jsonDecode(booksRaw) as List<dynamic>;
        for (final item in list) {
          _photoBooks.add(
            PhotoBookAlbum.fromJson(Map<String, dynamic>.from(item as Map)),
          );
        }
      } catch (_) {}
    }
    if (_photoBooks.isEmpty) {
      _photoBooks.add(
        PhotoBookAlbum(
          id: PhotoBookAlbum.defaultId,
          title: '직관 메인 포토북',
          themeConfig: _themeConfig,
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    }
    final savedActiveId = prefs.getString('active_photo_book_$uid');
    if (savedActiveId != null &&
        _photoBooks.any((b) => b.id == savedActiveId)) {
      _activePhotoBookId = savedActiveId;
    } else {
      _activePhotoBookId = _photoBooks.first.id;
    }
    notifyListeners();
  }

  Future<void> _persistPhotoBooks() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'photo_books_$uid',
      jsonEncode(_photoBooks.map((b) => b.toJson()).toList()),
    );
    await prefs.setString('active_photo_book_$uid', _activePhotoBookId);
  }

  Future<void> unlockOneExtraTicketPage() async {
    _extraTicketPages += 1;
    notifyListeners();
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('ticket_book_extra_pages_$uid', _extraTicketPages);
  }

  Future<void> updateThemeConfig(
    TicketBookThemeConfig config, {
    bool forPhotoBook = false,
  }) async {
    if (forPhotoBook) {
      if (_photoBooks.isEmpty) {
        _photoBooks.add(
          PhotoBookAlbum(
            id: PhotoBookAlbum.defaultId,
            title: '직관 메인 포토북',
            themeConfig: config,
            createdAtMs: DateTime.now().millisecondsSinceEpoch,
          ),
        );
      } else {
        final idx = _photoBooks.indexWhere((b) => b.id == _activePhotoBookId);
        final targetIdx = idx >= 0 ? idx : 0;
        _photoBooks[targetIdx] = _photoBooks[targetIdx].copyWith(
          themeConfig: config,
        );
      }
      notifyListeners();
      await _persistPhotoBooks();
      return;
    }
    _themeConfig = config;
    notifyListeners();
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ticket_book_theme_$uid', config.toJsonString());
  }

  Future<void> selectPhotoBook(String bookId) async {
    if (!_photoBooks.any((b) => b.id == bookId)) return;
    _activePhotoBookId = bookId;
    notifyListeners();
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('active_photo_book_$uid', bookId);
  }

  Future<PhotoBookAlbum?> createPhotoBook({
    required String title,
    TicketBookThemeConfig? initialTheme,
  }) async {
    if (!canCreatePhotoBook) return null;
    final cleanTitle = title.trim().isEmpty ? '새 직관 포토북' : title.trim();
    final album = PhotoBookAlbum(
      id: 'pb_${DateTime.now().millisecondsSinceEpoch}',
      title: cleanTitle,
      themeConfig: (initialTheme ?? const TicketBookThemeConfig()).copyWith(
        coverTitle: cleanTitle,
      ),
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    if (_photoBooks.isEmpty) {
      _photoBooks.add(
        PhotoBookAlbum(
          id: PhotoBookAlbum.defaultId,
          title: '직관 메인 포토북',
          themeConfig: _themeConfig,
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    }
    _photoBooks.add(album);
    _activePhotoBookId = album.id;
    notifyListeners();
    await _persistPhotoBooks();
    return album;
  }

  Future<void> renamePhotoBook(String bookId, String newTitle) async {
    final clean = newTitle.trim();
    if (clean.isEmpty) return;
    final idx = _photoBooks.indexWhere((b) => b.id == bookId);
    if (idx < 0) return;
    _photoBooks[idx] = _photoBooks[idx].copyWith(
      title: clean,
      themeConfig: _photoBooks[idx].themeConfig.copyWith(coverTitle: clean),
    );
    notifyListeners();
    await _persistPhotoBooks();
  }

  Future<void> deletePhotoBook(String bookId) async {
    if (bookId == PhotoBookAlbum.defaultId) return;
    _photoBooks.removeWhere((b) => b.id == bookId);
    if (_activePhotoBookId == bookId) {
      _activePhotoBookId = _photoBooks.isNotEmpty
          ? _photoBooks.first.id
          : PhotoBookAlbum.defaultId;
    }
    notifyListeners();
    await _persistPhotoBooks();

    // 해당 포토북에 있던 사진은 기본 포토북으로 안전 이동
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      final orphaned = _tickets
          .where((t) => t.isPhoto && t.bookId == bookId)
          .toList();
      if (orphaned.isNotEmpty) {
        final col = FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('ticket_book');
        for (final item in orphaned) {
          await col.doc(item.id).update({'bookId': PhotoBookAlbum.defaultId});
        }
      }
    }
  }

  void subscribe() {
    loadTheme();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _tickets.clear();
      _isLoading = false;
      notifyListeners();
      return;
    }

    _sub?.cancel();
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _sub = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('ticket_book')
        .orderBy('date', descending: true)
        .snapshots()
        .listen(
          (snap) {
            _tickets
              ..clear()
              ..addAll(snap.docs.map(TicketBookModel.fromDoc));
            _tickets.sort((a, b) {
              final dateCmp = b.date.compareTo(a.date);
              if (dateCmp != 0) return dateCmp;
              final aTime =
                  a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
              final bTime =
                  b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
              return bTime.compareTo(aTime);
            });
            _isLoading = false;
            notifyListeners();
          },
          onError: (e) {
            _isLoading = false;
            _errorMessage = '티켓북을 불러오지 못했습니다: $e';
            notifyListeners();
          },
        );
  }

  Future<bool> addTicket({
    required File imageFile,
    required String date,
    String stadium = '',
    String homeTeam = '',
    String awayTeam = '',
    String seat = '',
    String? memo,
    String? result,
    String? gameId,
    String bookType = 'ticket',
    int? slotIndex,
    double? aspectRatio,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return false;

    _isUploading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final ts = DateTime.now().millisecondsSinceEpoch;
      final prefix = bookType == 'photo' ? 'photo' : 'ticket';
      final ref = FirebaseStorage.instance
          .ref()
          .child('ticket_book')
          .child(uid)
          .child('${prefix}_$ts.jpg');

      await ref.putFile(imageFile);
      final imageUrl = await ref.getDownloadURL();

      final col = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('ticket_book');
      final docRef = col.doc();

      await docRef.set({
        'imageUrl': imageUrl,
        'date': date,
        'stadium': stadium,
        'homeTeam': homeTeam,
        'awayTeam': awayTeam,
        'seat': seat,
        'bookType': bookType,
        if (bookType == 'photo') 'bookId': _activePhotoBookId,
        if (slotIndex != null) 'slotIndex': slotIndex,
        if (aspectRatio != null) 'aspectRatio': aspectRatio,
        if (memo != null && memo.trim().isNotEmpty) 'memo': memo.trim(),
        if (result != null && result.isNotEmpty) 'result': result,
        if (gameId != null && gameId.isNotEmpty) 'gameId': gameId,
        'createdAt': FieldValue.serverTimestamp(),
      });

      _isUploading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isUploading = false;
      _errorMessage = '티켓 저장 중 오류가 발생했습니다: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> updateMemo(String ticketId, String memo) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('ticket_book')
        .doc(ticketId)
        .update({'memo': memo.trim()});
  }

  Future<void> deleteTicket(TicketBookModel ticket) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('ticket_book')
        .doc(ticket.id)
        .delete();

    if (ticket.imageUrl.isNotEmpty) {
      try {
        await FirebaseStorage.instance.refFromURL(ticket.imageUrl).delete();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
