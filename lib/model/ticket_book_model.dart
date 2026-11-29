import 'package:cloud_firestore/cloud_firestore.dart';

class TicketBookModel {
  final String id;
  final String imageUrl;
  final String date;
  final String stadium;
  final String homeTeam;
  final String awayTeam;
  final String seat;
  final String? memo;
  final String? result;
  final String? gameId;
  final DateTime? createdAt;

  const TicketBookModel({
    required this.id,
    required this.imageUrl,
    required this.date,
    this.stadium = '',
    this.homeTeam = '',
    this.awayTeam = '',
    this.seat = '',
    this.memo,
    this.result,
    this.gameId,
    this.createdAt,
  });

  String get matchLabel {
    if (homeTeam.isNotEmpty && awayTeam.isNotEmpty) {
      return '$awayTeam vs $homeTeam';
    }
    if (homeTeam.isNotEmpty) return homeTeam;
    if (awayTeam.isNotEmpty) return awayTeam;
    return '직관 티켓';
  }

  factory TicketBookModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final ts = data['createdAt'];
    return TicketBookModel(
      id: doc.id,
      imageUrl: (data['imageUrl'] ?? '').toString(),
      date: (data['date'] ?? '').toString(),
      stadium: (data['stadium'] ?? '').toString(),
      homeTeam: (data['homeTeam'] ?? '').toString(),
      awayTeam: (data['awayTeam'] ?? '').toString(),
      seat: (data['seat'] ?? '').toString(),
      memo: data['memo']?.toString(),
      result: data['result']?.toString(),
      gameId: data['gameId']?.toString(),
      createdAt: ts is Timestamp ? ts.toDate() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'imageUrl': imageUrl,
      'date': date,
      'stadium': stadium,
      'homeTeam': homeTeam,
      'awayTeam': awayTeam,
      'seat': seat,
      if (memo != null) 'memo': memo,
      if (result != null) 'result': result,
      if (gameId != null) 'gameId': gameId,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }
}
