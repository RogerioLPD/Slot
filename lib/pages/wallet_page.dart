import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:slot/service/payment_service.dart';
import '../service/auth_service.dart';
import 'package:intl/intl.dart';

class WalletPage extends StatelessWidget {
  WalletPage({super.key});

  final AuthService _authService = AuthService();
  final PaymentService _paymentService = PaymentService();

  // ==============================
  // 💰 MODAL DE DEPÓSITO
  // ==============================
  void _showDepositModal(BuildContext context) {
    final amountController = TextEditingController();
    final formatCurrency = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    // Função para formatar enquanto o usuário digita
    String formatInput(String value) {
      try {
        final cleaned = value.replaceAll(RegExp(r'[^0-9]'), '');
        if (cleaned.isEmpty) return '';
        final number = double.parse(cleaned) / 100; // porque removemos os centavos
        return formatCurrency.format(number);
      } catch (e) {
        return '';
      }
    }

    amountController.addListener(() {
      final text = amountController.text;
      final selection = amountController.selection;

      final formatted = formatInput(text);

      if (text != formatted) {
        amountController.value = TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
        );
      }
    });

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Escolha a forma de pagamento",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),

              TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: "Valor do depósito",
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 20),

              /// 🔵 PIX
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    // Remove símbolos e converte para double
                    final rawText = amountController.text.replaceAll(RegExp(r'[^0-9,]'), '');
                    final amount = double.tryParse(rawText.replaceAll(',', '.'));

                    if (amount == null || amount <= 0) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(const SnackBar(content: Text("Digite um valor válido")));
                      return;
                    }

                    final result = await _paymentService.createPixPayment(amount: amount);

                    Navigator.pop(context);
                    _showPixResult(context, result);
                  },
                  child: const Text("Pagar com PIX"),
                ),
              ),

              const SizedBox(height: 10),

              /// 🟣 CARTÃO (placeholder)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(const SnackBar(content: Text("Cartão ainda não integrado.")));
                  },
                  child: const Text("Pagar com Cartão"),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ==============================
  // 🧾 RESULTADO PIX
  // ==============================
  void _showPixResult(BuildContext context, Map<String, dynamic> data) {
    final qrBase64 = data["qr_code_base64"];
    final qrCode = data["qr_code"];

    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text("Pagamento PIX"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.memory(base64Decode(qrBase64), height: 200),
              const SizedBox(height: 10),
              SelectableText(qrCode),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Fechar")),
          ],
        );
      },
    );
  }

  // ==============================
  // 💸 MODAL DE SAQUE
  // ==============================
  void _showWithdrawModal(BuildContext context, double currentBalance, double lockedBalance) {
    final amountController = TextEditingController();
    final pixKeyController = TextEditingController();
    final formatCurrency = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    // Função para formatar enquanto o usuário digita
    String formatInput(String value) {
      try {
        final cleaned = value.replaceAll(RegExp(r'[^0-9]'), '');
        if (cleaned.isEmpty) return '';
        final number = double.parse(cleaned) / 100; // porque removemos os centavos
        return formatCurrency.format(number);
      } catch (e) {
        return '';
      }
    }

    amountController.addListener(() {
      final text = amountController.text;
      final selection = amountController.selection;

      final formatted = formatInput(text);

      if (text != formatted) {
        amountController.value = TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
        );
      }
    });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            top: 20,
            left: 20,
            right: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Solicitar Saque",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),

              TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: "Valor do saque",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),

              TextField(
                controller: pixKeyController,
                decoration: const InputDecoration(
                  labelText: "Chave PIX para receber",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    // Remove símbolos e converte para double
                    final rawText = amountController.text.replaceAll(RegExp(r'[^0-9,]'), '');
                    final amount = double.tryParse(rawText.replaceAll(',', '.'));

                    final pixKey = pixKeyController.text.trim();

                    if (amount == null || amount <= 0) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(const SnackBar(content: Text("Digite um valor válido")));
                      return;
                    }

                    if (amount > currentBalance) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(const SnackBar(content: Text("Saldo insuficiente")));
                      return;
                    }

                    if (pixKey.isEmpty) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(const SnackBar(content: Text("Informe a chave PIX")));
                      return;
                    }

                    try {
                      await _paymentService.requestWithdraw(amount: amount, pixKey: pixKey);

                      Navigator.pop(context);

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Solicitação enviada com sucesso!")),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text("Erro ao solicitar saque: $e")));
                    }
                  },
                  child: const Text("Enviar Solicitação"),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  // ==============================
  // 🏦 TELA PRINCIPAL
  // ==============================
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final uid = _authService.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(title: const Text("Minha Carteira"), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            /// 💰 SALDO
            StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const CircularProgressIndicator();

                final data = snapshot.data!.data() as Map<String, dynamic>?;

                final main = (data?['walletMain'] ?? 0).toDouble();
                final bonus = (data?['walletBonus'] ?? 0).toDouble();
                final locked = (data?['walletLocked'] ?? 0).toDouble();

                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [theme.colorScheme.primary, theme.colorScheme.secondary],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        "Saldo Real",
                        style: TextStyle(color: Colors.white70, fontSize: 16),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "R\$ ${main.toStringAsFixed(2)}",
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        "Bônus: R\$ ${bonus.toStringAsFixed(2)}",
                        style: const TextStyle(color: Colors.white70),
                      ),
                      Text(
                        "Em análise: R\$ ${locked.toStringAsFixed(2)}",
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 20),

            /// ➕ DEPOSITAR
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  _showDepositModal(context);
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
                child: const Text("Depositar", style: TextStyle(fontSize: 18)),
              ),
            ),

            const SizedBox(height: 10),

            /// 💸 SACAR
            StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const SizedBox();

                final data = snapshot.data!.data() as Map<String, dynamic>?;

                final main = (data?['walletMain'] ?? 0).toDouble();
                final locked = (data?['walletLocked'] ?? 0).toDouble();

                return SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      _showWithdrawModal(context, main, locked);
                    },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                    child: const Text("Solicitar Saque", style: TextStyle(fontSize: 18)),
                  ),
                );
              },
            ),

            const SizedBox(height: 30),

            /// 📜 HISTÓRICO
            Align(
              alignment: Alignment.centerLeft,
              child: Text("Histórico de Saques", style: theme.textTheme.titleLarge),
            ),

            const SizedBox(height: 15),

            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('transactions')
                    .where('userId', isEqualTo: uid)
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                  final docs = snapshot.data!.docs;

                  if (docs.isEmpty) return const Center(child: Text("Nenhuma transação ainda."));

                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final data = docs[index].data() as Map<String, dynamic>;

                      final status = data['status'];
                      final amount = data['amount'];

                      Color statusColor;

                      switch (status) {
                        case 'approved':
                          statusColor = Colors.green;
                          break;
                        case 'rejected':
                          statusColor = Colors.red;
                          break;
                        default:
                          statusColor = Colors.orange;
                      }

                      return Card(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        child: ListTile(
                          leading: const Icon(Icons.arrow_upward),
                          title: const Text("SAQUE"),
                          subtitle: Text("Status: $status", style: TextStyle(color: statusColor)),
                          trailing: Text(
                            "R\$ ${amount.toString()}",
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
