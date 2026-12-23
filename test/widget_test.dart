import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:expenses_app_tracker/models/expense.dart';
import 'package:expenses_app_tracker/screens/home_screen.dart';
import 'package:expenses_app_tracker/screens/login_screen.dart';
import 'package:expenses_app_tracker/theme/app_theme.dart';
import 'package:expenses_app_tracker/utils/formatters.dart';

// Phone-width screen so layout overflows fail the test.
void useScreen(WidgetTester tester, {double height = 844}) {
  tester.view.physicalSize = Size(390 * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

CollectionReference<Map<String, dynamic>> userExpenses(
  FakeFirebaseFirestore db,
) => db.collection('users').doc('test-user').collection('expenses');

// HomeScreen on an in-memory Firestore instead of the real cloud one.
Future<void> pumpHome(WidgetTester tester, FakeFirebaseFirestore db) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: HomeScreen(expenses: userExpenses(db)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('formatMoney and formatDate', () {
    expect(formatMoney(0), 'EGP 0.00');
    expect(formatMoney(1234.5), 'EGP 1,234.50');
    expect(formatMoney(1000000), 'EGP 1,000,000.00');
    expect(formatDate(DateTime(2026, 11, 19)), 'Nov 19, 2026');
  });

  test('ExpenseCategory.parse reads new and old saved values', () {
    expect(ExpenseCategory.parse('food'), ExpenseCategory.food);
    expect(
      ExpenseCategory.parse('Food'),
      ExpenseCategory.food,
    ); // first version
    expect(ExpenseCategory.parse('Fun'), ExpenseCategory.entertainment);
    expect(ExpenseCategory.parse('nonsense'), ExpenseCategory.other);
    expect(ExpenseCategory.parse(null), ExpenseCategory.other);
  });

  test('authErrorMessage turns Firebase error codes into clear messages', () {
    String message(String code, [String? fallback]) =>
        authErrorMessage(FirebaseAuthException(code: code, message: fallback));

    expect(message('weak-password'), 'The password provided is too weak.');
    expect(
      message('email-already-in-use'),
      'An account already exists for that email.',
    );
    expect(message('invalid-credential'), 'Wrong email or password.');
    expect(message('something-else', 'Server says no'), 'Server says no');
  });

  testWidgets('Login form validates before calling Firebase', (tester) async {
    useScreen(tester);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const LoginScreen()),
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Login'));
    await tester.pump();
    expect(find.text('Please enter your email'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);

    await tester.tap(find.text("Don't have an account? Sign up"));
    await tester.pump();
    expect(find.text('Create account'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Sign up'), findsOneWidget);
  });

  testWidgets('Add, swipe-delete and undo update Firestore and the dashboard', (
    tester,
  ) async {
    useScreen(tester, height: 1200); // whole Add Expense form on screen
    final db = FakeFirebaseFirestore();
    await pumpHome(tester, db);
    expect(find.text('No expenses yet'), findsOneWidget);
    expect(find.text('0 items'), findsOneWidget);

    await tester.tap(find.text('Add Expense'));
    await tester.pumpAndSettle();

    // Amount and category are both required.
    await tester.tap(find.text('Save Expense'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter an amount'), findsOneWidget);
    expect(find.text('Please choose a category'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, '85.5');
    await tester.tap(find.text('Food'));
    await tester.tap(find.text('Save Expense'));
    await tester.pumpAndSettle();

    expect(find.text('-EGP 85.50'), findsOneWidget);
    expect(find.text('1 items'), findsOneWidget);
    expect(find.text('Expense of EGP 85.50 added'), findsOneWidget);
    final saved = (await userExpenses(db).get()).docs.single.data();
    expect(saved['title'], 'Food'); // no title typed -> category name
    expect(saved['category'], 'food');
    expect(saved['amount'], 85.5);
    expect(saved['note'], '');
    expect(saved['date'], isA<Timestamp>());

    // The floating snackbar is a Dismissible too, so target the row.
    await tester.drag(
      find.widgetWithText(Dismissible, '-EGP 85.50'),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('No expenses yet'), findsOneWidget);
    expect((await userExpenses(db).get()).docs, isEmpty);

    await tester.tap(find.text('UNDO'));
    await tester.pumpAndSettle();
    expect(find.text('-EGP 85.50'), findsOneWidget);
    expect((await userExpenses(db).get()).docs, hasLength(1));
  });

  testWidgets('Old and new expenses load newest first; details deletes', (
    tester,
  ) async {
    useScreen(tester);
    final db = FakeFirebaseFirestore();
    // Saved by the first version of the app: no title or note.
    await userExpenses(db).add({
      'category': 'Food',
      'amount': 120.0,
      'date': Timestamp.fromDate(DateTime(2026, 10, 20)),
    });
    await userExpenses(db).add(
      Expense(
        id: '',
        title: 'Internet bill',
        amount: 300,
        category: ExpenseCategory.bills,
        date: DateTime(2026, 10, 22),
        note: 'Monthly home internet package.',
      ).toJson(),
    );

    await pumpHome(tester, db);
    expect(find.text('EGP 420.00'), findsOneWidget); // dashboard total
    expect(find.text('2 items'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('-EGP 300.00')).dy,
      lessThan(tester.getTopLeft(find.text('-EGP 120.00')).dy),
    );

    await tester.tap(find.text('Internet bill'));
    await tester.pumpAndSettle();
    expect(find.text('Expense Details'), findsOneWidget);
    expect(find.text('Monthly home internet package.'), findsOneWidget);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete expense?'), findsOneWidget);
    await tester.tap(find.text('Delete').last); // the dialog's button
    await tester.pumpAndSettle();

    expect(find.text('Expense Details'), findsNothing);
    expect(find.text('1 items'), findsOneWidget);
    final left = (await userExpenses(db).get()).docs.single.data();
    expect(left['category'], 'Food');
  });
}
