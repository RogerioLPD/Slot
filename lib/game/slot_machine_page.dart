import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:slot/game/slot_controller.dart';
import 'package:slot/game/widgets/reel_widget.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SlotMachinePage extends StatefulWidget {
  const SlotMachinePage({super.key});

  @override
  State<SlotMachinePage> createState() => _SlotMachinePageState();
}

class _SlotMachinePageState extends State<SlotMachinePage> {
  late SlotController _controller;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  int _completedReels = 0;

  @override
  void initState() {
    super.initState();
    _controller = SlotController();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _controller.loadBalances();
    });
  }

  void _onSpinPressed() async {
    if (_controller.status == GameStatus.idle ||
        _controller.status == GameStatus.win ||
        _controller.status == GameStatus.lose) {
      if (_controller.totalBalance < _controller.currentBet) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Saldo insuficiente para essa aposta.")));
        return;
      }

      _completedReels = 0;

      try {
        await _controller.startSpin();
      } catch (e) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Erro: ${e.toString()}")));
      }
    }
  }

  void _onReelComplete() async {
    _completedReels++;
    if (_completedReels >= 3) {
      await _controller.completeSpin();

      // 🔹 Registra histórico no Firestore
      if (_controller.lastWin > 0 || _controller.status == GameStatus.lose) {
        final user = _controller
            .walletMain; // só para pegar UID do user, se quiser usar FirebaseAuth diretamente
        await _firestore.collection('spins').add({
          'timestamp': FieldValue.serverTimestamp(),
          'bet': _controller.currentBet,
          'win': _controller.lastWin,
          'status': _controller.status.toString(),
        });
      }
    }
  }

  void _showHistoryModal() {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.black.withOpacity(0.9),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Container(
            height: 400,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(
                  "Histórico de Spins",
                  style: GoogleFonts.monoton(fontSize: 24, color: Colors.amberAccent),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: _firestore
                        .collection('spins')
                        .orderBy('timestamp', descending: true)
                        .limit(50)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final docs = snapshot.data!.docs;

                      if (docs.isEmpty) {
                        return const Center(
                          child: Text(
                            "Nenhum spin registrado ainda",
                            style: TextStyle(color: Colors.white70),
                          ),
                        );
                      }

                      return ListView.separated(
                        itemCount: docs.length,
                        separatorBuilder: (_, __) => const Divider(color: Colors.white24),
                        itemBuilder: (context, index) {
                          final data = docs[index];
                          final bet = data['bet']?.toStringAsFixed(0) ?? '0';
                          final win = data['win']?.toStringAsFixed(0) ?? '0';
                          final status = data['status'] ?? 'unknown';
                          final timestamp =
                              (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now();

                          return ListTile(
                            title: Text(
                              "Aposta: \$$bet, Ganhou: \$$win",
                              style: const TextStyle(color: Colors.white),
                            ),
                            subtitle: Text(
                              "${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')} - ${status.replaceAll('GameStatus.', '').toUpperCase()}",
                              style: const TextStyle(color: Colors.white60, fontSize: 12),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text("Fechar", style: TextStyle(color: Colors.black)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 1.5,
            colors: [Color(0xFF2D0048), Color(0xFF0F0015)],
          ),
        ),
        child: SafeArea(
          child: ListenableBuilder(
            listenable: _controller,
            builder: (context, child) {
              return Column(
                children: [
                  const SizedBox(height: 20),
                  _buildHeader(context),
                  const SizedBox(height: 20),
                  _buildInfoPanel(context),
                  Expanded(child: Center(child: _buildReelsArea(context))),
                  _buildControlPanel(context),
                  const SizedBox(height: 8),
                  // 🔹 Botão Histórico
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.purpleAccent,
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                      ),
                      onPressed: _showHistoryModal,
                      child: const Text("Ver Histórico"),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Column(
      children: [
        Text(
          'MEGA FORTUNE SLOTS',
          style:
              GoogleFonts.monoton(
                fontSize: 48,
                color: Colors.transparent,
                shadows: [
                  const BoxShadow(color: Color(0xFFD500F9), blurRadius: 20, spreadRadius: 2),
                  BoxShadow(
                    color: const Color(0xFFD500F9).withOpacity(0.5),
                    blurRadius: 40,
                    spreadRadius: 5,
                  ),
                ],
              ).copyWith(
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 2
                  ..color = const Color(0xFFE040FB),
              ),
        ),
        Text(
          'WIN BIG OR GO HOME',
          style: GoogleFonts.montserrat(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: const Color(0xFFE040FB),
            letterSpacing: 4,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoPanel(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      margin: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.4),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final items = <Widget>[
            Expanded(
              child: _buildInfoItem(
                'SALDO',
                '\$${_controller.walletMain.toStringAsFixed(0)}',
                Colors.cyanAccent,
              ),
            ),
            Container(width: 1, height: 40, color: Colors.white.withOpacity(0.1)),
            Expanded(
              child: _buildInfoItem(
                'BÔNUS',
                '\$${_controller.walletBonus.toStringAsFixed(0)}',
                Colors.amberAccent,
              ),
            ),
            Container(width: 1, height: 40, color: Colors.white.withOpacity(0.1)),
            Expanded(
              child: _buildInfoItem(
                'ÚLT. GANHO',
                '\$${_controller.lastWin.toStringAsFixed(0)}',
                Colors.greenAccent,
              ),
            ),
          ];

          if (constraints.maxWidth < 480) {
            return Wrap(
              alignment: WrapAlignment.center,
              spacing: 16,
              runSpacing: 12,
              children: [
                _buildInfoItem(
                  'SALDO',
                  '\$${_controller.walletMain.toStringAsFixed(0)}',
                  Colors.cyanAccent,
                ),
                _buildInfoItem(
                  'BÔNUS',
                  '\$${_controller.walletBonus.toStringAsFixed(0)}',
                  Colors.amberAccent,
                ),
                _buildInfoItem(
                  'ÚLT. GANHO',
                  '\$${_controller.lastWin.toStringAsFixed(0)}',
                  Colors.greenAccent,
                ),
              ],
            );
          }

          return Row(children: items);
        },
      ),
    );
  }

  Widget _buildInfoItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.montserrat(
            fontSize: 12,
            color: Colors.white.withOpacity(0.6),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.montserrat(
            fontSize: 24,
            color: color,
            fontWeight: FontWeight.bold,
            shadows: [BoxShadow(color: color.withOpacity(0.6), blurRadius: 10)],
          ),
        ),
      ],
    );
  }

  Widget _buildReelsArea(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFD500F9), width: 3),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFD500F9).withOpacity(0.4),
            blurRadius: 30,
            spreadRadius: 5,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildReel(0),
          const SizedBox(width: 8),
          _buildReel(1),
          const SizedBox(width: 8),
          _buildReel(2),
        ],
      ),
    );
  }

  Widget _buildReel(int index) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: ReelWidget(
        reelIndex: index,
        symbols: _controller.symbols,
        targetIndex: _controller.targetIndices[index],
        isSpinning: _controller.isSpinning,
        onSpinComplete: _onReelComplete,
      ),
    );
  }

  Widget _buildControlPanel(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.6),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border(top: BorderSide(color: Colors.white.withOpacity(0.1))),
      ),
      child: Column(
        children: [
          // Bet Controls
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildBetButton(
                icon: Icons.remove,
                onTap: _controller.decreaseBet,
                enabled: !_controller.isSpinning,
              ),
              const SizedBox(width: 20),
              Column(
                children: [
                  Text(
                    'BET',
                    style: GoogleFonts.montserrat(
                      fontSize: 12,
                      color: Colors.white.withOpacity(0.6),
                    ),
                  ),
                  Text(
                    '\$${_controller.currentBet.toStringAsFixed(0)}',
                    style: GoogleFonts.montserrat(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 20),
              _buildBetButton(
                icon: Icons.add,
                onTap: _controller.increaseBet,
                enabled: !_controller.isSpinning,
              ),
              const SizedBox(width: 32),
              _buildMaxBetButton(),
            ],
          ),
          const SizedBox(height: 24),
          // Spin Button
          GestureDetector(
            onTap: _controller.isSpinning ? null : _onSpinPressed,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: double.infinity,
              height: 70,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _controller.isSpinning
                      ? [Colors.grey, Colors.grey.shade700]
                      : [const Color(0xFFFF4081), const Color(0xFFC51162)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(35),
                boxShadow: _controller.isSpinning
                    ? []
                    : [
                        BoxShadow(
                          color: const Color(0xFFFF4081).withOpacity(0.6),
                          blurRadius: 20,
                          offset: const Offset(0, 5),
                        ),
                      ],
              ),
              child: Center(
                child: Text(
                  _controller.isSpinning ? 'SPINNING...' : 'SPIN',
                  style: GoogleFonts.montserrat(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ),
          ),
          if (_controller.status == GameStatus.win) ...[
            const SizedBox(height: 16),
            Text('WINNER!', style: GoogleFonts.monoton(fontSize: 24, color: Colors.yellowAccent)),
          ],
        ],
      ),
    );
  }

  Widget _buildBetButton({
    required IconData icon,
    required VoidCallback onTap,
    required bool enabled,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(50),
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: enabled ? Colors.white : Colors.white.withOpacity(0.3),
              width: 2,
            ),
          ),
          child: Icon(icon, color: enabled ? Colors.white : Colors.white.withOpacity(0.3)),
        ),
      ),
    );
  }

  Widget _buildMaxBetButton() {
    bool enabled = !_controller.isSpinning;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? _controller.maxBetBtn : null,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            border: Border.all(
              color: enabled ? Colors.amber : Colors.amber.withOpacity(0.3),
              width: 2,
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Text(
            'MAX',
            style: GoogleFonts.montserrat(
              fontWeight: FontWeight.bold,
              color: enabled ? Colors.amber : Colors.amber.withOpacity(0.3),
            ),
          ),
        ),
      ),
    );
  }
}
