import 'package:flutter/material.dart';
import 'models/crew_models.dart';
import 'screens/checklist1_screen.dart';
import 'screens/check_truck_screen.dart';
import 'screens/day_overview_screen.dart';
import 'screens/end_of_day_screen.dart';
import 'screens/home_screen.dart';
import 'screens/job_sheet_screen.dart';
import 'screens/load_truck_screen.dart';
import 'screens/login_screen.dart';
import 'screens/pickup_flow_screen.dart';
import 'screens/stop_flow_screen.dart';
import 'state/crew_state.dart';
import 'theme/sbd_theme.dart';
import 'widgets/app_chrome.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SbdCrewApp());
}

class SbdCrewApp extends StatefulWidget {
  const SbdCrewApp({super.key});

  @override
  State<SbdCrewApp> createState() => _SbdCrewAppState();
}

class _SbdCrewAppState extends State<SbdCrewApp> {
  final CrewState _state = CrewState();

  @override
  void initState() {
    super.initState();
    _state.init();
  }

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CrewStateScope(
      state: _state,
      child: AnimatedBuilder(
        animation: _state,
        builder: (context, _) {
          return MaterialApp(
            title: 'SBD Crew — Sales by Design',
            debugShowCheckedModeBanner: false,
            theme: SbdTheme.light(),
            darkTheme: SbdTheme.dark(),
            themeMode: _state.darkMode ? ThemeMode.dark : ThemeMode.light,
            home: _buildCurrentScreen(_state.screen),
          );
        },
      ),
    );
  }

  Widget _buildCurrentScreen(CrewScreen screen) {
    if (screen == CrewScreen.login) {
      return const LoginScreen();
    }

    Widget content;
    switch (screen) {
      case CrewScreen.home:
        content = const HomeScreen();
      case CrewScreen.checkTruck:
        content = const CheckTruckScreen();
      case CrewScreen.jobSheet:
        content = const JobSheetScreen();
      case CrewScreen.dayOverview:
        content = const DayOverviewScreen();
      case CrewScreen.loadTruck:
        content = const LoadTruckScreen();
      case CrewScreen.checklist1:
        content = const Checklist1Screen();
      case CrewScreen.pickupFlow:
        content = const PickupFlowScreen();
      case CrewScreen.stopFlow:
        content = const StopFlowScreen();
      case CrewScreen.endOfDay:
        content = const EndOfDayScreen();
      case CrewScreen.login:
        content = const LoginScreen();
    }

    return AppChromeScaffold(body: content);
  }
}
