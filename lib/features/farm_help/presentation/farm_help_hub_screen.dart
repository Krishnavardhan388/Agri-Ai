import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/agri_card.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/visual_animations.dart';
import '../../auth/domain/user_role.dart';
import '../../auth/state/auth_provider.dart';
import '../../smart_farming/state/smart_farming_provider.dart';
import '../domain/farm_opportunity_model.dart';
import '../state/farm_help_provider.dart';

class FarmHelpHubScreen extends ConsumerStatefulWidget {
  final int initialTabIndex;
  final bool showBackButton;

  const FarmHelpHubScreen({
    super.key,
    this.initialTabIndex = 0,
    this.showBackButton = true,
  });

  @override
  ConsumerState<FarmHelpHubScreen> createState() => _FarmHelpHubScreenState();
}

class _FarmHelpHubScreenState extends ConsumerState<FarmHelpHubScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();

  static const List<String> _categories = [
    'All',
    'Harvesting',
    'Sowing',
    'Organic Compost',
    'Irrigation',
  ];

  static const List<String> _compensations = [
    'All',
    'Volunteer & Learn',
    'Daily Wage',
    'Harvest Share',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _callPhone(String phone) async {
    final cleaned = phone.replaceAll(RegExp(r'\s+'), '');
    final uri = Uri(scheme: 'tel', path: cleaned);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Farmer Phone: $phone')),
      );
    }
  }

  void _openApplySheet(FarmOpportunity opp) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ApplyToHelpSheet(
        opportunity: opp,
        onSubmitted: () {
          _tabController.animateTo(1);
        },
      ),
    );
  }

  void _openPostOpportunitySheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _PostFarmHelpSheet(),
    );
  }

  void _openFarmDetailsDialog(FarmOpportunity opp) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(opp.farmName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Farmer: ${opp.farmerName} (${opp.farmerRating} ★)',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text('Location: ${opp.location} (${opp.distanceKm} km away)'),
              Text('Crop: ${opp.cropName}'),
              Text('Schedule: ${opp.schedule}'),
              const SizedBox(height: 8),
              Text(opp.description, style: const TextStyle(fontSize: 13, height: 1.4)),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.greenSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Offer: ${opp.compensationLabel}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDark,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _callPhone(opp.farmerPhone);
            },
            icon: const Icon(Icons.call_rounded, size: 18),
            label: const Text('Call Farmer'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _openApplySheet(opp);
            },
            child: const Text('I Want to Help'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final helpState = ref.watch(farmHelpProvider);
    final authState = ref.watch(authProvider);
    final smartLocation = ref.watch(smartFarmingProvider).location;
    final isFarmer = authState.selectedRole == UserRole.farmer;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: widget.showBackButton,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Farm Help & Work Hub', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            Text(
              'Near ${smartLocation.district} • Connect & Help Farmers',
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: _openPostOpportunitySheet,
            icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
            label: Text(
              isFarmer ? 'Need Help' : 'Post Farm',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primaryGreen,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primaryGreen,
          tabs: [
            Tab(text: 'Nearby Farms (${helpState.opportunities.length})'),
            Tab(text: 'Help Requests (${helpState.requests.length})'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildExploreTab(helpState),
          _buildRequestsTab(helpState, authState),
        ],
      ),
    );
  }

  Widget _buildExploreTab(FarmHelpState helpState) {
    return RefreshIndicator(
      onRefresh: () => ref.read(farmHelpProvider.notifier).refreshAll(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Visual Hero Strip: Understood by Seeing (Not Reading)
          AnimatedEntrance(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _visualStepTile(
                      Icons.location_searching_rounded,
                      '1. Pick Farm',
                      AppColors.primaryGreen,
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted, size: 18),
                  Expanded(
                    child: _visualStepTile(
                      Icons.volunteer_activism_rounded,
                      '2. Tap Help',
                      AppColors.earthAmber,
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted, size: 18),
                  Expanded(
                    child: _visualStepTile(
                      Icons.agriculture_rounded,
                      '3. Visit Farm',
                      AppColors.primaryDark,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Search Bar
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => ref.read(farmHelpProvider.notifier).setFilters(searchQuery: val),
              decoration: InputDecoration(
                hintText: 'Search nearby farms, tomatoes, paddy, organic...',
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primaryGreen),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          ref.read(farmHelpProvider.notifier).setFilters(searchQuery: '');
                        },
                      )
                    : null,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Distance Radius Filters
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                const Icon(Icons.near_me_rounded, size: 16, color: AppColors.primaryGreen),
                const SizedBox(width: 6),
                const Text('Distance: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ...[
                  (label: 'All Farms', km: null),
                  (label: 'Within 5 km', km: 5.0),
                  (label: 'Within 15 km', km: 15.0),
                  (label: 'Within 30 km', km: 30.0),
                ].map((opt) {
                  final selected = helpState.maxRadiusKm == opt.km;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(opt.label, style: const TextStyle(fontSize: 11.5)),
                      selected: selected,
                      selectedColor: AppColors.greenSurface,
                      onSelected: (_) {
                        ref.read(farmHelpProvider.notifier).setFilters(
                              maxRadiusKm: opt.km,
                              clearRadius: opt.km == null,
                            );
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Task Category Chips
          SizedBox(
            height: 36,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              itemBuilder: (context, idx) {
                final cat = _categories[idx];
                final isSelected = helpState.selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(cat, style: const TextStyle(fontSize: 11.5)),
                    selected: isSelected,
                    selectedColor: AppColors.primaryGreen,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : AppColors.textPrimary,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    onSelected: (_) => ref.read(farmHelpProvider.notifier).setFilters(category: cat),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),

          // Exchange / Compensation Mode Chips
          SizedBox(
            height: 36,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _compensations.length,
              itemBuilder: (context, idx) {
                final comp = _compensations[idx];
                final isSelected = helpState.selectedCompensation == comp;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(comp, style: const TextStyle(fontSize: 11)),
                    selected: isSelected,
                    selectedColor: AppColors.earthAmber.withValues(alpha: 0.2),
                    onSelected: (_) =>
                        ref.read(farmHelpProvider.notifier).setFilters(compensationType: comp),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          if (helpState.isLoading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (helpState.opportunities.isEmpty)
            AgriCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(Icons.agriculture_rounded, size: 48, color: AppColors.textMuted),
                  const SizedBox(height: 10),
                  const Text(
                    'No nearby farms match these filters',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Try widening the distance radius or clearing your category filter.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 14),
                  TextButton(
                    onPressed: () {
                      _searchController.clear();
                      ref.read(farmHelpProvider.notifier).setFilters(
                            category: 'All',
                            compensationType: 'All',
                            clearRadius: true,
                            searchQuery: '',
                          );
                    },
                    child: const Text('Reset All Filters'),
                  ),
                ],
              ),
            )
          else
            ...helpState.opportunities.map(_buildOpportunityCard),
        ],
      ),
    );
  }

  Widget _visualStepTile(IconData icon, String label, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildOpportunityCard(FarmOpportunity opp) {
    final photoAsset = FarmPhotoResolver.forText('${opp.cropName} ${opp.taskCategory}');

    return AnimatedEntrance(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: AgriCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Visual Farm Photo Banner with Overlaid Badges
              Stack(
                children: [
                  FarmPhotoResolver.buildPhoto(
                    photoAsset,
                    height: 132,
                    width: double.infinity,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.location_on_rounded, size: 13, color: AppColors.primaryGreen),
                          const SizedBox(width: 3),
                          Text(
                            '${opp.distanceKm} km away',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.earthAmber,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        opp.compensationType,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  if (opp.isOrganic)
                    Positioned(
                      bottom: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.primaryGreen,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.eco_rounded, size: 12, color: Colors.white),
                            SizedBox(width: 3),
                            Text('Organic Farm', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              Text(
                opp.title,
                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 3),
              Text(
                '${opp.farmName} • ${opp.location}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primaryGreen),
              ),
              const SizedBox(height: 8),

              // Visual Metadata Chips (Scan quickly without heavy reading)
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  _metaItem(Icons.person_rounded, '${opp.farmerName} (${opp.farmerRating} ★)'),
                  _metaItem(Icons.grass_rounded, opp.cropName),
                  _metaItem(Icons.schedule_rounded, opp.schedule),
                  _metaItem(Icons.group_rounded, '${opp.spotsRemaining} spots left'),
                ],
              ),
              const SizedBox(height: 10),

              // Compensation Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.greenSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.card_giftcard_rounded, size: 16, color: AppColors.primaryDark),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        opp.compensationLabel,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primaryDark),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Primary Action Row
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openFarmDetailsDialog(opp),
                      icon: const Icon(Icons.call_outlined, size: 16),
                      label: const Text('Call / Info'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: opp.isOpen ? () => _openApplySheet(opp) : null,
                      icon: const Icon(Icons.volunteer_activism_rounded, size: 18),
                      label: Text(opp.isOpen ? 'I Want to Help' : 'Spots Filled'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metaItem(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _buildRequestsTab(FarmHelpState helpState, AuthState authState) {
    final isFarmer = authState.selectedRole == UserRole.farmer;
    final requests = helpState.requests;

    if (requests.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.handshake_outlined, size: 54, color: AppColors.textMuted),
              const SizedBox(height: 12),
              const Text('No Farm Help Requests Yet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(
                isFarmer
                    ? 'Post a farm help need so nearby helpers can offer to assist you.'
                    : 'Browse nearby farms and tap "I Want to Help" to ask a farmer directly.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(farmHelpProvider.notifier).refreshAll(),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: requests.length,
        itemBuilder: (context, index) {
          final req = requests[index];
          Color statusColor;
          switch (req.status) {
            case HelpRequestStatus.accepted:
              statusColor = AppColors.primaryGreen;
              break;
            case HelpRequestStatus.declined:
              statusColor = AppColors.alertRed;
              break;
            case HelpRequestStatus.completed:
              statusColor = AppColors.healthyTeal;
              break;
            case HelpRequestStatus.pending:
              statusColor = AppColors.earthAmber;
              break;
          }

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
                      Expanded(
                        child: Text(
                          req.farmName,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          req.status.label,
                          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: statusColor),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Helper: ${req.helperName} (${req.helperPhone}) • ${req.helperLocation}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    'Farmer: ${req.farmerName} • Mode: ${req.helpMode} • ${req.availability}',
                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '"${req.message}"',
                      style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                    ),
                  ),
                  if (req.farmerNote != null && req.farmerNote!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Farmer Reply: ${req.farmerNote}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),

                  // Action buttons: Farmer can Accept / Decline / Complete, Helper can Call Farmer
                  Row(
                    children: [
                      if (req.status == HelpRequestStatus.pending && isFarmer) ...[
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => ref.read(farmHelpProvider.notifier).respondToRequest(
                                  requestId: req.id,
                                  status: HelpRequestStatus.declined,
                                  farmerNote: 'Slots are currently full, thank you!',
                                ),
                            child: const Text('Decline'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => ref.read(farmHelpProvider.notifier).respondToRequest(
                                  requestId: req.id,
                                  status: HelpRequestStatus.accepted,
                                  farmerNote: 'Approved! Please arrive on time and call when near the farm.',
                                ),
                            child: const Text('Accept Helper'),
                          ),
                        ),
                      ] else if (req.status == HelpRequestStatus.accepted && isFarmer) ...[
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => ref.read(farmHelpProvider.notifier).respondToRequest(
                                  requestId: req.id,
                                  status: HelpRequestStatus.completed,
                                  farmerNote: 'Thank you for your hard work and farm seva!',
                                ),
                            icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                            label: const Text('Mark Help Completed'),
                          ),
                        ),
                      ] else
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _callPhone(isFarmer ? req.helperPhone : req.farmerPhone),
                            icon: const Icon(Icons.call_rounded, size: 16),
                            label: Text(isFarmer ? 'Call Helper' : 'Call Farmer (${req.farmerName})'),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ApplyToHelpSheet extends ConsumerStatefulWidget {
  final FarmOpportunity opportunity;
  final VoidCallback onSubmitted;

  const _ApplyToHelpSheet({
    required this.opportunity,
    required this.onSubmitted,
  });

  @override
  ConsumerState<_ApplyToHelpSheet> createState() => _ApplyToHelpSheetState();
}

class _ApplyToHelpSheetState extends ConsumerState<_ApplyToHelpSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _locationController;
  late TextEditingController _messageController;
  late String _helpMode;
  String _availability = 'This Weekend (Sat–Sun)';
  String _experience = 'Beginner (Eager to Learn)';

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).user;
    final smartLoc = ref.read(smartFarmingProvider).location;
    _nameController = TextEditingController(text: user?.name ?? 'Arjun Verma');
    _phoneController = TextEditingController(text: user?.phone ?? '9876543210');
    _locationController = TextEditingController(text: user?.location ?? smartLoc.formattedAddress);
    _helpMode = widget.opportunity.compensationType;
    _messageController = TextEditingController(
      text:
          'Namaste ${widget.opportunity.farmerName} ji! I want to do farming and help you with ${widget.opportunity.cropName} at ${widget.opportunity.farmName}.',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final user = ref.read(authProvider).user;

    final res = await ref.read(farmHelpProvider.notifier).sendHelpRequest(
          opportunityId: widget.opportunity.id,
          helperId: user?.uid ?? 'helper-${DateTime.now().millisecondsSinceEpoch}',
          helperName: _nameController.text.trim(),
          helperPhone: _phoneController.text.trim(),
          helperLocation: _locationController.text.trim(),
          helpMode: _helpMode,
          availability: _availability,
          experienceLevel: _experience,
          message: _messageController.text.trim(),
        );

    if (res != null && mounted) {
      Navigator.pop(context);
      widget.onSubmitted();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Sent your "I Want to Help" request to ${widget.opportunity.farmerName}!'),
          backgroundColor: AppColors.primaryGreen,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSubmitting = ref.watch(farmHelpProvider).isSubmitting;

    return SingleChildScrollView(
      child: Container(
        padding: EdgeInsets.only(
          top: 20,
          left: 20,
          right: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ask ${widget.opportunity.farmerName} to Help',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.opportunity.farmName} (${widget.opportunity.distanceKm} km away)',
                style: const TextStyle(fontSize: 12.5, color: AppColors.primaryGreen, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Your Full Name', border: OutlineInputBorder()),
                validator: (v) => v == null || v.trim().isEmpty ? 'Enter your name' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Your Mobile Number', border: OutlineInputBorder()),
                validator: (v) => (v ?? '').replaceAll(RegExp(r'\D'), '').length < 10 ? 'Enter 10-digit mobile' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(labelText: 'Your Area / City', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),

              DropdownButtonFormField<String>(
                initialValue: _helpMode,
                decoration: const InputDecoration(labelText: 'How Do You Want to Help?', border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: 'Volunteer & Learn', child: Text('Volunteer & Learn Farming')),
                  DropdownMenuItem(value: 'Daily Wage', child: Text('Daily Wage Work')),
                  DropdownMenuItem(value: 'Harvest Share', child: Text('Harvest / Crop Share')),
                ],
                onChanged: (v) => setState(() => _helpMode = v ?? _helpMode),
              ),
              const SizedBox(height: 10),

              DropdownButtonFormField<String>(
                initialValue: _availability,
                decoration: const InputDecoration(labelText: 'When Can You Visit?', border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: 'Today / Tomorrow Morning', child: Text('Today / Tomorrow Morning')),
                  DropdownMenuItem(value: 'This Weekend (Sat–Sun)', child: Text('This Weekend (Sat–Sun)')),
                  DropdownMenuItem(value: 'Full Week (Mon–Sat)', child: Text('Full Week (Mon–Sat)')),
                ],
                onChanged: (v) => setState(() => _availability = v ?? _availability),
              ),
              const SizedBox(height: 10),

              DropdownButtonFormField<String>(
                initialValue: _experience,
                decoration: const InputDecoration(labelText: 'Farming Experience', border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: 'Beginner (Eager to Learn)', child: Text('Beginner (Eager to Learn)')),
                  DropdownMenuItem(value: 'Intermediate', child: Text('Intermediate Helper')),
                  DropdownMenuItem(value: 'Experienced Farm Worker', child: Text('Experienced Farm Worker')),
                ],
                onChanged: (v) => setState(() => _experience = v ?? _experience),
              ),
              const SizedBox(height: 10),

              TextFormField(
                controller: _messageController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Message to Farmer ("I will help you...")',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v == null || v.trim().isEmpty ? 'Write a short message to the farmer' : null,
              ),
              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: CustomButton(
                  text: 'Send "I Want to Help" Request',
                  icon: Icons.send_rounded,
                  isLoading: isSubmitting,
                  onPressed: _submit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PostFarmHelpSheet extends ConsumerStatefulWidget {
  const _PostFarmHelpSheet();

  @override
  ConsumerState<_PostFarmHelpSheet> createState() => _PostFarmHelpSheetState();
}

class _PostFarmHelpSheetState extends ConsumerState<_PostFarmHelpSheet> {
  final _formKey = GlobalKey<FormState>();
  final _farmNameController = TextEditingController();
  final _cropController = TextEditingController();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _locationController = TextEditingController();
  final _wageController = TextEditingController(text: '600');
  final _scheduleController = TextEditingController(text: 'Morning 6:30 AM – 11:30 AM');
  String _category = 'Harvesting';
  String _compType = 'Volunteer & Learn';
  int _spots = 3;
  bool _isOrganic = true;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).user;
    final smartLoc = ref.read(smartFarmingProvider).location;
    _farmNameController.text = user != null ? "${user.name.split(' ').first}'s Farm" : 'Green Valley Farm';
    _locationController.text = user?.location ?? smartLoc.formattedAddress;
  }

  @override
  void dispose() {
    _farmNameController.dispose();
    _cropController.dispose();
    _titleController.dispose();
    _descController.dispose();
    _locationController.dispose();
    _wageController.dispose();
    _scheduleController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final user = ref.read(authProvider).user;
    final wage = double.tryParse(_wageController.text.trim()) ?? 0.0;
    final compLabel = _compType == 'Daily Wage'
        ? '₹${wage.toInt()}/day + Farm Meals'
        : _compType == 'Harvest Share'
            ? '15% Harvest Share + Training'
            : 'Farm Lunch + Organic Produce + Training';

    final ok = await ref.read(farmHelpProvider.notifier).postOpportunity(
          farmerId: user?.uid ?? 'user-farmer-ramesh',
          farmerName: user?.name ?? 'Partner Farmer',
          farmerPhone: user?.phone ?? '+919876543210',
          farmName: _farmNameController.text.trim(),
          location: _locationController.text.trim(),
          cropName: _cropController.text.trim(),
          title: _titleController.text.trim(),
          description: _descController.text.trim(),
          taskCategory: _category,
          compensationType: _compType,
          compensationLabel: compLabel,
          dailyWageInr: _compType == 'Daily Wage' ? wage : 0.0,
          spotsTotal: _spots,
          schedule: _scheduleController.text.trim(),
          perks: const ['Tools Provided', 'Farmer Guidance'],
          isOrganic: _isOrganic,
        );

    if (ok && mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your Farm Help listing is now live for nearby helpers!'),
          backgroundColor: AppColors.primaryGreen,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSubmitting = ref.watch(farmHelpProvider).isSubmitting;

    return SingleChildScrollView(
      child: Container(
        padding: EdgeInsets.only(
          top: 20,
          left: 20,
          right: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Invite Helpers to Your Farm',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _farmNameController,
                decoration: const InputDecoration(labelText: 'Farm Name', border: OutlineInputBorder()),
                validator: (v) => v == null || v.trim().isEmpty ? 'Enter farm name' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Help Needed Title',
                  hintText: 'e.g. Organic Tomato Harvesting & Staking',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v == null || v.trim().isEmpty ? 'Enter title' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _cropController,
                decoration: const InputDecoration(
                  labelText: 'Crop Name',
                  hintText: 'e.g. Tomatoes, Paddy, Chilli',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v == null || v.trim().isEmpty ? 'Enter crop name' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(labelText: 'Village / Location', border: OutlineInputBorder()),
                validator: (v) => v == null || v.trim().isEmpty ? 'Enter location' : null,
              ),
              const SizedBox(height: 10),

              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Task Category', border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: 'Harvesting', child: Text('Harvesting')),
                  DropdownMenuItem(value: 'Sowing', child: Text('Sowing & Transplanting')),
                  DropdownMenuItem(value: 'Organic Compost', child: Text('Organic Compost & Soil')),
                  DropdownMenuItem(value: 'Irrigation', child: Text('Irrigation & Orchard Care')),
                ],
                onChanged: (v) => setState(() => _category = v ?? _category),
              ),
              const SizedBox(height: 10),

              DropdownButtonFormField<String>(
                initialValue: _compType,
                decoration: const InputDecoration(labelText: 'Offer / Compensation Type', border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: 'Volunteer & Learn', child: Text('Volunteer & Learn (Meals + Training)')),
                  DropdownMenuItem(value: 'Daily Wage', child: Text('Paid Daily Wage (₹/day)')),
                  DropdownMenuItem(value: 'Harvest Share', child: Text('Harvest / Crop Share')),
                ],
                onChanged: (v) => setState(() => _compType = v ?? _compType),
              ),
              if (_compType == 'Daily Wage') ...[
                const SizedBox(height: 10),
                TextFormField(
                  controller: _wageController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Daily Wage (₹/day)', border: OutlineInputBorder()),
                ),
              ],
              const SizedBox(height: 10),

              TextFormField(
                controller: _scheduleController,
                decoration: const InputDecoration(labelText: 'Working Hours / Schedule', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _descController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Task Description & What Helpers Will Learn',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v == null || v.trim().isEmpty ? 'Enter short description' : null,
              ),
              const SizedBox(height: 8),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Helpers Needed: $_spots', style: const TextStyle(fontWeight: FontWeight.w600)),
                  Row(
                    children: [
                      IconButton(
                        onPressed: _spots > 1 ? () => setState(() => _spots--) : null,
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      IconButton(
                        onPressed: () => setState(() => _spots++),
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                ],
              ),

              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Organic / Natural Farm', style: TextStyle(fontSize: 13.5)),
                value: _isOrganic,
                onChanged: (v) => setState(() => _isOrganic = v),
              ),
              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: CustomButton(
                  text: 'Publish Farm Help Listing',
                  icon: Icons.publish_rounded,
                  isLoading: isSubmitting,
                  onPressed: _submit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
