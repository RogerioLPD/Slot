import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;
  bool get isLoggedIn => _auth.currentUser != null;

  Future<bool> isAdmin() async {
    final uid = _auth.currentUser!.uid;
    final doc = await _firestore.collection('users').doc(uid).get();
    return doc.data()?['role'] == 'admin';
  }

  Future<String?> getUserRole() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    final doc = await _firestore.collection('users').doc(user.uid).get();
    if (!doc.exists) return null;
    return doc.data()?['role'];
  }

  // ===============================
  // 🔹 REGISTER
  // ===============================

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    String? couponCode,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = credential.user;
      if (user == null) return false;

      await user.updateDisplayName(name);

      double bonus = 0;

      if (couponCode != null) {
        if (couponCode.toUpperCase() == "VEGAS2024") {
          bonus = 2500;
        } else if (couponCode.toUpperCase() == "WELCOME") {
          bonus = 1500;
        }
      }

      await _firestore.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'name': name,
        'email': email,
        'role': 'user',
        'walletMain': 0.0,
        'walletBonus': bonus,
        'walletLocked': 0.0, // 🔥 ADICIONAR ISSO
        'createdAt': FieldValue.serverTimestamp(),
        'couponUsed': couponCode?.toUpperCase() ?? "",
      });

      return true;
    } catch (e) {
      return false;
    }
  }

  // ===============================
  // 🔹 LOGIN / LOGOUT
  // ===============================

  Future<bool> login({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
  }

  // ===============================
  // 🔹 GET BALANCES
  // ===============================

  Future<Map<String, double>> getUserBalances() async {
    final uid = _auth.currentUser!.uid;
    final doc = await _firestore.collection('users').doc(uid).get();

    final data = doc.data();

    return {
      'main': (data?['walletMain'] ?? 0).toDouble(),
      'bonus': (data?['walletBonus'] ?? 0).toDouble(),
    };
  }

  // ===============================
  // 🔹 DEBIT BET (transaction)
  // ===============================

  Future<void> debitBet(double amount) async {
    final uid = _auth.currentUser!.uid;
    final ref = _firestore.collection('users').doc(uid);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      double main = (snapshot['walletMain'] ?? 0).toDouble();
      double bonus = (snapshot['walletBonus'] ?? 0).toDouble();

      double remaining = amount;

      if (main > 0) {
        final fromMain = remaining <= main ? remaining : main;
        main -= fromMain;
        remaining -= fromMain;
      }

      if (remaining > 0 && bonus > 0) {
        final fromBonus = remaining <= bonus ? remaining : bonus;
        bonus -= fromBonus;
        remaining -= fromBonus;
      }

      if (remaining > 0) {
        throw Exception("Saldo insuficiente");
      }

      transaction.update(ref, {
        'walletMain': main,
        'walletBonus': bonus,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // ===============================
  // 🔹 CREDIT WIN
  // ===============================

  Future<void> creditWin(double toMain, double toBonus) async {
    final uid = _auth.currentUser!.uid;
    final ref = _firestore.collection('users').doc(uid);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      double main = (snapshot['walletMain'] ?? 0).toDouble();
      double bonus = (snapshot['walletBonus'] ?? 0).toDouble();

      transaction.update(ref, {
        'walletMain': main + toMain,
        'walletBonus': bonus + toBonus,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
