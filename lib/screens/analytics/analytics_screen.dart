import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../models/transaction_model.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text("Spending Analytics")),
      body: StreamBuilder<QuerySnapshot>(
        // User Isolation is maintained here
        stream: FirebaseFirestore.instance
            .collection('transactions')
            .where('userId', isEqualTo: user?.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No data available for analysis yet."));
          }

          // 1. Process Data: Convert to Model and Filter Expenses
          final transactions = snapshot.data!.docs.map((doc) {
            return TransactionModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
          }).where((tx) => tx.type == 'Expense').toList();

          if (transactions.isEmpty) {
            return const Center(child: Text("Add some expenses to see the breakdown!"));
          }

          // 2. Aggregate by Category
          Map<String, double> categoryTotals = {};
          double totalSpending = 0;

          for (var tx in transactions) {
            categoryTotals[tx.category] = (categoryTotals[tx.category] ?? 0) + tx.amount;
            totalSpending += tx.amount;
          }

          // 3. UI Presentation
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("TOTAL EXPENSES", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                Text("RM ${totalSpending.toStringAsFixed(2)}", 
                     style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.redAccent)),
                const SizedBox(height: 30),
                const Text("CATEGORY BREAKDOWN", style: TextStyle(fontWeight: FontWeight.bold)),
                const Divider(),
                const SizedBox(height: 10),
                
                // Dynamic List of Category Progress Bars
                ...categoryTotals.entries.map((entry) {
                  double percentage = entry.value / totalSpending;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text("RM ${entry.value.toStringAsFixed(2)} (${(percentage * 100).toStringAsFixed(1)}%)"),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            value: percentage,
                            minHeight: 12,
                            backgroundColor: Colors.grey.shade200,
                            color: Colors.teal,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ],
            ),
          );
        },
      ),
    );
  }
}