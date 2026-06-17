import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/api_service.dart';

class PaymentScreen extends StatefulWidget {
  final double amount;
  final String orderId;
  final String name;
  final String phone;
  final String address;
  final List<dynamic> cartItems;

  const PaymentScreen({
    super.key,
    required this.amount,
    required this.orderId,
    required this.name,
    required this.phone,
    required this.address,
    required this.cartItems,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  bool _processing = false;

  Future<void> _completePayment(bool success) async {
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment cancelled by user.'), backgroundColor: Colors.redAccent),
      );
      Navigator.pop(context, false);
      return;
    }

    setState(() => _processing = true);

    try {
      // 1. Verify payment against backend using settings Razorpay credentials
      final paymentId = 'pay_${DateTime.now().millisecondsSinceEpoch}';
      final signature = 'sig_simulated_${DateTime.now().microsecondsSinceEpoch}';

      final verifyResponse = await ApiService.post('/verify-razorpay-payment', {
        'razorpay_order_id': widget.orderId,
        'razorpay_payment_id': paymentId,
        'razorpay_signature': signature,
      });

      if (verifyResponse.statusCode == 200) {
        // 2. Save order to Firestore collection
        final user = FirebaseAuth.instance.currentUser;
        await FirebaseFirestore.instance.collection('orders').add({
          'userId': user?.uid,
          'buyerName': widget.name,
          'buyerPhone': widget.phone,
          'shippingAddress': widget.address,
          'items': widget.cartItems,
          'subtotal': widget.amount,
          'orderId': widget.orderId,
          'razorpayPaymentId': paymentId,
          'status': 'placed',
          'createdAt': FieldValue.serverTimestamp(),
        });

        if (mounted) {
          setState(() => _processing = false);
          _showSuccessDialog(paymentId);
        }
      } else {
        if (mounted) {
          setState(() => _processing = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Payment verification failed on server.'), backgroundColor: Colors.redAccent),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _processing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  void _showSuccessDialog(String paymentId) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF0F172A),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: const BorderSide(color: Colors.white10)),
          title: const Column(
            children: [
              Icon(Icons.check_circle, color: Color(0xFF4ADE80), size: 54),
              SizedBox(height: 16),
              Text(
                'Payment Success!',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Your payment has been verified and order placed successfully.',
                style: TextStyle(color: Colors.white70, fontSize: 13),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(12)),
                child: Column(
                  children: [
                    _buildDetailRow('Razorpay Order', widget.orderId),
                    const SizedBox(height: 6),
                    _buildDetailRow('Payment ID', paymentId),
                    const SizedBox(height: 6),
                    _buildDetailRow('Amount Paid', '₹${widget.amount.toStringAsFixed(2)}'),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context); // Close dialog
                  Navigator.pop(context, true); // Pop payment screen returning true
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF16A34A),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Back to Shop'),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.white38, fontSize: 11)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold),
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050505),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0A),
        elevation: 0,
        title: const Text('💳 Razorpay Checkout', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrow_left, color: Colors.white),
          onPressed: () => _completePayment(false),
        ),
      ),
      body: _processing
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Color(0xFF16A34A)),
                  SizedBox(height: 16),
                  Text('Verifying signature on server...', style: TextStyle(color: Colors.white70, fontSize: 13)),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Razorpay Header Brand Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.payment, color: Color(0xFF2563EB), size: 28),
                            const SizedBox(width: 8),
                            Text(
                              'razorpay',
                              style: TextStyle(
                                color: Colors.blue.shade400,
                                fontWeight: FontWeight.w900,
                                fontSize: 22,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Divider(color: Colors.white10),
                        const SizedBox(height: 16),
                        const Text('Total Payment Amount', style: TextStyle(color: Colors.white38, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text(
                          '₹${widget.amount.toStringAsFixed(2)}',
                          style: const TextStyle(color: Color(0xFF4ADE80), fontSize: 32, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Order ID: ${widget.orderId}',
                          style: const TextStyle(color: Colors.white54, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  const Text('Billing Details', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),

                  // Billing Details Box
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildBillingRow('Customer Name', widget.name),
                        const Divider(color: Colors.white10, height: 20),
                        _buildBillingRow('Phone Number', widget.phone),
                        const Divider(color: Colors.white10, height: 20),
                        _buildBillingRow('Shipping Address', widget.address),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Simulation options
                  const Card(
                    color: Color(0xFF1E293B),
                    margin: EdgeInsets.only(bottom: 24),
                    child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, color: Colors.blueAccent),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'This runs in sandbox/test mode using your real keys.',
                              style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Actions
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => _completePayment(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text('Simulate Success Payment (Pay ₹${widget.amount.toStringAsFixed(0)})'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => _completePayment(false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.redAccent,
                        side: const BorderSide(color: Colors.redAccent),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Cancel / Decline Payment'),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }

  Widget _buildBillingRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white38, fontSize: 11)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
