import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/pending_dealer_banner.dart';
import '../../admin/screens/admin_screen.dart';
import '../../auth/providers/auth_provider.dart';
import '../../service_desk/screens/service_desk_screen.dart';
import '../../tds_recommender/screens/tds_recommender_screen.dart';

/// Commercial Profile screen centered inside maxWidth 1100px with gradient
/// user card, Role badge, copyable/shareable Referral Code, and Dark Mode.
class ProfileScreen extends StatelessWidget {
  final ValueChanged<int>? onSwitchTab;

  const ProfileScreen({super.key, this.onSwitchTab});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final themeProvider = context.watch<ThemeProvider>();

    if (user == null) {
      return const Center(child: Text('Not signed in'));
    }

    final initials = user.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .take(2)
        .map((e) => e[0].toUpperCase())
        .join();

    final roleBadgeText = user.isAdmin
        ? 'ADMINISTRATOR'
        : user.isDealer
            ? (user.isApproved
                ? 'APPROVED DEALER • -30% BULK'
                : 'DEALER • PENDING APPROVAL')
            : 'VERIFIED CUSTOMER';

    final isDesktop = MediaQuery.sizeOf(context).width >= 850;
    final pad = EdgeInsets.all(isDesktop ? 24 : 14);

    final leftProfileColumn = Column(
      children: [
        // Colorful User Header Card
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: AppTheme.brandGradient,
            borderRadius: BorderRadius.circular(18),
          ),
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: Colors.white,
                child: Text(
                  initials.isEmpty ? 'AP' : initials,
                  style: const TextStyle(
                    color: AppTheme.aquaPrimary,
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.email,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        roleBadgeText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (user.isPendingDealer) const PendingDealerBanner(),
        const SizedBox(height: 14),
        // Copyable Referral Code Card
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.card_giftcard_rounded,
                    color: AppTheme.ctaOrange,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Refer & Earn Wallet',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.successGreen.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Balance: ${AppFormatters.inr(user.bonusBalance)}',
                      style: const TextStyle(
                        color: AppTheme.successGreen,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.aquaPrimary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.aquaPrimary.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'YOUR REFERRAL CODE',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user.referralCode,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.aquaPrimary,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copy Referral Code',
                      icon: const Icon(Icons.copy_rounded),
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: user.referralCode),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Copied ${user.referralCode}'),
                          ),
                        );
                      },
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                      onPressed: () {
                        final inviteText =
                            'Join AquaPure and get ₹250 bonus using my referral code: ${user.referralCode}';
                        Clipboard.setData(
                          ClipboardData(text: inviteText),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Referral invite copied — ready to share!',
                            ),
                            backgroundColor: AppTheme.successGreen,
                          ),
                        );
                      },
                      icon: const Icon(Icons.share_rounded, size: 16),
                      label: const Text('Share'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final rightActionsColumn = Column(
      children: [
        // Quick Action Tiles
        GlassCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              if (user.isAdmin) ...[
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE0F2FE),
                    child: Icon(
                      Icons.admin_panel_settings_rounded,
                      color: Color(0xFF0284C7),
                    ),
                  ),
                  title: const Text(
                    'Admin Portal (Live Management)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Manage live orders, dealer approvals, service & products',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AdminScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
              ],
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE0F2FE),
                  child: Icon(
                    Icons.build_circle_rounded,
                    color: AppTheme.aquaPrimary,
                  ),
                ),
                title: const Text(
                  'Service Desk & AMC Bookings',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Book installation, filter change, TDS check',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ServiceDeskScreen(asPage: true),
                  ),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFDCFCE7),
                  child: Icon(
                    Icons.receipt_long_rounded,
                    color: AppTheme.successGreen,
                  ),
                ),
                title: const Text(
                  'My Orders & Digital Invoices',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Track shipments & download GST invoices',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => onSwitchTab?.call(2),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFFFEDD5),
                  child: Icon(
                    Icons.science_rounded,
                    color: AppTheme.ctaOrange,
                  ),
                ),
                title: const Text(
                  'Area TDS Water Recommender',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Find best RO/UV purifier for your water TDS',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  if (onSwitchTab != null) {
                    onSwitchTab!(1);
                  } else {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            const TdsRecommenderScreen(asPage: true),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // Dark Mode & Sign Out
        GlassCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              SwitchListTile.adaptive(
                secondary: Icon(
                  themeProvider.isDarkMode
                      ? Icons.dark_mode_rounded
                      : Icons.light_mode_rounded,
                  color: AppTheme.aquaPrimary,
                ),
                title: const Text(
                  'Dark Mode',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  themeProvider.isDarkMode
                      ? 'Slate dark appearance enabled'
                      : 'Clean off-white commercial theme',
                ),
                value: themeProvider.isDarkMode,
                onChanged: (_) => themeProvider.toggleTheme(),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(
                  Icons.logout_rounded,
                  color: Colors.redAccent,
                ),
                title: const Text(
                  'Sign Out',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Colors.redAccent,
                  ),
                ),
                onTap: () async => auth.signOut(),
              ),
            ],
          ),
        ),
      ],
    );

    return SingleChildScrollView(
      padding: pad,
      child: isDesktop
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: leftProfileColumn),
                const SizedBox(width: 24),
                Expanded(flex: 7, child: rightActionsColumn),
              ],
            )
          : Column(
              children: [
                leftProfileColumn,
                const SizedBox(height: 14),
                rightActionsColumn,
              ],
            ),
    );
  }
}
