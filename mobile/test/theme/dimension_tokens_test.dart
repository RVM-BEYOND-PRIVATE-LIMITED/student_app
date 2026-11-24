import 'package:flutter/animation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/theme/student_tokens.dart';

/// student_app #102: the rvm-ds@1 shape, size and motion values the new look
/// is built on. generated_tokens_test checks the generator copies the token
/// file; this checks the file says what the design system says.
void main() {
  test('cards are 18, fields 16, pills round, the summary block 26', () {
    expect(StudentRadii.sm, 8);
    expect(StudentRadii.md, 12);
    expect(StudentRadii.lg, 16);
    expect(StudentRadii.xl, 22);
    expect(StudentRadii.card, 18);
    expect(StudentRadii.field, 16);
    expect(StudentRadii.hero, 26);
    expect(StudentRadii.full, 9999);
  });

  test('controls 36/44/52/58, fields 56, tab bar 62, taps at least 48', () {
    expect(
      [
        StudentSizes.controlSm,
        StudentSizes.controlMd,
        StudentSizes.controlLg,
        StudentSizes.controlXl,
      ],
      [36, 44, 52, 58],
    );
    expect(StudentSizes.field, 56);
    expect(StudentSizes.tabBar, 62);
    expect(StudentSizes.appBar, 56);
    expect(StudentSizes.tapMin, 48);
    expect(
      [StudentSizes.iconSm, StudentSizes.iconMd, StudentSizes.iconLg],
      [16, 20, 24],
    );
  });

  test('motion is 120/200/320 ms on the design system easing', () {
    expect(StudentMotion.fast, const Duration(milliseconds: 120));
    expect(StudentMotion.base, const Duration(milliseconds: 200));
    expect(StudentMotion.slow, const Duration(milliseconds: 320));
    expect(StudentMotion.easing, const Cubic(0.2, 0.8, 0.2, 1));
  });
}
