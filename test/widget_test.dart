import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hostelcare/app/app.dart';
import 'package:hostelcare/core/constants/app_constants.dart';
import 'package:hostelcare/core/constants/app_strings.dart';
import 'package:hostelcare/core/utils/captcha_generator.dart';
import 'package:hostelcare/core/utils/validators.dart';

void main() {
  group('HostelCare Core Logic', () {
    test('loginIdToEmail maps custom Login IDs deterministically', () {
      expect(
        AppConstants.loginIdToEmail('STU001'),
        'stu001@hostelcare.app',
      );
      expect(
        AppConstants.loginIdToEmail(' war001 '),
        'war001@hostelcare.app',
      );
      expect(
        AppConstants.loginIdToEmail('ASW001'),
        'asw001@hostelcare.app',
      );
      expect(
        AppConstants.loginIdToEmail('CHW001'),
        'chw001@hostelcare.app',
      );
    });

    test('CaptchaGenerator generates valid addition and subtraction math', () {
      final generator = CaptchaGenerator(random: Random(42));
      for (var i = 0; i < 20; i++) {
        final challenge = generator.generate();
        expect(challenge.question.endsWith('= ?'), isTrue);
        expect(challenge.answer, greaterThanOrEqualTo(0));
        expect(
          Validators.validateCaptcha('${challenge.answer}', challenge.answer),
          isNull,
        );
        expect(
          Validators.validateCaptcha('${challenge.answer + 1}', challenge.answer),
          isNotNull,
        );
      }
    });

    test('Validators enforce Login ID, password, and complaint inputs', () {
      expect(Validators.validateLoginId(''), isNotNull);
      expect(Validators.validateLoginId('ab'), isNotNull);
      expect(Validators.validateLoginId('STU001'), isNull);

      expect(Validators.validatePassword('12345'), isNotNull);
      expect(Validators.validatePassword('secret123'), isNull);

      expect(Validators.validateComplaintTitle('Fan'), isNotNull);
      expect(
        Validators.validateComplaintTitle('Ceiling fan broken in Room 101'),
        isNull,
      );

      expect(Validators.validateComplaintDescription('Short'), isNotNull);
      expect(
        Validators.validateComplaintDescription(
          'Water leakage near the washroom sink since morning.',
        ),
        isNull,
      );
    });
  });

  group('LoginScreen Widget Smoke Tests', () {
    testWidgets('renders HostelCare login UI with CAPTCHA and Sign In', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const HostelCareApp(firebaseReadyOverride: false));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.appName), findsOneWidget);
      expect(find.text(AppStrings.loginTitle), findsOneWidget);
      expect(find.text(AppStrings.loginIdLabel), findsOneWidget);
      expect(find.text(AppStrings.passwordLabel), findsOneWidget);
      expect(find.text(AppStrings.captchaLabel), findsOneWidget);
      expect(find.text(AppStrings.signIn), findsOneWidget);

      // Scroll to Sign In button on default 800x600 test viewport and submit empty form
      final signInFinder = find.text(AppStrings.signIn);
      await tester.ensureVisible(signInFinder);
      await tester.pumpAndSettle();
      await tester.tap(signInFinder);
      await tester.pumpAndSettle();

      expect(find.text('Please enter your Login ID'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);
      expect(find.text('Please solve the math CAPTCHA'), findsOneWidget);

      // Verify refresh CAPTCHA button is interactive
      await tester.tap(find.byTooltip('Refresh CAPTCHA'));
      await tester.pump();
      expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
    });
  });
}
