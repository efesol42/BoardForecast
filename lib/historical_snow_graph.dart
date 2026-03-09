import 'package:flutter/material.dart';

class HistoricalSnowGraph extends StatelessWidget {
  final List<double>? historicalSnow;
  final double? currentRealDepth;

  const HistoricalSnowGraph({
    super.key,
    required this.historicalSnow,
    this.currentRealDepth,
  });

  @override
  Widget build(BuildContext context) {
    if (historicalSnow == null || historicalSnow!.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    
    // Calculate the difference between the open-meteo proxy depth and the exact MGM depth.
    // We linearly interpolate the proxy array up to match the truth on the ground today.
    final List<double> scaledHistory = List<double>.from(historicalSnow!);
    
    if (currentRealDepth != null && scaledHistory.isNotEmpty) {
      final double lastArchivePoint = scaledHistory.last;
      
      // We only apply positive scaling if the true physical depth is higher
      if (currentRealDepth! > lastArchivePoint && lastArchivePoint > 0) {
        final double scaleRatio = currentRealDepth! / lastArchivePoint;
        for (int i = 0; i < scaledHistory.length; i++) {
            scaledHistory[i] = scaledHistory[i] * scaleRatio;
        }
      }
    }

    final double maxDepth = scaledHistory.reduce((a, b) => a > b ? a : b);

    // If snow depth increased by 20cm or more within the 7-day period, flag it!
    final bool isPowderDay = (scaledHistory.last - scaledHistory.first) >= 20.0;

    return Container(
      margin: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'SNOW DEPTH HISTORY (7 DAYS)',
                style: TextStyle(
                  fontFamily: 'monospace',
                  letterSpacing: 2,
                  color: Color(0xBFFFFFFF),
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
              if (isPowderDay)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondary.withAlpha(40),
                    border: Border.all(color: theme.colorScheme.secondary),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'POWDER DAY!',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 150, // Height of the chart area
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(scaledHistory.length, (index) {
                final depth = scaledHistory[index];
                // Normalize bar height based on relative depth scaling 
                // between 20% to 100% of available height
                final double normalizedHeight = maxDepth > 0 
                  ? ((depth / maxDepth) * 100).clamp(20.0, 100.0) 
                  : 5.0;

                final DateTime date = DateTime.now().subtract(Duration(days: scaledHistory.length - 1 - index));
                final String dateStr = '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';

                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      '${depth.toStringAsFixed(0)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontFamily: 'monospace',
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 1200),
                      curve: Curves.easeOutQuart,
                      width: 32,
                      height: normalizedHeight,
                      decoration: BoxDecoration(
                        color: index == scaledHistory.length - 1
                            ? theme.colorScheme.secondary
                            : theme.colorScheme.secondary.withAlpha(100),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(4),
                          topRight: Radius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      dateStr,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        color: Color(0x99FFFFFF),
                        fontSize: 9,
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
