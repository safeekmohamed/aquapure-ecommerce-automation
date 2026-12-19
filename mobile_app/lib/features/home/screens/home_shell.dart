import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../admin/screens/admin_screen.dart';
import '../../auth/models/app_user.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/screens/auth_screen.dart';
import '../../cart_checkout/providers/cart_provider.dart';
import '../../cart_checkout/screens/cart_screen.dart';
import '../../catalog/providers/catalog_provider.dart';
import '../../catalog/screens/catalog_screen.dart';
import '../../orders/screens/orders_screen.dart';
import '../../profile/screens/profile_screen.dart';
import '../../service_desk/screens/service_desk_screen.dart';
import '../../tds_recommender/screens/tds_recommender_screen.dart';

/// Design #1 Royal Blue (`#2874F0`) Header Shell with:
/// - `76px` tall Desktop Top Bar (`50px` Search Bar, Hamburger Drawer toggle,
///   Cart badge, Night Mode icon, and dynamic `"Hi, <Name> ▾"` Profile Pill)
/// - Interactive Slide-Out Sidebar `Drawer` on both Desktop & Mobile
/// - Clean 2-tier mobile header + Bottom Navigation Bar
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final _searchController = TextEditingController();
  int _currentIndex = 0;
  bool _customerViewOverride = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _switchTab(int index) {
    setState(() => _currentIndex = index);
  }

  void _openAdminDashboard() {
    final user = context.read<AuthProvider>().user;
    if (user == null || !user.isAdmin) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AdminScreen(),
      ),
    );
  }

  void _openAuthPortal({required UserRole role, bool isSignup = false}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AuthScreen(
          initialRole: role,
          initialIsSignup: isSignup,
          allowBack: true,
        ),
      ),
    );
  }

  void _showDealerPortalDialog() {
    final user = context.read<AuthProvider>().user;
    if (user == null) {
      _openAuthPortal(role: UserRole.dealer, isSignup: true);
      return;
    }

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.storefront_rounded, color: AppTheme.aquaPrimary),
            SizedBox(width: 8),
            Text('AquaPure Dealer Portal'),
          ],
        ),
        content: Text(
          user.isApprovedDealer
              ? 'Your Dealer account is APPROVED.\n\nYou enjoy 30% lower wholesale pricing across all 52+ products with a bulk minimum quantity of 5 units.'
              : user.isPendingDealer
                  ? 'Your Dealer account is currently PENDING APPROVAL.\n\nYou see Retail pricing until verified by AquaPure Admin, after which 30% lower Wholesale pricing (min qty 5) unlocks automatically.'
                  : 'Signed in as ${user.role.label} (${user.email}).\n\nWant 30% wholesale bulk margins? Open the Dealer Partner Portal to sign in or register your agency.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
          OutlinedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _openAuthPortal(
                role: UserRole.dealer,
                isSignup: !user.isDealer,
              );
            },
            child: Text(
              user.isDealer ? 'Switch Account' : 'Dealer Partner Portal',
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _switchTab(4);
            },
            child: const Text('Open Profile'),
          ),
        ],
      ),
    );
  }

  void _showCustomerPortalDialog() {
    final auth = context.read<AuthProvider>();
    final user = auth.user;
    if (user == null) {
      _openAuthPortal(role: UserRole.customer);
      return;
    }

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.verified_user_rounded, color: AppTheme.aquaPrimary),
            SizedBox(width: 8),
            Text('Customer Account'),
          ],
        ),
        content: Text(
          'Signed in as ${user.name}\nEmail: ${user.email}\nRole: ${user.role.label}\nReferral Code: ${user.referralCode}\nBonus Wallet: ${AppFormatters.inr(user.bonusBalance)}',
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await auth.signOut();
            },
            child: const Text(
              'Sign Out',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
          OutlinedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _openAuthPortal(role: UserRole.customer);
            },
            child: const Text('Switch Customer'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _switchTab(4);
            },
            child: const Text('My Profile'),
          ),
        ],
      ),
    );
  }

  void _showProfileModal(AppUser? user) {
    if (user == null) {
      _switchTab(4);
      return;
    }

    final auth = context.read<AuthProvider>();
    final firstName = user.name.trim().split(RegExp(r'\s+')).first;
    final initials = user.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .take(2)
        .map((e) => e[0].toUpperCase())
        .join();

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppTheme.aquaPrimary,
                  child: Text(
                    initials.isEmpty ? 'AP' : initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 17,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hi, $firstName',
                        style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      Text(
                        user.email,
                        style: Theme.of(ctx).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.aquaPrimary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    user.isDealer
                        ? (user.isApproved ? 'Dealer' : 'Pending Dealer')
                        : user.role.label,
                    style: const TextStyle(
                      color: AppTheme.aquaPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.card_giftcard_rounded,
                color: AppTheme.ctaOrange,
              ),
              title: Text(
                'Referral Code: ${user.referralCode}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                'Bonus Wallet: ${AppFormatters.inr(user.bonusBalance)}',
              ),
              trailing: IconButton(
                icon: const Icon(Icons.copy_rounded),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: user.referralCode));
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Copied ${user.referralCode}')),
                  );
                },
              ),
            ),
            const Divider(height: 12),
            Consumer<ThemeProvider>(
              builder: (themeCtx, themeProv, _) => SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(
                  themeProv.isDarkMode
                      ? Icons.dark_mode_rounded
                      : Icons.light_mode_rounded,
                  size: 20,
                  color: themeProv.isDarkMode
                      ? AppTheme.brandYellow
                      : AppTheme.aquaPrimary,
                ),
                title: const Text(
                  'Dark Mode',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  themeProv.isDarkMode ? 'Dark theme ON' : 'Light theme ON',
                  style: const TextStyle(fontSize: 11.5),
                ),
                value: themeProv.isDarkMode,
                onChanged: (_) => themeProv.toggleTheme(),
              ),
            ),
            const Divider(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.receipt_long_rounded, size: 20),
              title: const Text(
                'My Orders & Tracking',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
              trailing: const Icon(Icons.chevron_right_rounded, size: 18),
              onTap: () {
                Navigator.of(ctx).pop();
                _switchTab(2);
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.person_outline_rounded, size: 20),
              title: const Text(
                'Open Full Profile Screen',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
              trailing: const Icon(Icons.chevron_right_rounded, size: 18),
              onTap: () {
                Navigator.of(ctx).pop();
                _switchTab(4);
              },
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.redAccent,
                  side: const BorderSide(color: Colors.redAccent),
                ),
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  await auth.signOut();
                },
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Sign Out'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar(CatalogProvider catalog) {
    return Container(
      height: 42,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: const Color(0xFF0284C7),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0284C7).withValues(alpha: 0.14),
            blurRadius: 6,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          const Icon(
            Icons.search_rounded,
            color: Color(0xFF0284C7),
            size: 19,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _searchController,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: Color(0xFF0F172A),
              ),
              onChanged: (value) {
                catalog.setSearchQuery(value);
                if (_currentIndex != 0 && value.isNotEmpty) {
                  _switchTab(0);
                }
              },
              decoration: const InputDecoration(
                hintText:
                    'Search RO Purifiers, Copper Filters, Booster Pumps...',
                hintStyle: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF475569),
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (catalog.searchQuery.isNotEmpty)
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(
                Icons.close_rounded,
                size: 17,
                color: Color(0xFF475569),
              ),
              onPressed: () {
                _searchController.clear();
                catalog.setSearchQuery('');
              },
            ),
        ],
      ),
    );
  }

  Widget _buildBrandLogo(bool isDark) {
    return InkWell(
      onTap: () => _switchTab(0),
      borderRadius: BorderRadius.circular(11),
      child: Container(
        padding: const EdgeInsets.fromLTRB(3, 2, 10, 2),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.12)
                : const Color(0xFFE2E8F0),
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF0284C7), Color(0xFF0369A1)],
                ),
                borderRadius: BorderRadius.circular(9),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0284C7).withValues(alpha: 0.30),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Stack(
                alignment: Alignment.center,
                children: [
                  Padding(
                    padding: EdgeInsets.only(top: 1, right: 2),
                    child: Icon(
                      Icons.water_drop_rounded,
                      color: Colors.white,
                      size: 19,
                    ),
                  ),
                  Positioned(
                    top: 5,
                    right: 4,
                    child: Icon(
                      Icons.auto_awesome,
                      color: Colors.white,
                      size: 9,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.35,
                      height: 1.05,
                    ),
                    children: [
                      TextSpan(
                        text: 'Aqua',
                        style: TextStyle(
                          color:
                              isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                      const TextSpan(
                        text: 'Pure',
                        style: TextStyle(color: Color(0xFF0284C7)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  'RO • UV',
                  style: TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    height: 1.0,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static const List<String> _allCategoryOptions = [
    'All',
    'RO Purifiers',
    'UV+UF',
    'Copper RO',
    'Dispensers',
    'Booster Pumps',
    'Filter Kits',
    'Spares',
  ];

  Widget _buildAllCategoriesDropdown(CatalogProvider catalog, bool isDark) {
    const primaryText = Colors.white;
    final bgColor = Colors.white.withValues(alpha: 0.12);
    final borderColor = Colors.white.withValues(alpha: 0.22);
    final label = catalog.selectedCategory == 'All'
        ? 'All Categories'
        : catalog.selectedCategory;

    return PopupMenuButton<String>(
      tooltip: 'Filter by Category',
      onSelected: (selected) {
        catalog.setCategory(selected);
        if (_currentIndex != 0) {
          _switchTab(0);
        }
      },
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      itemBuilder: (ctx) => _allCategoryOptions.map((cat) {
        final isSelected = catalog.selectedCategory == cat;
        return PopupMenuItem<String>(
          value: cat,
          height: 36,
          child: Row(
            children: [
              Icon(
                isSelected
                    ? Icons.check_circle_rounded
                    : Icons.circle_outlined,
                size: 15,
                color: isSelected
                    ? const Color(0xFF0284C7)
                    : const Color(0xFF64748B),
              ),
              const SizedBox(width: 8),
              Text(
                cat == 'All' ? 'All Categories' : cat,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      }).toList(),
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.category_outlined,
              size: 15,
              color: primaryText,
            ),
            const SizedBox(width: 5),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 112),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: primaryText,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ),
            const SizedBox(width: 2),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: primaryText,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfilePill(AppUser? user, bool isDark) {
    const primaryText = Colors.white;
    final bgColor = Colors.white.withValues(alpha: 0.12);
    final borderColor = Colors.white.withValues(alpha: 0.22);

    if (user == null) {
      return InkWell(
        onTap: () => _switchTab(4),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: borderColor),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.person_outline_rounded,
                size: 17,
                color: primaryText,
              ),
              SizedBox(width: 5),
              Text(
                'Login',
                style: TextStyle(
                  color: primaryText,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final firstName = user.name.trim().split(RegExp(r'\s+')).first;
    final initial = firstName.isNotEmpty ? firstName[0].toUpperCase() : 'A';

    return InkWell(
      onTap: () => _showProfileModal(user),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 11,
              backgroundColor: const Color(0xFF0284C7),
              child: Text(
                initial,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                ),
              ),
            ),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 110),
              child: Text(
                '$firstName ▾',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: primaryText,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartButton(CartProvider cart, {required bool isDesktop}) {
    return InkWell(
      onTap: () {
        if (isDesktop) {
          _switchTab(5);
        } else {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const CartScreen(asPage: true),
            ),
          );
        }
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF97316),
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFF97316).withValues(alpha: 0.28),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Badge(
              backgroundColor: const Color(0xFF0F172A),
              textColor: Colors.white,
              isLabelVisible: cart.itemCount > 0,
              label: Text(
                '${cart.itemCount}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 10,
                ),
              ),
              child: const Icon(
                Icons.shopping_cart_rounded,
                size: 18,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 7),
            const Text(
              'Cart',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebarDrawer(AppUser? user, AuthProvider auth) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
              decoration: const BoxDecoration(gradient: AppTheme.brandGradient),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.brandYellow,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.water_drop_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.name ?? 'AquaPure Guest',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              user?.email ?? 'Sign in to sync orders',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.88),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (user != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${user.role.label} • Ref: ${user.referralCode}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _DrawerNavTile(
                    icon: Icons.home_rounded,
                    label: 'Home',
                    selected: _currentIndex == 0,
                    onTap: () {
                      Navigator.of(context).pop();
                      _switchTab(0);
                    },
                  ),
                  _DrawerNavTile(
                    icon: Icons.person_outline_rounded,
                    label: 'Customer Login',
                    onTap: () {
                      Navigator.of(context).pop();
                      _showCustomerPortalDialog();
                    },
                  ),
                  _DrawerNavTile(
                    icon: Icons.storefront_rounded,
                    label: 'Dealer Portal',
                    onTap: () {
                      Navigator.of(context).pop();
                      _showDealerPortalDialog();
                    },
                  ),
                  _DrawerNavTile(
                    icon: Icons.science_rounded,
                    label: 'TDS AI Check',
                    selected: _currentIndex == 1,
                    onTap: () {
                      Navigator.of(context).pop();
                      _switchTab(1);
                    },
                  ),
                  _DrawerNavTile(
                    icon: Icons.receipt_long_rounded,
                    label: 'My Orders',
                    selected: _currentIndex == 2,
                    onTap: () {
                      Navigator.of(context).pop();
                      _switchTab(2);
                    },
                  ),
                  _DrawerNavTile(
                    icon: Icons.build_circle_rounded,
                    label: 'Service & AMC',
                    selected: _currentIndex == 3,
                    onTap: () {
                      Navigator.of(context).pop();
                      _switchTab(3);
                    },
                  ),
                  if (user != null && user.isAdmin) ...[
                    const Divider(height: 16),
                    _DrawerNavTile(
                      icon: Icons.admin_panel_settings_rounded,
                      label: 'Admin Portal',
                      iconColor: const Color(0xFF0284C7),
                      onTap: () {
                        Navigator.of(context).pop();
                        _openAdminDashboard();
                      },
                    ),
                  ],
                ],
              ),
            ),
            if (user != null)
              Container(
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: isDark ? Colors.white12 : Colors.grey.shade200,
                    ),
                  ),
                ),
                child: ListTile(
                  leading: const Icon(
                    Icons.logout_rounded,
                    color: Colors.redAccent,
                  ),
                  title: const Text(
                    'Sign Out',
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: () async {
                    Navigator.of(context).pop();
                    await auth.signOut();
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRow1Navigation(bool isDark, AppUser? user) {
    final isAdmin = user != null && user.isAdmin;
    final isDealerUser = user != null && user.isDealer;
    final inDealerView = isDealerUser && !_customerViewOverride;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      child: Row(
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            tooltip: 'Open Navigation Menu',
            onPressed: () => _scaffoldKey.currentState?.openDrawer(),
            color: Colors.white,
            icon: const Icon(Icons.menu_rounded, size: 22),
          ),
          const SizedBox(width: 4),
          _buildBrandLogo(isDark),
          if (inDealerView) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'DEALER',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.6,
                  color: Color(0xFF0F172A),
                  height: 1.0,
                ),
              ),
            ),
          ],
          const Spacer(),
          if (isAdmin) ...[
            InkWell(
              onTap: _openAdminDashboard,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 11),
                decoration: BoxDecoration(
                  color: const Color(0xFF0284C7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.admin_panel_settings_rounded,
                      size: 15,
                      color: Colors.white,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Admin Portal',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          if (inDealerView)
            Material(
              color: const Color(0xFF0284C7),
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                onTap: () {
                  setState(() => _customerViewOverride = true);
                  _switchTab(0);
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 11),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.storefront_rounded,
                        size: 15,
                        color: Colors.white,
                      ),
                      SizedBox(width: 5),
                      Text(
                        'Customer Store',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Material(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                onTap: () {
                  if (isDealerUser) {
                    setState(() => _customerViewOverride = false);
                    _switchTab(0);
                  } else {
                    _openAuthPortal(role: UserRole.dealer);
                  }
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFFF59E0B),
                      width: 1.2,
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.business_rounded,
                        size: 15,
                        color: Color(0xFFF59E0B),
                      ),
                      SizedBox(width: 5),
                      Text(
                        'Dealer Portal',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRow2SearchAndActions({
    required CatalogProvider catalog,
    required ThemeProvider themeProvider,
    required CartProvider cart,
    required AppUser? user,
    required bool isDesktop,
    required bool isDark,
    required double screenWidth,
  }) {
    final actionButtons = [
      _buildProfilePill(user, isDark),
      const SizedBox(width: 8),
      _buildAllCategoriesDropdown(catalog, isDark),
      const SizedBox(width: 8),
      _buildCartButton(cart, isDesktop: isDesktop),
    ];

    if (screenWidth >= 780) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
        child: Row(
          children: [
            Expanded(child: _buildSearchBar(catalog)),
            const SizedBox(width: 12),
            ...actionButtons,
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSearchBar(catalog),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: actionButtons,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isDesktop = screenWidth >= 800;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final cart = context.watch<CartProvider>();
    final catalog = context.watch<CatalogProvider>();
    final themeProvider = context.watch<ThemeProvider>();

    final pages = <Widget>[
      CatalogScreen(onOpenDealerPortal: _showDealerPortalDialog),
      const TdsRecommenderScreen(),
      const OrdersScreen(),
      const ServiceDeskScreen(),
      ProfileScreen(onSwitchTab: _switchTab),
      const CartScreen(),
    ];

    const headerColor = Color(0xFF0F172A);
    final navIndex = _currentIndex < 5 ? _currentIndex : 0;

    return Scaffold(
      key: _scaffoldKey,
      drawer: _buildSidebarDrawer(user, auth),
      body: Column(
        children: [
          Material(
            elevation: 2,
            shadowColor: Colors.black.withValues(alpha: 0.08),
            color: headerColor,
            child: SafeArea(
              bottom: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildRow1Navigation(isDark, user),
                  _buildRow2SearchAndActions(
                    catalog: catalog,
                    themeProvider: themeProvider,
                    cart: cart,
                    user: user,
                    isDesktop: isDesktop,
                    isDark: isDark,
                    screenWidth: screenWidth,
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _currentIndex,
              children: pages,
            ),
          ),
        ],
      ),
      bottomNavigationBar: isDesktop
          ? null
          : NavigationBar(
              selectedIndex: navIndex,
              onDestinationSelected: _switchTab,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.science_outlined),
                  selectedIcon: Icon(Icons.science_rounded),
                  label: 'TDS AI',
                ),
                NavigationDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  selectedIcon: Icon(Icons.receipt_long_rounded),
                  label: 'Orders',
                ),
                NavigationDestination(
                  icon: Icon(Icons.build_circle_outlined),
                  selectedIcon: Icon(Icons.build_circle_rounded),
                  label: 'Service',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: 'Profile',
                ),
              ],
            ),
    );
  }
}

class _DrawerNavTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color? iconColor;
  final VoidCallback onTap;

  const _DrawerNavTile({
    required this.icon,
    required this.label,
    this.selected = false,
    this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = isDark ? AppTheme.aquaMint : AppTheme.aquaPrimary;

    return ListTile(
      selected: selected,
      selectedTileColor: activeColor.withValues(alpha: 0.12),
      leading: Icon(
        icon,
        color: selected ? activeColor : iconColor,
      ),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          color: selected ? activeColor : null,
        ),
      ),
      onTap: onTap,
    );
  }
}
