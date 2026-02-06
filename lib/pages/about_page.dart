import 'package:flutter/material.dart';
import '../main.dart';
import '../widgets/glass_widgets.dart';
import '../l10n/app_localizations.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final useGlass = AppThemeScope.of(context).useGlassEffect;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: useGlass
          ? GlassAppBar(
              title: Text(context.l10n.tr('label_about')),
              centerTitle: true,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context),
              ),
            )
          : AppBar(
              title: Text(context.l10n.tr('label_about')),
              centerTitle: true,
              backgroundColor: Theme.of(context).colorScheme.surface,
              elevation: 0,
              leading: IconButton(
                icon: Icon(
                  Icons.arrow_back,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                onPressed: () => Navigator.pop(context),
              ),
            ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 40),
            _buildAppIcon(),
            const SizedBox(height: 16),
            _buildAppName(),
            const SizedBox(height: 8),
            _buildVersion(),
            const SizedBox(height: 32),
            _buildDescription(),
            const SizedBox(height: 32),
            _buildMenuList(context),
            const SizedBox(height: 40),
            _buildSocialIcons(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildAppIcon() {
    return Builder(
      builder: (context) {
        final colorScheme = Theme.of(context).colorScheme;
        return Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: colorScheme.primary.withOpacity(0.3),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: colorScheme.onPrimaryContainer,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 48,
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.wc,
                  color: colorScheme.primary,
                  size: 24,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAppName() {
    return Builder(
      builder: (context) {
        return Text(
          'LotShare',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onBackground,
          ),
        );
      },
    );
  }

  Widget _buildVersion() {
    return Builder(
      builder: (context) {
        return Text(
          context.l10n.tr('label_about_version'),
          style: TextStyle(
            fontSize: 14,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        );
      },
    );
  }

  Widget _buildDescription() {
    return Builder(
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            context.l10n.tr('label_about_slogan'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1.6,
            ),
          ),
        );
      },
    );
  }

  Widget _buildMenuList(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildMenuItem(
            context: context,
            icon: Icons.info_outline,
            title: context.l10n.tr('label_about_features'),
            onTap: () {
              // TODO: 导航到功能介绍页面
            },
          ),
          _buildDivider(),
          _buildMenuItem(
            context: context,
            icon: Icons.description_outlined,
            title: context.l10n.tr('label_about_terms'),
            onTap: () {
              // TODO: 导航到服务协议页面
            },
          ),
          _buildDivider(),
          _buildMenuItem(
            context: context,
            icon: Icons.privacy_tip_outlined,
            title: context.l10n.tr('label_about_privacy'),
            onTap: () {
              // TODO: 导航到隐私政策页面
            },
          ),
          _buildDivider(),
          _buildMenuItem(
            context: context,
            icon: Icons.people_outline,
            title: context.l10n.tr('label_about_thanks'),
            onTap: () {
              // TODO: 导航到贡献者页面
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: colorScheme.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: colorScheme.onSurfaceVariant,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Builder(
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.only(left: 72),
          child: Divider(
            height: 1,
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        );
      },
    );
  }

  Widget _buildSocialIcons() {
    return Builder(
      builder: (context) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildSocialIcon(context, Icons.language),
            const SizedBox(width: 24),
            _buildSocialIcon(context, Icons.chat_bubble_outline),
            const SizedBox(width: 24),
            _buildSocialIcon(context, Icons.share_outlined),
          ],
        );
      },
    );
  }

  Widget _buildSocialIcon(BuildContext context, IconData icon) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer,
        shape: BoxShape.circle,
      ),
      child: Icon(
        icon,
        color: colorScheme.onSecondaryContainer,
        size: 24,
      ),
    );
  }


}
