import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../widgets/custom_field.dart';

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({super.key});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  
  String _selectedCategory = 'Food';
  String _transactionType = 'Expense';

  Future<void> _saveTransaction() async {
    final user = FirebaseAuth.instance.currentUser;

    if (_formKey.currentState!.validate() && user != null) {
      try {
        await FirebaseFirestore.instance.collection('transactions').add({
          'userId': user.uid, // The "Isolation" tag
          'title': _titleController.text.trim(),
          'amount': double.parse(_amountController.text),
          'category': _selectedCategory,
          'type': _transactionType,
          'date': Timestamp.now(),
        });
        if (mounted) Navigator.pop(context);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("New Transaction")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // Type Toggle
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'Expense', label: Text('Expense'), icon: Icon(Icons.remove_circle_outline)),
                  ButtonSegment(value: 'Income', label: Text('Income'), icon: Icon(Icons.add_circle_outline)),
                ],
                selected: {_transactionType},
                onSelectionChanged: (newSelection) {
                  setState(() {
                    _transactionType = newSelection.first;
                    // Reset category to avoid the dropdown crash
                    _selectedCategory = _transactionType == 'Expense' ? 'Food' : 'Salary';
                  });
                },
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: _transactionType == 'Income' ? Colors.green : Colors.red,
                  selectedForegroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 32),

              WalletFlowField(
                label: "What for?",
                icon: Icons.edit,
                controller: _titleController,
                validator: (v) => v!.isEmpty ? "Enter a title" : null,
              ),
              const SizedBox(height: 16),

              WalletFlowField(
                label: "Amount (RM)",
                icon: Icons.payments,
                controller: _amountController,
                validator: (v) => double.tryParse(v!) == null ? "Enter a valid number" : null,
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                value: _selectedCategory,
                decoration: const InputDecoration(labelText: "Category", prefixIcon: Icon(Icons.category), border: OutlineInputBorder()),
                items: (_transactionType == 'Expense' 
                        ? ['Food', 'Transport', 'Bills', 'Shopping', 'Other']
                        : ['Salary', 'Gift', 'Investment', 'Other'])
                    .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                    .toList(),
                onChanged: (val) => setState(() => _selectedCategory = val!),
              ),
              
              const SizedBox(height: 40),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _saveTransaction,
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
                  child: const Text("Save to Cloud", style: TextStyle(color: Colors.white)),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}