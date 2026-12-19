import 'dart:math' as math;
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth, FirebaseAuthException;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/currency_formatter.dart';
import '../models/app_user.dart';
import '../providers/auth_provider.dart';

/// Style 14: Compact Floating Sheet Mobile UI for AquaPure Customer & Dealer
/// authentication and registration.
class AuthScreen extends StatefulWidget {
  final UserRole initialRole;
  final bool initialIsSignup;
  final bool allowBack;

  const AuthScreen({
    super.key,
    this.initialRole = UserRole.customer,
    this.initialIsSignup = false,
    this.allowBack = false,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _shopNameController = TextEditingController();
  final _gstinController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _referralController = TextEditingController();

  late final AnimationController _waveController;
  late bool _isSignup;
  bool _obscurePassword = true;
  bool _showBenefitsPanel = true;
  late UserRole _selectedRole;

  static const Color _oceanBlue = Color(0xFF0284C7);
  static const Color _deepOcean = Color(0xFF0369A1);
  static const Color _slateDark = Color(0xFF0F172A);
  static const Color _slateMuted = Color(0xFF64748B);
  static const Color _borderSlate = Color(0xFFCBD5E1);

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.initialRole == UserRole.dealer
        ? UserRole.dealer
        : UserRole.customer;
    _isSignup = widget.initialIsSignup;
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat();
  }

  @override
  void dispose() {
    _waveController.dispose();
    _nameController.dispose();
    _shopNameController.dispose();
    _gstinController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _referralController.dispose();
    super.dispose();
  }

  InputDecoration _fieldDecoration({
    required String hint,
    required IconData icon,
    String? helper,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      helperText: helper,
      helperMaxLines: 2,
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      hintStyle: const TextStyle(
        color: Color(0xFF94A3B8),
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
      ),
      helperStyle: const TextStyle(
        color: _deepOcean,
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ),
      errorStyle: const TextStyle(fontSize: 11, height: 1.1),
      prefixIcon: Icon(icon, color: _slateMuted, size: 19),
      prefixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 44),
      suffixIcon: suffixIcon,
      suffixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 44),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      constraints: const BoxConstraints(minHeight: 46),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _borderSlate, width: 1.0),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _borderSlate, width: 1.0),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _oceanBlue, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    auth.clearError();

    final bool ok;
    if (_isSignup) {
      ok = await auth.signUp(
        name: _nameController.text,
        email: _emailController.text,
        phone: _phoneController.text,
        password: _passwordController.text,
        role: _selectedRole,
        appliedReferralCode: _referralController.text,
        shopName: _selectedRole == UserRole.dealer
            ? _shopNameController.text
            : null,
        gstin:
            _selectedRole == UserRole.dealer ? _gstinController.text : null,
      );
    } else {
      ok = await auth.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
    }

    if (!mounted) return;
    if (ok) {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } else if (auth.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.errorMessage!),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _showForgotPasswordDialog() async {
    final resetEmailCtrl =
        TextEditingController(text: _emailController.text.trim());
    String? sentMessage;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        var sending = false;
        String? errorText;
        return StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: const Text(
              'Reset Password',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: _slateDark,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Enter your registered email address and we will send a password reset link.',
                  style: TextStyle(fontSize: 13, color: _slateMuted),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: resetEmailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(fontSize: 13.5, color: _slateDark),
                  decoration: _fieldDecoration(
                    hint: 'you@example.com',
                    icon: Icons.email_outlined,
                  ),
                ),
                if (errorText != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    errorText!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.redAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: sending ? null : () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _oceanBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: sending
                    ? null
                    : () async {
                        final email = resetEmailCtrl.text.trim();
                        if (!email.contains('@')) {
                          setDialogState(
                            () => errorText = 'Enter a valid email address.',
                          );
                          return;
                        }
                        setDialogState(() {
                          sending = true;
                          errorText = null;
                        });
                        try {
                          await FirebaseAuth.instance
                              .sendPasswordResetEmail(email: email);
                          sentMessage =
                              'Password reset link sent to $email.';
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        } on FirebaseAuthException catch (e) {
                          setDialogState(() {
                            sending = false;
                            errorText =
                                e.message ?? 'Could not send reset email.';
                          });
                        } catch (_) {
                          setDialogState(() {
                            sending = false;
                            errorText = 'Could not send reset email.';
                          });
                        }
                      },
                child: sending
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Send Link',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
              ),
            ],
          ),
        );
      },
    );

    resetEmailCtrl.dispose();
    if (!mounted || sentMessage == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF059669),
        content: Text(
          sentMessage!,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _buildCurvedTopHeader(BuildContext context, double headerHeight) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        bottom: Radius.circular(32),
      ),
      child: Container(
        width: double.infinity,
        height: headerHeight,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: [0.0, 0.55, 1.0],
            colors: [
              Color(0xFFE0F2FE),
              Color(0xFFBAE6FD),
              Color(0xFF7DD3FC),
            ],
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _waveController,
                builder: (_, __) => CustomPaint(
                  painter: _HeaderWaterWavePainter(
                    phase: _waveController.value * 2 * math.pi,
                  ),
                ),
              ),
            ),
          SafeArea(
            bottom: false,
            child: Stack(
              children: [
                if (widget.allowBack)
                  Positioned(
                    top: 6,
                    left: 8,
                    child: Material(
                      color: Colors.white.withValues(alpha: 0.72),
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: 'Back to Storefront',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: _slateDark,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                Align(
                  alignment: Alignment.center,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 34),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFF0284C7), Color(0xFF0369A1)],
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.85),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _oceanBlue.withValues(alpha: 0.34),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: const Stack(
                            alignment: Alignment.center,
                            children: [
                              Padding(
                                padding: EdgeInsets.only(top: 2, right: 2),
                                child: Icon(
                                  Icons.water_drop_rounded,
                                  color: Colors.white,
                                  size: 31,
                                ),
                              ),
                              Positioned(
                                top: 9,
                                right: 9,
                                child: Icon(
                                  Icons.auto_awesome,
                                  color: Colors.white,
                                  size: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        RichText(
                          text: const TextSpan(
                            style: TextStyle(
                              fontSize: 27,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.6,
                              height: 1.05,
                            ),
                            children: [
                              TextSpan(
                                text: 'Aqua',
                                style: TextStyle(color: _slateDark),
                              ),
                              TextSpan(
                                text: 'Pure',
                                style: TextStyle(color: _deepOcean),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: const Text(
                            'RO • UV • Smart Water',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: _deepOcean,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }

  Widget _buildFloatingAuthSheet(AuthProvider auth) {
    final isDealer = _selectedRole == UserRole.dealer;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 18),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140F172A),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Segmented Role Switcher Pill
            _RoleSegmentedSwitcher(
              selectedRole: _selectedRole,
              onChanged: (role) {
                auth.clearError();
                setState(() => _selectedRole = role);
              },
            ),
            const SizedBox(height: 16),
            Text(
              _isSignup
                  ? (isDealer ? 'Partner Registration' : 'Create Account')
                  : (isDealer ? 'Dealer Partner Sign In' : 'Welcome Back'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: _slateDark,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              _isSignup
                  ? (isDealer
                      ? 'Register your agency for B2B wholesale rates'
                      : 'Sign up for smart RO care & bonus rewards')
                  : (isDealer
                      ? 'Access wholesale pricing & GST invoices'
                      : 'Sign in to manage purifiers & orders'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                color: _slateMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 16),
            if (_isSignup) ...[
              if (isDealer) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.hourglass_top_rounded,
                        size: 16,
                        color: Color(0xFFB45309),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Dealer accounts start as Pending Approval until verified by Admin.',
                          style: TextStyle(
                            color: Color(0xFF92400E),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: _slateDark,
                ),
                decoration: _fieldDecoration(
                  hint: isDealer ? 'Owner Full Name' : 'Full Name',
                  icon: Icons.person_outline_rounded,
                ),
                validator: (v) => (v == null || v.trim().length < 2)
                    ? 'Enter your full name'
                    : null,
              ),
              if (isDealer) ...[
                const SizedBox(height: 10),
                TextFormField(
                  controller: _shopNameController,
                  textCapitalization: TextCapitalization.words,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: _slateDark,
                  ),
                  decoration: _fieldDecoration(
                    hint: 'Shop / Agency Name',
                    icon: Icons.business_outlined,
                  ),
                  validator: (v) =>
                      isDealer && (v == null || v.trim().length < 2)
                          ? 'Enter your shop or agency name'
                          : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _gstinController,
                  textCapitalization: TextCapitalization.characters,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: _slateDark,
                  ),
                  decoration: _fieldDecoration(
                    hint: 'GSTIN (Optional)',
                    icon: Icons.badge_outlined,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: _slateDark,
                ),
                decoration: _fieldDecoration(
                  hint: 'Mobile Number',
                  icon: Icons.phone_outlined,
                ),
                validator: (v) => (v == null || v.trim().length < 10)
                    ? 'Enter a valid 10-digit mobile number'
                    : null,
              ),
              const SizedBox(height: 10),
            ],
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: _slateDark,
              ),
              decoration: _fieldDecoration(
                hint: 'Email Address',
                icon: Icons.email_outlined,
              ),
              validator: (v) {
                if (v == null || !v.contains('@')) {
                  return 'Enter a valid email address';
                }
                return null;
              },
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: _slateDark,
              ),
              decoration: _fieldDecoration(
                hint: 'Password',
                icon: Icons.lock_outline_rounded,
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: _slateMuted,
                    size: 19,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              validator: (v) => (v == null || v.length < 6)
                  ? 'Minimum 6 characters required'
                  : null,
            ),
            if (_isSignup) ...[
              const SizedBox(height: 10),
              TextFormField(
                controller: _referralController,
                textCapitalization: TextCapitalization.characters,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: _slateDark,
                ),
                decoration: _fieldDecoration(
                  hint: 'Referral Code (Optional)',
                  helper:
                      'Earn ${AppFormatters.inr(AppConstants.signupBonusAmount)} signup + ${AppFormatters.inr(AppConstants.referralRewardAmount)} referral bonus',
                  icon: Icons.card_giftcard_rounded,
                ),
              ),
            ],
            if (!_isSignup) ...[
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: _oceanBlue,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: _showForgotPasswordDialog,
                  child: const Text(
                    'Forgot Password?',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
            ] else
              const SizedBox(height: 16),
            // Primary CTA button (height: 46, borderRadius: 12)
            SizedBox(
              height: 46,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _oceanBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: auth.isBusy ? null : _submit,
                child: auth.isBusy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _isSignup ? 'Create Account' : 'Sign In',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 14),
            // Compact Interactive Role Benefits Chips
            Row(
              children: [
                Expanded(
                  child: _BenefitChip(
                    icon: isDealer
                        ? Icons.percent_rounded
                        : Icons.home_repair_service_outlined,
                    label: isDealer
                        ? 'Flat 30% Wholesale'
                        : 'Free Doorstep Install',
                    active: _showBenefitsPanel,
                    onTap: () => setState(
                      () => _showBenefitsPanel = !_showBenefitsPanel,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _BenefitChip(
                    icon: isDealer
                        ? Icons.local_shipping_outlined
                        : Icons.auto_awesome_outlined,
                    label: isDealer
                        ? 'Bulk Priority Dispatch'
                        : 'Instant TDS AI',
                    active: _showBenefitsPanel,
                    onTap: () => setState(
                      () => _showBenefitsPanel = !_showBenefitsPanel,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Center(
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => setState(
                  () => _showBenefitsPanel = !_showBenefitsPanel,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Text(
                    _showBenefitsPanel
                        ? 'Hide Role Benefits ▴'
                        : 'View Full Role Benefits ▾',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: _oceanBlue,
                    ),
                  ),
                ),
              ),
            ),
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 240),
              sizeCurve: Curves.easeOutCubic,
              firstCurve: Curves.easeOut,
              secondCurve: Curves.easeIn,
              crossFadeState: _showBenefitsPanel
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              firstChild: const SizedBox.shrink(),
              secondChild: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: _RoleBenefitsDetailsPanel(
                  isDealer: isDealer,
                  onCollapse: () => setState(() => _showBenefitsPanel = false),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Sign Up / Sign In Toggle Link
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  _isSignup
                      ? 'Already have an account? '
                      : "Don't have an account? ",
                  style: const TextStyle(
                    fontSize: 13,
                    color: _slateMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    auth.clearError();
                    setState(() => _isSignup = !_isSignup);
                  },
                  child: Text(
                    _isSignup ? 'Sign In' : 'Sign Up',
                    style: const TextStyle(
                      fontSize: 13,
                      color: _oceanBlue,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final viewportHeight = constraints.maxHeight;
          final headerHeight = (viewportHeight * 0.34).clamp(215.0, 275.0);

          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: viewportHeight),
              child: IntrinsicHeight(
                child: Stack(
                  children: [
                    _buildCurvedTopHeader(context, headerHeight),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(height: headerHeight - 36),
                        Expanded(
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 456),
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 24),
                                child: _buildFloatingAuthSheet(auth),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HeaderWaterWavePainter extends CustomPainter {
  final double phase;

  const _HeaderWaterWavePainter({required this.phase});

  void _paintWave({
    required Canvas canvas,
    required Size size,
    required double baseHeightRatio,
    required double amplitude,
    required double frequency,
    required double phaseShift,
    required Color color,
  }) {
    final path = Path()..moveTo(0, size.height);
    final baseY = size.height * baseHeightRatio;
    for (double x = 0; x <= size.width; x += 2) {
      final t = (x / size.width) * 2 * math.pi * frequency + phase + phaseShift;
      final y = baseY + math.sin(t) * amplitude;
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Back translucent ocean wave
    _paintWave(
      canvas: canvas,
      size: size,
      baseHeightRatio: 0.56,
      amplitude: 14,
      frequency: 1.35,
      phaseShift: 0.0,
      color: const Color(0xFF0284C7).withValues(alpha: 0.22),
    );
    // Mid sky-cyan wave moving in harmonic offset
    _paintWave(
      canvas: canvas,
      size: size,
      baseHeightRatio: 0.66,
      amplitude: 12,
      frequency: 1.7,
      phaseShift: 1.9,
      color: const Color(0xFF38BDF8).withValues(alpha: 0.34),
    );
    // Front gentle ocean wave crest
    _paintWave(
      canvas: canvas,
      size: size,
      baseHeightRatio: 0.78,
      amplitude: 9,
      frequency: 2.0,
      phaseShift: 3.4,
      color: const Color(0xFF0284C7).withValues(alpha: 0.42),
    );
  }

  @override
  bool shouldRepaint(covariant _HeaderWaterWavePainter oldDelegate) =>
      oldDelegate.phase != phase;
}

class _RoleSegmentedSwitcher extends StatelessWidget {
  final UserRole selectedRole;
  final ValueChanged<UserRole> onChanged;

  const _RoleSegmentedSwitcher({
    required this.selectedRole,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isCustomer = selectedRole != UserRole.dealer;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentPill(
              icon: Icons.person_outline_rounded,
              label: 'Customer',
              selected: isCustomer,
              onTap: () => onChanged(UserRole.customer),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _SegmentPill(
              icon: Icons.storefront_rounded,
              label: 'Dealer Partner',
              selected: !isCustomer,
              onTap: () => onChanged(UserRole.dealer),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentPill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0284C7) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x280284C7),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? Colors.white : const Color(0xFF64748B),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : const Color(0xFF475569),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BenefitChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _BenefitChip({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? const Color(0xFFE0F2FE) : const Color(0xFFF0F9FF),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active
                  ? const Color(0xFF0284C7)
                  : const Color(0xFFBAE6FD),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: const Color(0xFF0284C7),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.2,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0369A1),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleBenefitsDetailsPanel extends StatelessWidget {
  final bool isDealer;
  final VoidCallback onCollapse;

  const _RoleBenefitsDetailsPanel({
    required this.isDealer,
    required this.onCollapse,
  });

  @override
  Widget build(BuildContext context) {
    final bullets = isDealer
        ? const [
            'Flat 30% Wholesale Partner Margin on all 52 AquaPure SKUs',
            'Priority Bulk Order Dispatch (Qty 5+) with GST Tax Invoicing',
            'Dedicated B2B Partner Portal, Live Stock & Territory Support',
          ]
        : const [
            'Free Doorstep Installation & Live TDS Calibration within 24 hrs',
            'Instant TDS AI Water Purifier Finder & Digital Warranty Card',
            '₹500 Referral Wallet Cashback + 1-Tap AMC Service Booking',
          ];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                isDealer
                    ? Icons.storefront_rounded
                    : Icons.verified_user_outlined,
                size: 15,
                color: const Color(0xFF0284C7),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isDealer
                      ? 'Dealer Partner Benefits'
                      : 'Customer Benefits',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              InkWell(
                onTap: onCollapse,
                borderRadius: BorderRadius.circular(8),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Text(
                    '▴',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...bullets.map(
            (text) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '✓',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF059669),
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      text,
                      style: const TextStyle(
                        fontSize: 11.8,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
