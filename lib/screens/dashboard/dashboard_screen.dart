import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../models/transaction_model.dart';
import '../analytics/analytics_screen.dart';
import '../profile/profile_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text("WalletFlow"),
        actions: [
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ProfileScreen()),
            ),
            icon: const Icon(Icons.person_outline),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        // Only fetch transactions belonging to the current user
        stream: FirebaseFirestore.instance
            .collection('transactions')
            .where('userId', isEqualTo: user?.uid)
            .orderBy('date', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("Welcome! Tap + to start."));
          }

          // Convert docs to Model list
          final transactions = snapshot.data!.docs.map((doc) {
            return TransactionModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
          }).toList();

          // Calculate Balance
          double balance = 0;
          for (var tx in transactions) {
            balance += (tx.type == 'Income' ? tx.amount : -tx.amount);
          }

          return Column(
            children: [
              // Summary Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(32),
                color: Colors.teal,
                child: Column(
                  children: [
                    const Text("CURRENT BALANCE", style: TextStyle(color: Colors.white70, letterSpacing: 1.5)),
                    Text("RM ${balance.toStringAsFixed(2)}",
                        style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),

              Card(
                margin: const EdgeInsets.all(16),
                child: ListTile(
                  leading: const Icon(Icons.pie_chart, color: Colors.teal),
                  title: const Text("View Spending Analytics"),
                  subtitle: const Text("See where your money goes"),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context, 
                    MaterialPageRoute(builder: (context) => const AnalyticsScreen())
                  ),
                ),
              ),

              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("RECENT FLOW", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                  ],
                ),
              ),

              Expanded(
                child: ListView.builder(
                  itemCount: transactions.length > 5 ? 5 : transactions.length, // Show top 5
                  itemBuilder: (context, index) {
                    final tx = transactions[index];
                    final isIncome = tx.type == 'Income';
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: isIncome ? Colors.green.shade50 : Colors.red.shade50,
                        child: Icon(isIncome ? Icons.trending_up : Icons.trending_down, 
                                   color: isIncome ? Colors.green : Colors.red),
                      ),
                      title: Text(tx.title),
                      subtitle: Text(tx.category),
                      trailing: Text(
                        "${isIncome ? '+' : '-'} RM ${tx.amount.toStringAsFixed(2)}",
                        style: TextStyle(color: isIncome ? Colors.green : Colors.red, fontWeight: FontWeight.bold),
                      ),
                    );
                  },
                ),
              ),
              
              TextButton(
                onPressed: () => Navigator.pushNamed(context, '/history'),
                child: const Text("View All Transactions"),
              ),
              const SizedBox(height: 20),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.pushNamed(context, '/add'),
        backgroundColor: Colors.teal,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}