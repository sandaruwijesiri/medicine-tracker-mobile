import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_tracker/data/controller.dart';
import 'package:medicine_tracker/data/models.dart';
import 'package:medicine_tracker/main.dart';

class LifecycleController extends AppController {
  final calls = <String>[];
  @override
  Future<void> mutate(String action, Json input) async {
    calls.add(action);
    final schedule = state!.json['schedules'][0] as Map;
    if (action == 'schedule-status') schedule['active'] = input['active'];
    if (action == 'schedule-stop') {
      schedule['active'] = false;
      schedule['stoppedAt'] = '2026-12-01T10:00:00Z';
    }
    notifyListeners();
  }
}

void main() {
  testWidgets('pause and stop controls preserve the schedule and disable stopped edits', (tester) async {
    final app = LifecycleController()
      ..loading = false
      ..user = {'id': 'u', 'name': 'Alex'}
      ..state = CabinetState({
        'medicines': [{'id':'m','name':'Drug','strength':'500 mg','unit':'tablets'}],
        'schedules': [{
          'id':'s','medicineId':'m','active':true,'amount':1,
          'times':['08:00'],'days':[0,1,2,3,4,5,6],
          'start':'2026-01-01','end':'','zone':'Asia/Colombo',
          'startAt':'2026-01-01T02:30:00Z',
        }],
        'occurrences': [], 'scheduleHistory': [],
      });
    await tester.pumpWidget(MedicineTrackerApp(controller:app));
    await tester.tap(find.text('Schedules').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Pause'),150,scrollable:find.byType(Scrollable).first);
    await tester.tap(find.text('Pause'));await tester.pumpAndSettle();
    expect(app.calls,['schedule-status']);
    expect(find.text('Resume'),findsOneWidget);
    await tester.tap(find.text('Stop schedule'));await tester.pumpAndSettle();
    expect(find.text('Stop this schedule?'),findsOneWidget);
    await tester.tap(find.text('Stop schedule').last);await tester.pumpAndSettle();
    expect(app.calls,['schedule-status','schedule-stop']);
    expect(app.state!.schedules.length,1);
    expect(find.text('Stopped'),findsOneWidget);
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton,'Edit schedule')).onPressed,isNull);
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton,'Resume')).onPressed,isNull);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());app.dispose();
  });

  testWidgets('schedule history shows saved settings and labels unknown legacy creation dates', (tester) async {
    final app = AppController()
      ..loading = false
      ..user = {'id': 'u', 'name': 'Alex'}
      ..state = CabinetState({
        'medicines': [], 'schedules': [], 'occurrences': [],
        'scheduleHistory': [{
          'id': 'baseline', 'scheduleId': 's', 'action': 'Existing schedule',
          'createdAt': '2026-12-01T08:00:00Z',
          'snapshot': {
            'medicineName': 'Original brand', 'strength': '500 mg',
            'amount': 2, 'unit': 'tablets', 'locationName': 'Home',
            'active': true, 'times': ['08:00'], 'days': [1, 3],
            'start': '2026-11-01', 'end': '', 'zone': 'Asia/Colombo',
            'instructions': 'Original instructions',
          },
        }],
      });
    await tester.pumpWidget(MedicineTrackerApp(controller: app));
    await tester.tap(find.text('Schedules').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Original brand · 500 mg'), 200,
      scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Original brand · 500 mg'));
    await tester.pumpAndSettle();
    expect(find.text('Original creation date unknown. Date above is when this baseline was saved.'), findsOneWidget);
    expect(find.text('2 tablets · Home'), findsOneWidget);
    expect(find.text('Mon, Wed · Asia/Colombo'), findsOneWidget);
    expect(find.text('Original instructions'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    app.dispose();
  });
}
