import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../models/transaction_model.dart';
import 'transaction_detail_screen.dart'; // To navigate to Edit/Delete

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _filter = 'All'; // State for filter chips
  final String? _uid = FirebaseAuth.instance.currentUser?.uid;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Transaction History"),
      ),
      body: Column(
        children: [
          // 1. Filter Chips (All, Income, Expense)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: ['All', 'Income', 'Expense'].map((type) {
                return ChoiceChip(
                  label: Text(type),
                  selected: _filter == type,
                  onSelected: (selected) {
                    if (selected) setState(() => _filter = type);
                  },
                  selectedColor: Colors.teal.shade100,
                  labelStyle: TextStyle(
                    color: _filter == type ? Colors.teal : Colors.black,
                    fontWeight: _filter == type ? FontWeight.bold : FontWeight.normal,
                  ),
                );
              }).toList(),
            ),
          ),

          // 2. The Real-time List
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _getFilteredStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Text("Error: ${snapshot.error}\n\n(If this is an index error, check your console for the link.)", 
                      textAlign: TextAlign.center),
                    ),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.history_toggle_off, size: 64, color: Colors.grey.shade300),
                        const SizedBox(height: 16),
                        Text("No $_filter records found.", style: const TextStyle(color: Colors.grey)),
                      ],
                    ),
                  );
                }

                final docs = snapshot.data!.docs;

                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 20),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final tx = TransactionModel.fromMap(
                      docs[index].data() as Map<String, dynamic>, 
                      docs[index].id
                    );

                    final bool isIncome = tx.type == 'Income';

                    // WRAP WITH GESTURE DETECTOR TO NAVIGATE
                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => TransactionDetailScreen(transaction: tx),
                          ),
                        );
                      },
                      child: Card(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        elevation: 2,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isIncome ? Colors.green.shade50 : Colors.red.shade50,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                              color: isIncome ? Colors.green : Colors.red,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            tx.title,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text("${tx.category} • ${tx.date.day}/${tx.date.month}/${tx.date.year}"),
                          trailing: Text(
                            "${isIncome ? '+' : '-'} RM ${tx.amount.toStringAsFixed(2)}",
                            style: TextStyle(
                              color: isIncome ? Colors.green : Colors.red,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Logic to handle User Isolation and Type Filtering
  Stream<QuerySnapshot> _getFilteredStream() {
    var query = FirebaseFirestore.instance
        .collection('transactions')
        .where('userId', isEqualTo: _uid);

    if (_filter == 'All') {
      return query.orderBy('date', descending: true).snapshots();
    } else {
      // Filtering requires a composite index in Firestore!
      return query
          .where('type', isEqualTo: _filter)
          .orderBy('date', descending: true)
          .snapshots();
    }
  }
}