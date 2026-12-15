import 'package:flutter/material.dart';
import '../../../shared/demo/demo_seed_data.dart';
import '../../../shared/models/invoice_model.dart';

class InvoicesProvider extends ChangeNotifier {
  final DemoSeedData _seedData = DemoSeedData.instance;

  String _searchQuery = '';
  String _selectedStatus = 'All Statuses';
  int _currentPage = 1;
  final int _itemsPerPage = 10;
  InvoiceModel? _selectedInvoice;

  String get searchQuery => _searchQuery;
  String get selectedStatus => _selectedStatus;
  int get currentPage => _currentPage;
  int get itemsPerPage => _itemsPerPage;
  InvoiceModel? get selectedInvoice => _selectedInvoice;

  List<InvoiceModel> get filteredInvoices {
    return _seedData.invoices.where((inv) {
      final matchesSearch = _searchQuery.isEmpty ||
          inv.invoiceNumber.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          inv.ownerName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          inv.businessName.toLowerCase().contains(_searchQuery.toLowerCase());

      final matchesStatus = _selectedStatus == 'All Statuses' ||
          inv.paymentStatus.toLowerCase() == _selectedStatus.toLowerCase();

      return matchesSearch && matchesStatus;
    }).toList();
  }

  void setSearchQuery(String q) {
    _searchQuery = q;
    _currentPage = 1;
    notifyListeners();
  }

  void setStatusFilter(String s) {
    _selectedStatus = s;
    _currentPage = 1;
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = '';
    _selectedStatus = 'All Statuses';
    _currentPage = 1;
    notifyListeners();
  }

  void setPage(int p) {
    _currentPage = p;
    notifyListeners();
  }

  void selectInvoice(InvoiceModel inv) {
    _selectedInvoice = inv;
    notifyListeners();
  }
}
