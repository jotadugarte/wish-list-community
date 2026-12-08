import 'package:flutter/material.dart';

// Password TextField with show/hide eye toggle for auth surfaces.
// Traceability: [REQ-AUTH-005]
class PasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String labelText;
  final Key fieldKey;
  final Key toggleKey;
  final String showTooltip;
  final String hideTooltip;

  const PasswordField({
    super.key,
    required this.controller,
    required this.labelText,
    required this.fieldKey,
    required this.toggleKey,
    required this.showTooltip,
    required this.hideTooltip,
  });

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: widget.fieldKey,
      controller: widget.controller,
      obscureText: _obscure,
      decoration: InputDecoration(
        labelText: widget.labelText,
        filled: true,
        border: const OutlineInputBorder(),
        suffixIcon: IconButton(
          key: widget.toggleKey,
          tooltip: _obscure ? widget.showTooltip : widget.hideTooltip,
          icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
    );
  }
}
