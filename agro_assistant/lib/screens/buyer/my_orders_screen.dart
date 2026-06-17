import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/auth_provider.dart';
import 'live_tracking_screen.dart';

class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final uid = auth.user?.uid;

    return Scaffold(
      backgroundColor: const Color(0xFF050505),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0A),
        elevation: 0,
        title: const Text('📋 My Orders', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrow_left, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: uid == null
          ? const Center(child: Text('Authentication required to view orders.', style: TextStyle(color: Colors.white54)))
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('orders')
                  .where('userId', isEqualTo: uid)
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Failed to load orders: ${snapshot.error}', style: const TextStyle(color: Colors.redAccent)));
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Color(0xFF16A34A)));
                }

                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(LucideIcons.clipboard_list, size: 64, color: Colors.white24),
                        const SizedBox(height: 16),
                        const Text('No orders found.', style: TextStyle(color: Colors.white38, fontSize: 15)),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () => Navigator.pop(context),
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF16A34A), foregroundColor: Colors.white),
                          child: const Text('Go to Marketplace'),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.all(20),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map<String, dynamic>?;
                    final orderId = doc.id;
                    final status = data?['status'] ?? 'placed';
                    final subtotal = data?['subtotal']?.toString() ?? '0';
                    final items = data?['items'] as List<dynamic>? ?? [];
                    final address = data?['shippingAddress'] ?? 'N/A';
                    
                    DateTime? date;
                    if (data?['createdAt'] != null) {
                      final ts = data!['createdAt'] as Timestamp;
                      date = ts.toDate();
                    }

                    return Card(
                      color: const Color(0xFF0F172A),
                      margin: const EdgeInsets.only(bottom: 20),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Colors.white10)),
                      child: ExpansionTile(
                        collapsedIconColor: Colors.white54,
                        iconColor: const Color(0xFF4ADE80),
                        title: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Order #$orderId',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              date != null 
                                  ? '${date.day}/${date.month}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}' 
                                  : 'Date pending',
                              style: const TextStyle(color: Colors.white38, fontSize: 11),
                            ),
                          ],
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Total: ₹$subtotal', style: const TextStyle(color: Color(0xFF4ADE80), fontWeight: FontWeight.bold, fontSize: 14)),
                              _buildStatusBadge(status),
                            ],
                          ),
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Divider(color: Colors.white10),
                                const SizedBox(height: 8),
                                
                                // Visual Tracker / Timeline
                                const Text('Order Status Tracking', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 16),
                                _buildStatusTracker(status),
                                const SizedBox(height: 20),

                                const Text('Items Ordered', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 8),
                                ...items.map((item) {
                                  final name = item['name'] ?? 'Produce';
                                  final qty = item['quantity']?.toString() ?? '1';
                                  final price = item['price']?.toString() ?? '0';
                                  final unit = item['unit'] ?? 'Kg';

                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('$name x $qty $unit', style: const TextStyle(color: Colors.white54, fontSize: 13)),
                                        Text('₹${(double.parse(price) * double.parse(qty)).toStringAsFixed(0)}', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                                      ],
                                    ),
                                  );
                                }),

                                const SizedBox(height: 16),
                                const Divider(color: Colors.white10),
                                const SizedBox(height: 8),
                                const Text('Shipping Address', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 4),
                                Text(address, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                                if (status == 'assigned' || status == 'picked_up' || status == 'delivered') ...[
                                  const SizedBox(height: 16),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => LiveTrackingScreen(
                                              orderId: orderId,
                                              orderData: data ?? {},
                                            ),
                                          ),
                                        );
                                      },
                                      icon: const Icon(LucideIcons.map_pin, size: 16),
                                      label: Text(status == 'delivered' ? 'View Delivery Info & Proof' : 'Track Live Shipment'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF1E3A8A),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 8),
                              ],
                            ),
                          )
                        ],
                      ),
                    );
                  },
                );
              },
            ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bg = Colors.white10;
    Color fg = Colors.white54;
    
    if (status == 'placed') {
      bg = const Color(0xFFEAB308).withOpacity(0.15);
      fg = const Color(0xFFFACC15);
    } else if (status == 'accepted') {
      bg = const Color(0xFF16A34A).withOpacity(0.15);
      fg = const Color(0xFF4ADE80);
    } else if (status == 'declined') {
      bg = const Color(0xFFEF4444).withOpacity(0.15);
      fg = const Color(0xFFF87171);
    } else if (status == 'assigned') {
      bg = const Color(0xFF3B82F6).withOpacity(0.15);
      fg = const Color(0xFF60A5FA);
    } else if (status == 'picked_up') {
      bg = const Color(0xFF8B5CF6).withOpacity(0.15);
      fg = const Color(0xFFA78BFA);
    } else if (status == 'delivered') {
      bg = const Color(0xFF10B981).withOpacity(0.15);
      fg = const Color(0xFF34D399);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(status.toUpperCase(), style: TextStyle(color: fg, fontSize: 9, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildStatusTracker(String currentStatus) {
    if (currentStatus == 'declined') {
      return const Center(
        child: Text('This order was declined by the seller.', style: TextStyle(color: Colors.redAccent, fontSize: 13, fontWeight: FontWeight.bold)),
      );
    }

    final steps = ['placed', 'accepted', 'assigned', 'picked_up', 'delivered'];
    final currentIndex = steps.indexOf(currentStatus);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildTrackerStep('Placed', currentIndex >= 0, currentIndex == 0),
        _buildTrackerLine(currentIndex >= 1),
        _buildTrackerStep('Accepted', currentIndex >= 1, currentIndex == 1),
        _buildTrackerLine(currentIndex >= 2),
        _buildTrackerStep('Assigned', currentIndex >= 2, currentIndex == 2),
        _buildTrackerLine(currentIndex >= 3),
        _buildTrackerStep('In Transit', currentIndex >= 3, currentIndex == 3),
        _buildTrackerLine(currentIndex >= 4),
        _buildTrackerStep('Delivered', currentIndex >= 4, currentIndex == 4),
      ],
    );
  }

  Widget _buildTrackerStep(String label, bool isDone, bool isActive) {
    return Column(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: isDone ? const Color(0xFF16A34A) : const Color(0xFF1E293B),
            shape: BoxShape.circle,
            border: Border.all(color: isActive ? const Color(0xFF4ADE80) : Colors.transparent, width: 2),
          ),
          child: Icon(
            isDone ? Icons.check : Icons.radio_button_off,
            size: 12,
            color: isDone ? Colors.white : Colors.white30,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            color: isActive ? const Color(0xFF4ADE80) : isDone ? Colors.white70 : Colors.white30,
            fontSize: 10,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  Widget _buildTrackerLine(bool isDone) {
    return Expanded(
      child: Container(
        height: 2,
        color: isDone ? const Color(0xFF16A34A) : const Color(0xFF1E293B),
        margin: const EdgeInsets.only(bottom: 16),
      ),
    );
  }
}
