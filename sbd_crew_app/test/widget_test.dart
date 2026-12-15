import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sbd_crew_app/main.dart';

void main() {
  testWidgets('SBD Crew launches cleanly to live production login with no demo mode',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const SbdCrewApp());
    await tester.pumpAndSettle();

    // Production branding, live portal URL, and auth controls are visible
    expect(find.text('FIELD LOGISTICS & CREW OPERATIONS'), findsOneWidget);
    expect(find.text('Crew Sign In'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('portal.salebydesignhomes.com.au'), findsOneWidget);

    // No demo mode entry points exist in the production app
    expect(find.textContaining('Demo'), findsNothing);
  });
}
