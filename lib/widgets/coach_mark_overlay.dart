import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class CoachMarkStep {
  const CoachMarkStep({
    required this.targetKey,
    required this.title,
    required this.description,
    required this.stepNumber,
    required this.totalSteps,
  });

  final GlobalKey targetKey;
  final String title;
  final String description;
  final int stepNumber;
  final int totalSteps;
}

class CoachMarkOverlay extends StatefulWidget {
  const CoachMarkOverlay({
    super.key,
    required this.step,
    required this.onSkip,
  });

  final CoachMarkStep step;
  final VoidCallback onSkip;

  @override
  State<CoachMarkOverlay> createState() => _CoachMarkOverlayState();
}

class _CoachMarkOverlayState extends State<CoachMarkOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wiggleController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  Rect? _targetRect;

  @override
  void initState() {
    super.initState();
    _scheduleMeasure();
  }

  @override
  void didUpdateWidget(covariant CoachMarkOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.step.targetKey != widget.step.targetKey ||
        oldWidget.step.stepNumber != widget.step.stepNumber) {
      _targetRect = null;
      _scheduleMeasure();
    }
  }

  void _scheduleMeasure() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final ctx = widget.step.targetKey.currentContext;
      if (ctx == null) return;
      if (Scrollable.maybeOf(ctx) != null) {
        await Scrollable.ensureVisible(ctx, alignment: 0.5);
        if (!mounted || !ctx.mounted) return;
      }
      final box = ctx.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return;
      final offset = box.localToGlobal(Offset.zero);
      setState(() {
        _targetRect = offset & box.size;
      });
    });
  }

  @override
  void dispose() {
    _wiggleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final rawRect = _targetRect;

    if (rawRect == null) {
      return const SizedBox.shrink();
    }

    final baseHole = rawRect.inflate(8);
    // For bottom NavigationBar destinations, include the label below the icon.
    final isBottomNavTarget = baseHole.bottom > screen.height - 96;
    final hole = Rect.fromLTRB(
      baseHole.left,
      baseHole.top,
      baseHole.right,
      isBottomNavTarget ? baseHole.bottom + 24 : baseHole.bottom,
    ).intersect(Rect.fromLTWH(0, 0, screen.width, screen.height));
    final isTargetLower = hole.center.dy > screen.height * 0.52;

    return Stack(
      children: [
        // Dark translucent backdrop with spotlight cutout.
        IgnorePointer(
          child: CustomPaint(
            size: screen,
            painter: _SpotlightPainter(
              hole: hole,
              ringColor: scheme.primaryFixedDim,
            ),
          ),
        ),

        // 4 opaque tap-blockers around the cutout so only the highlighted
        // button receives taps.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: hole.top.clamp(0, screen.height),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {},
          ),
        ),
        Positioned(
          top: hole.bottom.clamp(0, screen.height),
          left: 0,
          right: 0,
          bottom: 0,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {},
          ),
        ),
        Positioned(
          top: hole.top,
          left: 0,
          width: hole.left.clamp(0, screen.width),
          height: hole.height,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {},
          ),
        ),
        Positioned(
          top: hole.top,
          left: hole.right.clamp(0, screen.width),
          right: 0,
          height: hole.height,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {},
          ),
        ),

        // Subtle Skip button at top-right.
        Positioned(
          top: MediaQuery.paddingOf(context).top + 8,
          right: 16,
          child: TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Colors.white.withValues(alpha: 0.85),
            ),
            onPressed: widget.onSkip,
            child: const Text('Skip tour'),
          ),
        ),

        // Animated wiggly arrow + tooltip card.
        Positioned(
          left: 20,
          right: 20,
          bottom: isTargetLower ? screen.height - hole.top + 10 : null,
          top: isTargetLower ? null : hole.bottom + 10,
          child: IgnorePointer(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isTargetLower)
                  _WigglyArrow(
                    controller: _wiggleController,
                    targetX: hole.center.dx - 20,
                    pointUp: true,
                    color: scheme.primaryFixed,
                  ),
                Card(
                  elevation: 8,
                  color: scheme.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                    side: BorderSide(
                      color: scheme.primary.withValues(alpha: 0.5),
                      width: 1.5,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${widget.step.stepNumber} of ${widget.step.totalSteps}',
                                style: textTheme.labelSmall?.copyWith(
                                  color: scheme.onPrimaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                widget.step.title,
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.step.description,
                          style: textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(
                              Icons.touch_app_rounded,
                              size: 16,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Tap the highlighted button to continue',
                                style: textTheme.labelMedium?.copyWith(
                                  color: scheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (isTargetLower)
                  _WigglyArrow(
                    controller: _wiggleController,
                    targetX: hole.center.dx - 20,
                    pointUp: false,
                    color: scheme.primaryFixed,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _WigglyArrow extends StatelessWidget {
  const _WigglyArrow({
    required this.controller,
    required this.targetX,
    required this.pointUp,
    required this.color,
  });

  final AnimationController controller;
  final double targetX;
  final bool pointUp;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width - 40;
    final clampedX = targetX.clamp(24.0, width - 24.0);

    return SizedBox(
      width: width,
      height: 54,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final t = controller.value * 2 * math.pi;
          final bounceY = math.sin(t) * 6.0;
          final wiggleX = math.sin(t * 2) * 3.0;
          final tilt = math.sin(t) * 0.10;

          return Stack(
            children: [
              Positioned(
                left: clampedX - 20 + wiggleX,
                top: 4 + bounceY,
                child: Transform.rotate(
                  angle: tilt,
                  child: Icon(
                    pointUp
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    size: 40,
                    color: color,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  const _SpotlightPainter({
    required this.hole,
    required this.ringColor,
  });

  final Rect hole;
  final Color ringColor;

  @override
  void paint(Canvas canvas, Size size) {
    final full = Path()..addRect(Offset.zero & size);
    final rrect = RRect.fromRectAndRadius(hole, const Radius.circular(20));
    final cutout = Path()..addRRect(rrect);
    final overlay = Path.combine(PathOperation.difference, full, cutout);

    canvas.drawPath(
      overlay,
      Paint()..color = const Color.fromRGBO(12, 8, 24, 0.78),
    );

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) {
    return oldDelegate.hole != hole || oldDelegate.ringColor != ringColor;
  }
}
