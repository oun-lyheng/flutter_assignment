import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

class PrivacyPolicyScreen extends StatefulWidget {
  const PrivacyPolicyScreen({Key? key}) : super(key: key);

  @override
  State<PrivacyPolicyScreen> createState() => _PrivacyPolicyScreenState();
}

class _PrivacyPolicyScreenState extends State<PrivacyPolicyScreen> {
  bool _acceptedLatest = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Privacy Policy',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.secondary),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.secondary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Icon header banner
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.shield_outlined,
                        color: AppColors.primary,
                        size: 40,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Center(
                    child: Text(
                      'Your Privacy Matters',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.secondary),
                    ),
                  ),
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        'Last Updated: June 20, 2026',
                        style: TextStyle(fontSize: 12, color: AppColors.grey),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Paragraph introduction
                  const Text(
                    'We are committed to protecting your personal information and your right to privacy. If you have any questions or concerns about our policy, or our practices with regards to your personal information, please contact us at privacy@nikeapp.com.',
                    style: TextStyle(fontSize: 13, color: AppColors.grey, height: 1.5),
                  ),
                  const SizedBox(height: 24),

                  // Section 1
                  _buildSectionHeader('1. Information We Collect'),
                  _buildSectionBody(
                    'We collect personal information that you voluntarily provide to us when registering at our store, placing orders, subscribing to newsletters, or expressing interest in obtaining information about us or our products.\n\nThis information includes:',
                  ),
                  _buildBulletPoint('Contact details (e.g., Name, email address, shipping address)'),
                  _buildBulletPoint('Credentials (e.g., login passwords, session auth tokens)'),
                  _buildBulletPoint('Location data (latitude and longitude coordinates saved via our location picker)'),
                  _buildBulletPoint('Payment details (processed securely via encrypted API endpoints)'),
                  const SizedBox(height: 24),

                  // Section 2
                  _buildSectionHeader('2. How We Use Your Information'),
                  _buildSectionBody(
                    'We process your information for purposes based on legitimate business interests, the fulfillment of our contract with you, compliance with our legal obligations, and/or your consent.\n\nSpecifically, we use it to:',
                  ),
                  _buildBulletPoint('Fulfill and manage your orders, payments, and delivery returns.'),
                  _buildBulletPoint('Request feedback and contact you about your app account usage.'),
                  _buildBulletPoint('Deliver targeted advertisements, sales vouchers, and promotions.'),
                  _buildBulletPoint('Protect our services and users against fraudulent checkout activities.'),
                  const SizedBox(height: 24),

                  // Section 3
                  _buildSectionHeader('3. How We Share Your Information'),
                  _buildSectionBody(
                    'We only share information with your consent, to comply with laws, to provide you with services, to protect your rights, or to fulfill business obligations. This includes third-party delivery services (to ship items to your location coordinates) and payment providers.',
                  ),
                  const SizedBox(height: 24),

                  // Section 4
                  _buildSectionHeader('4. Data Security'),
                  _buildSectionBody(
                    'We have implemented appropriate technical and organizational security measures designed to protect the security of any personal information we process. However, please also remember that we cannot guarantee that the internet itself is 100% secure.',
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),

          // Accept agreement footer bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppColors.lightGrey)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: _acceptedLatest,
                        activeColor: AppColors.primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                        onChanged: (val) {
                          setState(() {
                            _acceptedLatest = val ?? false;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'I agree to the latest Privacy Policy updates.',
                        style: TextStyle(fontSize: 13, color: AppColors.secondary, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _acceptedLatest
                        ? () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Thank you! Your preferences have been saved.'),
                                backgroundColor: AppColors.green,
                              ),
                            );
                            Navigator.pop(context);
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Confirm & Close', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: AppColors.secondary,
        ),
      ),
    );
  }

  Widget _buildSectionBody(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: const TextStyle(fontSize: 13, color: AppColors.grey, height: 1.5),
      ),
    );
  }

  Widget _buildBulletPoint(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 12, bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Icon(Icons.circle, size: 5, color: AppColors.primary),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 13, color: AppColors.grey, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
