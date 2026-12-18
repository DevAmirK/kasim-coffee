import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class CoffeeIntro extends StatefulWidget {
  const CoffeeIntro({super.key, required this.child});
  final Widget child;
  @override
  State<CoffeeIntro> createState() => _CoffeeIntroState();
}

class _CoffeeIntroState extends State<CoffeeIntro>
    with SingleTickerProviderStateMixin {
  static const cup = AssetImage('assets/splash/cup.png');
  static const crema = AssetImage('assets/splash/crema.png');
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3300),
  );
  bool started = false;
  bool done = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (started) return;
    started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      done = true;
      return;
    }
    play();
  }

  Future<void> play() async {
    bool failed = false;
    await Future.wait([
      for (final asset in [cup, crema])
        precacheImage(asset, context, onError: (error, stack) => failed = true),
    ]);
    if (!mounted || done) return;
    if (!failed) await controller.forward();
    if (mounted) setState(() => done = true);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (!done)
          GestureDetector(
            onTap: () {
              controller.stop(canceled: false);
              setState(() => done = true);
            },
            child: AnimatedBuilder(
              animation: controller,
              builder: (context, _) {
                final t = controller.value;
                if (t == 0) {
                  return ColoredBox(color: theme.scaffoldBackgroundColor);
                }
                final zoom = const Interval(
                  .38,
                  .78,
                  curve: Curves.easeInOutCubic,
                ).transform(t);
                final title = const Interval(
                  .71,
                  .89,
                  curve: Curves.easeOut,
                ).transform(t);
                final pour = const Interval(
                  .04,
                  .56,
                  curve: Curves.easeInOutSine,
                ).transform(t);
                return Opacity(
                  opacity: 1 - const Interval(.9, 1).transform(t),
                  child: ColoredBox(
                    color: theme.scaffoldBackgroundColor,
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final width = box.maxWidth;
                        final height = box.maxHeight;
                        final end = math.min(width * .79, height * .48);
                        final side =
                            math.max(width, height * .78) * (1 - zoom) * 2.05 +
                            end * zoom;
                        final center = height * (.44 - .046 * zoom);
                        return Stack(
                          children: [
                            Positioned(
                              left: (width - side) / 2,
                              top: center - side / 2,
                              width: side,
                              height: side,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black38,
                                      offset: Offset(0, end * .06),
                                      blurRadius: end * .09,
                                    ),
                                  ],
                                ),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    const Image(image: cup),
                                    if (pour < 1)
                                      Positioned(
                                        left: side * .174,
                                        top: side * .159,
                                        width: side * .624,
                                        height: side * .638,
                                        child: ClipOval(
                                          child: ShaderMask(
                                            blendMode: BlendMode.dstIn,
                                            shaderCallback: (bounds) =>
                                                RadialGradient(
                                                  center: const Alignment(
                                                    0,
                                                    .55,
                                                  ),
                                                  radius: .92,
                                                  colors: const [
                                                    Colors.transparent,
                                                    Colors.white,
                                                  ],
                                                  stops: [
                                                    (pour - .16).clamp(0, 1),
                                                    math.min(1.0, pour + .001),
                                                  ],
                                                ).createShader(bounds),
                                            child: const Image(
                                              image: crema,
                                              fit: BoxFit.fill,
                                            ),
                                          ),
                                        ),
                                      ),
                                    if (t < .6)
                                      CustomPaint(
                                        painter: _MilkStream(pour, t),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              left: width * .07,
                              right: width * .07,
                              top: height * .394 + end * .61 + 12 * (1 - title),
                              child: Opacity(
                                opacity: title,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'Kasim Coffee',
                                    style: TextStyle(
                                      decoration: TextDecoration.none,
                                      fontSize: end * .16,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -1.5,
                                      color: theme.brightness == Brightness.dark
                                          ? AppTheme.primary
                                          : AppTheme.graphite,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _MilkStream extends CustomPainter {
  const _MilkStream(this.pour, this.time);
  final double pour, time;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width);
    final opacity = math.min(
      (time / .06).clamp(0.0, 1.0),
      ((.6 - time) / .09).clamp(0.0, 1.0),
    );
    final x = .49 + .023 * math.sin(pour * 42);
    final y = .655 - .43 * math.min(1.0, pour * 1.15);
    canvas.translate(x, y);
    canvas.rotate(.62);
    final milk = const Color(0xFFFFF4DD).withValues(alpha: opacity);
    canvas.drawCircle(
      Offset.zero,
      .033,
      Paint()
        ..color = milk
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, .009),
    );
    final stream = Path()
      ..moveTo(-.014, 0)
      ..quadraticBezierTo(-.02, -.13, -.039, -.24)
      ..lineTo(.042, -.24)
      ..quadraticBezierTo(.01, -.15, .014, 0)
      ..close();
    canvas.drawPath(
      stream,
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFFDCB998).withValues(alpha: opacity),
            milk,
            Colors.white.withValues(alpha: opacity),
            milk,
          ],
        ).createShader(const Rect.fromLTWH(-.026, -.24, .052, .24)),
    );
    final jug = Path()
      ..moveTo(-.15, -.65)
      ..lineTo(-.09, -.3)
      ..quadraticBezierTo(-.066, -.2, -.025, -.19)
      ..quadraticBezierTo(0, -.23, .025, -.19)
      ..quadraticBezierTo(.066, -.2, .09, -.3)
      ..lineTo(.15, -.65)
      ..close();
    canvas.drawPath(
      jug,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.black87,
            Colors.white,
            Colors.grey,
            Colors.black54,
            Colors.white,
            Colors.grey,
          ].map((c) => c.withValues(alpha: opacity)).toList(),
        ).createShader(const Rect.fromLTWH(-.1, -.5, .2, .4)),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-.08, -.65)
        ..lineTo(-.05, -.29)
        ..quadraticBezierTo(0, -.1, .05, -.29)
        ..lineTo(.08, -.65)
        ..close(),
      Paint()..color = milk,
    );
  }

  @override
  bool shouldRepaint(_MilkStream old) => time != old.time;
}
