import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Standard form field. All new parameters are optional.
class AppTextField extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController controller;
  final bool obscure;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final IconData? prefixIcon;
  final Widget? suffix;

  // Optional additions (for keyboards, autofill, multi-line and focus handling).
  final Widget? suffixIcon;
  final TextInputAction? textInputAction;
  final void Function(String)? onFieldSubmitted;
  final Iterable<String>? autofillHints;
  final FocusNode? focusNode;
  final bool enabled;
  final int? maxLines;
  final TextCapitalization textCapitalization;

  const AppTextField({super.key, required this.label, required this.controller,
      this.hint, this.obscure = false, this.keyboardType = TextInputType.text,
      this.validator, this.prefixIcon, this.suffix,
      this.suffixIcon, this.textInputAction, this.onFieldSubmitted,
      this.autofillHints, this.focusNode, this.enabled = true,
      this.maxLines = 1, this.textCapitalization = TextCapitalization.none});

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller, obscureText: obscure,
      keyboardType: keyboardType, validator: validator,
      textInputAction: textInputAction, onFieldSubmitted: onFieldSubmitted,
      autofillHints: autofillHints, focusNode: focusNode, enabled: enabled,
      maxLines: obscure ? 1 : maxLines,
      textCapitalization: textCapitalization,
      style: context.appText.bodyLarge,
      decoration: InputDecoration(
        labelText: label, hintText: hint,
        prefixIcon: prefixIcon != null
            ? Icon(prefixIcon, size: AppSizes.iconMd) : null,
        suffix: suffix,
        suffixIcon: suffixIcon,
        contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg, vertical: 14),
      ),
    );
  }
}
