import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

class ZovaTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscure;
  final Widget? suffix;
  final TextInputType? keyboard;
  final ValueChanged<String>? onChanged;

  const ZovaTextField({
    super.key, required this.controller, required this.hint,
    required this.icon, this.obscure = false, this.suffix,
    this.keyboard, this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller:      controller,
      obscureText:     obscure,
      keyboardType:    keyboard,
      onChanged:       onChanged,
      style:           const TextStyle(color: Colors.white, fontSize: 15),
      decoration: InputDecoration(
        hintText:    hint,
        hintStyle:   TextStyle(color: ZovaColors.text3Dark, fontSize: 14),
        filled:      true,
        fillColor:   ZovaColors.bg3,
        prefixIcon:  Icon(icon, color: ZovaColors.text3Dark, size: 20),
        suffixIcon:  suffix,
        border:      OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ZovaColors.bg4)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ZovaColors.bg4)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ZovaColors.primary, width: 1.5)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }
}
