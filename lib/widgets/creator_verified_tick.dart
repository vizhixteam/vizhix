import 'package:flutter/material.dart';

import '../data/creator_badge_service.dart';

class CreatorVerifiedTick extends StatefulWidget {
  final String? creatorId;
  final double size;

  const CreatorVerifiedTick({
    super.key,
    required this.creatorId,
    this.size = 16,
  });

  @override
  State<CreatorVerifiedTick> createState() => _CreatorVerifiedTickState();
}

class _CreatorVerifiedTickState extends State<CreatorVerifiedTick> {
  Future<CreatorBadge?>? _future;

  @override
  void initState() {
    super.initState();
    final id = widget.creatorId;
    if (id != null) _future = CreatorBadgeService().badgeFor(id);
  }

  @override
  Widget build(BuildContext context) {
    if (_future == null) return const SizedBox.shrink();

    return FutureBuilder<CreatorBadge?>(
      future: _future,
      builder: (context, snap) {
        final badge = snap.data;
        if (badge == null || !badge.isVerified) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(left: 2),
          child: _icon(badge.badgeRole),
        );
      },
    );
  }

  Widget _icon(String role) {
    final icon = Icon(
      Icons.verified_rounded,
      size: widget.size,
      color: _colorFor(role),
    );

    if (role == 'both') {
      // White icon, painted with the pink-to-amber gradient.
      return ShaderMask(
        shaderCallback: (rect) =>
            const LinearGradient(colors: [Colors.pinkAccent, Colors.amber])
                .createShader(rect),
        child: Icon(
          Icons.verified_rounded,
          size: widget.size,
          color: Colors.white,
        ),
      );
    }
    return icon;
  }

  Color _colorFor(String role) {
    switch (role) {
      case 'official':
        return Colors.deepPurpleAccent;
      case 'artist':
        return Colors.pinkAccent;
      default: // author, both (handled above), none
        return Colors.amber;
    }
  }
}
