import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:lockerroom/model/ticket_book_model.dart';
import 'package:lockerroom/model/ticket_book_theme_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TicketBookProvider extends ChangeNotifier {
  final List<TicketBookModel> _tickets = [];
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  bool _isLoading = false;
  bool _isUploading = false;
  String? _errorMessage;
  TicketBookThemeConfig _themeConfig = const TicketBookThemeConfig();

  List<TicketBookModel> get tickets => List.unmodifiable(_tickets);
  bool get isLoading => _isLoading;
  bool get isUploading => _isUploading;
  String? get errorMessage => _errorMessage;
  TicketBookThemeConfig get themeConfig => _themeConfig;

  Future<void> loadTheme() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('ticket_book_theme_$uid');
    if (raw != null && raw.isNotEmpty) {
      _themeConfig = TicketBookThemeConfig.fromJsonString(raw);
      notifyListeners();
    }
  }

  Future<void> updateThemeConfig(TicketBookThemeConfig config) async {
    _themeConfig = config;
    notifyListeners();
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ticket_book_theme_$uid', config.toJsonString());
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
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return false;

    _isUploading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final ts = DateTime.now().millisecondsSinceEpoch;
      final ref = FirebaseStorage.instance
          .ref()
          .child('ticket_book')
          .child(uid)
          .child('ticket_$ts.jpg');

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
