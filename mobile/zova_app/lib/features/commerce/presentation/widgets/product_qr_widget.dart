import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/product_url.dart';

class ProductQrWidget extends StatefulWidget {
  final String productId;
  final String productName;
  const ProductQrWidget({super.key, required this.productId, required this.productName});

  @override
  State<ProductQrWidget> createState() => _ProductQrWidgetState();
}

class _ProductQrWidgetState extends State<ProductQrWidget> {
  final GlobalKey _qrKey = GlobalKey();
  bool _exporting = false;
  String? _feedback;

  Future<void> _exportAsPng() async {
    setState(() { _exporting = true; _feedback = null; });
    try {
      final boundary = _qrKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = byteData!.buffer.asUint8List();
      await _saveOrShare(bytes);
      if (mounted) setState(() => _feedback = 'QR code exporté avec succès ✅');
    } catch (e) {
      if (mounted) setState(() => _feedback = 'Impossible d\'exporter le QR code');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _saveOrShare(Uint8List bytes) async {
    final fileName = 'zova_qr_${widget.productId}.png';
    final xFile = XFile.fromData(bytes, name: fileName, mimeType: 'image/png');
    await Share.shareXFiles(
      [xFile],
      text: 'QR code du produit "${widget.productName}" sur ZOVA',
      subject: fileName,
    );
  }

  @override
  Widget build(BuildContext context) {
    final url = ProductUrl.build(widget.productId);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: ZovaColors.bg2, borderRadius: BorderRadius.circular(18), border: Border.all(color: ZovaColors.bg4)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        RepaintBoundary(
          key: _qrKey,
          child: Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: QrImageView(
              data: url,
              version: QrVersions.auto,
              size: 200,
              backgroundColor: Colors.white,
              eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Colors.black),
              dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: Colors.black),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(widget.productName, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text('Scanne pour voir le produit', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: _exporting ? null : _exportAsPng,
          child: Container(
            width: double.infinity, height: 44,
            decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(12)),
            child: Center(child: _exporting
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.download_rounded, color: Colors.white, size: 18),
                  SizedBox(width: 6),
                  Text('Télécharger le QR code', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                ])),
          ),
        ),
        if (_feedback != null) ...[
          const SizedBox(height: 10),
          Text(_feedback!, style: TextStyle(color: ZovaColors.text3Dark, fontSize: 12)),
        ],
      ]),
    );
  }
}
