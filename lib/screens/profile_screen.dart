import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/subscription_repository.dart';
import '../data/wallet_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/count_format.dart';
import '../utils/snack.dart';
import 'notifications_screen.dart';
import 'store_screen.dart';
import '../data/streak_repository.dart';
import '../data/auth_service.dart';
import '../data/profile_service.dart';
import '../utils/require_sign_in.dart';
import 'profile_setup_screen.dart';
import '../widgets/creator_verified_tick.dart';
import '../data/follow_repository.dart';

const String _appVersion = '1.0.0';
const String _creatorStudioUrl = 'https://novicscreatorstudio.com';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    followRepository.refreshMyFollowingCount();
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  /// Features that need the backend show this until accounts exist.
  void _comingSoon(BuildContext context, String feature) {
    showAppSnack(context, '$feature is coming with accounts');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Profile', style: AppTextStyles.screenTitle),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          walletRepository,
          subscriptionRepository,
          followRepository,
          streakRepository,
        ]),
        builder: (context, _) {
          return RefreshIndicator(
            onRefresh: () => followRepository.refreshMyFollowingCount(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _accountCard(context),
                const SizedBox(height: 16),
                _streakCard(),
                const SizedBox(height: 16),
                _statsRow(),
                const SizedBox(height: 24),

                _sectionTitle('My account'),
                _menuGroup([
                  _MenuItem(
                    icon: Icons.storefront_outlined,
                    label: 'Store',
                    onTap: () => _open(context, const StoreScreen()),
                  ),
                  _MenuItem(
                    icon: Icons.receipt_long_outlined,
                    label: 'Purchase history',
                    onTap: () => _comingSoon(context, 'Purchase history'),
                  ),
                  _MenuItem(
                    icon: Icons.notifications_none_rounded,
                    label: 'Notifications',
                    onTap: () => _open(context, const NotificationsScreen()),
                  ),
                ]),

                const SizedBox(height: 24),
                _sectionTitle('Help'),
                _menuGroup([
                  _MenuItem(
                    icon: Icons.help_outline_rounded,
                    label: 'Help and feedback',
                    onTap: () => _comingSoon(context, 'Help and feedback'),
                  ),
                  _MenuItem(
                    icon: Icons.privacy_tip_outlined,
                    label: 'Privacy policy',
                    onTap: () => showAppSnack(
                      context,
                      'The privacy policy link is added before release',
                    ),
                  ),
                  _MenuItem(
                    icon: Icons.description_outlined,
                    label: 'Terms of use',
                    onTap: () => showAppSnack(
                      context,
                      'The terms link is added before release',
                    ),
                  ),
                  _MenuItem(
                    icon: Icons.star_outline_rounded,
                    label: 'Rate Novics',
                    onTap: () => showAppSnack(
                      context,
                      'Rating is available after the app is published',
                    ),
                  ),
                ]),

                const SizedBox(height: 24),
                _sectionTitle('Creators'),
                _creatorCard(context),
                const SizedBox(height: 16),
                if (AuthService().isSignedIn)
                  Center(
                    child: TextButton(
                      onPressed: () async {
                        await AuthService().signOut();
                        if (context.mounted) {
                          showAppSnack(context, 'Signed out');
                        }
                      },
                      child: const Text(
                        'Sign out',
                        style: TextStyle(color: Colors.redAccent),
                      ),
                    ),
                  ),

                const SizedBox(height: 6),
                Center(
                  child: Text(
                    'Novics version $_appVersion',
                    style: TextStyle(fontSize: 12, color: AppColors.mutedText),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openCreatorStudio(BuildContext context) async {
    final ok = await launchUrl(
      Uri.parse(_creatorStudioUrl),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && context.mounted) {
      showAppSnack(context, 'Could not open Creator Studio');
    }
  }

  Widget _creatorCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.edit_note_rounded, color: AppColors.primary),
              const SizedBox(width: 8),
              const Text(
                'Become a creator',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Publish your novel or comic and earn from readers. '
            'Creator Studio opens in your browser.',
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              color: AppColors.secondaryText,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _openCreatorStudio(context),
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: const Text('Open Creator Studio'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.pureWhite,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _streakCard() {
    final days = streakRepository.last7;
    final streak = streakRepository.currentStreak;
    final done = streakRepository.readToday;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SvgPicture.asset(
                'assets/icons/streak.svg',
                width: 28,
                height: 28,
              ),
              const SizedBox(width: 8),
              Text(
                '$streak',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'day streak',
                style: TextStyle(fontSize: 14, color: AppColors.secondaryText),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 7; i++)
                _dayDot(
                  letter: const [
                    'M',
                    'T',
                    'W',
                    'T',
                    'F',
                    'S',
                    'S',
                  ][StreakRepository.daysAgo(6 - i).weekday - 1],
                  filled: days[i],
                  isToday: i == 6,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            done
                ? 'Today is counted. Keep it going tomorrow.'
                : 'Read 50% of an episode today to keep your streak.',
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              color: AppColors.secondaryText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _dayDot({
    required String letter,
    required bool filled,
    required bool isToday,
  }) {
    return Column(
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? AppColors.streak : AppColors.elevatedSurface,
            border: isToday && !filled
                ? Border.all(color: AppColors.streak)
                : null,
          ),
          child: filled
              ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
              : null,
        ),
        const SizedBox(height: 4),
        Text(
          letter,
          style: TextStyle(fontSize: 11, color: AppColors.secondaryText),
        ),
      ],
    );
  }

  Widget _accountCard(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: AuthService().authChanges,
      builder: (context, _) {
        if (AuthService().isSignedIn) return const _SignedInCard();
        return _guestCard(context);
      },
    );
  }

  Widget _guestCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: AppColors.elevatedSurface,
            child: Icon(
              Icons.person_outline_rounded,
              size: 30,
              color: AppColors.secondaryText,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Guest reader',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Sign in to sync your library, purchases and unlocks.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: () {
              requireSignIn(context);
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: BorderSide(color: AppColors.primary.withValues(alpha: 0.6)),
              visualDensity: VisualDensity.compact,
            ),
            child: const Text('Sign in'),
          ),
        ],
      ),
    );
  }

  /// Three totals: coins, subscriptions and creators you follow.
  Widget _statsRow() {
    return Row(
      children: [
        Expanded(
          child: _statCard(
            'Coins',
            formatCount(walletRepository.coins),
            Color(0xFFFFC83D),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            'Subscribed',
            formatCount(subscriptionRepository.subscribedIds.length),
            AppColors.primary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            'Following',
            formatCount(followRepository.myFollowingCount),
            AppColors.success,
          ),
        ),
      ],
    );
  }

  Widget _statCard(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: AppColors.secondaryText),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
  }

  /// A rounded group of rows, with dividers between them.
  Widget _menuGroup(List<_MenuItem> items) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            items[i].build(),
            if (i < items.length - 1)
              Divider(
                height: 1,
                indent: 52,
                color: Colors.white.withValues(alpha: 0.06),
              ),
          ],
        ],
      ),
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _MenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  Widget build() {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 22, color: AppColors.primaryText),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 22,
              color: AppColors.mutedText,
            ),
          ],
        ),
      ),
    );
  }
}

class _SignedInCard extends StatefulWidget {
  const _SignedInCard();

  @override
  State<_SignedInCard> createState() => _SignedInCardState();
}

class _SignedInCardState extends State<_SignedInCard> {
  late Future<MyProfile?> _future = ProfileService().loadMine();

  void _reload() {
    setState(() {
      _future = ProfileService().loadMine();
    });
  }

  Future<void> _edit() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const ProfileSetupScreen(isNew: false)),
    );
    if (saved == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<MyProfile?>(
      future: _future,
      builder: (context, snap) {
        final p = snap.data;
        final name = p?.displayName ?? p?.email ?? 'Signed in';
        final username = p?.username;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.elevatedSurface,
                backgroundImage: p?.avatarUrl != null
                    ? NetworkImage(p!.avatarUrl!)
                    : null,
                child: p?.avatarUrl == null
                    ? Icon(
                        Icons.person_rounded,
                        size: 30,
                        color: AppColors.secondaryText,
                      )
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        CreatorVerifiedTick(
                          creatorId:
                              Supabase.instance.client.auth.currentUser?.id,
                          size: 16,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      username == null ? 'No username yet' : '@$username',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: _edit,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(
                    color: AppColors.primary.withValues(alpha: 0.6),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text('Edit profile'),
              ),
            ],
          ),
        );
      },
    );
  }
}
