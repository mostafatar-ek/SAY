import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/expense.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/dashboard_card.dart';
import '../widgets/expense_tile.dart';
import 'add_expense_screen.dart';
import 'details_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.expenses});

  /// This user's expenses: users/{uid}/expenses in Firestore.
  final CollectionReference<Map<String, dynamic>> expenses;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Live list, newest first: Firestore pushes every add/delete here.
  late final _stream = widget.expenses
      .orderBy('date', descending: true)
      .snapshots();

  // Swiped-away expenses leave the list at once, before Firestore confirms.
  final _hidden = <String>{};

  // Writes show up instantly; if the server rejects one it is rolled back,
  // so tell the user instead of letting the change vanish silently.
  Future<void> _write(Future<Object?> write) async {
    try {
      await write;
    } on FirebaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not save: ${e.message}')));
    }
  }

  void _openDetails(Expense expense) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailsScreen(
          expense: expense,
          onDelete: () => _deleteWithUndo(expense),
        ),
      ),
    );
  }

  Future<void> _openAddExpense() async {
    final expense = await Navigator.of(context).push<Expense>(
      MaterialPageRoute(builder: (_) => const AddExpenseScreen()),
    );
    if (expense == null) return;
    _write(widget.expenses.add(expense.toJson()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.egyptianBlue,
        content: Text('Expense of ${formatMoney(expense.amount)} added'),
      ),
    );
  }

  void _deleteWithUndo(Expense expense) {
    setState(() => _hidden.add(expense.id));
    _write(widget.expenses.doc(expense.id).delete());
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('"${expense.title}" deleted'),
        action: SnackBarAction(
          label: 'UNDO',
          textColor: const Color(0xFFFF8A80),
          // Same id again, so the expense comes back exactly as it was.
          onPressed: () {
            if (mounted) setState(() => _hidden.remove(expense.id));
            _write(widget.expenses.doc(expense.id).set(expense.toJson()));
          },
        ),
      ),
    );
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will return to the login screen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.scarlet),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    // The auth gate in main.dart shows the login screen once signed out.
    if (confirmed == true) await FirebaseAuth.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Expenses'),
        leading: const Padding(
          padding: EdgeInsets.only(left: 12),
          child: Icon(Icons.account_balance_wallet_rounded),
        ),
        leadingWidth: 44,
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _logout,
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddExpense,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add Expense',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Could not load expenses:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final expenses = [
            for (final doc in snapshot.data!.docs)
              if (!_hidden.contains(doc.id)) Expense.fromDoc(doc),
          ];
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            itemCount: expenses.isEmpty ? 2 : expenses.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) return _Header(expenses: expenses);
              if (expenses.isEmpty) return const _EmptyState();
              final expense = expenses[index - 1];
              return ExpenseTile(
                expense: expense,
                onTap: () => _openDetails(expense),
                onDelete: () => _deleteWithUndo(expense),
              );
            },
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.expenses});

  final List<Expense> expenses;

  @override
  Widget build(BuildContext context) {
    final total = expenses.fold(0.0, (running, e) => running + e.amount);
    final totals = <ExpenseCategory, double>{};
    for (final e in expenses) {
      totals[e.category] = (totals[e.category] ?? 0) + e.amount;
    }
    final byCategory = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final count = expenses.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashboardCard(total: total, count: count),
        if (byCategory.isNotEmpty) ...[
          const SizedBox(height: 22),
          const _SectionTitle('Spending by category'),
          const SizedBox(height: 10),
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: byCategory.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, i) => CategoryChip(
                category: byCategory[i].key,
                amount: byCategory[i].value,
              ),
            ),
          ),
        ],
        const SizedBox(height: 22),
        Row(
          children: [
            const Expanded(child: _SectionTitle('Recent expenses')),
            const SizedBox(width: 8),
            Text(
              '$count items',
              style: const TextStyle(color: AppColors.textMuted),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (count > 0)
          const Text(
            'Tap an expense for details · swipe left to delete',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        const SizedBox(height: 10),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: const TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w800,
      color: AppColors.textDark,
    ),
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: const BoxDecoration(
              color: AppColors.stoneBlueLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              size: 44,
              color: AppColors.egyptianBlue,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'No expenses yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tap "Add Expense" to record your first one.',
            style: TextStyle(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
