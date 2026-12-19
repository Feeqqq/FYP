import 'package:flutter/material.dart';

import '../theme/volt.dart';

/// Reusable "VOLT" widgets. Screens should build with these instead of
/// ad-hoc Containers/Buttons so the whole app stays on the design system.
/// Every widget pulls colours, radii and text styles from [Volt].

// ---------------------------------------------------------------------------
// Background
// ---------------------------------------------------------------------------

/// Canvas background with the subtle diagonal "pitch-line" texture and a soft
/// volt glow in the top-right corner. Wrap the body of every screen:
/// `Scaffold(backgroundColor: Volt.canvas, body: VoltBackground(child: ...))`.
class VoltBackground extends StatelessWidget {
  final Widget child;
  const VoltBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.85, -1.0),
                radius: 1.05,
                colors: [Color(0x1FD9FF3F), Color(0x00D9FF3F)],
                stops: [0.0, 0.6],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: CustomPaint(painter: _PitchLinesPainter()),
        ),
        child,
      ],
    );
  }
}

class _PitchLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x09D9FF3F) // ~3.5% volt
      ..strokeWidth = 1;
    final step = 26.0;
    final diag = size.height + size.width;
    for (double x = -size.height; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x + size.height * 0.46, size.height), paint);
    }
    // silence unused warning
    assert(diag > 0);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// Text
// ---------------------------------------------------------------------------

/// 10px wide-tracked uppercase eyebrow label. Default colour volt.
class VoltEyebrow extends StatelessWidget {
  final String text;
  final Color color;
  const VoltEyebrow(this.text, {super.key, this.color = Volt.volt});

  @override
  Widget build(BuildContext context) {
    return Text(text.toUpperCase(), style: Volt.eyebrow(color: color));
  }
}

/// Condensed italic display headline. Sizes: 56 (xl) · 38 (lg) · 27 (md) · 20 (sm).
class VoltTitle extends StatelessWidget {
  final String text;
  final double size;
  final Color color;
  final TextAlign? align;
  final int? maxLines;
  const VoltTitle(this.text,
      {super.key, this.size = 38, this.color = Volt.ink, this.align, this.maxLines});

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      textAlign: align,
      maxLines: maxLines ?? 2,
      overflow: TextOverflow.ellipsis,
      style: Volt.display(size: size, color: color),
    );
  }
}

/// Italic numeric display (price, score, counter).
class VoltNumber extends StatelessWidget {
  final String text;
  final double size;
  final Color color;
  const VoltNumber(this.text, {super.key, this.size = 34, this.color = Volt.ink});

  @override
  Widget build(BuildContext context) {
    return Text(text, style: Volt.number(size: size, color: color));
  }
}

// ---------------------------------------------------------------------------
// Buttons
// ---------------------------------------------------------------------------

enum VoltButtonVariant { primary, ghost, dark }

/// Full-width pill button. Primary = volt fill + dark ink. Ghost = hairline
/// outline. Dark = surface2 fill. Optional trailing `→` arrow and loading state.
class VoltButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final VoltButtonVariant variant;
  final double height;
  final bool arrow;
  final bool busy;
  final bool expand;
  const VoltButton(
    this.label, {
    super.key,
    required this.onTap,
    this.variant = VoltButtonVariant.primary,
    this.height = 56,
    this.arrow = false,
    this.busy = false,
    this.expand = true,
  });

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    final BorderSide side;
    switch (variant) {
      case VoltButtonVariant.primary:
        bg = Volt.volt;
        fg = Volt.onVolt;
        side = BorderSide.none;
        break;
      case VoltButtonVariant.ghost:
        bg = Colors.transparent;
        fg = Volt.ink;
        side = const BorderSide(color: Volt.hairlineStrong);
        break;
      case VoltButtonVariant.dark:
        bg = Volt.surface2;
        fg = Volt.ink;
        side = const BorderSide(color: Volt.hairline);
        break;
    }
    final bool enabled = onTap != null && !busy;
    final radius = BorderRadius.circular(Volt.rPill);

    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (busy)
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2.2, color: fg),
          )
        else
          Flexible(
            child: Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Volt.body(
                size: 13.5,
                color: fg,
                weight: FontWeight.w800,
                letterSpacing: 1.1,
              ),
            ),
          ),
        if (arrow && !busy) ...[
          const SizedBox(width: 10),
          Text('→',
              style: Volt.display(size: 20, color: fg, weight: FontWeight.w700, height: 1.0)),
        ],
      ],
    );

    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(borderRadius: radius, side: side),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: SizedBox(
            height: height,
            width: expand ? double.infinity : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Center(child: content),
            ),
          ),
        ),
      ),
    );
  }
}

/// Circular hairline icon button — back arrows, bells, map buttons.
class VoltIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final String? badge; // small volt counter bubble, e.g. "2"
  const VoltIconButton(this.icon,
      {super.key, this.onTap, this.size = 42, this.badge});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: Colors.transparent,
          shape: CircleBorder(side: const BorderSide(color: Volt.hairlineStrong)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(icon, size: size * 0.44, color: Volt.ink),
            ),
          ),
        ),
        if (badge != null)
          Positioned(
            top: -3,
            right: -3,
            child: Container(
              constraints: const BoxConstraints(minWidth: 18),
              height: 18,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: Volt.volt,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: Volt.canvas, width: 2),
              ),
              alignment: Alignment.center,
              child: Text(badge!,
                  style: Volt.body(
                      size: 10, color: Volt.onVolt, weight: FontWeight.w800, height: 1.0)),
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Chips & tags
// ---------------------------------------------------------------------------

/// 36px pill filter chip. Selected = volt border + volt text + dim fill.
class VoltChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final double height;
  const VoltChip(this.label,
      {super.key, this.selected = false, this.onTap, this.height = 36});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Volt.voltDim : const Color(0x06FFFFFF),
      shape: StadiumBorder(
          side: BorderSide(color: selected ? Volt.volt : Volt.hairlineStrong)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 15),
          alignment: Alignment.center,
          child: Text(
            label.toUpperCase(),
            maxLines: 1,
            style: Volt.body(
              size: 10.5,
              weight: FontWeight.w700,
              letterSpacing: 1.0,
              color: selected ? Volt.volt : Volt.muted,
            ),
          ),
        ),
      ),
    );
  }
}

enum VoltTagTone { neutral, volt, blue, orange, live, red }

/// 26px status pill: CHECKED IN (volt) · JOINED (neutral) · PENDING (orange) ·
/// LIVE (orange + dot) · APPROVED (volt) · UNPAID (orange).
class VoltTag extends StatelessWidget {
  final String label;
  final VoltTagTone tone;
  const VoltTag(this.label, {super.key, this.tone = VoltTagTone.neutral});

  @override
  Widget build(BuildContext context) {
    Color fg;
    Color bg;
    Color border;
    switch (tone) {
      case VoltTagTone.volt:
        fg = Volt.onVolt;
        bg = Volt.volt;
        border = Volt.volt;
        break;
      case VoltTagTone.blue:
        fg = Volt.squadBlueTint;
        bg = Volt.squadBlueDim;
        border = const Color(0x734B8BFF);
        break;
      case VoltTagTone.orange:
        fg = Volt.heatTint;
        bg = Volt.heatDim;
        border = const Color(0x73FF5A1F);
        break;
      case VoltTagTone.live:
        fg = Volt.heatTint;
        bg = Volt.heatDim;
        border = const Color(0x73FF5A1F);
        break;
      case VoltTagTone.red:
        fg = Volt.red;
        bg = const Color(0x1FFF4A4A);
        border = const Color(0x73FF4A4A);
        break;
      case VoltTagTone.neutral:
        fg = Volt.muted;
        bg = Colors.transparent;
        border = Volt.hairlineStrong;
        break;
    }

    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(Volt.rPill),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (tone == VoltTagTone.live) ...[
            Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                  color: Volt.heat, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Text(label.toUpperCase(),
              style: Volt.body(
                  size: 9.5, color: fg, weight: FontWeight.w800, letterSpacing: 1.1)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Surfaces
// ---------------------------------------------------------------------------

/// 28px-radius gradient card with hairline border. Optional [watermark] draws
/// a giant italic number/word bottom-right (e.g. "5V5" or "VS").
class VoltCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final String? watermark;
  final VoidCallback? onTap;
  final bool gradient;
  const VoltCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.watermark,
    this.onTap,
    this.gradient = true,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(Volt.rCard);
    final decorated = Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: Volt.hairline),
        gradient: gradient
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Volt.cardTop, Volt.cardBottom],
              )
            : null,
        color: gradient ? null : Volt.surface,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (watermark != null)
            Positioned(
              right: -8,
              bottom: -18,
              child: IgnorePointer(
                child: Text(
                  watermark!,
                  style: Volt.display(
                    size: 112,
                    color: const Color(0x12D9FF3F),
                    height: 1.0,
                  ),
                ),
              ),
            ),
          Padding(padding: padding, child: child),
        ],
      ),
    );

    if (onTap == null) return decorated;
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: decorated),
    );
  }
}

/// Flat inner panel (18px radius) — squad blocks, list rows containers.
class VoltPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const VoltPanel(
      {super.key, required this.child, this.padding = const EdgeInsets.all(14)});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Volt.surface,
        borderRadius: BorderRadius.circular(Volt.rInner),
        border: Border.all(color: Volt.hairline),
      ),
      padding: padding,
      child: child,
    );
  }
}

// ---------------------------------------------------------------------------
// Avatar
// ---------------------------------------------------------------------------

/// 34px circular initial avatar with a canvas-coloured ring. [ghost] renders
/// the dashed "open slot +" circle instead.
class VoltAvatar extends StatelessWidget {
  final String initial;
  final Color? color;
  final double size;
  final bool ghost;
  const VoltAvatar(this.initial,
      {super.key, this.color, this.size = 34, this.ghost = false});

  @override
  Widget build(BuildContext context) {
    if (ghost) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Volt.hairlineStrong, width: 1.5),
        ),
        alignment: Alignment.center,
        child: const Icon(Icons.add, size: 16, color: Volt.muted),
      );
    }
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color ?? Volt.volt,
        border: Border.all(color: Volt.canvas, width: 2),
      ),
      child: Text(
        initial.toUpperCase(),
        style: Volt.display(
            size: size * 0.44, color: Volt.onVolt, height: 1.0, weight: FontWeight.w800),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Progress
// ---------------------------------------------------------------------------

/// 6px rounded progress bar with volt gradient fill.
class VoltProgress extends StatelessWidget {
  final double value; // 0..1
  final double height;
  const VoltProgress(this.value, {super.key, this.height = 6});

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Container(color: const Color(0x14FFFFFF)),
            FractionallySizedBox(
              widthFactor: v,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [Volt.volt, Color(0xFF9BFF3F)]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Section header
// ---------------------------------------------------------------------------

/// Italic display section title with optional right-aligned caption.
/// e.g. `SQUAD LIST` … `2 / 14 IN`.
class VoltSectionHeader extends StatelessWidget {
  final String title;
  final String? trailing;
  final double size;
  const VoltSectionHeader(this.title, {super.key, this.trailing, this.size = 16});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        VoltTitle(title, size: size),
        if (trailing != null)
          Text(trailing!.toUpperCase(),
              style: Volt.body(
                  size: 9.5,
                  color: Volt.muted,
                  weight: FontWeight.w800,
                  letterSpacing: 1.6)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Text field
// ---------------------------------------------------------------------------

/// Dark pill-ish input (56px, 18px radius) with icon + placeholder.
class VoltField extends StatelessWidget {
  final TextEditingController? controller;
  final String hint;
  final IconData? icon;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final int? maxLines;
  final bool enabled;
  final void Function(String)? onChanged;
  const VoltField({
    super.key,
    this.controller,
    required this.hint,
    this.icon,
    this.obscure = false,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.maxLines = 1,
    this.enabled = true,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      maxLines: maxLines,
      enabled: enabled,
      onChanged: onChanged,
      cursorColor: Volt.volt,
      style: Volt.body(size: 13, color: Volt.ink, weight: FontWeight.w600),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: icon == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(left: 16, right: 10),
                child: Icon(icon, size: 18, color: Volt.muted),
              ),
        prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        constraints: const BoxConstraints(minHeight: 56),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bottom dock
// ---------------------------------------------------------------------------

class VoltDockItem {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const VoltDockItem(this.icon, this.label, {this.onTap});
}

/// Floating pill dock (66px, bottom of screen). 4 items + optional raised
/// centre volt `+` FAB.
class VoltDock extends StatelessWidget {
  final List<VoltDockItem> items;
  final int currentIndex;
  final VoidCallback? onFabTap;
  const VoltDock({super.key, required this.items, this.currentIndex = 0, this.onFabTap});

  @override
  Widget build(BuildContext context) {
    final List<Widget> children = [];
    for (int i = 0; i < items.length; i++) {
      if (onFabTap != null && items.length == 4 && i == 2) {
        children.add(GestureDetector(
          onTap: onFabTap,
          child: Transform.translate(
            offset: const Offset(0, -10),
            child: Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(
                color: Volt.volt,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Color(0x59D9FF3F), blurRadius: 22, offset: Offset(0, 8))],
              ),
              child: const Icon(Icons.add, color: Volt.onVolt, size: 26),
            ),
          ),
        ));
      }
      final active = i == currentIndex;
      children.add(
        Expanded(
          child: InkWell(
            onTap: items[i].onTap,
            borderRadius: BorderRadius.circular(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(items[i].icon, size: 20, color: active ? Volt.volt : Volt.muted),
                const SizedBox(height: 4),
                Text(items[i].label.toUpperCase(),
                    style: Volt.body(
                        size: 8.5,
                        color: active ? Volt.volt : Volt.muted,
                        weight: FontWeight.w800,
                        letterSpacing: 1.1)),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      height: 66,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xEB0E1014),
        borderRadius: BorderRadius.circular(Volt.rPill),
        border: Border.all(color: Volt.hairline),
      ),
      child: Row(children: children),
    );
  }
}

// ---------------------------------------------------------------------------
// Small helpers
// ---------------------------------------------------------------------------

/// Space helper.
class VoltGap extends StatelessWidget {
  final double h;
  final double w;
  const VoltGap({super.key, this.h = 0, this.w = 0});

  @override
  Widget build(BuildContext context) => SizedBox(height: h, width: w);
}

/// Dashed "open slot" pill / container used in squad lists.
class VoltOpenSlot extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const VoltOpenSlot({super.key, this.label = 'Open slot', this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Volt.rPill),
        border: Border.all(color: Volt.hairlineStrong),
      ),
      alignment: Alignment.center,
      child: Text(label.toUpperCase(),
          style: Volt.body(
              size: 9.5, color: Volt.muted, weight: FontWeight.w800, letterSpacing: 1.4)),
    );
  }
}

/// Round volt logo mark used on entry screens.
class VoltLogoMark extends StatelessWidget {
  final double size;
  const VoltLogoMark({super.key, this.size = 42});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Volt.volt,
        borderRadius: BorderRadius.circular(size * 0.33),
      ),
      alignment: Alignment.center,
      child: Icon(Icons.bolt, color: Volt.onVolt, size: size * 0.6),
    );
  }
}
