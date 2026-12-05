import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/agri_card.dart';
import '../../auth/state/auth_provider.dart';
import '../data/agri_tools_repository.dart';

class KhataAndSchemesScreen extends ConsumerStatefulWidget {
  final int initialTab;

  const KhataAndSchemesScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<KhataAndSchemesScreen> createState() => _KhataAndSchemesScreenState();
}

class _KhataAndSchemesScreenState extends ConsumerState<KhataAndSchemesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  Map<String, dynamic> _ledger = {
    'entries': [],
    'total_income_inr': 0.0,
    'total_expense_inr': 0.0,
    'net_profit_inr': 0.0,
  };
  List<Map<String, dynamic>> _schemes = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this, initialIndex: widget.initialTab);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _loadAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() => _isLoading = true);
    final user = ref.read(authProvider).user;
    final farmerId = user?.uid ?? 'user-farmer-ramesh';
    final repo = ref.read(agriToolsRepositoryProvider);

    final ledger = await repo.getKhataLedger(farmerId);
    final schemes = await repo.getGovtSchemes(landAcres: 3.5);
    if (mounted) {
      setState(() {
        _ledger = ledger;
        _schemes = schemes;
        _isLoading = false;
      });
    }
  }

  void _openAddEntryDialog() {
    final titleCtrl = TextEditingController();
    final cropCtrl = TextEditingController(text: 'Organic Tomato');
    final amountCtrl = TextEditingController();
    String entryType = 'expense';
    String category = 'Seeds & Inputs';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Add Farm Khata Entry', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: entryType,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: const [
                    DropdownMenuItem(value: 'expense', child: Text('Expense (Cost Spent)')),
                    DropdownMenuItem(value: 'income', child: Text('Income (Crop Sale / DBT)')),
                  ],
                  onChanged: (v) => setLocal(() => entryType = v ?? 'expense'),
                ),
                const SizedBox(height: 8),
                TextField(controller: cropCtrl, decoration: const InputDecoration(labelText: 'Crop Name')),
                const SizedBox(height: 8),
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Description (e.g. Seeds / Harvest Sale)')),
                const SizedBox(height: 8),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Amount (₹)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final amount = double.tryParse(amountCtrl.text.trim()) ?? 0.0;
                if (amount <= 0 || titleCtrl.text.trim().isEmpty) return;
                final user = ref.read(authProvider).user;
                await ref.read(agriToolsRepositoryProvider).addKhataEntry(
                      farmerId: user?.uid ?? 'user-farmer-ramesh',
                      cropName: cropCtrl.text.trim(),
                      entryType: entryType,
                      category: category,
                      title: titleCtrl.text.trim(),
                      amountInr: amount,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
                await _loadAll();
              },
              child: const Text('Save Entry'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entries = (_ledger['entries'] as List?) ?? [];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Farm Khata & Govt Schemes'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primaryGreen,
          indicatorColor: AppColors.primaryGreen,
          tabs: const [
            Tab(text: 'Farm Khata Ledger'),
            Tab(text: 'Govt Schemes & PMFBY'),
          ],
        ),
      ),
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton.extended(
              onPressed: _openAddEntryDialog,
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Entry'),
            )
          : null,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                // Tab 1: Farm Khata Ledger
                RefreshIndicator(
                  onRefresh: _loadAll,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      AgriCard(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _metricCol('Income', '₹${_ledger['total_income_inr']}', AppColors.primaryGreen),
                            _metricCol('Expense', '₹${_ledger['total_expense_inr']}', AppColors.alertRed),
                            _metricCol('Net Profit', '₹${_ledger['net_profit_inr']}', AppColors.primaryDark),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (entries.isEmpty)
                        const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No ledger entries yet. Tap Add Entry.')))
                      else
                        ...entries.map((e) {
                          final isIncome = e['entry_type'] == 'income';
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: AgriCard(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  Icon(
                                    isIncome ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                                    color: isIncome ? AppColors.primaryGreen : AppColors.alertRed,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(e['title']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                                        Text('${e['crop_name']} • ${e['category']}', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '${isIncome ? '+' : '-'}₹${e['amount_inr']}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: isIncome ? AppColors.primaryGreen : AppColors.alertRed,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),

                // Tab 2: Govt Schemes & PMFBY Crop Insurance Tracker
                RefreshIndicator(
                  onRefresh: _loadAll,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _schemes.length,
                    itemBuilder: (context, idx) {
                      final s = _schemes[idx];
                      final tracked = s['tracked_status'] != null;
                      final docs = (s['documents'] as List?) ?? [];

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: AgriCard(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(color: AppColors.greenSurface, borderRadius: BorderRadius.circular(8)),
                                    child: Text(
                                      s['category']?.toString() ?? '',
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primaryDark),
                                    ),
                                  ),
                                  if (tracked)
                                    const Text('Checklist Ready ✓',
                                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primaryGreen)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(s['name']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                              const SizedBox(height: 4),
                              Text(s['benefit']?.toString() ?? '',
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.primaryGreen)),
                              const SizedBox(height: 4),
                              Text('Deadline: ${s['deadline']}', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                              const SizedBox(height: 6),
                              Text('Documents: ${docs.join(', ')}', style: const TextStyle(fontSize: 11.5)),
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton(
                                  onPressed: () async {
                                    final user = ref.read(authProvider).user;
                                    await ref.read(agriToolsRepositoryProvider).trackGovtScheme(
                                          schemeId: s['id'].toString(),
                                          farmerId: user?.uid ?? 'user-farmer-ramesh',
                                          farmerName: user?.name ?? 'Ramesh Kumar',
                                          landAcres: 3.5,
                                        );
                                    await _loadAll();
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Document checklist saved for ${s['name']}')),
                                      );
                                    }
                                  },
                                  child: Text(tracked ? 'Checklist Saved ✓' : 'Track & Prepare Documents'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _metricCol(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: color)),
        Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
      ],
    );
  }
}
