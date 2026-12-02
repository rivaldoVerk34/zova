import 'dart:async';
import 'package:flutter/material.dart';

class BlitzAuctionCard extends StatefulWidget {
  final String auctionId;
  final String productTitle;
  final double currentPrice;
  final String currency;
  final int durationSeconds;
  final Function(double newBid) onBidPlaced;

  const BlitzAuctionCard({
    super.key,
    required this.auctionId,
    required this.productTitle,
    required this.currentPrice,
    this.currency = '\$',
    this.durationSeconds = 60,
    required this.onBidPlaced,
  });

  @override
  State<BlitzAuctionCard> createState() => _BlitzAuctionCardState();
}

class _BlitzAuctionCardState extends State<BlitzAuctionCard> {
  late int _remainingSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = widget.durationSeconds;
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        setState(() {
          _remainingSeconds--;
        });
      } else {
        _timer?.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEnded = _remainingSeconds == 0;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFFFF4757).withOpacity(0.9),
            const Color(0xFF2F3542).withOpacity(0.9),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFF6B81), width: 1.5),
      ),
      child: Row(
        children: [
          // Minuteur circular
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 44,
                height: 44,
                child: CircularProgressIndicator(
                  value: _remainingSeconds / widget.durationSeconds,
                  backgroundColor: Colors.white24,
                  color: Colors.yellowAccent,
                  strokeWidth: 4,
                ),
              ),
              Text(
                '${_remainingSeconds}s',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.yellow,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        '⚡ BLITZ 60s',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  widget.productTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                Text(
                  'Offre : ${widget.currency}${widget.currentPrice.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Colors.yellowAccent,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: isEnded
                ? null
                : () {
                    final nextBid = widget.currentPrice + 1.0;
                    widget.onBidPlaced(nextBid);
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: isEnded ? Colors.grey : const Color(0xFFFF4757),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            child: Text(isEnded ? 'Terminé' : '+1.00 ${widget.currency}'),
          ),
        ],
      ),
    );
  }
}
