import 'dart:math';

/// Represents a mathematical addition or subtraction CAPTCHA challenge.
class CaptchaChallenge {
  const CaptchaChallenge({
    required this.question,
    required this.answer,
  });

  final String question;
  final int answer;
}

/// Generates random addition and subtraction math CAPTCHAs.
class CaptchaGenerator {
  CaptchaGenerator({Random? random}) : _random = random ?? Random();

  final Random _random;

  /// Generates a non-negative addition or subtraction question.
  CaptchaChallenge generate() {
    final isAddition = _random.nextBool();
    if (isAddition) {
      final a = _random.nextInt(18) + 2; // 2..19
      final b = _random.nextInt(18) + 2; // 2..19
      return CaptchaChallenge(
        question: '$a + $b = ?',
        answer: a + b,
      );
    } else {
      final b = _random.nextInt(15) + 2; // 2..16
      final a = b + _random.nextInt(15) + 1; // ensures a > b
      return CaptchaChallenge(
        question: '$a - $b = ?',
        answer: a - b,
      );
    }
  }
}
