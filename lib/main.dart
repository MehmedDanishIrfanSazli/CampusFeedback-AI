import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'config/api_config.dart';
import 'config/app_theme.dart';
import 'services/classifier_service.dart';
import 'services/feedback_store.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(
    CampusFeedbackApp(
      apiConfig: ApiConfig(),
      feedbackStore: PersistentFeedbackStore(),
    ),
  );
}

class CampusFeedbackApp extends StatefulWidget {
  CampusFeedbackApp({
    required this.apiConfig,
    ClassifierService? classifierService,
    FeedbackStore? feedbackStore,
    super.key,
  }) : classifierService =
           classifierService ?? ClassifierService(apiConfig: apiConfig),
       feedbackStore = feedbackStore ?? InMemoryFeedbackStore();

  final ApiConfig apiConfig;
  final ClassifierService classifierService;
  final FeedbackStore feedbackStore;

  @override
  State<CampusFeedbackApp> createState() => _CampusFeedbackAppState();
}

class _CampusFeedbackAppState extends State<CampusFeedbackApp> {
  @override
  void initState() {
    super.initState();
    unawaited(widget.feedbackStore.load());
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CampusFeedback AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: HomeScreen(
        apiConfig: widget.apiConfig,
        classifierService: widget.classifierService,
        feedbackStore: widget.feedbackStore,
      ),
    );
  }
}
