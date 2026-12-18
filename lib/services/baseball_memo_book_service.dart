import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:lockerroom/model/baseball_memo_book_model.dart';

class BaseballMemoBookService {
  BaseballMemoBookService._();
  static final BaseballMemoBookService instance = BaseballMemoBookService._();

  CollectionReference<Map<String, dynamic>>? _booksRef() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('memoBooks');
  }

  Future<List<BaseballMemoBook>> fetchBooks() async {
    final ref = _booksRef();
    if (ref == null) return [];
    final snap = await ref.orderBy('updatedAt', descending: true).get();
    return snap.docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      data['id'] = doc.id;
      return BaseballMemoBook.fromJson(data);
    }).toList();
  }

  Future<void> saveBook(BaseballMemoBook book) async {
    final ref = _booksRef();
    if (ref == null) return;
    await ref.doc(book.id).set(book.toJson(), SetOptions(merge: true));
  }

  Future<String?> uploadCoverImage(String bookId, File imageFile) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return null;
    final ref = FirebaseStorage.instance
        .ref()
        .child('users')
        .child(uid)
        .child('memoBooks')
        .child(bookId)
        .child('cover_${DateTime.now().millisecondsSinceEpoch}.jpg');
    await ref.putFile(imageFile);
    return ref.getDownloadURL();
  }

  Future<String?> uploadPagePhoto(String pageId, File imageFile) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return null;
    final ref = FirebaseStorage.instance
        .ref()
        .child('users')
        .child(uid)
        .child('memoBooks')
        .child('pagePhotos')
        .child('${pageId}_${DateTime.now().millisecondsSinceEpoch}.jpg');
    await ref.putFile(imageFile);
    return ref.getDownloadURL();
  }

  Future<void> deleteBook(String bookId) async {
    final ref = _booksRef();
    if (ref == null) return;
    await ref.doc(bookId).delete();
  }
}
