import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/agri_card.dart';
import '../../../core/widgets/custom_button.dart';
import '../../auth/state/auth_provider.dart';
import '../data/agri_tools_repository.dart';

class AgriShieldScreen extends ConsumerStatefulWidget {
  const AgriShieldScreen({super.key});

  @override
  ConsumerState<AgriShieldScreen> createState() => _AgriShieldScreenState();
}

class _AgriShieldScreenState extends ConsumerState<AgriShieldScreen> {
  final _batchController = TextEditingController(text: 'SEED-BPT-2026A');
  bool _isChecking = false;
  Map<String, dynamic>? _result;
  List<Map<String, dynamic>> _registry = [];

  @override
  void initState() {
    super.initState();
    _loadRegistry();
  }

  @override
  void dispose() {
    _batchController.dispose();
    super.dispose();
  }

  Future<void> _loadRegistry() async {
    final list = await ref.read(agriToolsRepositoryProvider).getRegisteredBatches();
    if (mounted) setState(() => _registry = list);
  }

  Future<void> _verify([String? overrideCode]) async {
    final code = (overrideCode ?? _batchController.text).trim();
    if (code.isEmpty) return;
    if (overrideCode != null) _batchController.text = overrideCode;

    setState(() => _isChecking = true);
    final res = await ref.read(agriToolsRepositoryProvider).verifyInputBatch(code);
    if (mounted) {
      setState(() {
        _result = res;
        _isChecking = false;
      });
    }
  }

  void _openReportDialog() {
    final batchCtrl = TextEditingController(text: _batchController.text.trim());
    final prodCtrl = TextEditingController();
    final shopCtrl = TextEditingController();
    final districtCtrl = TextEditingController(text: 'Warangal');
    final issueCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Report Fake / Expired Seed or Pesticide', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: batchCtrl, decoration: const InputDecoration(labelText: 'Packet Batch Code')),
              const SizedBox(height: 8),
              TextField(controller: prodCtrl, decoration: const InputDecoration(labelText: 'Product / Seed Brand')),
              const SizedBox(height: 8),
              TextField(controller: shopCtrl, decoration: const InputDecoration(labelText: 'Dealer / Shop Name')),
              const SizedBox(height: 8),
              TextField(controller: districtCtrl, decoration: const InputDecoration(labelText: 'District')),
              const SizedBox(height: 8),
              TextField(
                controller: issueCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Issue (e.g. Zero germination, broken seal)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final phone = ref.read(authProvider).userPhone;
              try {
                await ref.read(agriToolsRepositoryProvider).reportFakeInput(
                      batchCode: batchCtrl.text.trim(),
                      productName: prodCtrl.text.trim().isEmpty ? 'Agri Input Packet' : prodCtrl.text.trim(),
                      shopName: shopCtrl.text.trim().isEmpty ? 'Local Retail Outlet' : shopCtrl.text.trim(),
                      district: districtCtrl.text.trim(),
                      issueDescription: issueCtrl.text.trim().isEmpty ? 'Suspected counterfeit batch' : issueCtrl.text.trim(),
                      reporterPhone: phone.isNotEmpty ? phone : '+919876543210',
                    );
                if (ctx.mounted) Navigator.pop(ctx);
                await _loadRegistry();
                await _verify(batchCtrl.text.trim());
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Report logged to community registry & inspector queue.')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
                }
              }
            },
            child: const Text('Submit Alert'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = _result?['status']?.toString() ?? '';
    Color verdictColor = AppColors.primaryGreen;
    IconData verdictIcon = Icons.verified_rounded;
    if (status == 'BLACKLISTED' || status == 'EXPIRED') {
      verdictColor = AppColors.alertRed;
      verdictIcon = Icons.gpp_bad_rounded;
    } else if (status == 'UNKNOWN') {
      verdictColor = AppColors.earthAmber;
      verdictIcon = Icons.help_outline_rounded;
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('AgriShield: Seed & Pesticide Guard'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AgriCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Verify Before You Sow or Spray',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Check packet Batch Code against certified TSSDC / ICAR & farmer fraud reports in real time.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _batchController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Enter Batch / Lot Number',
                    hintText: 'e.g. SEED-BPT-2026A or COT-BG2-FAKE77',
                    prefixIcon: Icon(Icons.qr_code_scanner_rounded),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ActionChip(
                      label: const Text('Test Genuine Seed', style: TextStyle(fontSize: 11)),
                      onPressed: () => _verify('SEED-BPT-2026A'),
                    ),
                    ActionChip(
                      label: const Text('Test Counterfeit Alert', style: TextStyle(fontSize: 11)),
                      onPressed: () => _verify('COT-BG2-FAKE77'),
                    ),
                    ActionChip(
                      label: const Text('Test Neem Bio-Spray', style: TextStyle(fontSize: 11)),
                      onPressed: () => _verify('NEEM-10000-TS88'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: CustomButton(
                        text: 'Verify Batch',
                        icon: Icons.verified_user_rounded,
                        isLoading: _isChecking,
                        onPressed: () => _verify(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: _openReportDialog,
                      icon: const Icon(Icons.report_problem_outlined, color: AppColors.alertRed, size: 18),
                      label: const Text('Report Fake', style: TextStyle(color: AppColors.alertRed)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_result != null) ...[
            const SizedBox(height: 16),
            AgriCard(
              padding: const EdgeInsets.all(16),
              border: Border.all(color: verdictColor, width: 1.5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(verdictIcon, color: verdictColor, size: 28),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              status,
                              style: TextStyle(color: verdictColor, fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            Text(
                              _result!['product_name']?.toString() ?? '',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text('Manufacturer: ${_result!['manufacturer']}'),
                  Text('Expiry Date: ${_result!['expiry_date']} • Official MRP: ₹${_result!['mrp_inr']}'),
                  Text('Farmer Fraud Reports: ${_result!['reports_count']}'),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: verdictColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _result!['verdict_message']?.toString() ?? '',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5, color: verdictColor),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          const Text('Recent Verified & Flagged Batches', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 8),
          ..._registry.map((b) {
            final isBad = b['status'] == 'BLACKLISTED';
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AgriCard(
                onTap: () => _verify(b['batch_code']?.toString()),
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(
                      isBad ? Icons.warning_amber_rounded : Icons.check_circle_rounded,
                      color: isBad ? AppColors.alertRed : AppColors.primaryGreen,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(b['product_name']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          Text('${b['batch_code']} • ${b['status']}', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
