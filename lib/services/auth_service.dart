import 'package:firebase_auth/firebase_auth.dart';

class AuthException implements Exception {
  const AuthException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

class AuthService {
  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  User? get currentUser => _auth.currentUser;

  String? get currentUid => _auth.currentUser?.uid;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<User> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthException('Gagal masuk. Silakan coba lagi.');
      }
      return user;
    } on AuthException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapErrorMessage(e), code: e.code);
    } catch (_) {
      throw const AuthException('Terjadi kesalahan saat login. Coba lagi.');
    }
  }

  Future<User> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthException('Gagal membuat akun. Silakan coba lagi.');
      }

      final trimmedName = name.trim();
      if (trimmedName.isNotEmpty) {
        try {
          await user.updateDisplayName(trimmedName);
          await user.reload();
        } catch (_) {
          // Akun sudah dibuat; kegagalan simpan nama tidak menggagalkan registrasi.
        }
      }

      return _auth.currentUser ?? user;
    } on AuthException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapErrorMessage(e), code: e.code);
    } catch (_) {
      throw const AuthException(
        'Terjadi kesalahan saat mendaftarkan akun. Coba lagi.',
      );
    }
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapErrorMessage(e), code: e.code);
    } catch (_) {
      throw const AuthException(
        'Gagal mengirim email reset password. Coba lagi.',
      );
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  String _mapErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'Email atau password salah.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan.';
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan langsung login.';
      case 'weak-password':
      case 'password-does-not-meet-requirements':
        return 'Password terlalu lemah (minimal 6 karakter).';
      case 'operation-not-allowed':
        return 'Metode login Email/Password belum diaktifkan di Firebase Console.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Tunggu beberapa saat lalu coba lagi.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Periksa jaringan lalu coba lagi.';
      case 'channel-error':
        return 'Email dan password wajib diisi dengan benar.';
      default:
        return e.message ?? 'Autentikasi gagal (${e.code}).';
    }
  }
}