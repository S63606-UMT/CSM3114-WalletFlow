import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../models/transaction_model.dart';
import '../../widgets/custom_field.dart';

class TransactionDetailScreen extends StatefulWidget {
  final TransactionModel transaction;

  const TransactionDetailScreen({super.key, required this.transaction});

  @override
  State<TransactionDetailScreen> createState() => _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _amountController;
  late String _selectedCategory;
  late String _transactionType;
  bool _isLoading = false;

  // Define category lists globally within the state for consistency 
  final List<String> _expenseCategories = ['Food', 'Transport', 'Bills', 'Shopping', 'Other'];
  final List<String> _incomeCategories = ['Salary', 'Gift', 'Investment', 'Other'];

  @override
  void initState() {
    super.initState();
    // Initialize controllers with existing data 
    _titleController = TextEditingController(text: widget.transaction.title);
    _amountController = TextEditingController(text: widget.transaction.amount.toString());
    _selectedCategory = widget.transaction.category;
    _transactionType = widget.transaction.type;
  }

  // UPDATE LOGIC 
  Future<void> _updateTransaction() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        await FirebaseFirestore.instance
            .collection('transactions')
            .doc(widget.transaction.id)
            .update({
          'title': _titleController.text.trim(),
          'amount': double.parse(_amountController.text),
          'category': _selectedCategory,
          'type': _transactionType,
        });
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Updated successfully!")),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Update failed: $e")),
        );
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  // DELETE LOGIC 
  Future<void> _deleteTransaction() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Transaction?"),
        content: const Text("This action cannot be undone."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isLoading = true);
      try {
        await FirebaseFirestore.instance
            .collection('transactions')
            .doc(widget.transaction.id)
            .delete();
        if (mounted) {
          Navigator.pop(context); // Return to History screen
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Deleted successfully")),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Delete failed: $e")),
        );
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Edit Transaction"),
        actions: [
          IconButton(
            onPressed: _deleteTransaction,
            icon: const Icon(Icons.delete_outline, color: Colors.white),
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'Expense', label: Text('Expense'), icon: Icon(Icons.remove_circle_outline)),
                        ButtonSegment(value: 'Income', label: Text('Income'), icon: Icon(Icons.add_circle_outline)),
                      ],
                      selected: {_transactionType},
                      onSelectionChanged: (val) {
                        setState(() {
                          _transactionType = val.first;
                          // FIX: Reset category to a valid default in the new list 
                          _selectedCategory = _transactionType == 'Expense'
                              ? _expenseCategories[0]
                              : _incomeCategories[0];
                        });
                      },
                      style: SegmentedButton.styleFrom(
                        selectedBackgroundColor:
                            _transactionType == 'Income' ? Colors.green : Colors.red,
                        selectedForegroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 32),
                    WalletFlowField(
                      label: "Title",
                      icon: Icons.edit,
                      controller: _titleController,
                      validator: (v) => v!.isEmpty ? "Title required" : null,
                    ),
                    const SizedBox(height: 16),
                    WalletFlowField(
                      label: "Amount (RM)",
                      icon: Icons.payments,
                      controller: _amountController,
                      validator: (v) =>
                          double.tryParse(v!) == null ? "Invalid number" : null,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _selectedCategory,
                      decoration: const InputDecoration(
                        labelText: "Category",
                        border: OutlineInputBorder(),
                      ),
                      items: (_transactionType == 'Expense'
                              ? _expenseCategories
                              : _incomeCategories)
                          .map((cat) =>
                              DropdownMenuItem(value: cat, child: Text(cat)))
                          .toList(),
                      onChanged: (val) => setState(() => _selectedCategory = val!),
                    ),
                    const SizedBox(height: 40),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _updateTransaction,
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
                        child: const Text("Update Transaction",
                            style: TextStyle(color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}