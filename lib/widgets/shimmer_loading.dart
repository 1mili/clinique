import 'package:flutter/material.dart';
import '../config.dart';

class Shimmer extends StatefulWidget {
  final Widget child;

  const Shimmer({super.key, required this.child});

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppConfig.slowDuration * 3,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = isDark ? Colors.white10 : Colors.grey.shade300;
    final highlight = isDark ? Colors.white24 : Colors.grey.shade100;

    return AnimatedBuilder(
      animation: _controller,
      builder: (_, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (bounds) {
          return LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [base, highlight, base],
            stops: [
              _controller.value - 0.3,
              _controller.value,
              _controller.value + 0.3,
            ].map((s) => s.clamp(0.0, 1.0)).toList(),
          ).createShader(bounds);
        },
        child: child!,
      ),
      child: widget.child,
    );
  }
}

Widget _shimmerBox(Color base, double w, double h, [double radius = 12]) {
  return Container(
    width: w,
    height: h,
    decoration: BoxDecoration(
      color: base,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

class DashboardShimmer extends StatelessWidget {
  const DashboardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = isDark ? Colors.white10 : Colors.grey.shade300;

    return Shimmer(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _shimmerBox(base, double.infinity, 120, 24),
            const SizedBox(height: 20),
            _shimmerBox(base, 180, 20),
            const SizedBox(height: 12),
            _shimmerBox(base, double.infinity, 80, 14),
            const SizedBox(height: 24),
            _shimmerBox(base, 140, 18),
            const SizedBox(height: 14),
            _shimmerBox(base, double.infinity, 64, 14),
            const SizedBox(height: 10),
            _shimmerBox(base, double.infinity, 64, 14),
            const SizedBox(height: 10),
            _shimmerBox(base, double.infinity, 64, 14),
            const SizedBox(height: 28),
            _shimmerBox(base, 120, 18),
            const SizedBox(height: 14),
            _shimmerBox(base, double.infinity, 56, 14),
            const SizedBox(height: 10),
            _shimmerBox(base, double.infinity, 56, 14),
          ],
        ),
      ),
    );
  }
}

class ConversationsShimmer extends StatelessWidget {
  const ConversationsShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = isDark ? Colors.white10 : Colors.grey.shade300;

    return Shimmer(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _shimmerBox(base, 80, 14),
            const SizedBox(height: 14),
            _shimmerBox(base, double.infinity, 64, 14),
            const SizedBox(height: 10),
            _shimmerBox(base, double.infinity, 64, 14),
            const SizedBox(height: 10),
            _shimmerBox(base, double.infinity, 64, 14),
            const SizedBox(height: 28),
            _shimmerBox(base, 100, 14),
            const SizedBox(height: 14),
            ...List.generate(3, (_) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(children: [
                _shimmerBox(base, 48, 48, 24),
                const SizedBox(width: 14),
                Expanded(child: _shimmerBox(base, double.infinity, 48, 14)),
              ]),
            )),
          ],
        ),
      ),
    );
  }
}
