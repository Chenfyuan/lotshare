import 'package:flutter/material.dart';
import '../main.dart';
import '../widgets/glass_widgets.dart';
import '../models/models.dart';
import '../services/services.dart';
import '../pages/settings_page.dart';
import '../l10n/app_localizations.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final UserService _userService = UserService();
  User? _user;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final response = await _userService.getCurrentUser();

    if (mounted) {
      setState(() {
        _isLoading = false;
        if (response.success) {
          _user = response.data;
        } else {
          _errorMessage = context.l10n.tr('label_load_failed');
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final useGlass = AppThemeScope.of(context).useGlassEffect;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: useGlass
          ? GlassAppBar(
              title: Text(context.l10n.tr('title_profile')),
              centerTitle: true,
              actions: [
                IconButton(
                  icon: const Icon(Icons.notifications_outlined),
                  onPressed: () {},
                ),
              ],
            )
          : AppBar(
              title: Text(context.l10n.tr('title_profile')),
              centerTitle: true,
              actions: [
                IconButton(
                  icon: const Icon(Icons.notifications_outlined),
                  onPressed: () {},
                ),
              ],
            ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadUserData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          children: [
            const SizedBox(height: 20),
            if (_isLoading) ...[
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: CircularProgressIndicator(),
              ),
            ] else if (_errorMessage != null) ...[
              _buildStatusCard(
                context: context,
                icon: Icons.cloud_off_rounded,
                title: _errorMessage!,
                subtitle: '用户信息暂时不可用，但本地设置仍可正常使用。',
                actionLabel: context.l10n.tr('label_retry'),
                onAction: _loadUserData,
              ),
              const SizedBox(height: 24),
            ] else if (_user == null) ...[
              _buildStatusCard(
                context: context,
                icon: Icons.person_off_outlined,
                title: context.l10n.tr('label_user_empty'),
                subtitle: '未读取到用户资料，你仍然可以调整应用设置。',
                actionLabel: context.l10n.tr('label_retry'),
                onAction: _loadUserData,
              ),
              const SizedBox(height: 24),
            ] else ...[
              _buildUserProfile(context),
              const SizedBox(height: 24),
              _buildStatsSection(context),
              const SizedBox(height: 32),
              _buildAccountSection(context),
              const SizedBox(height: 32),
            ],
            _buildSettingsSection(context),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildUserProfile(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Stack(
          children: [
            CircleAvatar(
              radius: 50,
              backgroundColor: colorScheme.primaryContainer,
              backgroundImage:
                  _user!.avatarUrl != null && _user!.avatarUrl!.isNotEmpty
                      ? NetworkImage(_user!.avatarUrl!)
                      : null,
              child: _user!.avatarUrl == null || _user!.avatarUrl!.isEmpty
                  ? Icon(
                      Icons.person,
                      size: 60,
                      color: colorScheme.onPrimaryContainer,
                    )
                  : null,
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.edit,
                  size: 16,
                  color: colorScheme.onPrimary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          _user!.name,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.verified, size: 16, color: colorScheme.secondary),
                  const SizedBox(width: 4),
                  Text(
                    _user!.level,
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSecondaryContainer,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${context.l10n.tr('label_points_prefix')}${_user!.points}',
              style: TextStyle(
                fontSize: 12,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatsSection(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _buildStatCard(
              context,
              _user!.stats.contributions.toString(),
              context.l10n.tr('label_my_contribution'),
              colorScheme.primaryContainer,
              colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildStatCard(
              context,
              _user!.stats.reviews.toString(),
              context.l10n.tr('label_review_records'),
              colorScheme.secondaryContainer,
              colorScheme.onSecondaryContainer,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildStatCard(
              context,
              _user!.stats.favorites.toString(),
              context.l10n.tr('label_my_favorites'),
              colorScheme.tertiaryContainer,
              colorScheme.onTertiaryContainer,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(BuildContext context, String value, String label,
      Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: textColor.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountSection(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            context.l10n.tr('label_account_achievement'),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: colorScheme.primary,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildMenuItem(
          context: context,
          icon: Icons.person_outline,
          title: context.l10n.tr('label_profile_info'),
          subtitle: context.l10n.tr('label_profile_info_desc'),
          onTap: () {},
        ),
        _buildMenuItem(
          context: context,
          icon: Icons.bar_chart_outlined,
          title: context.l10n.tr('label_contribution_rank'),
          subtitle: context.l10n.tr('label_contribution_rank_desc'),
          onTap: () {},
        ),
        _buildMenuItem(
          context: context,
          icon: Icons.emoji_events_outlined,
          title: context.l10n.tr('label_achievement_badge'),
          subtitle: context.l10n.tr('label_achievement_badge_desc'),
          trailing: _buildAchievementIcons(colorScheme),
          onTap: () {},
        ),
      ],
    );
  }

  Widget _buildSettingsSection(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            context.l10n.tr('label_settings'),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: colorScheme.primary,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildMenuItem(
          context: context,
          icon: Icons.settings_outlined,
          title: context.l10n.tr('label_system_settings'),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const SettingsPage()),
            );
          },
        ),
      ],
    );
  }

  Widget _buildStatusCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              icon,
              color: colorScheme.onSecondaryContainer,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.45,
                ),
          ),
          const SizedBox(height: 16),
          FilledButton.tonalIcon(
            onPressed: onAction,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(actionLabel),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: colorScheme.primary),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w500,
            color: colorScheme.onSurface,
          ),
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.onSurfaceVariant,
                ),
              )
            : null,
        trailing: trailing ??
            Icon(
              Icons.chevron_right,
              color: colorScheme.onSurfaceVariant,
            ),
        onTap: onTap,
      ),
    );
  }

  Widget _buildAchievementIcons(ColorScheme colorScheme) {
    if (_user == null || _user!.achievements.isEmpty) {
      return Icon(Icons.emoji_events, color: colorScheme.onSurfaceVariant);
    }
    final items = _user!.achievements.take(3).toList();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: items.map((achievement) {
        return Padding(
          padding: const EdgeInsets.only(left: 4),
          child: CircleAvatar(
            radius: 10,
            backgroundColor: colorScheme.surface,
            backgroundImage: NetworkImage(achievement.iconUrl),
          ),
        );
      }).toList(),
    );
  }
}
