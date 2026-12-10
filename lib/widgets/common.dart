import 'package:material_ui/material_ui.dart';

import '../theme.dart';

class HopeCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? border;

  const HopeCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: hopeCardDecoration(color: color, border: border),
      child: child,
    );
  }
}

class HopeLogo extends StatelessWidget {
  final double size;
  const HopeLogo({super.key, this.size = 76});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E6FD9), Color(0xFF0E3A66)],
        ),
        border: Border.all(color: kBlue.withValues(alpha: 0.45), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: kBlueStrong.withValues(alpha: 0.25),
            blurRadius: 24,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Icon(Icons.favorite_rounded, color: kBlue, size: size * 0.46),
    );
  }
}

class PageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? trailing;

  const PageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w700, color: kText)),
                const SizedBox(height: 3),
                Text(subtitle, style: mutedStyle(size: 13)),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  final String label;
  final Color color;

  const StatusPill({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(label,
          style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
    );
  }
}

Color requestStatusColor(String status) {
  switch (status) {
    case 'done':
      return const Color(0xFF69D39A);
    case 'confirmed':
      return kBlue;
    case 'referred':
      return kGold;
    case 'cancelled':
      return kDanger;
    default:
      return const Color(0xFFE0B466);
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const EmptyState({
    super.key,
    this.icon = Icons.inbox_rounded,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      child: Column(
        children: [
          Icon(icon, color: kMuted2, size: 42),
          const SizedBox(height: 12),
          Text(title,
              style: const TextStyle(color: kText, fontWeight: FontWeight.w600, fontSize: 16)),
          const SizedBox(height: 6),
          Text(message, textAlign: TextAlign.center, style: mutedStyle(size: 13)),
        ],
      ),
    );
  }
}

class ErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const ErrorCard({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return HopeCard(
      border: kDanger.withValues(alpha: 0.4),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: kDanger),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: const TextStyle(color: kDanger, fontSize: 13))),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('إعادة')),
        ],
      ),
    );
  }
}

class LoadingBody extends StatelessWidget {
  const LoadingBody({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: CircularProgressIndicator(color: kBlue, strokeWidth: 2.4),
      ),
    );
  }
}
