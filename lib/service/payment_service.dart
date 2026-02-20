import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';

class PaymentService {
  // 🔵 PIX
  final String pixUrl = "https://us-central1-ywyslot.cloudfunctions.net/createPixPayment";

  // 🟣 CARTÃO
  final String cardUrl = "https://us-central1-ywyslot.cloudfunctions.net/createCardPayment";

  final String withdrawUrl = "https://us-central1-ywyslot.cloudfunctions.net/requestWithdraw";

  // =============================
  // 🔵 CRIAR PIX
  // =============================
  Future<Map<String, dynamic>> createPixPayment({required double amount}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception("Usuário não autenticado");
    }

    final idToken = await user.getIdToken();

    final response = await http.post(
      Uri.parse(pixUrl),
      headers: {"Content-Type": "application/json", "Authorization": "Bearer $idToken"},
      body: jsonEncode({"amount": amount, "email": user.email}),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception("Erro ao gerar PIX: ${response.body}");
    }
  }

  // =============================
  // 🟣 PAGAR COM CARTÃO
  // =============================
  Future<Map<String, dynamic>> createCardPayment({
    required double amount,
    required String token,
    required int installments,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception("Usuário não autenticado");
    }

    final idToken = await user.getIdToken();

    final response = await http.post(
      Uri.parse(cardUrl),
      headers: {"Content-Type": "application/json", "Authorization": "Bearer $idToken"},
      body: jsonEncode({
        "amount": amount,
        "email": user.email,
        "token": token,
        "installments": installments,
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception("Erro ao pagar com cartão: ${response.body}");
    }
  }

  Future<void> requestWithdraw({required double amount, required String pixKey}) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception("Usuário não autenticado");
    }

    final idToken = await user.getIdToken();

    final response = await http.post(
      Uri.parse(withdrawUrl),
      headers: {"Content-Type": "application/json", "Authorization": "Bearer $idToken"},
      body: jsonEncode({"amount": amount, "pixKey": pixKey}),
    );

    if (response.statusCode != 200) {
      throw Exception("Erro ao solicitar saque: ${response.body}");
    }
  }
}
