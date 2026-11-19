import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';

class WheelRewardScreen extends ConsumerStatefulWidget {
  const WheelRewardScreen({super.key});

  @override
  ConsumerState<WheelRewardScreen> createState() => _WheelRewardScreenState();
}

class _WheelRewardScreenState extends ConsumerState<WheelRewardScreen>
    with SingleTickerProviderStateMixin {
  bool _loading = true;
  bool _spinning = false;
  int _currentStreak = 0;
  int _coinBalance = 0;
  bool _canClaimToday = true;
  String? _message;

  late AnimationController _wheelCtrl;
  double _currentAngle = 0;

  final List<Map<String, dynamic>> _wheelPrizes = [
    {'amount': 5,   'label': '5 Coins',   'color': const Color(0xFFFFB300)},
    {'amount': 10,  'label': '10 Coins',  'color': const Color(0xFFFF4081)},
    {'amount': 25,  'label': '25 Coins',  'color': const Color(0xFF7C4DFF)},
    {'amount': 50,  'label': '50 Coins',  'color': const Color(0xFF00E5A0)},
    {'amount': 100, 'label': '🔥 100',    'color': const Color(0xFFFF3B5C)},
    {'amount': 10,  'label': '10 Coins',  'color': const Color(0xFF448AFF)},
  ];

  @override
  void initState() {
    super.initState();
    _wheelCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    _fetchStatus();
  }

  @override
  void dispose() {
    _wheelCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchStatus() async {
    try {
      final api = ref.read(zovaApiProvider);
      final res = await api.get('/users/rewards/status');
      if (res.data != null && res.data['success'] == true) {
        final d = res.data['data'];
        if (mounted) {
          setState(() {
            _currentStreak = d['current_streak'] ?? 0;
            _coinBalance   = d['coin_balance'] ?? 0;
            _canClaimToday = d['can_claim_today'] ?? true;
            _loading       = false;
          });
        }
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _claimDailyReward() async {
    setState(() => _loading = true);
    try {
      final api = ref.read(zovaApiProvider);
      final res = await api.post('/users/rewards/daily-claim', data: {});
      final data = res.data;
      if (data != null && data['success'] == true) {
        HapticFeedback.mediumImpact();
        setState(() {
          _currentStreak = data['current_streak'] ?? _currentStreak;
          _coinBalance   = data['new_balance'] ?? _coinBalance;
          _canClaimToday = false;
          _message       = data['message'];
        });
        _showSuccessDialog(_message ?? 'Récompense réclamée !');
      } else {
        _showError(data?['message'] ?? 'Erreur lors de la réclamation');
      }
    } catch (e) {
      _showError('Erreur réseau ou serveur');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _spinWheel() async {
    if (_spinning) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _spinning = true;
      _message  = null;
    });

    try {
      final api = ref.read(zovaApiProvider);
      final res = await api.post('/users/rewards/spin-wheel', data: {});
      final data = res.data;

      if (data != null && data['success'] == true) {
        final prizeAmount = data['prize_amount'] ?? 5;
        final newBalance  = data['new_balance'] ?? _coinBalance;

        // Trouver l'index de la récompense
        final prizeIndex = _wheelPrizes.indexWhere((p) => p['amount'] == prizeAmount);
        final targetIndex = prizeIndex >= 0 ? prizeIndex : 0;

        // Animation de rotation (3 tours + offset de la tranche)
        final segmentAngle = (2 * pi) / _wheelPrizes.length;
        final targetAngle  = (3 * 2 * pi) + (targetIndex * segmentAngle);

        _wheelCtrl.reset();
        final anim = Tween<double>(begin: _currentAngle, end: targetAngle).animate(
          CurvedAnimation(parent: _wheelCtrl, curve: Curves.easeOutCubic),
        );

        anim.addListener(() {
          setState(() => _currentAngle = anim.value);
        });

        await _wheelCtrl.forward();

        HapticFeedback.heavyImpact();
        setState(() {
          _spinning    = false;
          _coinBalance = newBalance;
          _message     = data['message'];
        });

        _showSuccessDialog(_message ?? 'Bravo ! Vous avez gagné $prizeAmount ZOVA Coins !');
      } else {
        setState(() => _spinning = false);
        _showError('Impossible de tourner la roue');
      }
    } catch (e) {
      setState(() => _spinning = false);
      _showError('Erreur lors du lancer de roue');
    }
  }

  void _showSuccessDialog(String msg) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ZovaColors.bg2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('🎉 Félicitations !', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Text(msg, style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('GÉNIAL', style: TextStyle(color: ZovaColors.primary, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.redAccent),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ZovaColors.bg1,
      appBar: AppBar(
        backgroundColor: ZovaColors.bg1,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Roue & Récompenses ZOVA',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: ZovaColors.primary))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // Carte du Solde & Série quotidienne
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [ZovaColors.primary.withOpacity(0.3), ZovaColors.bg2],
                        begin: Alignment.topLeft, end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: ZovaColors.primary.withOpacity(0.4)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Série Quotidienne 🔥', style: TextStyle(color: Colors.white70, fontSize: 13)),
                            const SizedBox(height: 4),
                            Text('$_currentStreak Jour(s)', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text('Solde ZOVA Coins 🪙', style: TextStyle(color: Colors.white70, fontSize: 13)),
                            const SizedBox(height: 4),
                            Text('$_coinBalance', style: const TextStyle(color: Color(0xFFFFB300), fontSize: 24, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Bouton Série quotidienne
                  ElevatedButton.icon(
                    onPressed: _canClaimToday ? _claimDailyReward : null,
                    icon: const Icon(Icons.calendar_today_rounded, color: Colors.white),
                    label: Text(_canClaimToday ? 'Réclamer Bonus Quotidien (+${min(10 * (_currentStreak + 1), 100)} Coins)' : 'Réponse Quotidienne Réclamée ✅'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _canClaimToday ? ZovaColors.primary : Colors.grey.shade800,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),

                  const SizedBox(height: 36),

                  const Text('Roue de la Fortune 🎡', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  const Text('Tournez et gagnez jusqu’à 100 ZOVA Coins !', style: TextStyle(color: Colors.white60, fontSize: 13)),

                  const SizedBox(height: 24),

                  // Widget Roue de la fortune
                  Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      Transform.rotate(
                        angle: _currentAngle,
                        child: Container(
                          width: 260, height: 260,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: ZovaColors.primary, width: 4),
                            boxShadow: [
                              BoxShadow(color: ZovaColors.primary.withOpacity(0.3), blurRadius: 20, spreadRadius: 2),
                            ],
                          ),
                          child: CustomPaint(painter: _WheelPainter(_wheelPrizes)),
                        ),
                      ),
                      const Positioned(
                        top: -10,
                        child: Icon(Icons.arrow_drop_down, color: Colors.amber, size: 48),
                      ),
                    ],
                  ),

                  const SizedBox(height: 32),

                  // Bouton Lancer la Roue
                  ElevatedButton(
                    onPressed: _spinning ? null : _spinWheel,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFB300),
                      minimumSize: const Size(220, 52),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                    ),
                    child: _spinning
                        ? const CircularProgressIndicator(color: Colors.black)
                        : const Text('TOURNER LA ROUE 🎰', style: TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  final List<Map<String, dynamic>> prizes;
  _WheelPainter(this.prizes);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final sweepAngle = (2 * pi) / prizes.length;

    for (int i = 0; i < prizes.length; i++) {
      final startAngle = i * sweepAngle;
      final paint = Paint()
        ..color = prizes[i]['color'] as Color
        ..style = PaintingStyle.fill;

      canvas.drawArc(Rect.fromCircle(center: center, radius: radius), startAngle, sweepAngle, true, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
