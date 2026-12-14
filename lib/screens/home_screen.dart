import 'package:material_ui/material_ui.dart';

import '../config/api_config.dart';
import '../models/feedback_entry.dart';
import '../services/classifier_service.dart';
import '../services/feedback_store.dart';
import 'dashboard_screen.dart';
import 'feedback_form_screen.dart';
import 'history_screen.dart';
import 'result_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.apiConfig,
    required this.classifierService,
    required this.feedbackStore,
    super.key,
  });

  final ApiConfig apiConfig;
  final ClassifierService classifierService;
  final FeedbackStore feedbackStore;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const int _dashboardTab = 0;
  static const int _submissionTab = 1;
  static const int _historyTab = 2;
  static const int _settingsTab = 3;

  int _selectedIndex = _dashboardTab;

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(
      canPop: _selectedIndex == _dashboardTab,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selectedIndex != _dashboardTab) {
          _selectTab(_dashboardTab);
        }
      },
      child: Scaffold(
        body: IndexedStack(
          index: _selectedIndex,
          children: [
            DashboardScreen(
              apiConfig: widget.apiConfig,
              feedbackStore: widget.feedbackStore,
              onSubmitFeedback: () => _selectTab(_submissionTab),
              onViewHistory: () => _selectTab(_historyTab),
              onOpenSettings: () => _selectTab(_settingsTab),
              onOpenResult: _openDashboardResult,
            ),
            FeedbackFormScreen(
              apiConfig: widget.apiConfig,
              classifierService: widget.classifierService,
              feedbackStore: widget.feedbackStore,
              onOpenSettings: () => _selectTab(_settingsTab),
              onSelectSubmissionTab: () => _selectTab(_submissionTab),
              onReturnHome: () => _selectTab(_dashboardTab),
              isActive: () => _selectedIndex == _submissionTab,
            ),
            HistoryScreen(
              apiConfig: widget.apiConfig,
              classifierService: widget.classifierService,
              feedbackStore: widget.feedbackStore,
              onSelectSubmissionTab: () => _selectTab(_submissionTab),
              onReturnHome: () => _selectTab(_dashboardTab),
            ),
            SettingsScreen(
              apiConfig: widget.apiConfig,
              classifierService: widget.classifierService,
            ),
          ],
        ),
        bottomNavigationBar: _buildNavigationBar(),
      ),
    );
  }

  Widget _buildNavigationBar() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return NavigationBar(
          key: const ValueKey('main-navigation-bar'),
          labelBehavior: constraints.maxWidth < 400
              ? NavigationDestinationLabelBehavior.onlyShowSelected
              : NavigationDestinationLabelBehavior.alwaysShow,
          selectedIndex: _selectedIndex,
          onDestinationSelected: _selectTab,
          destinations: const [
            NavigationDestination(
              key: ValueKey('navigation-dashboard'),
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard_rounded),
              label: 'Dashboard',
            ),
            NavigationDestination(
              key: ValueKey('home-submit-feedback-button'),
              icon: Icon(Icons.add_comment_outlined),
              selectedIcon: Icon(Icons.add_comment_rounded),
              label: 'Submit Feedback',
            ),
            NavigationDestination(
              key: ValueKey('home-feedback-history-button'),
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history_rounded),
              label: 'History',
            ),
            NavigationDestination(
              key: ValueKey('home-api-settings-button'),
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings_rounded),
              label: 'Settings',
            ),
          ],
        );
      },
    );
  }

  void _selectTab(int index) {
    if (_selectedIndex == index) {
      return;
    }
    setState(() => _selectedIndex = index);
  }

  void _openDashboardResult(FeedbackEntry entry) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(
          entry: entry,
          storageWarning: widget.feedbackStore.storageError,
          onSubmitAnother: () {
            Navigator.of(context).pop();
            _selectTab(_submissionTab);
          },
          onReturnHome: () {
            Navigator.of(context).pop();
            _selectTab(_dashboardTab);
          },
        ),
      ),
    );
  }
}
