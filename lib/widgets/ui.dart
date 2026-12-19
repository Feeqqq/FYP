import 'package:flutter/material.dart';

import '../theme/ui.dart';

/// "Volt" widget kit — the look from the approved concept board
/// (`~/share/jombola_ui_v2.html`): dark gunmetal canvas with a faint volt
/// glow + diagonal pitch-lines, 28px gradient cards, pill buttons, condensed
/// italic display type, volt eyebrow labels, giant italic card watermarks.
///
/// Direction refinements kept from the later passes: no shadow/glow on
/// controls, no glass blur, real edge-state widgets (skeleton / error / empty).

// ---------------------------------------------------------------------------
// Background
// ---------------------------------------------------------------------------

/// Canvas with the Volt backdrop: soft volt radial top-right + diagonal
/// pitch-line texture at low opacity.
class UiBackground extends StatelessWidget {
  final Widget child;
  const UiBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.85, -1.0),
                radius: 1.05,
                colors: [Color(0x1AD9FF3F), Color(0x00D9FF3F)],
                stops: [0.0, 0.6],
              ),
            ),
          ),
        ),
        const Positioned.fill(child: CustomPaint(painter: _PitchLinesPainter())),
        child,
      ],
    );
  }
}

class _PitchLinesPainter extends CustomPainter {
  const _PitchLinesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x09D9FF3F)
      ..strokeWidth = 1;
    const step = 26.0;
    for (double x = -size.height; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x + size.height * 0.46, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// Text
// ---------------------------------------------------------------------------

/// 10px wide-tracked uppercase eyebrow — volt by default.
class UiEyebrow extends StatelessWidget {
  final String text;
  final Color color;
  const UiEyebrow(this.text, {super.key, this.color = Ui.volt});

  @override
  Widget build(BuildContext context) {
    return Text(text.toUpperCase(), style: Ui.eyebrow(color: color));
  }
}

/// Barlow Condensed Italic 800 uppercase headline.
/// `size` is the pre-Volt scale: 24 → ~37px, 19 → ~29px, 15 → ~23px.
class UiTitle extends StatelessWidget {
  final String text;
  final double size;
  final Color color;
  final TextAlign? align;
  final int? maxLines;
  const UiTitle(this.text,
      {super.key, this.size = 24, this.color = Ui.ink, this.align, this.maxLines});

  @override
  Widget build(BuildContext context) {
    final rendered = (size * 1.56).clamp(14.0, 60.0);
    return Text(
      text.toUpperCase(),
      textAlign: align,
      maxLines: maxLines ?? 2,
      overflow: TextOverflow.ellipsis,
      style: Ui.display(size: rendered, color: color),
    );
  }
}

/// Condensed italic tabular numerals (price, score, counter). `size` ×1.45.
class UiNumber extends StatelessWidget {
  final String text;
  final double size;
  final Color color;
  const UiNumber(this.text, {super.key, this.size = 20, this.color = Ui.ink});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Ui.number(size: (size * 1.45).clamp(14.0, 84.0), color: color),
    );
  }
}

// ---------------------------------------------------------------------------
// Buttons
// ---------------------------------------------------------------------------

enum UiButtonVariant { primary, ghost, dark }

/// Pill button (56px, radius 999, condensed italic label).
/// Primary = volt fill + dark ink. Ghost = hairline outline. Dark = surface fill.
class UiButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final UiButtonVariant variant;
  final double height;
  final bool arrow;
  final bool busy;
  final bool expand;
  const UiButton(
    this.label, {
    super.key,
    required this.onTap,
    this.variant = UiButtonVariant.primary,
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
      case UiButtonVariant.primary:
        bg = Ui.volt;
        fg = Ui.onVolt;
        side = BorderSide.none;
        break;
      case UiButtonVariant.ghost:
        bg = Colors.transparent;
        fg = Ui.ink;
        side = const BorderSide(color: Ui.hairlineStrong);
        break;
      case UiButtonVariant.dark:
        bg = Ui.surface2;
        fg = Ui.ink;
        side = const BorderSide(color: Ui.hairline);
        break;
    }
    final bool enabled = onTap != null && !busy;
    final radius = BorderRadius.circular(Ui.rPill);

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
              style: Ui.display(size: 19, color: fg, height: 1.0, letterSpacing: 0.06),
            ),
          ),
        if (arrow && !busy) ...[
          const SizedBox(width: 8),
          Icon(Icons.arrow_forward_rounded, size: 20, color: fg),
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

/// Circular hairline icon button — back, bell, map.
class UiIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final String? badge;
  const UiIconButton(this.icon,
      {super.key, this.onTap, this.size = 42, this.badge});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: Colors.transparent,
          shape: CircleBorder(side: const BorderSide(color: Ui.hairlineStrong)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(icon, size: size * 0.44, color: Ui.ink),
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
                color: Ui.volt,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: Ui.canvas, width: 2),
              ),
              alignment: Alignment.center,
              child: Text(badge!,
                  style: Ui.body(size: 10, color: Ui.onVolt, weight: FontWeight.w800, height: 1.0)),
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Chips & tags
// ---------------------------------------------------------------------------

/// 36px pill filter chip. Selected = volt border/text + 14% volt tint.
class UiChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final double height;
  const UiChip(this.label,
      {super.key, this.selected = false, this.onTap, this.height = 36});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Ui.voltDim : const Color(0x06FFFFFF),
      shape: StadiumBorder(
          side: BorderSide(color: selected ? Ui.volt : Ui.hairlineStrong)),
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
            style: Ui.body(
              size: 10.5,
              weight: FontWeight.w700,
              letterSpacing: 1.0,
              color: selected ? Ui.volt : Ui.muted,
            ),
          ),
        ),
      ),
    );
  }
}

enum UiTagTone { neutral, volt, blue, orange, live, red, squadOrange }

/// Volt pill tag (26px, Inter 10.5 w800 wide tracking):
/// - volt  = solid volt fill, dark ink (primary positive: checked in / approved)
/// - live  = heat tint + heat border + heat text + pulsing dot
/// - orange / squadOrange = heat tint pill
/// - blue  = squad blue tint pill
/// - red   = red tint pill
/// - neutral = hairline outline, muted text
class UiTag extends StatelessWidget {
  final String label;
  final UiTagTone tone;
  const UiTag(this.label, {super.key, this.tone = UiTagTone.neutral});

  @override
  Widget build(BuildContext context) {
    Color fg;
    Color bg;
    Color? border;
    switch (tone) {
      case UiTagTone.volt:
        fg = Ui.onVolt;
        bg = Ui.volt;
        border = Ui.volt;
        break;
      case UiTagTone.blue:
        fg = Ui.squadBlueTint;
        bg = Ui.squadBlueDim;
        border = const Color(0x734B8BFF);
        break;
      case UiTagTone.orange:
      case UiTagTone.squadOrange:
        fg = Ui.heatTint;
        bg = Ui.heatDim;
        border = const Color(0x73FF5A1F);
        break;
      case UiTagTone.live:
        fg = Ui.heatTint;
        bg = Ui.heatDim;
        border = const Color(0x73FF5A1F);
        break;
      case UiTagTone.red:
        fg = Ui.red;
        bg = Ui.redDim;
        border = const Color(0x73FF4A4A);
        break;
      case UiTagTone.neutral:
        fg = Ui.muted;
        bg = Colors.transparent;
        border = Ui.hairlineStrong;
        break;
    }

    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(Ui.rPill),
        border: border == null ? null : Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (tone == UiTagTone.live) ...[
            const _LiveDot(),
            const SizedBox(width: 6),
          ],
          Text(label.toUpperCase(),
              style: Ui.body(
                  size: 10.5, color: fg, weight: FontWeight.w800, letterSpacing: 0.9)),
        ],
      ),
    );
  }
}

class _LiveDot extends StatefulWidget {
  const _LiveDot();
  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 1.0, end: 0.35).animate(_c),
      child: Container(
        width: 7,
        height: 7,
        decoration: const BoxDecoration(color: Ui.heat, shape: BoxShape.circle),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Surfaces
// ---------------------------------------------------------------------------

/// 28px-radius card with the subtle top-to-bottom gunmetal gradient, 1px
/// hairline, optional volt top bar ([accentTop]) and giant italic [watermark]
/// (e.g. "5V5") bottom-right.
class UiCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final String? watermark;
  final VoidCallback? onTap;
  final bool gradient;
  final bool accentTop;
  const UiCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.watermark,
    this.onTap,
    this.gradient = true,
    this.accentTop = false,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(Ui.rCard);
    final decorated = Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: Ui.hairline),
        gradient: gradient
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Ui.cardTop, Ui.cardBottom],
              )
            : null,
        color: gradient ? null : Ui.surface,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (accentTop) Container(height: 3, color: Ui.volt),
          Padding(
            padding: padding,
            child: Stack(
              children: [
                if (watermark != null)
                  Positioned(
                    right: -8,
                    bottom: -18,
                    child: IgnorePointer(
                      child: Text(
                        watermark!,
                        style: Ui.display(size: 112, color: const Color(0x12D9FF3F), height: 1.0),
                      ),
                    ),
                  ),
                child,
              ],
            ),
          ),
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

/// Flat inner panel (18px radius) — squad blocks, grouped rows.
class UiPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const UiPanel(
      {super.key, required this.child, this.padding = const EdgeInsets.all(14)});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Ui.surface,
        borderRadius: BorderRadius.circular(Ui.rInner),
        border: Border.all(color: Ui.hairline),
      ),
      padding: padding,
      child: child,
    );
  }
}

// ---------------------------------------------------------------------------
// Avatar
// ---------------------------------------------------------------------------

/// 34px coloured circle with condensed italic initial. [ghost] = dashed +.
class UiAvatar extends StatelessWidget {
  final String initial;
  final Color? color;
  final double size;
  final bool ghost;
  const UiAvatar(this.initial,
      {super.key, this.color, this.size = 34, this.ghost = false});

  @override
  Widget build(BuildContext context) {
    if (ghost) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Ui.hairlineStrong, width: 1.5),
        ),
        alignment: Alignment.center,
        child: const Icon(Icons.add, size: 16, color: Ui.muted),
      );
    }
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color ?? Ui.volt,
        border: Border.all(color: Ui.canvas, width: 2),
      ),
      child: Text(
        initial.toUpperCase(),
        style: Ui.display(size: size * 0.44, color: Ui.onVolt, height: 1.0),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Progress
// ---------------------------------------------------------------------------

/// 6px rounded progress bar — volt fill when [accent], ink otherwise.
class UiProgress extends StatelessWidget {
  final double value; // 0..1
  final double height;
  final bool accent;
  const UiProgress(this.value, {super.key, this.height = 6, this.accent = false});

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(Ui.rPill),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            const ColoredBox(color: Ui.track, child: SizedBox.expand()),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: v),
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              builder: (_, val, __) => FractionallySizedBox(
                widthFactor: val,
                child: ColoredBox(color: accent ? Ui.volt : Ui.ink),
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

/// Italic display title + optional right-aligned caption.
class UiSectionHeader extends StatelessWidget {
  final String title;
  final String? trailing;
  final double size;
  const UiSectionHeader(this.title, {super.key, this.trailing, this.size = 15});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(child: UiTitle(title, size: size, maxLines: 1)),
        if (trailing != null)
          Text(trailing!.toUpperCase(),
              style: Ui.body(size: 9.5, color: Ui.muted, weight: FontWeight.w800, letterSpacing: 1.6)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Text field
// ---------------------------------------------------------------------------

/// Dark rounded input (18px radius) with volt cursor.
class UiField extends StatelessWidget {
  final TextEditingController? controller;
  final String hint;
  final IconData? icon;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final int? maxLines;
  final bool enabled;
  final void Function(String)? onChanged;
  final String? errorText;
  const UiField({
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
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          maxLines: maxLines,
          enabled: enabled,
          onChanged: onChanged,
          cursorColor: Ui.volt,
          style: Ui.body(size: 13, color: Ui.ink, weight: FontWeight.w600),
          decoration: InputDecoration(
            hintText: hint,
            errorText: errorText,
            errorStyle: Ui.body(size: 12, color: Ui.red),
            prefixIcon: icon == null
                ? null
                : Padding(
                    padding: const EdgeInsets.only(left: 18, right: 10),
                    child: Icon(icon, size: 18, color: Ui.muted),
                  ),
            prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
            constraints: const BoxConstraints(minHeight: 56),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Bottom dock
// ---------------------------------------------------------------------------

class UiDockItem {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const UiDockItem(this.icon, this.label, {this.onTap});
}

/// Floating pill dock (66px, radius 999) with optional raised volt `+` FAB
/// (4-item layout). Active = volt icon + label.
class UiDock extends StatelessWidget {
  final List<UiDockItem> items;
  final int currentIndex;
  final VoidCallback? onFabTap;
  const UiDock({super.key, required this.items, this.currentIndex = 0, this.onFabTap});

  @override
  Widget build(BuildContext context) {
    final List<Widget> children = [];
    for (int i = 0; i < items.length; i++) {
      if (onFabTap != null && items.length == 4 && i == 2) {
        children.add(GestureDetector(
          onTap: onFabTap,
          child: Container(
            width: 46,
            height: 46,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            decoration: const BoxDecoration(color: Ui.volt, shape: BoxShape.circle),
            child: const Icon(Icons.add, color: Ui.onVolt, size: 26),
          ),
        ));
      }
      final active = i == currentIndex;
      children.add(
        Expanded(
          child: InkWell(
            onTap: items[i].onTap,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(items[i].icon, size: 20, color: active ? Ui.volt : Ui.muted),
                const SizedBox(height: 4),
                Text(items[i].label.toUpperCase(),
                    style: Ui.body(
                        size: 8.5,
                        color: active ? Ui.volt : Ui.muted,
                        weight: FontWeight.w800,
                        letterSpacing: 1.0)),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      height: 66,
      margin: const EdgeInsets.only(bottom: 14, left: 6, right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xEB0E1014),
        borderRadius: BorderRadius.circular(Ui.rPill),
        border: Border.all(color: Ui.hairline),
      ),
      child: Row(children: children),
    );
  }
}

// ---------------------------------------------------------------------------
// Feedback & state widgets
// ---------------------------------------------------------------------------

/// Flat skeleton block with a gentle opacity pulse.
class UiSkeleton extends StatefulWidget {
  final double width;
  final double height;
  final double radius;
  const UiSkeleton({super.key, this.width = double.infinity, this.height = 12, this.radius = 10});

  @override
  State<UiSkeleton> createState() => _UiSkeletonState();
}

class _UiSkeletonState extends State<UiSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 1.0, end: 0.5).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: Ui.surface2,
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

/// Inline error banner: message + detail + Retry.
class UiErrorBanner extends StatelessWidget {
  final String message;
  final String? detail;
  final VoidCallback? onRetry;
  const UiErrorBanner({super.key, required this.message, this.detail, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Ui.surface,
        borderRadius: BorderRadius.circular(Ui.rInner),
        border: Border.all(color: Ui.hairline),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message, style: Ui.body(size: 13, weight: FontWeight.w700)),
                if (detail != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(detail!, style: Ui.body(size: 12, color: Ui.muted)),
                  ),
              ],
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('RETRY'),
            ),
        ],
      ),
    );
  }
}

/// Empty state: italic title + reason + optional single action.
class UiEmptyState extends StatelessWidget {
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  const UiEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        UiTitle(title, size: 15),
        const SizedBox(height: 6),
        Text(message, style: Ui.body(size: 13, color: Ui.muted)),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 14),
          UiButton(actionLabel!, onTap: onAction, variant: UiButtonVariant.ghost, height: 44, expand: false),
        ],
      ],
    );
  }
}

/// Pill segmented control: surface2 track, selected = volt pill with dark ink.
class UiSegmented<T> extends StatelessWidget {
  final List<T> options;
  final T value;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;
  const UiSegmented({
    super.key,
    required this.options,
    required this.value,
    required this.labelOf,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Ui.surface2,
        borderRadius: BorderRadius.circular(Ui.rPill),
        border: Border.all(color: Ui.hairline),
      ),
      child: Row(
        children: options.map((o) {
          final on = o == value;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(o),
              behavior: HitTestBehavior.opaque,
              child: Container(
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: on ? Ui.volt : Colors.transparent,
                  borderRadius: BorderRadius.circular(Ui.rPill),
                ),
                child: Text(
                  labelOf(o).toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Ui.display(
                    size: 16,
                    color: on ? Ui.onVolt : Ui.muted,
                    height: 1.0,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Small helpers
// ---------------------------------------------------------------------------

class UiGap extends StatelessWidget {
  final double h;
  final double w;
  const UiGap({super.key, this.h = 0, this.w = 0});

  @override
  Widget build(BuildContext context) => SizedBox(height: h, width: w);
}

/// Compact "open slot" pill in squad lists.
class UiOpenSlot extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const UiOpenSlot({super.key, this.label = 'Open slot', this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Ui.rPill),
        border: Border.all(color: Ui.hairlineStrong),
      ),
      alignment: Alignment.center,
      child: Text(label.toUpperCase(),
          style: Ui.body(size: 9.5, color: Ui.muted, weight: FontWeight.w800, letterSpacing: 1.2)),
    );
  }
}

/// Volt logo mark: rounded square with a condensed italic "J".
class UiLogoMark extends StatelessWidget {
  final double size;
  const UiLogoMark({super.key, this.size = 42});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Ui.volt,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      alignment: Alignment.center,
      child: Text('J', style: Ui.display(size: size * 0.68, color: Ui.onVolt, height: 1.0)),
    );
  }
}
