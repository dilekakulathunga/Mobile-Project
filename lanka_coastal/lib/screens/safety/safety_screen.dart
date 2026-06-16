import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../theme/colors.dart';
import '../../theme/typography.dart';

class SafetyScreen extends StatefulWidget {
  const SafetyScreen({super.key});

  @override
  State<SafetyScreen> createState() => _SafetyScreenState();
}

class _SafetyScreenState extends State<SafetyScreen> {
  // Expandable guidelines state
  bool _ripCurrentExpanded = false;
  bool _sunHeatExpanded = false;

  Future<void> _makeCall(String phoneNumber) async {
    final Uri launchUri = Uri(
      scheme: 'tel',
      path: phoneNumber.replaceAll(' ', ''),
    );
    try {
      if (await canLaunchUrl(launchUri)) {
        await launchUrl(launchUri);
      } else {
        throw 'Could not launch $launchUri';
      }
    } catch (e) {
      // Fallback display if dialer is not supported (e.g. on tablet/emulator)
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Calling $phoneNumber (Simulated)')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Lanka Coastal Safety',
          style: AppTypography.headlineMd.copyWith(color: AppColors.primary),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined, color: AppColors.primary),
            onPressed: () {},
          ),
        ],
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 120), // Avoid nav bar overlay
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              
              // Urgent Alert Banner
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.errorContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.emergency_share_outlined,
                      color: AppColors.onErrorContainer,
                      size: 28,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Emergency Assistance',
                            style: AppTypography.headlineMd.copyWith(
                              color: AppColors.onErrorContainer,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Press any button below for immediate help.',
                            style: AppTypography.labelSm.copyWith(
                              color: AppColors.onErrorContainer.withOpacity(0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Emergency Contacts Grid
              Text(
                'Emergency Contacts',
                style: AppTypography.headlineMd.copyWith(color: AppColors.primary),
              ),
              const SizedBox(height: 12),
              
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.1,
                children: [
                  // Tourist Police
                  _buildEmergencyButton(
                    icon: Icons.local_police,
                    title: 'Tourist Police',
                    number: '1912',
                    borderColor: AppColors.primaryContainer.withOpacity(0.2),
                    iconBgColor: AppColors.primaryFixed,
                    iconColor: AppColors.primary,
                  ),
                  // Ambulance
                  _buildEmergencyButton(
                    icon: Icons.airport_shuttle, // Ambulance icon
                    title: 'Ambulance',
                    number: '1990',
                    borderColor: AppColors.error.withOpacity(0.2),
                    iconBgColor: AppColors.errorContainer,
                    iconColor: AppColors.error,
                  ),
                  // Coast Guard
                  _buildEmergencyButton(
                    icon: Icons.sailing,
                    title: 'Coast Guard',
                    number: '011 244 1503',
                    borderColor: AppColors.secondary.withOpacity(0.2),
                    iconBgColor: AppColors.secondaryFixed,
                    iconColor: AppColors.secondary,
                  ),
                  // Nearby Care
                  _buildEmergencyButton(
                    icon: Icons.local_hospital,
                    title: 'Nearby Care',
                    number: 'Hospital Map',
                    borderColor: AppColors.tertiary.withOpacity(0.2),
                    iconBgColor: AppColors.tertiaryFixed,
                    iconColor: AppColors.tertiary,
                    isMapLink: true,
                  ),
                ],
              ),
              
              const SizedBox(height: 28),
              
              // Safety Guidelines
              Text(
                'Safety Guidelines',
                style: AppTypography.headlineMd.copyWith(color: AppColors.primary),
              ),
              const SizedBox(height: 12),
              
              // Guidelines list
              _buildRipCurrentGuideline(),
              const SizedBox(height: 16),
              _buildSunGuideline(),
              const SizedBox(height: 16),
              _buildRegulationsGuideline(),
              
              const SizedBox(height: 28),
              
              // Live Location Status
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.outlineVariant.withOpacity(0.3)),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CURRENT LOCATION',
                            style: AppTypography.labelSm.copyWith(color: AppColors.outline, fontSize: 10),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Unawatuna Beach, Galle',
                            style: AppTypography.headlineMd.copyWith(fontSize: 16),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: Colors.green,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Lifeguards Active (8 AM - 6 PM)',
                                style: AppTypography.labelSm.copyWith(color: AppColors.secondary, fontSize: 11),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      height: 48,
                      width: 48,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryFixed,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.my_location, color: AppColors.primary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 84), // Avoid bottom navigation overlap
        child: FloatingActionButton(
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Sharing your live GPS location with emergency contacts...')),
            );
          },
          backgroundColor: AppColors.primaryContainer,
          foregroundColor: Colors.white,
          shape: const CircleBorder(),
          child: const Icon(Icons.share_location, size: 28),
        ),
      ),
    );
  }

  Widget _buildEmergencyButton({
    required IconData icon,
    required String title,
    required String number,
    required Color borderColor,
    required Color iconBgColor,
    required Color iconColor,
    bool isMapLink = false,
  }) {
    return GestureDetector(
      onTap: () {
        if (isMapLink) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Opening nearest hospitals map...')),
          );
        } else {
          _makeCall(number);
        }
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.8),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: borderColor),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.02),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: iconBgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 26),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: AppTypography.headlineMd.copyWith(fontSize: 14, color: AppColors.primary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            Text(
              number,
              style: AppTypography.labelSm.copyWith(color: iconColor, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRipCurrentGuideline() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.outlineVariant.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner Image
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            child: AspectRatio(
              aspectRatio: 16 / 7,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    'https://lh3.googleusercontent.com/aida-public/AB6AXuAJ7HpWi-RJmRm3Geg8mn_qV2QDML7LlDz8fovMdCSw6GeQLyc0n3GgBJ1EBX-8BnJ5ZDY8aaAPwr55HqU3oTAAsuPLlsIjmrb_tcqivBRiyaHLxhw4yeh1wfmydFVG-TejMDEBBbNMNVMJ6LpEdO4vkYoHwHeU_gl6otOp-JMNoCNTu-Hqhrnap_NgLrBVg33VTr1ocKhdM5EpQruLBfezKv5xlIVrlo9whoejM9ucFRAf3KTPGo_9r81ScjM_6G1RdgUF9GrRlFU',
                    fit: BoxFit.cover,
                  ),
                  Positioned(
                    bottom: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      color: AppColors.primaryContainer,
                      child: Text(
                        'Essential Tip',
                        style: AppTypography.labelSm.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rip Current Safety',
                  style: AppTypography.headlineMd.copyWith(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  'If caught in a rip, do not swim against it. Swim parallel to the shore until you are out of the current.',
                  style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant, fontSize: 14),
                ),
                const SizedBox(height: 12),
                
                // Expandable Details
                InkWell(
                  onTap: () {
                    setState(() {
                      _ripCurrentExpanded = !_ripCurrentExpanded;
                    });
                  },
                  child: Row(
                    children: [
                      Text(
                        'View Full Instructions',
                        style: AppTypography.labelMd.copyWith(color: AppColors.primary, fontSize: 13),
                      ),
                      Icon(
                        _ripCurrentExpanded ? Icons.expand_less : Icons.expand_more,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ],
                  ),
                ),
                if (_ripCurrentExpanded) ...[
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 8),
                  _buildExpandedBullet('Stay Calm: Don\'t fight the current.'),
                  _buildExpandedBullet('Float: Save your energy by treading water.'),
                  _buildExpandedBullet('Signal: Wave your arms for help from lifeguards.'),
                  _buildExpandedBullet('Swim Parallel: Move sideways out of the current channel.'),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSunGuideline() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.outlineVariant.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner Image
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            child: AspectRatio(
              aspectRatio: 16 / 7,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    'https://lh3.googleusercontent.com/aida-public/AB6AXuAJlE488umNNdxY2l-KLRRD6P-aueqonyMA0fAohUKNSY3T_T_qWygDogdBrwJj1GnRCqNB-udTjUTKaili1-oCqx7bxIoiggdt_0C0SFCWV4Eg2VIBN_s-IpdBVtc7bX0TmbXI0ZcVdjiRskLscUNkuIggOhyK679OsJvxmfrrrtLKGnk9MxAWla3e56r_Oj2QSf0cPqp_kXpJlBHpku227denhcC_uj6yeS1volt0MzLqbRGWfdqomKlXgUNjAYxweD9CKzO1pAQ',
                    fit: BoxFit.cover,
                  ),
                  Positioned(
                    bottom: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      color: AppColors.secondary,
                      child: Text(
                        'Skin Health',
                        style: AppTypography.labelSm.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sun & Heat Protection',
                  style: AppTypography.headlineMd.copyWith(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  'The tropical sun in Sri Lanka is intense. UV levels often exceed 11+ between 10 AM and 4 PM.',
                  style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant, fontSize: 14),
                ),
                const SizedBox(height: 12),
                
                // Expandable Details
                InkWell(
                  onTap: () {
                    setState(() {
                      _sunHeatExpanded = !_sunHeatExpanded;
                    });
                  },
                  child: Row(
                    children: [
                      Text(
                        'View Tips',
                        style: AppTypography.labelMd.copyWith(color: AppColors.primary, fontSize: 13),
                      ),
                      Icon(
                        _sunHeatExpanded ? Icons.expand_less : Icons.expand_more,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ],
                  ),
                ),
                if (_sunHeatExpanded) ...[
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(
                        label: const Text('SPF 50+ Required'),
                        labelStyle: AppTypography.labelSm.copyWith(fontSize: 11),
                      ),
                      Chip(
                        label: const Text('Stay Hydrated'),
                        labelStyle: AppTypography.labelSm.copyWith(fontSize: 11),
                      ),
                      Chip(
                        label: const Text('Seek Shade'),
                        labelStyle: AppTypography.labelSm.copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRegulationsGuideline() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.outlineVariant.withOpacity(0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: AppColors.tertiaryFixed,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.gavel, color: AppColors.tertiary, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Local Regulations',
                  style: AppTypography.headlineMd.copyWith(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Respect the coast. Nudity is strictly prohibited, and please avoid touching sea turtles or coral reefs.',
                  style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpandedBullet(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(fontWeight: FontWeight.bold)),
          Expanded(
            child: Text(
              text,
              style: AppTypography.bodyMd.copyWith(fontSize: 13, color: AppColors.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}
