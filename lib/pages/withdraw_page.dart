import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../service/auth_service.dart';

class WithdrawPage extends StatefulWidget {
  const WithdrawPage({super.key});

  @override
  State<WithdrawPage> createState() => _WithdrawPageState();
}

class _WithdrawPageState extends State<WithdrawPage> {
  final AuthService _authService = AuthService();
  final TextEditingController _amountController = TextEditingController();

  bool _isLoading = false;
  double _currentBalance = 0.0;

  @override
  void initState() {
    super.initState();
    _loadBalances();
  }

  Future<void> _loadBalances() async {
    final balances = await _authService.getUserBalances();

    setState(() {
      _currentBalance = balances['main'] ?? 0.0; // 🔥 somente saldo real
    });
  }

  Future<void> _submitWithdraw() async {
    final amount = double.tryParse(_amountController.text);

    if (amount == null || amount <= 0) {
      _showMessage("Digite um valor válido.");
      return;
    }

    if (amount > _currentBalance) {
      _showMessage("Saldo insuficiente.");
      return;
    }

    setState(() => _isLoading = true);

    try {
      await FirebaseFirestore.instance.collection('transactions').add({
        'userId': _authService.currentUser!.uid,
        'type': 'withdraw',
        'amount': amount,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      _showMessage("Saque solicitado com sucesso!");

      _amountController.clear();
    } catch (e) {
      _showMessage("Erro ao solicitar saque.");
    }

    setState(() => _isLoading = false);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text("Solicitar Saque")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            /// 💰 SALDO ATUAL
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Column(
                children: [
                  const Text("Saldo disponível"),
                  const SizedBox(height: 8),
                  Text(
                    "R\$ ${_currentBalance.toStringAsFixed(2)}",
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            /// 💸 CAMPO VALOR
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: "Valor do saque",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),

            const SizedBox(height: 20),

            /// 🚀 BOTÃO ENVIAR
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _submitWithdraw,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("Enviar Solicitação", style: TextStyle(fontSize: 18)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
