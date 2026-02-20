import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:slot/nav.dart';

class AdminWalletPage extends StatefulWidget {
  const AdminWalletPage({super.key});

  @override
  State<AdminWalletPage> createState() => _AdminWalletPageState();
}

class _AdminWalletPageState extends State<AdminWalletPage> {
  final TextEditingController _bonusController = TextEditingController();
  final Set<String> _selectedUsers = {};

  Future<void> _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    if (context.mounted) context.go(AppRoutes.login);
  }

  /// Aplicar bônus para usuários selecionados
  Future<void> _applyBonus() async {
    if (_bonusController.text.isEmpty || _selectedUsers.isEmpty) return;

    final double bonus = double.tryParse(_bonusController.text) ?? 0;
    if (bonus <= 0) return;

    final batch = FirebaseFirestore.instance.batch();

    for (String userId in _selectedUsers) {
      final userRef = FirebaseFirestore.instance.collection('users').doc(userId);
      batch.update(userRef, {
        'walletBonus': FieldValue.increment(bonus),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
    setState(() {
      _selectedUsers.clear();
      _bonusController.clear();
    });

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Bônus aplicado com sucesso!")));
  }

  /// Aprovar saque: retira do walletLocked
  Future<void> _approveWithdraw(String transactionId, String userId, double amount) async {
    final batch = FirebaseFirestore.instance.batch();

    final txRef = FirebaseFirestore.instance.collection('transactions').doc(transactionId);
    final userRef = FirebaseFirestore.instance.collection('users').doc(userId);

    batch.update(txRef, {'status': 'approved', 'updatedAt': FieldValue.serverTimestamp()});

    batch.update(userRef, {
      'walletLocked': FieldValue.increment(-amount),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Saque aprovado!")));
    }
  }

  /// Recusar saque: devolve para walletMain
  Future<void> _rejectWithdraw(String transactionId, String userId, double amount) async {
    final batch = FirebaseFirestore.instance.batch();

    final txRef = FirebaseFirestore.instance.collection('transactions').doc(transactionId);
    final userRef = FirebaseFirestore.instance.collection('users').doc(userId);

    batch.update(txRef, {'status': 'rejected', 'updatedAt': FieldValue.serverTimestamp()});

    batch.update(userRef, {
      'walletMain': FieldValue.increment(amount),
      'walletLocked': FieldValue.increment(-amount),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Saque recusado!")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Admin - Carteira e Saques"),
        actions: [IconButton(icon: const Icon(Icons.logout), onPressed: () => _logout(context))],
      ),
      body: Column(
        children: [
          /// 🔹 Campo de bônus
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _bonusController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: "Valor do bônus",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(onPressed: _applyBonus, child: const Text("Aplicar")),
              ],
            ),
          ),

          /// 🔹 Lista de usuários
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .where('role', isEqualTo: 'user')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  print("🔥 ERRO FIRESTORE: ${snapshot.error}");
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final users = snapshot.data?.docs ?? [];
                if (users.isEmpty) return const Center(child: Text("Nenhum usuário encontrado."));

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text(
                      "Usuários e Bônus",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    ...users.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final userId = doc.id;
                      final main = (data['walletMain'] ?? 0).toDouble();
                      final bonus = (data['walletBonus'] ?? 0).toDouble();
                      final isSelected = _selectedUsers.contains(userId);

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: CheckboxListTile(
                          value: isSelected,
                          onChanged: (value) {
                            setState(() {
                              if (value == true) {
                                _selectedUsers.add(userId);
                              } else {
                                _selectedUsers.remove(userId);
                              }
                            });
                          },
                          title: Text(data['name'] ?? ''),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("Email: ${data['email'] ?? ''}"),
                              Text("Saldo Total: R\$ ${(main + bonus).toStringAsFixed(2)}"),
                              Text("Main: R\$ ${main.toStringAsFixed(2)}"),
                              Text("Bonus: R\$ ${bonus.toStringAsFixed(2)}"),
                              Text("Cupom: ${data['couponUsed'] ?? ''}"),
                            ],
                          ),
                        ),
                      );
                    }),

                    const SizedBox(height: 20),
                    const Divider(),
                    const SizedBox(height: 10),
                    const Text(
                      "Saques Pendentes",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),

                    /// 🔹 Lista de saques pendentes
                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('transactions')
                          .where('type', isEqualTo: 'withdraw')
                          .where('status', isEqualTo: 'pending')
                          .orderBy('createdAt', descending: true)
                          .snapshots(),
                      builder: (context, txSnapshot) {
                        if (!txSnapshot.hasData) {
                          return const Center(child: CircularProgressIndicator());
                        }

                        final txDocs = txSnapshot.data!.docs;
                        if (txDocs.isEmpty) return const Text("Nenhum saque pendente.");

                        return Column(
                          children: txDocs.map((txDoc) {
                            final txData = txDoc.data() as Map<String, dynamic>;
                            final transactionId = txDoc.id;
                            final userId = txData['userId'];
                            final amount = (txData['amount'] ?? 0).toDouble();
                            final createdAt = (txData['createdAt'] as Timestamp?)?.toDate();
                            final userName = txData['userName'] ?? userId;

                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: ListTile(
                                title: Text("Saque: R\$ ${amount.toStringAsFixed(2)}"),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text("Usuário: $userName"),
                                    if (createdAt != null)
                                      Text("Solicitado em: ${createdAt.toLocal()}"),
                                    Text("Status: ${txData['status']}"),
                                  ],
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.check, color: Colors.green),
                                      onPressed: () =>
                                          _approveWithdraw(transactionId, userId, amount),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.close, color: Colors.red),
                                      onPressed: () =>
                                          _rejectWithdraw(transactionId, userId, amount),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
