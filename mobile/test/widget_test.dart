import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toeic_reading/main.dart';
import 'package:toeic_reading/src/config/app_config.dart';
import 'package:toeic_reading/src/core/clock.dart';
import 'package:toeic_reading/src/core/storage.dart';
import 'package:toeic_reading/src/repositories/demo_exam_repository.dart';
import 'package:toeic_reading/src/state/app_controller.dart';

AppController buildTestAppController() {
  final storage = InMemoryStorage();
  final fixture = File('assets/demo/toeic_test_10.json').readAsStringSync();
  final repo = DemoExamRepository(
    storage: storage,
    clock: FakeClock(DateTime.parse('2026-12-21T02:00:00Z')),
    random: Random(0),
    loadFixtureJson: () async => fixture,
  );
  return AppController(
    config: const AppConfig(mode: AppMode.demo, apiBaseUrl: ''),
    repository: repo,
    draftStorage: storage,
  );
}

void main() {
  testWidgets(
    'Login shows demo badge without overflow on small screen and large font',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ctrl = buildTestAppController();
      await ctrl.initialize();

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 568),
            textScaler: TextScaler.linear(1.3),
          ),
          child: ToeicReadingApp(controller: ctrl),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Demo — dữ liệu trên thiết bị'), findsOneWidget);
      expect(find.byKey(const Key('demo-student-btn')), findsOneWidget);
      expect(find.byKey(const Key('demo-lecturer-btn')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Student can enter exam, pick option, confirm submit with unanswered count, and see result',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ctrl = buildTestAppController();
      await ctrl.initialize();
      await tester.pumpWidget(ToeicReadingApp(controller: ctrl));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('demo-student-btn')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Đề thi'));
      await tester.pumpAndSettle();
      expect(find.textContaining('ETS TOEIC Reading Test 10'), findsOneWidget);

      await tester.tap(find.byKey(const Key('start-exam-exam-test-10')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.byKey(const Key('option-A')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byKey(const Key('clear-answer-btn')), findsOneWidget);

      await tester.tap(find.byKey(const Key('submit-exam-btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Xác nhận nộp bài thi'), findsOneWidget);
      expect(find.text('99'), findsOneWidget);

      await tester.tap(find.byKey(const Key('confirm-submit-btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Kết quả bài thi'), findsOneWidget);
      expect(find.byKey(const Key('result-toeic-score')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
