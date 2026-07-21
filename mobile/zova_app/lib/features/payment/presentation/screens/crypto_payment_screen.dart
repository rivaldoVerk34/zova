import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/api/zova_api.dart';

class CryptoPaymentScreen extends ConsumerStatefulWidget {
  final String orderId;
  final String payAddress;
  final double payAmount;
  final String payCurrency;

  const CryptoPaymentScreen({
    super.key,
    required this.orderId,
    required this.payAddress,
    required this.payAmount,
    required this.payCurrency,
  });

  @override
  ConsumerState<CryptoPaymentScreen> createState() => _CryptoPaymentScreenState();
}

class _CryptoPaymentScreenState extends ConsumerState<CryptoPaymentScreen> {
  Timer? _pollTimer;
  String _status = 'pending';
  bool _checking = false;

  static const _approvedStatuses = {'approved', 'finished', 'confirmed'};
  static const _failedStatuses = {'declined', 'failed', 'expired', 'refunded', 'cancelled'};

  @override
  void initState() {
    super.initState();
    _pollTimer = Timer.periodic(const Duration(seconds: 10), (_) => _checkStatus());
    _checkStatus();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkStatus() async {
    if (_checking) return;
    _checking = true;
    try {
      final api = ref.read(zovaApiProvider);
      final data = await api.getPaymentStatus(widget.orderId);
      final payments = data['payments'];
      if (payments is List && payments.isNotEmpty) {
        final latest = payments.first as Map<String, dynamic>;
        final status = (latest['status'] as String?) ?? 'pending';
        if (mounted) setState(() => _status = status);

        if (_approvedStatuses.contains(status)) {
          _pollTimer?.cancel();
          if (mounted) {
            Navigator.pushNamedAndRemoveUntil(context, '/orders', (r) => r.isFirst);
          }
        } else if (_failedStatuses.contains(status)) {
          _pollTimer?.cancel();
        }
      }
    } catch (_) {
      // silencieux : on retentera au prochain cycle de polling
    } finally {
      _checking = false;
    }
  }

  void _copyAddress() {
    Clipboard.setData(ClipboardData(text: widget.payAddress));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Adresse copiée')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isFailed = _failedStatuses.contains(_status);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text('Paiement crypto', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Column(
                children: [
                  Text(
                    'Envoie exactement',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${widget.payAmount} ${widget.payCurrency.toUpperCase()}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 26),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade200),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: QrImageView(
                      data: widget.payAddress,
                      size: 200,
                      backgroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 20),
                  GestureDetector(
                    onTap: _copyAddress,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F5F5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.payAddress,
                              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.copy, size: 18),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isFailed ? Colors.red.shade50 : Colors.blue.shade50,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  if (!isFailed)
                    const SizedBox(
                      height: 18, width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    const Icon(Icons.error_outline, color: Colors.red),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      isFailed
                          ? 'Paiement échoué ou expiré. Réessaie depuis Mes Commandes.'
                          : 'En attente de la confirmation blockchain (statut : $_status)...',
                      style: TextStyle(
                        color: isFailed ? Colors.red.shade900 : Colors.blue.shade900,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'La confirmation peut prendre de quelques minutes à une heure selon le réseau choisi. Cet écran se met à jour automatiquement.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
