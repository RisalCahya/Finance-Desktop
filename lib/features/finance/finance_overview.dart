import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_layout_tokens.dart';
import '../../core/theme/app_semantic_colors.dart';

import '../../data/database/app_database.dart';

import 'models/transaction_model.dart';
import 'models/budget_model.dart';
import 'services/transaction_service.dart';
import 'services/budget_service.dart';
import 'widgets/finance_statistics_section.dart';

class FinanceOverview extends StatefulWidget {
  const FinanceOverview({super.key});

  @override
  State<FinanceOverview> createState() => _FinanceOverviewState();
}

class _FinanceOverviewState extends State<FinanceOverview> {
  final List<FinanceAccount> _accounts = [];

  final List<Map<String, Object?>> _recentTransactions = [];

  bool _isLoading = true;
  int _statisticsRevision = 0;

  int _monthlyIncome = 0;

  int _monthlyExpense = 0;
  List<FinanceBudget> _budgets = [];
  final Map<int, int> _budgetUsage = {};

  int get _totalBalance =>
      _accounts.fold(0, (total, account) => total + account.balance);

  @override
  void initState() {
    super.initState();

    _loadFinanceData();
    _loadBudgets();
  }

  Future<void> _loadFinanceData() async {
    try {
      final db = await AppDatabase.instance.database;

      final accountRows = await db.query('accounts', orderBy: 'id DESC');

      final now = DateTime.now();

      final monthStart = DateTime(now.year, now.month, 1);

      final nextMonth = DateTime(now.year, now.month + 1, 1);

      final transactionRows = await db.rawQuery('''

        SELECT

          t.*,

          source.name AS account_name,

          destination.name AS destination_account_name

        FROM transactions t

        LEFT JOIN accounts source ON source.id = t.account_id

        LEFT JOIN accounts destination

          ON destination.id = t.destination_account_id

        ORDER BY t.transaction_date DESC, t.id DESC

        LIMIT 10

      ''');

      final monthlyRows = await db.query(
        'transactions',

        where: 'transaction_date >= ? AND transaction_date < ?',

        whereArgs: [monthStart.toIso8601String(), nextMonth.toIso8601String()],
      );

      var income = 0;

      var expense = 0;

      for (final row in monthlyRows) {
        final amount = row['amount'] as int;

        if (row['type'] == 'income') income += amount;

        if (row['type'] == 'expense') expense += amount;
      }

      if (!mounted) return;

      setState(() {
        _statisticsRevision++;

        _accounts
          ..clear()
          ..addAll(accountRows.map(FinanceAccount.fromMap));

        _recentTransactions
          ..clear()
          ..addAll(transactionRows);

        _monthlyIncome = income;

        _monthlyExpense = expense;

        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat data Finance: $error')),
      );
    }
  }

  Future<void> _loadBudgets() async {
    final now = DateTime.now();
    final budgets = await BudgetService.instance.getBudgets(
      month: now.month,
      year: now.year,
    );

    final usage = <int, int>{};
    for (final budget in budgets) {
      if (budget.id != null) {
        usage[budget.id!] = await BudgetService.instance.getUsedAmount(
          category: budget.category,
          month: now.month,
          year: now.year,
        );
      }
    }

    if (!mounted) return;
    setState(() {
      _budgets = budgets;
      _budgetUsage
        ..clear()
        ..addAll(usage);
    });
  }

  Future<void> _showBudgetDialog({FinanceBudget? budget}) async {
    final categoryController = TextEditingController(
      text: budget?.category ?? '',
    );
    final amountController = TextEditingController(
      text: budget?.amount.toString() ?? '',
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(budget == null ? 'Tambah Budget' : 'Edit Budget'),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: categoryController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Kategori pengeluaran',
                  hintText: 'Contoh: Makan, Transportasi',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Anggaran bulanan (Rp)',
                  hintText: 'Contoh: 1500000',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final category = categoryController.text.trim();
              final amount = int.tryParse(
                amountController.text
                    .trim()
                    .replaceAll('.', '')
                    .replaceAll(',', ''),
              );
              if (category.isEmpty || amount == null || amount <= 0) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Isi kategori dan nominal budget dengan benar.',
                    ),
                  ),
                );
                return;
              }
              final now = DateTime.now();
              Navigator.pop(dialogContext, true);
              _saveBudget(
                FinanceBudget(
                  id: budget?.id,
                  category: category,
                  amount: amount,
                  month: now.month,
                  year: now.year,
                ),
              );
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    await Future<void>.delayed(const Duration(milliseconds: 300));
    categoryController.dispose();
    amountController.dispose();

    if (saved == true && mounted) {
      // Saving is handled by the dialog callback.
    }
  }

  Future<void> _saveBudget(FinanceBudget budget) async {
    try {
      await BudgetService.instance.saveBudget(budget);
      await _loadBudgets();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Budget berhasil disimpan.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menyimpan budget: $error')));
    }
  }

  Future<void> _deleteBudget(FinanceBudget budget) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus budget?'),
        content: Text('Budget kategori "${budget.category}" akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || budget.id == null) return;
    try {
      await BudgetService.instance.deleteBudget(budget.id!);
      await _loadBudgets();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Budget berhasil dihapus.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menghapus budget: $error')));
    }
  }

  Widget _buildBudgetSection() {
    final colors = AppColors.of(context);
    final semantic = AppSemanticColors.of(context);
    final now = DateTime.now();
    const monthNames = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Budget Bulanan',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ),
            FilledButton.icon(
              onPressed: () => _showBudgetDialog(),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tambah Budget'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          '${monthNames[now.month - 1]} ${now.year}',
          style: TextStyle(color: colors.secondaryText),
        ),
        const SizedBox(height: 12),
        if (_budgets.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: AppRadii.cardRadius,
              border: Border.all(color: colors.border),
              boxShadow: AppShadows.card,
            ),
            child: Text(
              'Belum ada budget bulan ini. Tambahkan anggaran untuk memantau pengeluaranmu.',
              style: TextStyle(color: colors.secondaryText, height: 1.5),
            ),
          )
        else
          ..._budgets.map((budget) {
            final used = budget.id == null
                ? 0
                : (_budgetUsage[budget.id!] ?? 0);
            final progress = (used / budget.amount).clamp(0.0, 1.0);
            final remaining = budget.amount - used;
            final exceeded = used > budget.amount;

            return Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: AppRadii.cardRadius,
                border: Border.all(color: colors.border),
                boxShadow: AppShadows.card,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          budget.category,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'edit') {
                            _showBudgetDialog(budget: budget);
                          }
                          if (value == 'delete') {
                            _deleteBudget(budget);
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(value: 'edit', child: Text('Edit')),
                          PopupMenuItem(value: 'delete', child: Text('Hapus')),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Terpakai: ${_formatRupiah(used)}'),
                      Text('Anggaran: ${_formatRupiah(budget.amount)}'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 9,
                      backgroundColor: colors.surfaceSubtle,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        exceeded
                            ? semantic.danger
                            : colors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    exceeded
                        ? 'Melebihi anggaran ${_formatRupiah(used - budget.amount)}'
                        : 'Sisa: ${_formatRupiah(remaining)}',
                    style: TextStyle(
                      color: exceeded
                          ? semantic.danger
                          : colors.secondaryText,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Future<void> _editTransaction(Map<String, Object?> row) async {
    final transactionId = row['id'] as int;
    final original = FinanceTransaction.fromMap(row);
    final amountController = TextEditingController(
      text: original.amount.toString(),
    );
    final categoryController = TextEditingController(
      text: original.category ?? '',
    );
    final noteController = TextEditingController(text: original.note ?? '');

    var selectedType = original.type;
    int? selectedAccountId = original.accountId;
    int? selectedDestinationId = original.destinationAccountId;
    var selectedDate = original.transactionDate;

    final updated = await showDialog<FinanceTransaction>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit Transaksi'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: selectedType,
                    decoration: const InputDecoration(
                      labelText: 'Jenis transaksi',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'income',
                        child: Text('Pemasukan'),
                      ),
                      DropdownMenuItem(
                        value: 'expense',
                        child: Text('Pengeluaran'),
                      ),
                      DropdownMenuItem(
                        value: 'transfer',
                        child: Text('Transfer'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => selectedType = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Nominal (Rp)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: selectedAccountId,
                    decoration: const InputDecoration(
                      labelText: 'Rekening sumber',
                      border: OutlineInputBorder(),
                    ),
                    items: _accounts
                        .map(
                          (account) => DropdownMenuItem<int>(
                            value: account.id,
                            child: Text(account.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      setDialogState(() {
                        selectedAccountId = value;
                        if (selectedDestinationId == value) {
                          selectedDestinationId = null;
                        }
                      });
                    },
                  ),
                  if (selectedType == 'transfer') ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      initialValue: selectedDestinationId,
                      decoration: const InputDecoration(
                        labelText: 'Rekening tujuan',
                        border: OutlineInputBorder(),
                      ),
                      items: _accounts
                          .where((account) => account.id != selectedAccountId)
                          .map(
                            (account) => DropdownMenuItem<int>(
                              value: account.id,
                              child: Text(account.name),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setDialogState(() => selectedDestinationId = value),
                    ),
                  ],
                  if (selectedType != 'transfer') ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: categoryController,
                      decoration: const InputDecoration(
                        labelText: 'Kategori',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: dialogContext,
                        initialDate: selectedDate,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) {
                        setDialogState(() => selectedDate = picked);
                      }
                    },
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(_formatDate(selectedDate)),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Catatan (opsional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final amount = int.tryParse(
                  amountController.text
                      .trim()
                      .replaceAll('.', '')
                      .replaceAll(',', ''),
                );
                if (amount == null ||
                    amount <= 0 ||
                    selectedAccountId == null ||
                    (selectedType == 'transfer' &&
                        (selectedDestinationId == null ||
                            selectedDestinationId == selectedAccountId))) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('Periksa nominal dan rekening transaksi.'),
                    ),
                  );
                  return;
                }
                Navigator.pop(
                  dialogContext,
                  FinanceTransaction(
                    id: transactionId,
                    type: selectedType,
                    amount: amount,
                    category: selectedType == 'transfer'
                        ? 'Transfer'
                        : (categoryController.text.trim().isEmpty
                              ? 'Lainnya'
                              : categoryController.text.trim()),
                    accountId: selectedAccountId!,
                    destinationAccountId: selectedType == 'transfer'
                        ? selectedDestinationId
                        : null,
                    transactionDate: selectedDate,
                    note: noteController.text.trim().isEmpty
                        ? null
                        : noteController.text.trim(),
                  ),
                );
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    await Future<void>.delayed(const Duration(milliseconds: 300));
    amountController.dispose();
    categoryController.dispose();
    noteController.dispose();
    if (updated == null || !mounted) return;

    try {
      await FinanceTransactionService.instance.editTransaction(
        transactionId,
        updated,
      );
      await _loadFinanceData();
      await _loadBudgets();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaksi berhasil diperbarui.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengedit transaksi: $error')),
      );
    }
  }

  Future<void> _deleteTransaction(Map<String, Object?> row) async {
    final transactionId = row['id'] as int;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus transaksi?'),
        content: const Text(
          'Transaksi akan dihapus dan saldo rekening akan disesuaikan otomatis.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppSemanticColors.of(dialogContext).danger,
              foregroundColor: AppSemanticColors.of(dialogContext).onDanger,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await FinanceTransactionService.instance.deleteTransaction(transactionId);
      await _loadFinanceData();
      await _loadBudgets();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaksi berhasil dihapus.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus transaksi: $error')),
      );
    }
  }

  Future<void> _showTransactionHistory() async {
    try {
      final db = await AppDatabase.instance.database;
      final rows = await db.rawQuery('''
        SELECT
          t.*,
          source.name AS account_name,
          destination.name AS destination_account_name
        FROM transactions t
        LEFT JOIN accounts source ON source.id = t.account_id
        LEFT JOIN accounts destination
          ON destination.id = t.destination_account_id
        ORDER BY t.transaction_date DESC, t.id DESC
      ''');

      if (!mounted) return;

      String searchQuery = '';
      String selectedType = 'all';
      int? selectedAccountId;
      DateTime? selectedDate;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              final filteredRows = rows.where((row) {
                final type = row['type'] as String;
                final accountId = row['account_id'] as int;
                final destinationId = row['destination_account_id'] as int?;
                final accountName = (row['account_name'] as String? ?? '')
                    .toLowerCase();
                final destinationName =
                    (row['destination_account_name'] as String? ?? '')
                        .toLowerCase();
                final category = (row['category'] as String? ?? '')
                    .toLowerCase();
                final note = (row['note'] as String? ?? '').toLowerCase();
                final date = DateTime.parse(row['transaction_date'] as String);
                final keyword = searchQuery.trim().toLowerCase();

                final matchesType =
                    selectedType == 'all' || type == selectedType;
                final matchesAccount =
                    selectedAccountId == null ||
                    accountId == selectedAccountId ||
                    destinationId == selectedAccountId;
                final matchesDate =
                    selectedDate == null ||
                    (date.year == selectedDate!.year &&
                        date.month == selectedDate!.month &&
                        date.day == selectedDate!.day);
                final matchesSearch =
                    keyword.isEmpty ||
                    accountName.contains(keyword) ||
                    destinationName.contains(keyword) ||
                    category.contains(keyword) ||
                    note.contains(keyword) ||
                    (row['amount'] as int).toString().contains(keyword);

                return matchesType &&
                    matchesAccount &&
                    matchesDate &&
                    matchesSearch;
              }).toList();

              return AlertDialog(
                title: const Text('Riwayat Transaksi'),
                content: SizedBox(
                  width: 850,
                  height: 570,
                  child: Column(
                    children: [
                      TextField(
                        onChanged: (value) =>
                            setDialogState(() => searchQuery = value),
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search),
                          hintText:
                              'Cari kategori, rekening, catatan, nominal...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          SizedBox(
                            width: 180,
                            child: DropdownButtonFormField<String>(
                              initialValue: selectedType,
                              decoration: const InputDecoration(
                                labelText: 'Jenis transaksi',
                                border: OutlineInputBorder(),
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'all',
                                  child: Text('Semua jenis'),
                                ),
                                DropdownMenuItem(
                                  value: 'income',
                                  child: Text('Pemasukan'),
                                ),
                                DropdownMenuItem(
                                  value: 'expense',
                                  child: Text('Pengeluaran'),
                                ),
                                DropdownMenuItem(
                                  value: 'transfer',
                                  child: Text('Transfer'),
                                ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setDialogState(() => selectedType = value);
                                }
                              },
                            ),
                          ),
                          SizedBox(
                            width: 180,
                            child: DropdownButtonFormField<int?>(
                              initialValue: selectedAccountId,
                              decoration: const InputDecoration(
                                labelText: 'Rekening',
                                border: OutlineInputBorder(),
                              ),
                              items: [
                                const DropdownMenuItem<int?>(
                                  value: null,
                                  child: Text('Semua rekening'),
                                ),
                                ..._accounts.map(
                                  (account) => DropdownMenuItem<int?>(
                                    value: account.id,
                                    child: Text(account.name),
                                  ),
                                ),
                              ],
                              onChanged: (value) {
                                setDialogState(() => selectedAccountId = value);
                              },
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: dialogContext,
                                initialDate: selectedDate ?? DateTime.now(),
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                              );
                              if (picked != null) {
                                setDialogState(() => selectedDate = picked);
                              }
                            },
                            icon: const Icon(
                              Icons.calendar_today_outlined,
                              size: 16,
                            ),
                            label: Text(
                              selectedDate == null
                                  ? 'Semua tanggal'
                                  : _formatDate(selectedDate!),
                            ),
                          ),
                          if (selectedDate != null)
                            IconButton(
                              tooltip: 'Hapus filter tanggal',
                              onPressed: () =>
                                  setDialogState(() => selectedDate = null),
                              icon: const Icon(Icons.close),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '${filteredRows.length} transaksi ditemukan',
                          style: TextStyle(
                            color: AppColors.of(context).secondaryText,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: filteredRows.isEmpty
                            ? Center(
                                child: Text(
                                  'Tidak ada transaksi yang cocok.',
                                  style: TextStyle(
                                    color: AppColors.of(
                                      context,
                                    ).secondaryText,
                                  ),
                                ),
                              )
                            : ListView.separated(
                                itemCount: filteredRows.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (_, index) => _TransactionCard(
                                  transaction: filteredRows[index],
                                  onEdit: () {
                                    final selected = filteredRows[index];
                                    Navigator.pop(dialogContext);
                                    _editTransaction(selected);
                                  },
                                  onDelete: () {
                                    final selected = filteredRows[index];
                                    Navigator.pop(dialogContext);
                                    _deleteTransaction(selected);
                                  },
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Tutup'),
                  ),
                ],
              );
            },
          );
        },
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat riwayat transaksi: $error')),
      );
    }
  }

  Future<void> _showAccountDialog({int? editIndex}) async {
    final existingAccount = editIndex == null ? null : _accounts[editIndex];

    final nameController = TextEditingController(
      text: existingAccount?.name ?? '',
    );

    final balanceController = TextEditingController(
      text: existingAccount?.balance.toString() ?? '0',
    );

    String selectedType = existingAccount?.type ?? 'Bank';

    final account = await showDialog<FinanceAccount>(
      context: context,

      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(

              title: Text(
                existingAccount == null ? 'Tambah Rekening' : 'Edit Rekening',
              ),

              content: SizedBox(
                width: 380,

                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    const Text('Nama rekening'),

                    const SizedBox(height: 8),

                    TextField(
                      controller: nameController,

                      autofocus: true,

                      decoration: const InputDecoration(
                        hintText: 'Contoh: BCA, BRI, Cash',

                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 18),

                    const Text('Jenis rekening'),

                    const SizedBox(height: 8),

                    DropdownButtonFormField<String>(
                      initialValue: selectedType,

                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                      ),

                      items: const [
                        DropdownMenuItem(value: 'Bank', child: Text('Bank')),

                        DropdownMenuItem(value: 'Tunai', child: Text('Tunai')),

                        DropdownMenuItem(
                          value: 'E-Wallet',

                          child: Text('E-Wallet'),
                        ),

                        DropdownMenuItem(
                          value: 'Investasi',

                          child: Text('Investasi'),
                        ),

                        DropdownMenuItem(
                          value: 'Lainnya',

                          child: Text('Lainnya'),
                        ),
                      ],

                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => selectedType = value);
                        }
                      },
                    ),

                    const SizedBox(height: 18),

                    const Text('Saldo (Rp)'),

                    const SizedBox(height: 8),

                    TextField(
                      controller: balanceController,

                      keyboardType: TextInputType.number,

                      decoration: const InputDecoration(
                        hintText: '0',

                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),

              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),

                  child: const Text('Batal'),
                ),

                FilledButton(
                  onPressed: () {
                    final name = nameController.text.trim();

                    final balanceText = balanceController.text
                        .trim()
                        .replaceAll('.', '');

                    final balance = int.tryParse(balanceText);

                    if (name.isEmpty || balance == null || balance < 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Isi nama rekening dan saldo dengan benar.',
                          ),
                        ),
                      );

                      return;
                    }

                    Navigator.pop(
                      dialogContext,

                      FinanceAccount(
                        name: name,

                        type: selectedType,

                        balance: balance,
                      ),
                    );
                  },

                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    // Tunggu animasi penutupan dialog selesai sebelum melepas controller.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    nameController.dispose();
    balanceController.dispose();

    if (account != null && mounted) {
      try {
        final db = await AppDatabase.instance.database;

        if (editIndex == null) {
          await db.insert('accounts', account.toMap());
        } else {
          final existing = _accounts[editIndex];

          await db.update(
            'accounts',

            account.toMap(),

            where: 'id = ?',

            whereArgs: [existing.id],
          );
        }

        await _loadFinanceData();
      } catch (error) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan rekening: $error')),
        );
      }
    }
  }

  Future<void> _deleteAccount(int index) async {
    final account = _accounts[index];

    final confirmed = await showDialog<bool>(
      context: context,

      builder: (dialogContext) {
        return AlertDialog(

          title: const Text('Hapus rekening?'),

          content: Text('Rekening "${account.name}" akan dihapus dari daftar.'),

          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),

              child: const Text('Batal'),
            ),

            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppSemanticColors.of(dialogContext).danger,
                foregroundColor: AppSemanticColors.of(dialogContext).onDanger,
              ),

              onPressed: () => Navigator.pop(dialogContext, true),

              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      try {
        final db = await AppDatabase.instance.database;

        await db.delete('accounts', where: 'id = ?', whereArgs: [account.id]);

        await _loadFinanceData();
      } catch (error) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus rekening: $error')),
        );
      }
    }
  }

  Future<void> _showTransactionDialog() async {
    if (_accounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan rekening terlebih dahulu.')),
      );

      return;
    }

    final amountController = TextEditingController();

    final noteController = TextEditingController();

    final categoryController = TextEditingController();

    String selectedType = 'expense';

    int? selectedAccountId = _accounts.first.id;

    int? selectedDestinationId = _accounts.length > 1 ? _accounts[1].id : null;

    DateTime selectedDate = DateTime.now();

    bool isSaving = false;

    final saved = await showDialog<bool>(
      context: context,

      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final isTransfer = selectedType == 'transfer';

            Future<void> saveTransaction() async {
              final amountText = amountController.text.trim().replaceAll(
                '.',
                '',
              );

              final amount = int.tryParse(amountText);

              if (amount == null || amount <= 0 || selectedAccountId == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Masukkan nominal transaksi yang valid.'),
                  ),
                );

                return;
              }

              if (isTransfer &&
                  (selectedDestinationId == null ||
                      selectedDestinationId == selectedAccountId)) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Pilih rekening tujuan yang berbeda.'),
                  ),
                );

                return;
              }

              setDialogState(() => isSaving = true);

              try {
                final transaction = FinanceTransaction(
                  type: selectedType,

                  amount: amount,

                  category: isTransfer
                      ? 'Transfer'
                      : categoryController.text.trim().isEmpty
                      ? 'Lainnya'
                      : categoryController.text.trim(),

                  accountId: selectedAccountId!,

                  destinationAccountId: isTransfer
                      ? selectedDestinationId
                      : null,

                  transactionDate: selectedDate,

                  note: noteController.text.trim().isEmpty
                      ? null
                      : noteController.text.trim(),
                );

                await FinanceTransactionService.instance.addTransaction(
                  transaction,
                );

                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext, true);
                }
              } catch (error) {
                setDialogState(() => isSaving = false);

                if (!dialogContext.mounted) return;

                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(content: Text('Gagal menyimpan transaksi: $error')),
                );
              }
            }

            return AlertDialog(

              title: const Text('Tambah Transaksi'),

              content: SizedBox(
                width: 420,

                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,

                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      const Text('Jenis transaksi'),

                      const SizedBox(height: 8),

                      DropdownButtonFormField<String>(
                        initialValue: selectedType,

                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                        ),

                        items: const [
                          DropdownMenuItem(
                            value: 'income',

                            child: Text('Pemasukan'),
                          ),

                          DropdownMenuItem(
                            value: 'expense',

                            child: Text('Pengeluaran'),
                          ),

                          DropdownMenuItem(
                            value: 'transfer',

                            child: Text('Transfer antar rekening'),
                          ),
                        ],

                        onChanged: isSaving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setDialogState(() => selectedType = value);
                                }
                              },
                      ),

                      const SizedBox(height: 16),

                      const Text('Nominal (Rp)'),

                      const SizedBox(height: 8),

                      TextField(
                        controller: amountController,

                        keyboardType: TextInputType.number,

                        decoration: const InputDecoration(
                          hintText: 'Contoh: 50000',

                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 16),

                      const Text('Rekening sumber'),

                      const SizedBox(height: 8),

                      DropdownButtonFormField<int>(
                        initialValue: selectedAccountId,

                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                        ),

                        items: _accounts
                            .map(
                              (account) => DropdownMenuItem(
                                value: account.id,

                                child: Text(account.name),
                              ),
                            )
                            .toList(),

                        onChanged: isSaving
                            ? null
                            : (value) {
                                setDialogState(() {
                                  selectedAccountId = value;

                                  if (selectedDestinationId == value) {
                                    selectedDestinationId = _accounts
                                        .firstWhere(
                                          (account) => account.id != value,

                                          orElse: () => _accounts.first,
                                        )
                                        .id;
                                  }
                                });
                              },
                      ),

                      if (isTransfer) ...[
                        const SizedBox(height: 16),

                        const Text('Rekening tujuan'),

                        const SizedBox(height: 8),

                        DropdownButtonFormField<int>(
                          initialValue: selectedDestinationId,

                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                          ),

                          items: _accounts
                              .where(
                                (account) => account.id != selectedAccountId,
                              )
                              .map(
                                (account) => DropdownMenuItem(
                                  value: account.id,

                                  child: Text(account.name),
                                ),
                              )
                              .toList(),

                          onChanged: isSaving
                              ? null
                              : (value) {
                                  setDialogState(
                                    () => selectedDestinationId = value,
                                  );
                                },
                        ),
                      ],

                      if (!isTransfer) ...[
                        const SizedBox(height: 16),

                        const Text('Kategori'),

                        const SizedBox(height: 8),

                        TextField(
                          controller: categoryController,

                          decoration: const InputDecoration(
                            hintText: 'Contoh: Makan, Gaji, Transportasi',

                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],

                      const SizedBox(height: 16),

                      const Text('Tanggal transaksi'),

                      const SizedBox(height: 8),

                      OutlinedButton.icon(
                        onPressed: isSaving
                            ? null
                            : () async {
                                final picked = await showDatePicker(
                                  context: dialogContext,

                                  initialDate: selectedDate,

                                  firstDate: DateTime(2000),

                                  lastDate: DateTime(2100),
                                );

                                if (picked != null) {
                                  setDialogState(() => selectedDate = picked);
                                }
                              },

                        icon: const Icon(Icons.calendar_today_outlined),

                        label: Text(_formatDate(selectedDate)),
                      ),

                      const SizedBox(height: 16),

                      const Text('Catatan (opsional)'),

                      const SizedBox(height: 8),

                      TextField(
                        controller: noteController,

                        maxLines: 2,

                        decoration: const InputDecoration(
                          hintText: 'Tambahkan keterangan...',

                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.pop(dialogContext, false),

                  child: const Text('Batal'),
                ),

                FilledButton(
                  onPressed: isSaving ? null : saveTransaction,

                  child: isSaving
                      ? const SizedBox(
                          width: 18,

                          height: 18,

                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    // Tunggu animasi penutupan dialog selesai sebelum melepas controller.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    amountController.dispose();
    noteController.dispose();
    categoryController.dispose();

    if (saved == true && mounted) {
      await _loadFinanceData();
      await _loadBudgets();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaksi berhasil disimpan.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(30),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(
            'Finance',

            style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 8),

          Text(
            'Pantau saldo dan aktivitas keuanganmu.',

            style: TextStyle(color: colors.secondaryText),
          ),

          const SizedBox(height: 28),

          _TotalBalanceCard(balance: _totalBalance),

          const SizedBox(height: 20),

          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 650;

              final cardWidth = isWide
                  ? (constraints.maxWidth - 20) / 2
                  : constraints.maxWidth;

              return Wrap(
                spacing: 20,

                runSpacing: 20,

                children: [
                  _FinanceSummaryCard(
                    width: cardWidth,

                    title: 'Pemasukan bulan ini',

                    amount: _formatRupiah(_monthlyIncome),

                    icon: Icons.south_west_rounded,

                    color: AppSemanticColors.of(context).success,
                  ),

                  _FinanceSummaryCard(
                    width: cardWidth,

                    title: 'Pengeluaran bulan ini',

                    amount: _formatRupiah(_monthlyExpense),

                    icon: Icons.north_east_rounded,

                    color: AppSemanticColors.of(context).danger,
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 32),

          FinanceStatisticsSection(refreshToken: _statisticsRevision),

          const SizedBox(height: 32),

          _buildBudgetSection(),

          const SizedBox(height: 32),

          Row(
            children: [
              const Expanded(
                child: Text(
                  'Rekening & Dompet',

                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
              ),

              FilledButton.icon(
                onPressed: () => _showAccountDialog(),

                icon: const Icon(Icons.add, size: 18),

                label: const Text('Tambah Rekening'),
              ),
            ],
          ),

          const SizedBox(height: 12),

          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(24),

              child: Center(child: CircularProgressIndicator()),
            )
          else if (_accounts.isEmpty)
            Container(
              width: double.infinity,

              padding: const EdgeInsets.all(24),

              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: AppRadii.cardRadius,
                border: Border.all(color: colors.border),
                boxShadow: AppShadows.card,
              ),

              child: Column(
                children: [
                  Icon(
                    Icons.account_balance_wallet_outlined,

                    size: 34,

                    color: colors.secondaryText,
                  ),

                  SizedBox(height: 12),

                  Text(
                    'Belum ada rekening atau dompet',

                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),

                  SizedBox(height: 6),

                  Text(
                    'Tambahkan rekening seperti BCA, BRI, atau Cash untuk mulai mencatat keuangan.',

                    textAlign: TextAlign.center,

                    style: TextStyle(color: colors.secondaryText, height: 1.5),
                  ),
                ],
              ),
            )
          else
            ...List.generate(_accounts.length, (index) {
              final account = _accounts[index];

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),

                child: _AccountCard(
                  account: account,

                  onEdit: () => _showAccountDialog(editIndex: index),

                  onDelete: () => _deleteAccount(index),
                ),
              );
            }),

          const SizedBox(height: 32),

          Row(
            children: [
              const Expanded(
                child: Text(
                  'Transaksi Terbaru',

                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
              ),

              TextButton.icon(
                onPressed: _isLoading ? null : _showTransactionHistory,
                icon: const Icon(Icons.history, size: 18),
                label: const Text('Lihat Semua'),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: _isLoading ? null : _showTransactionDialog,

                icon: const Icon(Icons.add, size: 18),

                label: const Text('Tambah Transaksi'),
              ),
            ],
          ),

          const SizedBox(height: 12),

          if (_recentTransactions.isEmpty)
            Container(
              width: double.infinity,

              padding: const EdgeInsets.all(22),

              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: AppRadii.cardRadius,
                border: Border.all(color: colors.border),
                boxShadow: AppShadows.card,
              ),

              child: Row(
                children: [
                  Icon(Icons.receipt_long_outlined, color: colors.secondaryText),

                  SizedBox(width: 12),

                  Expanded(
                    child: Text(
                      'Belum ada transaksi yang dicatat.',

                      style: TextStyle(color: colors.secondaryText),
                    ),
                  ),
                ],
              ),
            )
          else
            ..._recentTransactions.map(
              (transaction) => Padding(
                padding: const EdgeInsets.only(bottom: 10),

                child: _TransactionCard(
                  transaction: transaction,
                  onEdit: () => _editTransaction(transaction),
                  onDelete: () => _deleteTransaction(transaction),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class FinanceAccount {
  final int? id;

  final String name;

  final String type;

  final int balance;

  const FinanceAccount({
    this.id,

    required this.name,

    required this.type,

    required this.balance,
  });

  factory FinanceAccount.fromMap(Map<String, Object?> map) {
    return FinanceAccount(
      id: map['id'] as int,

      name: map['name'] as String,

      type: map['type'] as String,

      balance: map['balance'] as int,
    );
  }

  Map<String, Object?> toMap() {
    return {'name': name, 'type': type, 'balance': balance};
  }

  FinanceAccount copyWith({int? id}) {
    return FinanceAccount(
      id: id ?? this.id,

      name: name,

      type: type,

      balance: balance,
    );
  }
}

class _TotalBalanceCard extends StatelessWidget {
  final int balance;

  const _TotalBalanceCard({required this.balance});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(25),

      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadii.largeRadius,
        border: Border.all(color: colors.border),
        boxShadow: AppShadows.card,
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(
            'TOTAL SALDO',

            style: TextStyle(
              color: colors.secondaryText,

              fontSize: 11,

              letterSpacing: 1.5,

              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            _formatRupiah(balance),

            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 6),

          Text(
            'Gabungan seluruh rekening dan dompet',

            style: TextStyle(color: colors.secondaryText),
          ),
        ],
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  final FinanceAccount account;

  final VoidCallback onEdit;

  final VoidCallback onDelete;

  const _AccountCard({
    required this.account,

    required this.onEdit,

    required this.onDelete,
  });

  IconData get _icon {
    switch (account.type) {
      case 'Bank':
        return Icons.account_balance_rounded;

      case 'Tunai':
        return Icons.payments_rounded;

      case 'E-Wallet':
        return Icons.phone_android_rounded;

      case 'Investasi':
        return Icons.trending_up_rounded;

      default:
        return Icons.account_balance_wallet_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),

      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadii.cardRadius,
        border: Border.all(color: colors.border),
        boxShadow: AppShadows.card,
      ),

      child: Row(
        children: [
          Container(
            width: 44,

            height: 44,

            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.1),

              borderRadius: BorderRadius.circular(12),
            ),

            child: Icon(_icon, color: colors.primary),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  account.name,

                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),

                const SizedBox(height: 4),

                Text(
                  account.type,

                  style: TextStyle(
                    color: colors.secondaryText,

                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          Text(
            _formatRupiah(account.balance),

            style: const TextStyle(fontWeight: FontWeight.w600),
          ),

          PopupMenuButton<String>(
            tooltip: 'Aksi rekening',

            onSelected: (value) {
              if (value == 'edit') onEdit();

              if (value == 'delete') onDelete();
            },

            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'edit',

                child: Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 18),

                    SizedBox(width: 10),

                    Text('Edit'),
                  ],
                ),
              ),

              PopupMenuItem(
                value: 'delete',

                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline,

                      size: 18,

                      color: AppSemanticColors.of(context).danger,
                    ),

                    SizedBox(width: 10),

                    Text('Hapus'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  final Map<String, Object?> transaction;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _TransactionCard({
    required this.transaction,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final type = transaction['type'] as String;

    final amount = transaction['amount'] as int;

    final category = transaction['category'] as String? ?? '';

    final accountName = transaction['account_name'] as String? ?? 'Rekening';

    final destinationName = transaction['destination_account_name'] as String?;

    final date = DateTime.parse(transaction['transaction_date'] as String);

    final isIncome = type == 'income';

    final isTransfer = type == 'transfer';

    final color = isIncome
        ? AppSemanticColors.of(context).success
        : isTransfer
        ? colors.primary
        : AppSemanticColors.of(context).danger;

    final title = isTransfer
        ? '$accountName → ${destinationName ?? 'Rekening'}'
        : category;

    final prefix = isIncome
        ? '+'
        : isTransfer
        ? ''
        : '-';

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadii.cardRadius,
        border: Border.all(color: colors.border),
        boxShadow: AppShadows.card,
      ),

      child: Row(
        children: [
          Icon(
            isIncome
                ? Icons.south_west_rounded
                : isTransfer
                ? Icons.swap_horiz_rounded
                : Icons.north_east_rounded,

            color: color,
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),

                const SizedBox(height: 4),

                Text(
                  '${_formatDate(date)} • $accountName',

                  style: TextStyle(
                    color: colors.secondaryText,

                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          Text(
            '$prefix${_formatRupiah(amount)}',
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
          if (onEdit != null || onDelete != null)
            PopupMenuButton<String>(
              tooltip: 'Aksi transaksi',
              onSelected: (value) {
                if (value == 'edit') onEdit?.call();
                if (value == 'delete') onDelete?.call();
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 18),
                      SizedBox(width: 8),
                      Text('Edit'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: AppSemanticColors.of(context).danger,
                      ),
                      SizedBox(width: 8),
                      Text('Hapus'),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _FinanceSummaryCard extends StatelessWidget {
  final double width;

  final String title;

  final String amount;

  final IconData icon;

  final Color color;

  const _FinanceSummaryCard({
    required this.width,

    required this.title,

    required this.amount,

    required this.icon,

    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      width: width,

      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadii.cardRadius,
        border: Border.all(color: colors.border),
        boxShadow: AppShadows.card,
      ),

      child: Row(
        children: [
          Container(
            width: 42,

            height: 42,

            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.13),

              borderRadius: BorderRadius.circular(12),
            ),

            child: Icon(icon, color: color),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  title,

                  style: TextStyle(
                    color: colors.secondaryText,

                    fontSize: 12,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  amount,

                  style: const TextStyle(
                    fontSize: 20,

                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _formatRupiah(int amount) {
  final digits = amount.toString();

  final buffer = StringBuffer();

  for (var i = 0; i < digits.length; i++) {
    buffer.write(digits[i]);

    final remaining = digits.length - i - 1;

    if (remaining > 0 && remaining % 3 == 0) {
      buffer.write('.');
    }
  }

  return 'Rp ${buffer.toString()}';
}

String _formatDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');

  final month = date.month.toString().padLeft(2, '0');

  return '$day/$month/${date.year}';
}
