import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/agri_card.dart';
import '../../../core/widgets/custom_button.dart';
import '../../auth/state/auth_provider.dart';
import '../data/agri_tools_repository.dart';

class SoilNpkScreen extends ConsumerStatefulWidget {
  const SoilNpkScreen({super.key});

  @override
  ConsumerState<SoilNpkScreen> createState() => _SoilNpkScreenState();
}

class _SoilNpkScreenState extends ConsumerState<SoilNpkScreen> {
  String _crop = 'Tomato';
  final _acreageController = TextEditingController(text: '2.0');
  final _nController = TextEditingController(text: '160');
  final _pController = TextEditingController(text: '18');
  final _kController = TextEditingController(text: '130');
  final _phController = TextEditingController(text: '6.5');

  bool _isCalculating = false;
  Map<String, dynamic>? _plan;

  @override
  void dispose() {
    _acreageController.dispose();
    _nController.dispose();
    _pController.dispose();
    _kController.dispose();
    _phController.dispose();
    super.dispose();
  }

  void _applyPreset(String label, double n, double p, double k, double ph) {
    setState(() {
      _nController.text = n.toString();
      _pController.text = p.toString();
      _kController.text = k.toString();
      _phController.text = ph.toString();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Loaded $label Soil Card Preset')),
    );
  }

  Future<void> _calculate() async {
    setState(() => _isCalculating = true);
    final user = ref.read(authProvider).user;
    final res = await ref.read(agriToolsRepositoryProvider).recommendSoilFertilizers(
          farmerId: user?.uid ?? 'user-farmer-ramesh',
          cropName: _crop,
          acreage: double.tryParse(_acreageController.text) ?? 2.0,
          nitrogenKgHa: double.tryParse(_nController.text) ?? 160.0,
          phosphorusKgHa: double.tryParse(_pController.text) ?? 18.0,
          potassiumKgHa: double.tryParse(_kController.text) ?? 130.0,
          ph: double.tryParse(_phController.text) ?? 6.5,
        );
    if (mounted) {
      setState(() {
        _plan = res;
        _isCalculating = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Soil Health & NPK Fertilizer Planner')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AgriCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Enter Soil Health Card Values', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ActionChip(
                      label: const Text('Red Loamy (Low N)', style: TextStyle(fontSize: 11)),
                      onPressed: () => _applyPreset('Red Loamy', 145, 22, 140, 6.4),
                    ),
                    ActionChip(
                      label: const Text('Black Cotton Soil', style: TextStyle(fontSize: 11)),
                      onPressed: () => _applyPreset('Black Cotton', 190, 28, 210, 7.6),
                    ),
                    ActionChip(
                      label: const Text('Acidic Paddy Plot', style: TextStyle(fontSize: 11)),
                      onPressed: () => _applyPreset('Acidic Paddy', 175, 14, 115, 5.5),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _crop,
                        decoration: const InputDecoration(labelText: 'Target Crop', border: OutlineInputBorder()),
                        items: const [
                          DropdownMenuItem(value: 'Tomato', child: Text('Tomato')),
                          DropdownMenuItem(value: 'Paddy', child: Text('Paddy / Rice')),
                          DropdownMenuItem(value: 'Cotton', child: Text('Cotton')),
                          DropdownMenuItem(value: 'Chilli', child: Text('Red Chilli')),
                          DropdownMenuItem(value: 'Maize', child: Text('Maize')),
                        ],
                        onChanged: (v) => setState(() => _crop = v ?? 'Tomato'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _acreageController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Land (Acres)', border: OutlineInputBorder()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _nController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'N (kg/ha)', border: OutlineInputBorder()),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _pController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'P (kg/ha)', border: OutlineInputBorder()),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _kController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'K (kg/ha)', border: OutlineInputBorder()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _phController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Soil pH (e.g. 6.5)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: CustomButton(
                    text: 'Compute Balanced NPK & Organic Plan',
                    icon: Icons.science_rounded,
                    isLoading: _isCalculating,
                    onPressed: _calculate,
                  ),
                ),
              ],
            ),
          ),
          if (_plan != null) ...[
            const SizedBox(height: 16),
            AgriCard(
              padding: const EdgeInsets.all(16),
              border: Border.all(color: AppColors.primaryGreen, width: 1.5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Soil Status: ${_plan!['soil_status']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.primaryDark)),
                  const SizedBox(height: 4),
                  Text(_plan!['ph_advisory']?.toString() ?? '', style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _nutrientBadge('Urea', '${_plan!['urea_kg']} kg'),
                      _nutrientBadge('DAP', '${_plan!['dap_kg']} kg'),
                      _nutrientBadge('MOP', '${_plan!['mop_kg']} kg'),
                      _nutrientBadge('Compost', '${_plan!['organic_compost_kg']} kg'),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Estimated Input Cost: ₹${_plan!['estimated_fertilizer_cost_inr']}',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryGreen),
                  ),
                  const SizedBox(height: 8),
                  ...((_plan!['action_steps'] as List?) ?? []).map(
                    (step) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.check_circle_outline_rounded, size: 15, color: AppColors.primaryGreen),
                          const SizedBox(width: 6),
                          Expanded(child: Text(step.toString(), style: const TextStyle(fontSize: 12.5))),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _nutrientBadge(String label, String val) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.greenSurface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(val, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primaryDark)),
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
