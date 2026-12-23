import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

enum ExpenseCategory {
  food(
    'Food',
    Icons.restaurant_rounded,
    'food',
    'Meals, groceries, snacks and drinks.',
  ),
  transport(
    'Transport',
    Icons.directions_bus_rounded,
    'transport',
    'Bus, metro, taxi, ride-sharing and fuel.',
  ),
  shopping(
    'Shopping',
    Icons.shopping_bag_rounded,
    'shopping',
    'Clothes, gadgets and everyday purchases.',
  ),
  bills(
    'Bills',
    Icons.receipt_long_rounded,
    'bills',
    'Rent, electricity, internet and phone bills.',
  ),
  health(
    'Health',
    Icons.local_hospital_rounded,
    'health',
    'Medicine, doctor visits and the gym.',
  ),
  education(
    'Education',
    Icons.school_rounded,
    'education',
    'Books, courses, printing and university fees.',
  ),
  entertainment(
    'Fun',
    Icons.movie_rounded,
    'entertainment',
    'Movies, games, outings and subscriptions.',
  ),
  other(
    'Other',
    Icons.category_rounded,
    'other',
    'Anything that does not fit another category.',
  );

  const ExpenseCategory(
    this.label,
    this.icon,
    this.imageName,
    this.description,
  );

  final String label;
  final IconData icon;
  final String imageName;
  final String description;

  String get imagePath => 'assets/images/$imageName.png';

  /// Saved as the name ("food"); expenses from the first version of the
  /// app saved the label ("Food"), so accept both.
  static ExpenseCategory parse(String? raw) => values.firstWhere(
    (c) => c.name == raw || c.label == raw,
    orElse: () => ExpenseCategory.other,
  );
}

class Expense {
  Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.date,
    this.note = '',
  });

  /// Firestore document: users/{uid}/expenses/{id}.
  factory Expense.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    final category = ExpenseCategory.parse(data['category'] as String?);
    return Expense(
      id: doc.id,
      title: data['title'] as String? ?? category.label,
      amount: (data['amount'] as num).toDouble(),
      category: category,
      date: (data['date'] as Timestamp).toDate(),
      note: data['note'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'amount': amount,
    'category': category.name,
    'date': Timestamp.fromDate(date),
    'note': note,
  };

  final String id;
  final String title;
  final double amount;
  final ExpenseCategory category;
  final DateTime date;
  final String note;

  /// Description shown on the details screen.
  String get description => note.trim().isNotEmpty
      ? note.trim()
      : 'A ${category.label.toLowerCase()} expense. ${category.description}';
}
