import 'package:flutter/material.dart';

import '../theme/student_theme.dart';
import '../theme/student_tokens.dart';

/// A technical value (a request id, a version, an address, an issue number)
/// in the design system's mono (rvm-ds@1 `.mono`: JetBrains Mono at the
/// caption size, 12, and 700; StudentType.data). It is data, not wording,
/// so it is shown as it is in every language, and the student can select
/// it to copy it.
class DataText extends StatelessWidget {
  const DataText(
    this.value, {
    super.key,
    this.size = 12,
    this.color,
    this.textAlign,
  });

  final String value;
  final double size;
  final Color? color;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    return SelectableText(
      value,
      textAlign: textAlign,
      style: StudentType.data(size: size, color: color ?? context.palette.fg1),
    );
  }
}
