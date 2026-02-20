import 'package:flutter/material.dart';
import 'package:slot/game/slot_controller.dart';

class ReelWidget extends StatefulWidget {
  final List<SlotSymbol> symbols;
  final int targetIndex;
  final bool isSpinning;
  final int reelIndex; // 0, 1, 2... for staggering
  final VoidCallback onSpinComplete;

  const ReelWidget({
    super.key,
    required this.symbols,
    required this.targetIndex,
    required this.isSpinning,
    required this.reelIndex,
    required this.onSpinComplete,
  });

  @override
  State<ReelWidget> createState() => _ReelWidgetState();
}

class _ReelWidgetState extends State<ReelWidget> {
  late ScrollController _scrollController;
  final double itemHeight = 120.0;
  final int totalItems = 10000; // Large enough to simulate infinite

  @override
  void initState() {
    super.initState();
    // Start in the middle
    final initialOffset = (totalItems / 2) * itemHeight;
    _scrollController = ScrollController(initialScrollOffset: initialOffset);
  }

  @override
  void didUpdateWidget(ReelWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.isSpinning && !oldWidget.isSpinning) {
      _spin();
    }
  }

  Future<void> _spin() async {
    // Stagger delay based on reel index
    await Future.delayed(Duration(milliseconds: widget.reelIndex * 300));

    if (!mounted) return;

    // Calculate target offset
    final currentOffset = _scrollController.offset;
    final currentItemIndex = (currentOffset / itemHeight).round();
    final currentSymbolIndex = currentItemIndex % widget.symbols.length;

    // Calculate distance to target symbol
    // We want the target to be in the MIDDLE of the 3 visible items
    // The view height is 3 * itemHeight.
    // The middle item starts at offset + itemHeight.
    // So we want the scroll offset to be such that targetItem starts at offset + itemHeight.
    // targetItemOffset = targetItemIndex * itemHeight
    // offset = targetItemOffset - itemHeight

    // Find distance to next occurrence of target symbol
    int distance =
        (widget.targetIndex - currentSymbolIndex + widget.symbols.length) % widget.symbols.length;

    // Add minimum spins (e.g. 10 full rotations + extra)
    distance += (widget.symbols.length * 10);

    // Calculate final item index
    final targetItemIndex = currentItemIndex + distance;

    // Calculate final offset
    // We want the target item to be the SECOND item in the view (index 1 of 0,1,2)
    // So scroll offset should be (targetItemIndex - 1) * itemHeight
    final targetOffset = (targetItemIndex - 1) * itemHeight;

    // Animate
    // Duration: base time + stagger
    final duration = Duration(milliseconds: 2000 + (widget.reelIndex * 500));

    await _scrollController.animateTo(
      targetOffset,
      duration: duration,
      curve: Curves.easeOutBack, // Gives a nice bounce at the end
    );

    if (mounted) {
      widget.onSpinComplete();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100,
      height: itemHeight * 3, // Show 3 items
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E), // Dark background for reel
        border: Border.symmetric(
          vertical: BorderSide(color: Colors.white.withValues(alpha: 0.1), width: 1),
        ),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 10)],
      ),
      child: Stack(
        children: [
          ListView.builder(
            controller: _scrollController,
            physics: const NeverScrollableScrollPhysics(), // User cannot scroll
            itemCount: totalItems,
            itemBuilder: (context, index) {
              final symbol = widget.symbols[index % widget.symbols.length];
              return Container(
                height: itemHeight,
                alignment: Alignment.center,
                padding: const EdgeInsets.all(16.0),
                child: Image.asset(symbol.assetPath, fit: BoxFit.contain),
              );
            },
          ),

          // Gradients for 3D cylinder effect
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.8),
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.8),
                    ],
                    stops: const [0.0, 0.15, 0.85, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // Center Highlight Line
          Center(
            child: Container(
              height: itemHeight,
              width: double.infinity,
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: Colors.amber.withValues(alpha: 0.3), width: 2),
                  bottom: BorderSide(color: Colors.amber.withValues(alpha: 0.3), width: 2),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.amber.withValues(alpha: 0.1),
                    blurRadius: 20,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
