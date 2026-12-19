import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/referral_generator.dart';
import '../models/app_user.dart';

/// Manages Firebase Auth sessions and live Firestore user role/approval state.
class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userDocSub;

  AppUser? _user;
  bool _isInitializing = true;
  bool _isBusy = false;
  String? _errorMessage;
  String? _promotedAdminUid;

  AuthProvider() {
    _authSub = _auth.authStateChanges().listen(_onAuthStateChanged);
  }

  AppUser? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isInitializing => _isInitializing;
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;

  bool _isAdminEmail(String? email) =>
      (email ?? '').trim().toLowerCase() == AppConstants.adminEmail;

  Future<void> _ensureAdminRoleInFirestore(User firebaseUser) async {
    final docRef = _firestore
        .collection(AppConstants.usersCollection)
        .doc(firebaseUser.uid);
    final snapshot = await docRef.get();
    if (snapshot.exists && snapshot.data() != null) {
      final data = snapshot.data()!;
      if (data['role'] != UserRole.admin.value) {
        await docRef.set(
          {
            'role': UserRole.admin.value,
            'isApproved': true,
          },
          SetOptions(merge: true),
        );
      }
    } else {
      final adminUser = AppUser(
        uid: firebaseUser.uid,
        name: (firebaseUser.displayName?.trim().isNotEmpty ?? false)
            ? firebaseUser.displayName!.trim()
            : 'AquaPure Admin',
        email: (firebaseUser.email ?? AppConstants.adminEmail).trim(),
        phone: '',
        role: UserRole.admin,
        isApproved: true,
        referralCode: CodeGenerator.referralCode(),
        bonusBalance: AppConstants.signupBonusAmount,
        createdAt: DateTime.now(),
      );
      await docRef.set(adminUser.toMap(), SetOptions(merge: true));
    }
  }

  void _onAuthStateChanged(User? firebaseUser) {
    _userDocSub?.cancel();
    if (firebaseUser == null) {
      _user = null;
      _promotedAdminUid = null;
      _isInitializing = false;
      notifyListeners();
      return;
    }

    final isAdminEmail = _isAdminEmail(firebaseUser.email);

    _userDocSub = _firestore
        .collection(AppConstants.usersCollection)
        .doc(firebaseUser.uid)
        .snapshots()
        .listen(
      (snapshot) {
        if (snapshot.exists && snapshot.data() != null) {
          final data = snapshot.data()!;
          _user = AppUser.fromMap(data, firebaseUser.uid);
          if (isAdminEmail &&
              data['role'] != UserRole.admin.value &&
              _promotedAdminUid != firebaseUser.uid) {
            _promotedAdminUid = firebaseUser.uid;
            unawaited(
              _ensureAdminRoleInFirestore(firebaseUser).catchError((_) {}),
            );
          }
        } else {
          _user = AppUser(
            uid: firebaseUser.uid,
            name: (firebaseUser.displayName?.trim().isNotEmpty ?? false)
                ? firebaseUser.displayName!.trim()
                : (isAdminEmail ? 'AquaPure Admin' : 'AquaPure User'),
            email: firebaseUser.email ?? '',
            phone: '',
            role: isAdminEmail ? UserRole.admin : UserRole.customer,
            isApproved: true,
            referralCode: CodeGenerator.referralCode(),
            bonusBalance: AppConstants.signupBonusAmount,
            createdAt: DateTime.now(),
          );
          if (isAdminEmail && _promotedAdminUid != firebaseUser.uid) {
            _promotedAdminUid = firebaseUser.uid;
            unawaited(
              _ensureAdminRoleInFirestore(firebaseUser).catchError((_) {}),
            );
          }
        }
        _isInitializing = false;
        notifyListeners();
      },
      onError: (_) {
        _isInitializing = false;
        notifyListeners();
      },
    );
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _setBusy(true);
    _errorMessage = null;
    try {
      final cleanEmail = email.trim();
      final credential = await _auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      final signedInUser = credential.user;
      if (signedInUser != null &&
          _isAdminEmail(signedInUser.email ?? cleanEmail)) {
        _promotedAdminUid = signedInUser.uid;
        await _ensureAdminRoleInFirestore(signedInUser).catchError((_) {});
      }
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapAuthError(e);
      return false;
    } catch (e) {
      _errorMessage = 'Login failed: $e';
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> signUp({
    required String name,
    required String email,
    required String phone,
    required String password,
    required UserRole role,
    String? appliedReferralCode,
    String? shopName,
    String? gstin,
  }) async {
    _setBusy(true);
    _errorMessage = null;
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = credential.user!.uid;
      await credential.user!.updateDisplayName(name.trim());

      double initialBonus = AppConstants.signupBonusAmount;
      String? validReferrerCode;

      final cleanRef = appliedReferralCode?.trim().toUpperCase() ?? '';
      if (cleanRef.isNotEmpty) {
        final refQuery = await _firestore
            .collection(AppConstants.usersCollection)
            .where('referralCode', isEqualTo: cleanRef)
            .limit(1)
            .get();

        if (refQuery.docs.isNotEmpty) {
          validReferrerCode = cleanRef;
          initialBonus += AppConstants.referralRewardAmount;

          // Credit referral bonus to the referrer account as well.
          final referrerDoc = refQuery.docs.first.reference;
          await referrerDoc.update({
            'bonusBalance': FieldValue.increment(
              AppConstants.referralRewardAmount,
            ),
          });
        }
      }

      final cleanShop = shopName?.trim();
      final cleanGstin = gstin?.trim().toUpperCase();
      final cleanEmail = email.trim();
      final effectiveRole = _isAdminEmail(cleanEmail) ? UserRole.admin : role;

      final newUser = AppUser(
        uid: uid,
        name: name.trim(),
        email: cleanEmail,
        phone: phone.trim(),
        role: effectiveRole,
        isApproved: effectiveRole != UserRole.dealer,
        referralCode: CodeGenerator.referralCode(),
        referredBy: validReferrerCode,
        shopName: cleanShop != null && cleanShop.isNotEmpty ? cleanShop : null,
        gstin: cleanGstin != null && cleanGstin.isNotEmpty ? cleanGstin : null,
        bonusBalance: initialBonus,
        createdAt: DateTime.now(),
      );

      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .set(newUser.toMap());

      if (effectiveRole == UserRole.admin) {
        _promotedAdminUid = uid;
      }
      _user = newUser;
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapAuthError(e);
      return false;
    } catch (e) {
      _errorMessage = 'Signup failed: $e';
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> deductBonus(double amountUsed) async {
    final current = _user;
    if (current == null || amountUsed <= 0) return;

    final nextBalance =
        (current.bonusBalance - amountUsed).clamp(0.0, double.infinity);

    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(current.uid)
        .update({'bonusBalance': nextBalance});
  }

  Future<void> signOut() async {
    await _auth.signOut();
    _user = null;
    notifyListeners();
  }

  void _setBusy(bool value) {
    _isBusy = value;
    notifyListeners();
  }

  String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-not-found':
      case 'invalid-credential':
        return 'Invalid email or password. Please check your credentials.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password must be at least 6 characters long.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      default:
        return e.message ?? 'Authentication error (${e.code}).';
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _userDocSub?.cancel();
    super.dispose();
  }
}
