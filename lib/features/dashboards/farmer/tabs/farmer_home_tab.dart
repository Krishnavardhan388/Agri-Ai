import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/agri_card.dart';
import '../../../../core/widgets/visual_animations.dart';
import '../../../agri_tools/presentation/agri_shield_screen.dart';
import '../../../agri_tools/presentation/khata_and_schemes_screen.dart';
import '../../../agri_tools/presentation/soil_npk_screen.dart';
import '../../../agri_tools/presentation/yantra_rental_screen.dart';
import '../../../mandi_prices/domain/mandi_crop_model.dart';
import '../../../mandi_prices/presentation/mandi_market_screen.dart';
import '../../../farm_help/domain/farm_opportunity_model.dart';
import '../../../farm_help/presentation/farm_help_hub_screen.dart';
import '../../../farm_help/state/farm_help_provider.dart';
import '../../../smart_farming/data/weather_service.dart';
import '../../../smart_farming/domain/disease_risk.dart';
import '../../../smart_farming/presentation/disease_risk_card.dart';
import '../../../smart_farming/presentation/profit_calculator_screen.dart';
import '../../../smart_farming/state/smart_farming_provider.dart';
import '../../../voice_assistant/presentation/agri_mitra_voice_screen.dart';
import '../../../community/presentation/kisan_charcha_screen.dart';

class FarmerHomeTab extends ConsumerWidget {
  final VoidCallback onNavigateToDoctor;
  final VoidCallback onNavigateToMarket;

  const FarmerHomeTab({
    super.key,
    required this.onNavigateToDoctor,
    required this.onNavigateToMarket,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final smartState = ref.watch(smartFarmingProvider);
    final weather = smartState.weather;
    final location = smartState.location;
    final radar = smartState.radar ?? SatelliteRadarData.initial();
    final broadcasts = smartState.broadcasts;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.greenSurface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.eco_rounded, color: AppColors.primaryGreen, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('AGRI AI Kisan', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  Text(
                    '${location.district}, ${location.state} • ${weather.temperature.toInt()}°C Sunny',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location_rounded),
            tooltip: 'Update GPS Location',
            onPressed: () {
              ref.read(smartFarmingProvider.notifier).refreshLocationAndWeather();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Updating weather & Mandi prices for current GPS position')),
              );
            },
          ),
          IconButton(
            icon: Icon(
              broadcasts.isNotEmpty ? Icons.notifications_active_rounded : Icons.notifications_none_rounded,
              color: broadcasts.isNotEmpty ? AppColors.earthAmber : null,
            ),
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Row(
                    children: [
                      Icon(Icons.campaign_rounded, color: AppColors.primaryGreen),
                      SizedBox(width: 8),
                      Text('District Agro Alerts', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  content: broadcasts.isEmpty
                      ? const Text('No urgent outbreak advisories for your district right now.')
                      : SizedBox(
                          width: 400,
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: broadcasts.length,
                            separatorBuilder: (_, _) => const Divider(),
                            itemBuilder: (_, idx) {
                              final b = broadcasts[idx];
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  '${b['district']} • ${b['crop']}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                                subtitle: Text(
                                  b['advisory']?.toString() ?? '',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              );
                            },
                          ),
                        ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Quick AI Doctor Banner CTA with Leaf Sample Photo
            AnimatedEntrance(
              child: AgriCard(
                color: AppColors.primaryGreen,
                padding: const EdgeInsets.all(16),
                onTap: onNavigateToDoctor,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'AI CROP DOCTOR',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Scan Leaf in 3 Seconds',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tap camera to check plant health',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        FarmPhotoResolver.buildPhoto(
                          'assets/images/crop_doctor_scan.jpg',
                          width: 72,
                          height: 72,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.camera_alt_rounded, color: AppColors.primaryGreen, size: 16),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // AGRI MITRA Voice Assistant Banner CTA
            AgriCard(
              padding: const EdgeInsets.all(14),
              border: Border.all(color: AppColors.primaryGreen, width: 1.5),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AgriMitraVoiceScreen()),
                );
              },
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: const BoxDecoration(
                      color: AppColors.greenSurface,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.record_voice_over_rounded,
                      color: AppColors.primaryGreen,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'AGRI MITRA AI VOICE',
                              style: TextStyle(
                                color: AppColors.primaryGreen,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: AppColors.earthAmber,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'తెలుగు • हिन्दी • English',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Speak your farming questions',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        const Text(
                          'Ask crop sprays, fertilizer doses & mandi rates',
                          style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.primaryGreen),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Farm Help & Worker Connect Card
            Builder(
              builder: (context) {
                final helpState = ref.watch(farmHelpProvider);
                final pendingCount = helpState.requests
                    .where((r) => r.status == HelpRequestStatus.pending)
                    .length;
                return AgriCard(
                  padding: const EdgeInsets.all(14),
                  border: Border.all(color: AppColors.earthAmber.withValues(alpha: 0.7), width: 1.3),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => FarmHelpHubScreen(initialTabIndex: pendingCount > 0 ? 1 : 0),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.earthAmber.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.volunteer_activism_rounded,
                          color: Color(0xFF9C5700),
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  'FARM HELP & WORK HUB',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF9C5700),
                                  ),
                                ),
                                if (pendingCount > 0) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryGreen,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '$pendingCount new request(s)',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Find & Accept Nearby Farm Helpers',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            const Text(
                              'Post farm help needs or accept volunteers who want to assist you',
                              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.primaryGreen),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 14),

            // Crop Profit Calculator
            AgriCard(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfitCalculatorScreen()),
              ),
              child: const Row(
                children: [
                  Icon(Icons.calculate_rounded, color: AppColors.primaryGreen),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text('Crop Profit Calculator', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.primaryGreen),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Farmer-Reviewed Core Tools Grid (AgriShield, Soil NPK, Machinery/Cold Storage, Khata & Schemes)
            const Text(
              'Kisan Essential Core Tools (Live Backend)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.48,
              children: [
                _buildCoreToolCard(
                  context: context,
                  icon: Icons.verified_user_rounded,
                  color: AppColors.alertRed,
                  title: 'AgriShield Guard',
                  subtitle: 'Check Fake Seeds & Sprays',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AgriShieldScreen()),
                  ),
                ),
                _buildCoreToolCard(
                  context: context,
                  icon: Icons.science_rounded,
                  color: AppColors.primaryGreen,
                  title: 'Soil & NPK Plan',
                  subtitle: 'Exact Urea, DAP & Compost',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SoilNpkScreen()),
                  ),
                ),
                _buildCoreToolCard(
                  context: context,
                  icon: Icons.agriculture_rounded,
                  color: AppColors.earthAmber,
                  title: 'Tractor & Storage',
                  subtitle: 'Book Machinery & Cold Chain',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const YantraRentalScreen()),
                  ),
                ),
                _buildCoreToolCard(
                  context: context,
                  icon: Icons.account_balance_wallet_rounded,
                  color: AppColors.healthyTeal,
                  title: 'Khata & Schemes',
                  subtitle: 'Profit Ledger + PMFBY Cover',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const KhataAndSchemesScreen()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            DiseaseRiskCard(risk: DiseaseRisk.fromWeather(weather)),
            const SizedBox(height: 20),

            // Live Weather & Farming Advisory
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Weather & Spray Advisory',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
                PulsingLiveBadge(label: '${weather.temperature.toInt()}°C LIVE'),
              ],
            ),
            const SizedBox(height: 10),
            AgriCard(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.wb_sunny_rounded, color: AppColors.earthAmber, size: 36),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${weather.temperature.toStringAsFixed(1)}°C • ${weather.condition}',
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                'Humidity: ${weather.humidity}% • Rain: ${weather.rainProbability}%',
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: weather.isSprayingRecommended ? AppColors.greenSurface : AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          weather.isSprayingRecommended ? 'Ideal for Spraying' : 'High Wind Risk',
                          style: TextStyle(
                            color: weather.isSprayingRecommended ? AppColors.primaryDark : AppColors.alertRed,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 22),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.lightbulb_outline_rounded, color: AppColors.primaryGreen, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          weather.advisoryDescription,
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // SATELLITE SENTINEL-2 RADAR & 72H PEST SPORE OUTBREAK WARNING
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.satellite_alt_rounded, color: AppColors.primaryGreen, size: 20),
                    const SizedBox(width: 8),
                    const Text(
                      'Satellite Farm Radar (Sentinel-2)',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.greenSurface,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(radar.orbitTime, style: const TextStyle(fontSize: 10, color: AppColors.primaryDark, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            AgriCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('VEGETATIVE BIOMASS CANOPY', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textSecondary, letterSpacing: 0.8)),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Text('NDVI: ${radar.ndviIndex.toStringAsFixed(2)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primaryGreen)),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryGreen.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(radar.ndviStatus, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.primaryGreen)),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: const BoxDecoration(
                          color: AppColors.greenSurface,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.eco_rounded, color: AppColors.primaryGreen, size: 24),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: radar.ndviIndex.clamp(0.0, 1.0),
                      backgroundColor: Colors.grey.shade200,
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primaryGreen),
                      minHeight: 8,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Multispectral Index Badges
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _RadarIndexMetric(label: 'NDRE Chlorophyll', value: radar.ndreIndex.toStringAsFixed(2), status: 'Optimal N'),
                      _RadarIndexMetric(label: 'NDWI Canopy Water', value: radar.ndwiIndex.toStringAsFixed(2), status: 'Hydrated'),
                      _RadarIndexMetric(label: 'Soil Moisture', value: '${radar.soilMoisturePercentage.toStringAsFixed(0)}%', status: 'Normal'),
                    ],
                  ),
                  const Divider(height: 22),

                  // 72-Hour Pest & Spore Micro-Climate Alert
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FBF7),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.coronavirus_outlined, color: AppColors.earthAmber, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Text('72h Fungal Outbreak Forecast', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.textPrimary)),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: radar.sporeInfectionRisk.contains('HIGH')
                                          ? const Color(0xFFFDE8E8)
                                          : AppColors.greenSurface,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      radar.sporeInfectionRisk,
                                      style: TextStyle(
                                        color: radar.sporeInfectionRisk.contains('HIGH') ? AppColors.alertRed : AppColors.primaryDark,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                radar.microclimateAlert,
                                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, height: 1.35),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // KISAN CHARCHA COMMUNITY FORUM BANNER
            AgriCard(
              padding: const EdgeInsets.all(14),
              border: Border.all(color: AppColors.primaryGreen.withValues(alpha: 0.4), width: 1.5),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const KisanCharchaScreen()),
                );
              },
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.greenSurface,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.forum_rounded, color: AppColors.primaryGreen, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              '🌾 Kisan Charcha Forum',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: AppColors.primaryGreen,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'LIVE',
                                style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Connect with peer farmers & get ICAR Agronomist verified remedies',
                          style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.primaryGreen),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Today's Mandi Rates Preview
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Daily Mandi Rates (${location.district})',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const MandiMarketScreen()),
                    );
                  },
                  child: const Text('View All Mandis', style: TextStyle(color: AppColors.primaryGreen, fontWeight: FontWeight.bold)),
                ),
              ],
            ),

            ...smartState.mandiCrops.take(3).map((item) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: _MandiHomeTile(item: item),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildCoreToolCard({
    required BuildContext context,
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return AgriCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _MandiHomeTile extends StatelessWidget {
  final MandiCropItem item;

  const _MandiHomeTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return AgriCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.cropName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              Text('${item.variety} • ${item.marketName}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(item.formattedModalPrice, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary)),
              Row(
                children: [
                  Icon(
                    item.isPriceUp ? Icons.arrow_drop_up_rounded : Icons.arrow_drop_down_rounded,
                    color: item.isPriceUp ? AppColors.primaryGreen : AppColors.alertRed,
                    size: 18,
                  ),
                  Text(
                    '${item.isPriceUp ? '+' : '-'}₹${item.priceChange.toInt()}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: item.isPriceUp ? AppColors.primaryGreen : AppColors.alertRed,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RadarIndexMetric extends StatelessWidget {
  final String label;
  final String value;
  final String status;

  const _RadarIndexMetric({
    required this.label,
    required this.value,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary)),
        const SizedBox(height: 1),
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
          decoration: BoxDecoration(
            color: AppColors.greenSurface,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            status,
            style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppColors.primaryDark),
          ),
        ),
      ],
    );
  }
}
