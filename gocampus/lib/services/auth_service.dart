import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth =
      FirebaseAuth.instance;

  Future<void> sendOtp({
    required String phoneNumber,
    required void Function(String verificationId)
        onCodeSent,
    required void Function(
      FirebaseAuthException error,
    ) onError,
    required void Function(
      UserCredential credential,
    ) onAutoVerified,
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,

      verificationCompleted:
          (PhoneAuthCredential credential) async {
        try {
          final result =
              await _auth.signInWithCredential(
            credential,
          );

          onAutoVerified(result);
        } on FirebaseAuthException catch (e) {
          onError(e);
        }
      },

      verificationFailed:
          (FirebaseAuthException error) {
        onError(error);
      },

      codeSent: (
        String verificationId,
        int? resendToken,
      ) {
        onCodeSent(verificationId);
      },

      codeAutoRetrievalTimeout:
          (String verificationId) {},
    );
  }

  Future<UserCredential> verifyOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    final credential =
        PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );

    return await _auth.signInWithCredential(
      credential,
    );
  }

  User? get currentUser {
    return _auth.currentUser;
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
}