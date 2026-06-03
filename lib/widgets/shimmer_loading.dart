import 'package:flutter/material.dart';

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
      duration: const Duration(milliseconds: 1500),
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

Widget _b(Color base, double w, double h) {
  return Container(
    width: w,
    height: h,
    decoration: BoxDecoration(
      color: base,
      borderRadius: BorderRadius.circular(12),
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
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _b(base, 180, 24),
            const SizedBox(height: 16),
            _b(base, double.infinity, 80),
            const SizedBox(height: 24),
            _b(base, 150, 20),
            const SizedBox(height: 12),
            _b(base, double.infinity, 60),
            const SizedBox(height: 8),
            _b(base, double.infinity, 60),
            const SizedBox(height: 8),
            _b(base, double.infinity, 60),
            const SizedBox(height: 24),
            _b(base, 100, 20),
            const SizedBox(height: 12),
            _b(base, double.infinity, 40),
            const SizedBox(height: 8),
            _b(base, double.infinity, 40),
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
            _b(base, 80, 14),
            const SizedBox(height: 12),
            _b(base, double.infinity, 60),
            const SizedBox(height: 8),
            _b(base, double.infinity, 60),
            const SizedBox(height: 8),
            _b(base, double.infinity, 60),
            const SizedBox(height: 24),
            _b(base, 80, 14),
            const SizedBox(height: 12),
            Row(children: [
              _b(base, 40, 40),
              const SizedBox(width: 12),
              Expanded(child: _b(base, double.infinity, 40)),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              _b(base, 40, 40),
              const SizedBox(width: 12),
              Expanded(child: _b(base, double.infinity, 40)),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              _b(base, 40, 40),
              const SizedBox(width: 12),
              Expanded(child: _b(base, double.infinity, 40)),
            ]),
          ],
        ),
      ),
    );
  }
}
