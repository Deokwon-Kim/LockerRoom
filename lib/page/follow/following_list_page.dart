import 'package:flutter/material.dart';
import 'package:lockerroom/model/post_model.dart';
import 'package:lockerroom/page/follow/follow_users_list_view.dart';

class FollowingListPage extends StatelessWidget {
  final String userId;
  final PostModel? post;

  const FollowingListPage({super.key, required this.userId, this.post});

  @override
  Widget build(BuildContext context) {
    return FollowUsersListView(userId: userId, isFollowers: false);
  }
}
