import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import '../services/auth_service.dart';

class AuthController extends GetxController {
  AuthController({AuthService? authService})
      : _authService = authService ?? AuthService();

  final AuthService _authService;

  final Rxn<User> currentUser = Rxn<User>();
  final RxBool isLoading = false.obs;
  final RxnString errorMessage = RxnString();

  StreamSubscription<User?>? _authSubscription;

  bool get isLoggedIn => currentUser.value != null;

  String? get uid => currentUser.value?.uid;

  String get displayName {
    final name = currentUser.value?.displayName?.trim();
    if (name != null && name.isNotEmpty) return name;

    final email = currentUser.value?.email;
    if (email != null && email.contains('@')) {
      return email.split('@').first;
    }
    return 'Pengguna';
  }

  @override
  void onInit() {
    super.onInit();
    currentUser.value = _authService.currentUser;
    _authSubscription = _authService.authStateChanges.listen((user) {
      currentUser.value = user;
    });
  }

  @override
  void onClose() {
    _authSubscription?.cancel();
    super.onClose();
  }

  void clearError() {
    errorMessage.value = null;
  }

  Future<void> checkInitialSession() async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final user = _authService.currentUser;
    currentUser.value = user;

    if (user != null) {
      Get.offAllNamed(AppRoutes.main);
    } else {
      Get.offAllNamed(AppRoutes.login);
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final user = await _authService.signIn(
        email: email,
        password: password,
      );
      currentUser.value = user;
      Get.offAllNamed(AppRoutes.main);
      return true;
    } on AuthException catch (e) {
      errorMessage.value = e.message;
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final user = await _authService.signUp(
        name: name,
        email: email,
        password: password,
      );
      currentUser.value = user;
      Get.offAllNamed(AppRoutes.main);
      return true;
    } on AuthException catch (e) {
      errorMessage.value = e.message;
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      await _authService.sendPasswordReset(email);
      return true;
    } on AuthException catch (e) {
      errorMessage.value = e.message;
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout() async {
    isLoading.value = true;
    try {
      await _authService.signOut();
      currentUser.value = null;
      errorMessage.value = null;
      Get.offAllNamed(AppRoutes.login);
    } finally {
      isLoading.value = false;
    }
  }
}