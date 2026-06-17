import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LiveTrackingScreen extends StatefulWidget {
  final String orderId;
  final Map<String, dynamic> orderData;

  const LiveTrackingScreen({
    super.key,
    required this.orderId,
    required this.orderData,
  });

  @override
  State<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends State<LiveTrackingScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('orders').doc(widget.orderId).snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() as Map<String, dynamic>? ?? widget.orderData;
        final status = data['status'] ?? 'placed';
        final otp = data['deliveryOtp'] ?? '';
        final partnerName = data['deliveryPartnerName'] ?? 'Assigning Agent...';
        final proofUrl = data['proofOfDeliveryUrl'] ?? '';

        double progress = 0.0;
        if (status == 'accepted') progress = 0.25;
        if (status == 'assigned') progress = 0.5;
        if (status == 'picked_up') progress = 0.75;
        if (status == 'delivered') progress = 1.0;

        return Scaffold(
          backgroundColor: const Color(0xFF050505),
          appBar: AppBar(
            backgroundColor: const Color(0xFF0A0A0A),
            elevation: 0,
            leading: IconButton(
              icon: const Icon(LucideIcons.arrow_left, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              'Track Order #${widget.orderId.substring(0, math.min(widget.orderId.length, 6))}',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
            ),
            actions: [
              _buildStatusBadge(status),
              const SizedBox(width: 16),
            ],
          ),
          body: Column(
            children: [
              // 1. Simulated Live Map Widget
              Expanded(
                flex: 4,
                child: Stack(
                  children: [
                    CustomPaint(
                      painter: MapPainter(
                        progress: progress,
                        pulseValue: _animationController.value,
                      ),
                      child: Container(),
                    ),
                    // Glassmorphic overlays
                    Positioned(
                      top: 16,
                      left: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.6),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: const Row(
                          children: [
                            Icon(LucideIcons.navigation, color: Color(0xFF4ADE80), size: 14),
                            SizedBox(width: 6),
                            Text(
                              'Live GPS Simulated Path',
                              style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 2. Timeline and Details Panel
              Expanded(
                flex: 5,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A0A0A),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(30),
                      topRight: Radius.circular(30),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.5),
                        blurRadius: 20,
                        offset: const Offset(0, -5),
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Courier Details Section
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 22,
                              backgroundColor: Colors.white.withOpacity(0.05),
                              child: const Icon(LucideIcons.user, color: Color(0xFF4ADE80)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    partnerName,
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    status == 'delivered'
                                        ? 'Delivered'
                                        : status == 'picked_up'
                                            ? 'In Transit to Destination'
                                            : status == 'assigned'
                                                ? 'Heading to Farm'
                                                : 'Awaiting Assignment',
                                    style: const TextStyle(color: Colors.white38, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            if (status == 'assigned' || status == 'picked_up') ...[
                              IconButton(
                                icon: const Icon(LucideIcons.phone, color: Color(0xFF4ADE80)),
                                onPressed: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Calling delivery partner...')),
                                  );
                                },
                              ),
                            ]
                          ],
                        ),
                        const Divider(color: Colors.white10, height: 32),

                        // OTP Section
                        if (status == 'picked_up' && otp.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [const Color(0xFF1E3A8A).withOpacity(0.4), const Color(0xFF0F172A).withOpacity(0.4)],
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFF2563EB).withOpacity(0.2)),
                            ),
                            child: Row(
                              children: [
                                const Icon(LucideIcons.key_round, color: Color(0xFF60A5FA), size: 24),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Verification OTP',
                                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Share this OTP with courier at delivery',
                                        style: TextStyle(color: Colors.white54, fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1E293B),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: Colors.white12),
                                  ),
                                  child: Text(
                                    otp,
                                    style: const TextStyle(
                                      color: Color(0xFF4ADE80),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],

                        // Proof of Delivery
                        if (status == 'delivered' && proofUrl.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F172A),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.white10),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(LucideIcons.camera, color: Color(0xFF34D399), size: 16),
                                    SizedBox(width: 8),
                                    Text(
                                      'Delivery Verification Proof',
                                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.network(
                                    proofUrl,
                                    height: 150,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) => Container(
                                      height: 150,
                                      color: Colors.white10,
                                      alignment: Alignment.center,
                                      child: const Text('Failed to load image', style: TextStyle(color: Colors.white24)),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],

                        // Tracking Timeline Steps
                        const Text(
                          'Delivery Milestone Tracking',
                          style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 16),
                        _buildTimelineStep(
                          'Order Placed',
                          'Your order was registered and sent to the farmer.',
                          status == 'placed' || status == 'accepted' || status == 'assigned' || status == 'picked_up' || status == 'delivered',
                          status == 'placed',
                        ),
                        _buildTimelineStep(
                          'Accepted by Farmer',
                          'The crop is harvested, prepared and packed.',
                          status == 'accepted' || status == 'assigned' || status == 'picked_up' || status == 'delivered',
                          status == 'accepted',
                        ),
                        _buildTimelineStep(
                          'Delivery Assigned',
                          'Delivery agent is assigned and heading to farm.',
                          status == 'assigned' || status == 'picked_up' || status == 'delivered',
                          status == 'assigned',
                        ),
                        _buildTimelineStep(
                          'In Transit',
                          'Order picked up from the farm and heading your way.',
                          status == 'picked_up' || status == 'delivered',
                          status == 'picked_up',
                        ),
                        _buildTimelineStep(
                          'Delivered Successfully',
                          'Completed doorstep security hand-off & verification.',
                          status == 'delivered',
                          status == 'delivered',
                          isLast: true,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bg = Colors.white10;
    Color fg = Colors.white54;

    if (status == 'placed') {
      bg = const Color(0xFFEAB308).withOpacity(0.2);
      fg = const Color(0xFFFACC15);
    } else if (status == 'accepted') {
      bg = const Color(0xFF16A34A).withOpacity(0.2);
      fg = const Color(0xFF4ADE80);
    } else if (status == 'assigned') {
      bg = const Color(0xFF3B82F6).withOpacity(0.2);
      fg = const Color(0xFF60A5FA);
    } else if (status == 'picked_up') {
      bg = const Color(0xFF8B5CF6).withOpacity(0.2);
      fg = const Color(0xFFA78BFA);
    } else if (status == 'delivered') {
      bg = const Color(0xFF10B981).withOpacity(0.2);
      fg = const Color(0xFF34D399);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildTimelineStep(String title, String desc, bool isDone, bool isActive, {bool isLast = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isActive
                    ? const Color(0xFF4ADE80)
                    : isDone
                        ? const Color(0xFF16A34A)
                        : const Color(0xFF1E293B),
              ),
              child: Icon(
                Icons.check,
                size: 11,
                color: isDone ? Colors.white : Colors.transparent,
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 35,
                color: isDone ? const Color(0xFF16A34A) : const Color(0xFF1E293B),
              ),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: isActive
                      ? const Color(0xFF4ADE80)
                      : isDone
                          ? Colors.white
                          : Colors.white24,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: TextStyle(
                  color: isActive
                      ? Colors.white70
                      : isDone
                          ? Colors.white54
                          : Colors.white12,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ],
    );
  }
}

class MapPainter extends CustomPainter {
  final double progress;
  final double pulseValue;

  MapPainter({
    required this.progress,
    required this.pulseValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = const Color(0xFF080808);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // Draw grid lines
    final gridPaint = Paint()
      ..color = Colors.white.withOpacity(0.02)
      ..strokeWidth = 1;
    const gridSpacing = 30.0;
    for (double i = 0; i < size.width; i += gridSpacing) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), gridPaint);
    }
    for (double i = 0; i < size.height; i += gridSpacing) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), gridPaint);
    }

    // Set positions for Farm (Start) and Home (End)
    final farmOffset = Offset(size.width * 0.15, size.height * 0.7);
    final homeOffset = Offset(size.width * 0.85, size.height * 0.3);

    // Draw route path (S-curve path)
    final path = Path()
      ..moveTo(farmOffset.dx, farmOffset.coordsHeight(size.height))
      ..cubicTo(
        size.width * 0.4,
        size.height * 0.85,
        size.width * 0.6,
        size.height * 0.15,
        homeOffset.dx,
        homeOffset.coordsHeight(size.height),
      );

    // Draw path background
    final pathPaint = Paint()
      ..color = Colors.white12
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, pathPaint);

    // Draw dynamic route path (based on current progress)
    final routePaint = Paint()
      ..color = const Color(0xFF16A34A).withOpacity(0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final metrics = path.computeMetrics();
    for (final metric in metrics) {
      final extract = metric.extractPath(0.0, metric.length * progress);
      canvas.drawPath(extract, routePaint);
    }

    // Active Node Animation / Pulsing
    final currentLength = metrics.first.length * progress;
    final currentTangent = metrics.first.getTangentForOffset(currentLength);
    final courierOffset = currentTangent?.position ?? farmOffset;

    // Pulse Circle around current courier location
    final pulsePaint = Paint()
      ..color = const Color(0xFF4ADE80).withOpacity((1.0 - pulseValue).clamp(0.0, 1.0))
      ..style = PaintingStyle.fill;
    canvas.drawCircle(courierOffset, 12 + (15 * pulseValue), pulsePaint);

    // Draw courier vehicle pointer
    final courierPointerPaint = Paint()
      ..color = const Color(0xFF16A34A)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(courierOffset, 7, courierPointerPaint);
    final courierInnerPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(courierOffset, 3, courierInnerPaint);

    // Draw Farm Pin
    _drawNode(canvas, farmOffset, '👨‍🌾 Farm', Colors.orangeAccent, progress >= 0.0);

    // Draw Home Pin
    _drawNode(canvas, homeOffset, '🏡 Home', const Color(0xFF60A5FA), progress >= 1.0);
  }

  void _drawNode(Canvas canvas, Offset offset, String label, Color color, bool isActive) {
    final fillPaint = Paint()
      ..color = isActive ? color.withOpacity(0.2) : Colors.white10
      ..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..color = isActive ? color : Colors.white24
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawCircle(offset, 14, fillPaint);
    canvas.drawCircle(offset, 14, borderPaint);

    // Draw center dot
    final dotPaint = Paint()
      ..color = isActive ? color : Colors.white38
      ..style = PaintingStyle.fill;
    canvas.drawCircle(offset, 5, dotPaint);

    // Label Text Drawing
    final textPainter = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: isActive ? Colors.white : Colors.white38,
          fontSize: 9,
          fontWeight: FontWeight.bold,
          backgroundColor: Colors.black.withOpacity(0.6),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    
    textPainter.paint(
      canvas,
      Offset(offset.dx - textPainter.width / 2, offset.dy - 30),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

extension on Offset {
  double coordsHeight(double height) => dy; // standard coordinate
}
