import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart'; // For date formatting

// Model for a notification
class NotificationItem {
  final int id;
  final String title;
  final String message;
  final String? icon;
  String status; // Changed to non-final to allow updates
  final DateTime createdAt;

  NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    this.icon,
    required this.status,
    required this.createdAt,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: json['notification_id'],
      title: json['title'] ?? 'No Title',
      message: json['message'] ?? '',
      icon: json['icon'],
      status: json['status'] ?? 'unread',
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  Future<List<NotificationItem>>? _notificationsFuture;
  List<NotificationItem> _notifications = [];

  @override
  void initState() {
    super.initState();
    _notificationsFuture = _fetchNotifications();
  }

  Future<List<NotificationItem>> _fetchNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final dynamic userIdDynamic = prefs.get('userId');
    String? userId;
    if (userIdDynamic != null) {
      userId = userIdDynamic.toString();
    }

    if (userId == null) {
      throw Exception('You must be logged in to see notifications.');
    }

    final uri = Uri.parse(
        'https://notesmedia.in/api/get_notifications?user_id=$userId');

    try {
      final response = await http.get(uri);
      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        if (jsonData['status'] == 'success' && jsonData['data'] != null) {
          final List<dynamic> data = jsonData['data'];
          _notifications = data.map((item) => NotificationItem.fromJson(item)).toList();
          return _notifications;
        } else {
          throw Exception(jsonData['message'] ?? 'Failed to load notifications');
        }
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Could not connect to the server. Please check your connection.');
    }
  }

  // Function to show the notification details in a dialog
  void _showNotificationDetails(BuildContext context, NotificationItem notification) {
    // Mark the notification as read when the dialog is shown
    _markAsRead(notification);

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Icon(_getIcon(notification.icon), color: const Color(0xFF4F46E5)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  notification.title,
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notification.message,
                  style: GoogleFonts.poppins(fontSize: 15, color: Colors.grey[700]),
                ),
                const SizedBox(height: 20),
                Text(
                  DateFormat('MMMM d, yyyy \'at\' hh:mm a').format(notification.createdAt),
                  style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[500]),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              child: Text('Close', style: GoogleFonts.poppins(color: const Color(0xFF4F46E5))),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _markAsRead(NotificationItem notification) async {
    if (notification.status == 'unread') {
      setState(() {
        notification.status = 'read';
      });
    }

    final prefs = await SharedPreferences.getInstance();
    final dynamic userId = prefs.get('userId');

    if (userId == null) return;

    try {
      final uri = Uri.parse('https://notesmedia.in/api/mark_notification_read');
      await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': userId,
          'notification_id': notification.id
        }),
      );
    } catch (e) {
      setState(() {
        notification.status = 'unread';
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not mark as read. Please try again.')),
        );
      }
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _notificationsFuture = _fetchNotifications();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: const Color(0xFF4F46E5),
        elevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Notifications",
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: const Color(0xFF4F46E5),
        child: FutureBuilder<List<NotificationItem>>(
          future: _notificationsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: Color(0xFF4F46E5)),
              );
            }
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Text(
                    snapshot.error.toString(),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(color: Colors.red[700]),
                  ),
                ),
              );
            }
            if (_notifications.isEmpty) {
              return Center(
                child: Text(
                  "No notifications yet",
                  style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey[600]),
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              itemCount: _notifications.length,
              itemBuilder: (context, index) {
                final notification = _notifications[index];
                return _NotificationTile(
                  notification: notification,
                  onTap: () => _showNotificationDetails(context, notification),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final NotificationItem notification;
  final VoidCallback onTap;
  const _NotificationTile({required this.notification, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              spreadRadius: 1,
              blurRadius: 5,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(_getIcon(notification.icon), color: const Color(0xFF4F46E5), size: 28),
                if (notification.status == 'unread')
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: Colors.blueAccent,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notification.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('MMM d, yyyy').format(notification.createdAt),
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
          ],
        ),
      ),
    );
  }
}

// Helper to map icon names to actual Flutter icons
// Moved outside the class to be a top-level function
IconData _getIcon(String? iconName) {
  switch (iconName) {
    case 'update':
      return Icons.system_update_alt_rounded;
    case 'alert':
      return Icons.warning_amber_rounded;
    case 'promo':
      return Icons.campaign_rounded;
    default:
      return Icons.notifications;
  }
}
