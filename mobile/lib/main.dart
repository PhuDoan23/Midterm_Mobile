import 'package:material_ui/material_ui.dart';

import 'src/config/app_config.dart';
import 'src/core/storage.dart';
import 'src/repositories/api_exam_repository.dart';
import 'src/repositories/demo_exam_repository.dart';
import 'src/repositories/exam_repository.dart';
import 'src/state/app_controller.dart';
import 'src/ui/screens/home_shell.dart';
import 'src/ui/screens/login_screen.dart';
import 'src/ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  final draftStorage = SharedPrefsStorage();
  final ExamRepository repository = config.isDemo
      ? DemoExamRepository(storage: draftStorage)
      : ApiExamRepository(
          baseUrl: config.apiBaseUrl,
          tokenStorage: const SecureTokenStorage(),
        );
  final controller = AppController(
    config: config,
    repository: repository,
    draftStorage: draftStorage,
  );
  controller.initialize();
  runApp(ToeicReadingApp(controller: controller));
}

class ToeicReadingApp extends StatelessWidget {
  const ToeicReadingApp({required this.controller, super.key});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TOEIC Reading Studio',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(brightness: Brightness.light),
      darkTheme: buildAppTheme(brightness: Brightness.dark),
      home: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          if (controller.initializing) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (!controller.isLoggedIn) {
            return LoginScreen(controller: controller);
          }
          return HomeShell(controller: controller);
        },
      ),
    );
  }
}
