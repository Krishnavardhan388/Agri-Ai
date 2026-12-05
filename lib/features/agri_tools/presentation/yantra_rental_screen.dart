import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/agri_card.dart';
import '../../../core/widgets/visual_animations.dart';
import '../../auth/state/auth_provider.dart';
import '../../smart_farming/state/smart_farming_provider.dart';
import '../data/agri_tools_repository.dart';

class YantraRentalScreen extends ConsumerStatefulWidget {
  const YantraRentalScreen({super.key});

  @override
  ConsumerState<YantraRentalScreen> createState() => _YantraRentalScreenState();
}

class _YantraRentalScreenState extends ConsumerState<YantraRentalScreen> {
  String _category = 'All';
  bool _isLoading = true;
  List<Map<String, dynamic>> _listings = [];
  List<Map<String, dynamic>> _bookings = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final loc = ref.read(smartFarmingProvider).location;
    final user = ref.read(authProvider).user;
    final repo = ref.read(agriToolsRepositoryProvider);

    final listings = await repo.getYantraListings(
      lat: loc.latitude,
      lng: loc.longitude,
      category: _category,
    );
    final bookings = await repo.getYantraBookings(user?.uid ?? 'user-farmer-ramesh');
    if (mounted) {
      setState(() {
        _listings = listings;
        _bookings = bookings;
        _isLoading = false;
      });
    }
  }

  void _openBookingDialog(Map<String, dynamic> item) {
    final unitsCtrl = TextEditingController(text: '4');
    final dateCtrl = TextEditingController(text: 'Tomorrow 7:00 AM');
    final notesCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Book ${item['name']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Rate: ₹${item['rate_inr']} / ${item['rate_unit']}',
                style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryGreen)),
            const SizedBox(height: 10),
            TextField(
              controller: unitsCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Quantity (${item['rate_unit']}s)',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: dateCtrl,
              decoration: const InputDecoration(labelText: 'Preferred Date & Time', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: notesCtrl,
              decoration: const InputDecoration(labelText: 'Field Landmark / Crop Notes', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final user = ref.read(authProvider).user;
              try {
                await ref.read(agriToolsRepositoryProvider).bookYantraOrStorage(
                      listingId: item['id'].toString(),
                      farmerId: user?.uid ?? 'user-farmer-ramesh',
                      farmerName: user?.name ?? 'Ramesh Kumar',
                      farmerPhone: user?.phone ?? '+919876543210',
                      bookingDate: dateCtrl.text.trim(),
                      unitsCount: int.tryParse(unitsCtrl.text.trim()) ?? 2,
                      notes: notesCtrl.text.trim(),
                    );
                if (ctx.mounted) Navigator.pop(ctx);
                await _loadData();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Slot confirmed in real time! Check Confirmed Bookings below.'),
                      backgroundColor: AppColors.primaryGreen,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Booking failed: $e')));
                }
              }
            },
            child: const Text('Confirm Slot'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Tractor Rental & Cold Storage')),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['All', 'Machinery', 'Drone Spray', 'Cold Storage'].map((cat) {
                  final selected = _category == cat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(cat),
                      selected: selected,
                      selectedColor: AppColors.greenSurface,
                      onSelected: (_) {
                        setState(() => _category = cat);
                        _loadData();
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 14),
            if (_isLoading)
              const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
            else
              ..._listings.map((item) => AnimatedEntrance(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AgriCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Stack(
                              children: [
                                FarmPhotoResolver.buildPhoto(
                                  item['category'] == 'Cold Storage'
                                      ? 'assets/images/farm_onions_cotton.jpg'
                                      : 'assets/images/tractor_drone.jpg',
                                  height: 118,
                                  width: double.infinity,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                Positioned(
                                  top: 8,
                                  left: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                                    child: Text(
                                      '${item['category']} • ${item['distance_km']} km',
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primaryDark),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(color: AppColors.primaryGreen, borderRadius: BorderRadius.circular(8)),
                                    child: Text(
                                      '₹${item['rate_inr']} / ${item['rate_unit']}',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.white),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(item['name']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                            Text('${item['owner_name']} • ${item['location']}',
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            const SizedBox(height: 4),
                            Text(item['capacity_label']?.toString() ?? '', style: const TextStyle(fontSize: 12)),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () => _openBookingDialog(item),
                                icon: const Icon(Icons.event_available_rounded, size: 17),
                                label: const Text('Book Instant Slot'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )),
            if (_bookings.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('Your Confirmed Bookings', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 8),
              ..._bookings.map((b) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AgriCard(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_rounded, color: AppColors.primaryGreen),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(b['listing_name']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                Text('${b['booking_date']} • ${b['units_count']} ${b['rate_unit']}(s) • ₹${b['total_cost_inr']}',
                                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  )),
            ],
          ],
        ),
      ),
    );
  }
}
