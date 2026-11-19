import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class OneSwipeCheckoutOverlay extends StatefulWidget {
  final String productId;
  final String productTitle;
  final double price;
  final String currency;
  final String? imageUrl;
  final VoidCallback onSwipeCompleted;

  const OneSwipeCheckoutOverlay({
    super.key,
    required this.productId,
    required this.productTitle,
    required this.price,
    this.currency = '\$',
    this.imageUrl,
    required this.onSwipeCompleted,
  });

  @override
  State<OneSwipeCheckoutOverlay> createState() => _OneSwipeCheckoutOverlayState();
}

class _OneSwipeCheckoutOverlayState extends State<OneSwipeCheckoutOverlay> {
  double _dragPosition = 0.0;
  final double _maxDrag = 220.0;
  bool _isSuccess = false;

  void _onPanUpdate(DragUpdateDetails details) {
    if (_isSuccess) return;
    setState(() {
      _dragPosition = (_dragPosition + details.delta.dx).clamp(0.0, _maxDrag);
    });

    if (_dragPosition >= _maxDrag && !_isSuccess) {
      _isSuccess = true;
      HapticFeedback.heavyImpact();
      widget.onSwipeCompleted();
    }
  }

  void _onPanEnd(DragEndDetails details) {
    if (!_isSuccess) {
      setState(() {
        _dragPosition = 0.0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF121324).withOpacity(0.9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.15)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6C5CE7).withOpacity(0.3),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (widget.imageUrl != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    widget.imageUrl!,
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 48,
                      height: 48,
                      color: Colors.grey[800],
                      child: const Icon(Icons.shopping_bag, color: Colors.white70),
                    ),
                  ),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.productTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          '${widget.currency}${widget.price.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: Color(0xFF00FFA3),
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFD700).withOpacity(0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.stars, color: Color(0xFFFFD700), size: 12),
                              SizedBox(width: 3),
                              Text(
                                '-50% via Coins',
                                style: TextStyle(
                                  color: Color(0xFFFFD700),
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Bar de glissement 1-Swipe
          Container(
            width: double.infinity,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.black45,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.white12),
            ),
            child: Stack(
              children: [
                const Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'GLISSER POUR ACHETER',
                        style: TextStyle(
                          color: Colors.white54,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(Icons.chevron_right, color: Colors.white38, size: 18),
                      Icon(Icons.chevron_right, color: Colors.white60, size: 18),
                      Icon(Icons.chevron_right, color: Colors.white, size: 18),
                    ],
                  ),
                ),
                Positioned(
                  left: _dragPosition,
                  top: 2,
                  bottom: 2,
                  child: GestureDetector(
                    onPanUpdate: _onPanUpdate,
                    onPanEnd: _onPanEnd,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF6C5CE7), Color(0xFFA66EFE)],
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF6C5CE7).withOpacity(0.5),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: Icon(
                        _isSuccess ? Icons.check : Icons.bolt,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
