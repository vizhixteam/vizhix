import 'package:flutter/material.dart';

import '../data/follow_service.dart';
import '../theme/app_colors.dart';
import '../utils/require_sign_in.dart';
import '../utils/snack.dart';
import '../data/follow_repository.dart';

class FollowButton extends StatefulWidget {
  final String? creatorId; // null for dummy stories, so the button is disabled
  const FollowButton({super.key, required this.creatorId});

  @override
  State<FollowButton> createState() => _FollowButtonState();
}

class _FollowButtonState extends State<FollowButton> {
  bool _following = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final id = widget.creatorId;
    if (id != null) {
      FollowService().isFollowing(id).then((value) {
        if (mounted) setState(() => _following = value);
      });
    }
  }

  Future<void> _toggle() async {
    final id = widget.creatorId;
    if (id == null) return;
    if (!await requireSignIn(context, reason: 'to follow creators')) return;
    if (!mounted) return;

    setState(() => _busy = true);
    try {
      final next = !_following;
      await followRepository.setFollowing(id, next);
      if (mounted) setState(() => _following = next);
    } catch (e) {
      if (mounted) showAppSnack(context, 'Could not update follow. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: widget.creatorId == null || _busy ? null : _toggle,
      style: ElevatedButton.styleFrom(
        backgroundColor: _following ? AppColors.surface : Colors.white,
        foregroundColor: _following ? Colors.white : Colors.black,
      ),
      child: Text(_following ? 'Following' : 'Follow'),
    );
  }
}
