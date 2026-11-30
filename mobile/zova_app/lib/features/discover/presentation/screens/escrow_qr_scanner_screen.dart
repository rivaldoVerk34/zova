import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';
import '../../../../core/utils/currency_formatter.dart';

class EscrowQrScannerScreen extends ConsumerStatefulWidget {
  const EscrowQrScannerScreen({super.key});

  @override
  ConsumerState<EscrowQrScannerScreen> createState() => _EscrowQrScannerScreenState();
}

class _EscrowQrScannerScreenState extends ConsumerState<EscrowQrScannerScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  final _escrowIdCtrl = TextEditingController();
  final _tokenInputCtrl = TextEditingController();

  bool _loading = false;
  String? _generatedQrToken;
  String? _generatedQrPayload;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _escrowIdCtrl.dispose();
    _tokenInputCtrl.dispose();
    super.dispose();
  }

  Future<void> _generateQr() async {
    final escrowId = _escrowIdCtrl.text.trim();
    if (escrowId.isEmpty) {
      _showError('Veuillez saisir un ID de Séquestre valide');
      return;
    }

    setState(() => _loading = true);
    try {
      final api = ref.read(zovaApiProvider);
      final res = await api.post('/commerce/escrow/generate-qr', data: {'escrowId': escrowId});
      final data = res.data;

      if (data != null && data['success'] == true) {
        final info = data['data'];
        HapticFeedback.mediumImpact();
        setState(() {
          _generatedQrToken   = info['qrToken'];
          _generatedQrPayload = info['payloadString'];
        });
      } else {
        _showError(data?['message'] ?? 'Échec de génération du QR Code');
      }
    } catch (e) {
      _showError('Erreur réseau ou ID séquestre non valide');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verifyAndReleaseQr() async {
    final token = _tokenInputCtrl.text.trim();
    if (token.isEmpty) {
      _showError('Veuillez saisir ou scanner un jeton QR de séquestre');
      return;
    }

    setState(() => _loading = true);
    try {
      final api = ref.read(zovaApiProvider);
      final res = await api.post('/commerce/escrow/verify-scan', data: {'qrToken': token});
      final data = res.data;

      if (data != null && data['success'] == true) {
        HapticFeedback.heavyImpact();
        final amount = num.tryParse(data['amount_released']?.toString() ?? '0') ?? 0;
        final cur = (data['currency_code'] ?? 'XOF').toString();
        _showSuccessDialog(data['message'] ?? '🎉 Séquestre validé ! ${CurrencyFormatter.format(amount, currencyCode: cur)} débloqués.');
        _tokenInputCtrl.clear();
      } else {
        HapticFeedback.vibrate();
        _showError(data?['message'] ?? 'Jeton QR invalide ou déjà utilisé');
      }
    } catch (e) {
      _showError('Erreur lors du déblocage du séquestre');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showSuccessDialog(String msg) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ZovaColors.bg2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('✅ Déblocage Réussi !', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Text(msg, style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('COMPRIS', style: TextStyle(color: ZovaColors.primary, fontWeight: FontWeight.bold)),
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
        title: const Text('Séquestre P2P QR Code',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: ZovaColors.primary,
          labelColor: ZovaColors.primary,
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(text: 'Vendeur (Générer)'),
            Tab(text: 'Acheteur (Débloquer)'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          // TAB 1: Générer QR Vendeur
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Générer un QR Code de Livraison 📦',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                const Text('Présentez ce QR Code au livreur ou à l’acheteur pour débloquer les fonds en main à main.',
                    style: TextStyle(color: Colors.white60, fontSize: 13)),
                const SizedBox(height: 20),
                TextField(
                  controller: _escrowIdCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'ID du Séquestre (UUID)',
                    labelStyle: const TextStyle(color: Colors.white60),
                    filled: true,
                    fillColor: ZovaColors.bg2,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _loading ? null : _generateQr,
                  icon: const Icon(Icons.qr_code_2_rounded, color: Colors.white),
                  label: const Text('GÉNÉRER LE QR CODE SÉCURISÉ'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ZovaColors.primary,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 30),
                if (_generatedQrPayload != null)
                  Center(
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: QrImageView(
                            data: _generatedQrPayload!,
                            version: QrVersions.auto,
                            size: 220.0,
                          ),
                        ),
                        const SizedBox(height: 16),
                        SelectableText(_generatedQrToken ?? '',
                            style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 13)),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // TAB 2: Scan & Déblocage Acheteur
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Scanner & Valider la Réception 🔍',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                const Text('Saisissez ou collez le code QR scanné pour transférer instantanément les fonds du séquestre au vendeur.',
                    style: TextStyle(color: Colors.white60, fontSize: 13)),
                const SizedBox(height: 20),
                TextField(
                  controller: _tokenInputCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Code Jeton QR (ZOVA-ESCROW-...)',
                    labelStyle: const TextStyle(color: Colors.white60),
                    filled: true,
                    fillColor: ZovaColors.bg2,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _loading ? null : _verifyAndReleaseQr,
                  icon: const Icon(Icons.check_circle_rounded, color: Colors.black),
                  label: const Text('DÉBLOQUER LES FONDS DU SÉQUESTRE 💳', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00E5A0),
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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
