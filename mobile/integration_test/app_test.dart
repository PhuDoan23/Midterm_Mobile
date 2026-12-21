import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:toeic_reading/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Full Demo E2E: student exam lifecycle & lecturer portal', (
    tester,
  ) async {
    app.main();
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // 1. Verify demo mode badge on login screen
    expect(find.text('Demo — dữ liệu trên thiết bị'), findsOneWidget);
    await tester.tap(find.byKey(const Key('demo-student-btn')));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // 2. Navigate to Exam list tab and start exam
    await tester.tap(find.text('Đề thi'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.byKey(const Key('start-exam-exam-test-10')));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // 3. Answer question, flag, verify timer visible
    expect(find.byKey(const Key('exam-timer')), findsOneWidget);
    await tester.tap(find.byKey(const Key('option-B')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('flag-question-btn')));
    await tester.pumpAndSettle();

    // 4. Submit with confirmation dialog
    await tester.tap(find.byKey(const Key('submit-exam-btn')));
    await tester.pumpAndSettle();
    expect(find.text('Xác nhận nộp bài thi'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-submit-btn')));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // 5. Verify Result screen
    expect(find.text('Kết quả bài thi'), findsOneWidget);
    expect(find.byKey(const Key('result-toeic-score')), findsOneWidget);

    // 6. Back to HomeShell -> History -> Logout
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lịch sử'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Xem kết quả'), findsWidgets);

    await tester.tap(find.byTooltip('Đăng xuất'));
    await tester.pumpAndSettle();

    // 7. Enter Lecturer role -> Manage Exams -> Analytics
    await tester.tap(find.byKey(const Key('demo-lecturer-btn')));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.text('Quản lý'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.textContaining('Import DOCX (mô phỏng Demo)'), findsOneWidget);

    await tester.tap(find.text('Thống kê').first);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Top 10 câu sai nhiều nhất'), findsOneWidget);
  });
}
