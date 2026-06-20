import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';
import '../models/notification_model.dart';
import '../providers/notification_provider.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({Key? key}) : super(key: key);

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  bool _notificationsEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadNotificationSetting();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<NotificationProvider>(context, listen: false).fetchNotifications();
    });
  }

  Future<void> _loadNotificationSetting() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _notificationsEnabled = prefs.getBool('pref_push_notifications') ?? true;
      });
    } catch (e) {
      debugPrint('[Notifications] Error reading setting: $e');
    }
  }

  IconData _getIcon(String type) {
    switch (type.toLowerCase()) {
      case 'order_placed':
      case 'order':
        return Icons.shopping_bag_outlined;
      case 'payment_completed':
      case 'paid':
      case 'payment':
        return Icons.check_circle_outline;
      case 'sale':
        return Icons.local_offer_outlined;
      default:
        return Icons.notifications_none_outlined;
    }
  }

  Color _getColor(String type) {
    switch (type.toLowerCase()) {
      case 'order_placed':
      case 'order':
        return AppColors.primary;
      case 'payment_completed':
      case 'paid':
      case 'payment':
        return AppColors.green;
      case 'sale':
        return AppColors.orange;
      default:
        return AppColors.secondary;
    }
  }

  String _formatTime(String rawDate) {
    if (rawDate.isEmpty) return '';
    try {
      final date = DateTime.parse(rawDate).toLocal();
      // Simple format e.g. "Jun 14, 09:56"
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      final padHour = date.hour.toString().padLeft(2, '0');
      final padMin = date.minute.toString().padLeft(2, '0');
      return '${months[date.month - 1]} ${date.day}, $padHour:$padMin';
    } catch (_) {
      return rawDate;
    }
  }

  @override
  Widget build(BuildContext context) {
    final notificationProvider = Provider.of<NotificationProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppColors.secondary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Notifications',
          style: TextStyle(
            color: AppColors.secondary,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
        actions: [
          if (_notificationsEnabled)
            TextButton(
              onPressed: () => notificationProvider.fetchNotifications(),
              child: const Text('Refresh',
                  style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13)),
            ),
        ],
      ),
      body: !_notificationsEnabled
          ? _buildDisabledState()
          : RefreshIndicator(
              onRefresh: () => notificationProvider.fetchNotifications(),
              child: notificationProvider.isLoading && notificationProvider.notifications.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : notificationProvider.notifications.isEmpty
                      ? _buildEmpty()
                      : _buildList(notificationProvider),
            ),
    );
  }

  Widget _buildDisabledState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppColors.grey.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.notifications_off_rounded,
                  color: AppColors.grey, size: 60),
            ),
            const SizedBox(height: 24),
            const Text(
              'Notifications Disabled',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'You have turned off notifications in Settings. Go to settings to enable them to see your alerts and order updates.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.grey, fontSize: 14, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.25),
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.notifications_off_outlined,
                    color: AppColors.primary, size: 60),
              ),
              const SizedBox(height: 20),
              const Text('No Alerts Yet',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.secondary)),
              const SizedBox(height: 8),
              Text('Alerts and updates will appear here',
                  style: TextStyle(color: AppColors.grey, fontSize: 14)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildList(NotificationProvider notificationProvider) {
    final list = notificationProvider.notifications;

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final notif = list[index];
        final iconColor = _getColor(notif.type);
        final iconData = _getIcon(notif.type);

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(iconData, color: iconColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(notif.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: AppColors.secondary,
                        )),
                    const SizedBox(height: 4),
                    Text(notif.message,
                        style: TextStyle(
                            color: AppColors.grey,
                            fontSize: 12,
                            height: 1.4)),
                    const SizedBox(height: 6),
                    Text(_formatTime(notif.createdAt),
                        style: TextStyle(
                            color: AppColors.grey.withOpacity(0.7),
                            fontSize: 11)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}