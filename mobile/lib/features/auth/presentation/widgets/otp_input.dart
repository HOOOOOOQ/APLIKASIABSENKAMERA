import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/glass_theme.dart';

/// Input OTP 6 kotak dengan TextField tersembunyi di bawahnya.
class OtpInput extends StatefulWidget {
  const OtpInput({
    super.key,
    required this.onCompleted,
    this.onChanged,
    this.enabled = true,
    this.hasError = false,
  });

  final ValueChanged<String> onCompleted;
  final ValueChanged<String>? onChanged;
  final bool enabled;
  final bool hasError;

  @override
  OtpInputState createState() => OtpInputState();
}

class OtpInputState extends State<OtpInput> {
  static const int length = 6;

  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// Mengosongkan input (dipanggil setelah verifikasi gagal).
  void clear() {
    _controller.clear();
    _focusNode.requestFocus();
  }

  void _onTextChanged() {
    final value = _controller.text;
    setState(() {});
    widget.onChanged?.call(value);
    if (value.length == length) widget.onCompleted(value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final glass = GlassTheme.of(context);
    final text = _controller.text;

    return Stack(
      children: [
        // TextField asli disembunyikan; tetap fokus & menerima keyboard.
        Positioned.fill(
          child: Opacity(
            opacity: 0,
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              keyboardType: TextInputType.number,
              maxLength: length,
              enabled: widget.enabled,
              autofocus: true,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(counterText: ''),
            ),
          ),
        ),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _focusNode.requestFocus(),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(length, (index) {
              final filled = index < text.length;
              final isCurrent = index == text.length;
              final borderColor = widget.hasError
                  ? AppColors.danger
                  : isCurrent
                      ? AppColors.violet
                      : glass.borderColor;

              return AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: 46,
                height: 58,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: glass.glassColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: borderColor,
                    width: isCurrent ? 2 : 1.2,
                  ),
                ),
                child: Text(
                  filled ? text[index] : '',
                  style: theme.textTheme.headlineMedium,
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}
