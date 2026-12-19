import 'package:flutter/material.dart';

import '../theme/ui.dart';

/// "Hermes Amber" widget kit — the Hermes dashboard skin applied to JomBola:
/// amber on near-black, Oswald display + Mona Sans body, amber hairline
/// borders, squared 4px controls, faint dot-grid backdrop.
/// Design reference: `~/share/jombola_ui_v6.html`.

// ---------------------------------------------------------------------------
// Background
// ---------------------------------------------------------------------------

/// Canvas with the Hermes sign-in backdrop: a faint amber dot grid + a soft
/// amber radial at the top. No card gradients, no glow on controls.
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
                center: Alignment(0, -1.0),
                radius: 1.0,
                colors: [Color(0x14FFAC02), Color(0x00FFAC02)],
                stops: [0.0, 0.55],
              ),
            ),
          ),
        ),
        const Positioned.fill(child: CustomPaint(painter: _DotGridPainter())),
        child,
      ],
    );
  }
}

class _DotGridPainter extends CustomPainter {
  const _DotGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x0EFFAC02); // ~5.5% amber
    const step = 14.0;
    for (double y = 7; y < size.height; y += step) {
      for (double x = 7; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.0, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// Text
// ---------------------------------------------------------------------------

/// 10.5px uppercase section label (warm muted by default).
class UiEyebrow extends StatelessWidget {
  final String text;
  final Color color;
  const UiEyebrow(this.text, {super.key, this.color = Ui.muted});

  @override
  Widget build(BuildContext context) {
    return Text(text.toUpperCase(), style: Ui.eyebrow(color: color));
  }
}

/// Oswald 600 uppercase headline. `size` is pre-rendered scale:
/// 24 → ~27px, 19 → ~21px, 15 → ~17px.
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
    final rendered = (size * 1.12).clamp(12.0, 42.0);
    return Text(
      text.toUpperCase(),
      textAlign: align,
      maxLines: maxLines ?? 2,
      overflow: TextOverflow.ellipsis,
      style: Ui.display(size: rendered, color: color),
    );
  }
}

/// Oswald tabular numerals (price, score, counter). `size` ×1.15.
class UiNumber extends StatelessWidget {
  final String text;
  final double size;
  final Color color;
  const UiNumber(this.text, {super.key, this.size = 20, this.color = Ui.ink});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Ui.number(size: (size * 1.15).clamp(12.0, 76.0), color: color),
    );
  }
}

// ---------------------------------------------------------------------------
// Buttons
// ---------------------------------------------------------------------------

enum UiButtonVariant { primary, ghost, dark }

/// Squared button (radius 4, 52px, Oswald uppercase label).
/// Primary = amber fill + dark ink (only one per screen region).
/// Ghost = amber hairline outline. Dark = raised surface fill.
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
    this.height = 52,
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
    final radius = BorderRadius.circular(Ui.rCtl);

    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (busy)
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        else
          Flexible(
            child: Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Ui.display(size: 17, color: fg, height: 1.0, letterSpacing: 0.08),
            ),
          ),
        if (arrow && !busy) ...[
          const SizedBox(width: 6),
          Icon(Icons.arrow_forward_rounded, size: 19, color: fg),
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
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(child: content),
            ),
          ),
        ),
      ),
    );
  }
}

/// Square (radius 4) hairline icon button — back, bell, map.
class UiIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final String? badge;
  const UiIconButton(this.icon,
      {super.key, this.onTap, this.size = 34, this.badge});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Ui.rCtl),
            side: const BorderSide(color: Ui.hairlineStrong),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(icon, size: size * 0.5, color: Ui.ink),
            ),
          ),
        ),
        if (badge != null)
          Positioned(
            top: -5,
            right: -5,
            child: Container(
              constraints: const BoxConstraints(minWidth: 16),
              height: 16,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: Ui.volt,
                borderRadius: BorderRadius.circular(2),
              ),
              alignment: Alignment.center,
              child: Text(badge!,
                  style: Ui.display(size: 12, color: Ui.onVolt, height: 1.0)),
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Chips & tags
// ---------------------------------------------------------------------------

/// 30px filter chip, radius 4, amber hairline border. Selected = amber text +
/// amber border + 12% amber tint (no saturated fill).
class UiChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final double height;
  const UiChip(this.label,
      {super.key, this.selected = false, this.onTap, this.height = 30});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Ui.voltDim : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Ui.rCtl),
        side: BorderSide(color: selected ? Ui.volt : Ui.hairlineStrong),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            style: Ui.body(
              size: 11.5,
              weight: selected ? FontWeight.w700 : FontWeight.w600,
              letterSpacing: 0.2,
              color: selected ? Ui.volt : Ui.muted,
            ),
          ),
        ),
      ),
    );
  }
}

enum UiTagTone { neutral, volt, blue, orange, live, red, squadOrange }

/// Compact status token: 22px, radius 4, hairline border, tight tracking.
/// Quiet by default — saturated fill only for ONE primary status: `live`
/// (solid amber). Secondary states use a dot or team swatch:
/// - volt (checked in / approved / paid / you're in): amber dot + white text
/// - orange (pending / unpaid): coral dot + white text
/// - red (full / suspended / failed): red dot + white text
/// - blue (squad blue / role): blue square swatch + muted text, no border
/// - squadOrange: coral square swatch + muted text, no border
/// - neutral: muted text, amber hairline border
class UiTag extends StatelessWidget {
  final String label;
  final UiTagTone tone;
  const UiTag(this.label, {super.key, this.tone = UiTagTone.neutral});

  @override
  Widget build(BuildContext context) {
    final bool isLive = tone == UiTagTone.live;
    final bool isSwatch = tone == UiTagTone.blue || tone == UiTagTone.squadOrange;

    Color textColor;
    Color borderColor = Ui.hairlineStrong;
    Color? dotColor;
    Color? swatchColor;

    switch (tone) {
      case UiTagTone.volt:
        dotColor = Ui.volt;
        textColor = Ui.ink;
        break;
      case UiTagTone.blue:
        swatchColor = Ui.squadBlue;
        textColor = Ui.muted;
        break;
      case UiTagTone.squadOrange:
        swatchColor = Ui.squadOrange;
        textColor = Ui.muted;
        break;
      case UiTagTone.orange:
        dotColor = Ui.heat;
        textColor = Ui.ink;
        break;
      case UiTagTone.live:
        dotColor = Ui.onVolt;
        textColor = Ui.onVolt;
        break;
      case UiTagTone.red:
        dotColor = Ui.red;
        textColor = Ui.ink;
        break;
      case UiTagTone.neutral:
        textColor = Ui.muted;
        borderColor = Ui.hairline;
        break;
    }

    final dotOrSwatch = <Widget>[
      if (isLive)
        const _LiveDot()
      else if (swatchColor != null)
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: swatchColor, borderRadius: BorderRadius.circular(1)),
        )
      else if (dotColor != null)
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
      if (isLive || isSwatch || dotColor != null) const SizedBox(width: 5),
    ];

    return Container(
      height: 22,
      padding: EdgeInsets.symmetric(horizontal: isSwatch ? 0 : 6),
      decoration: BoxDecoration(
        color: isLive ? Ui.volt : Colors.transparent,
        borderRadius: BorderRadius.circular(Ui.rTag),
        border: (isLive || isSwatch) ? null : Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ...dotOrSwatch,
          Text(
            label.toUpperCase(),
            style: Ui.body(
              size: 10.5,
              color: textColor,
              weight: isLive ? FontWeight.w700 : FontWeight.w600,
              letterSpacing: 0.35,
              height: 1.0,
            ),
          ),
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
      opacity: Tween(begin: 1.0, end: 0.3).animate(_c),
      child: Container(
        width: 6,
        height: 6,
        decoration: const BoxDecoration(color: Ui.onVolt, shape: BoxShape.circle),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Surfaces
// ---------------------------------------------------------------------------

/// Flat card: surface fill, amber hairline border, radius 8. [accentTop] adds
/// the 3px amber bar on top (the "Next up" match card). [watermark] is
/// deprecated & ignored.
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
    this.padding = const EdgeInsets.all(14),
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
        color: Ui.surface,
        borderRadius: radius,
        border: Border.all(color: Ui.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (accentTop) Container(height: 3, color: Ui.volt),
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

/// Flat inner panel (radius 6) — squad blocks, grouped rows.
class UiPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const UiPanel(
      {super.key, required this.child, this.padding = const EdgeInsets.all(12)});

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

/// 30px circle with Oswald initial. [ghost] = dashed "open slot +".
class UiAvatar extends StatelessWidget {
  final String initial;
  final Color? color;
  final double size;
  final bool ghost;
  const UiAvatar(this.initial,
      {super.key, this.color, this.size = 30, this.ghost = false});

  @override
  Widget build(BuildContext context) {
    if (ghost) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Ui.hairlineStrong, width: 1.2),
        ),
        alignment: Alignment.center,
        child: const Icon(Icons.add, size: 14, color: Ui.dim),
      );
    }
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color ?? Ui.surface2,
        border: Border.all(color: Ui.hairlineStrong, width: 1),
      ),
      child: Text(
        initial.toUpperCase(),
        style: Ui.display(size: size * 0.5, color: Ui.ink, height: 1.0),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Progress
// ---------------------------------------------------------------------------

/// 5px progress bar (radius 2) — white fill by default, [accent] uses amber.
/// Width tweens 200ms ease-out.
class UiProgress extends StatelessWidget {
  final double value; // 0..1
  final double height;
  final bool accent;
  const UiProgress(this.value, {super.key, this.height = 5, this.accent = false});

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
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

/// Oswald uppercase title with a 3px amber tick + optional warning caption.
class UiSectionHeader extends StatelessWidget {
  final String title;
  final String? trailing;
  final double size;
  const UiSectionHeader(this.title, {super.key, this.trailing, this.size = 15});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(width: 3, height: size * 1.15, color: Ui.volt),
        const SizedBox(width: 8),
        Expanded(child: UiTitle(title, size: size, maxLines: 1)),
        if (trailing != null)
          Text(trailing!.toUpperCase(), style: Ui.eyebrow(color: Ui.dim)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Text field
// ---------------------------------------------------------------------------

/// 48px flat input, radius 4, surface2 fill (Hermes sign-in field look).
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
          style: Ui.body(size: 14, color: Ui.ink),
          decoration: InputDecoration(
            hintText: hint,
            errorText: errorText,
            errorStyle: Ui.body(size: 12, color: Ui.red),
            prefixIcon: icon == null
                ? null
                : Padding(
                    padding: const EdgeInsets.only(left: 14, right: 8),
                    child: Icon(icon, size: 18, color: Ui.muted),
                  ),
            prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
            constraints: const BoxConstraints(minHeight: 48),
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

/// Flat bottom navigation: surface fill, amber hairline top rule, 62px.
/// Active item gets a 2px amber top bar + white icon/label (Oswald).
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
            width: 40,
            height: 40,
            margin: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: Ui.volt,
              borderRadius: BorderRadius.circular(Ui.rCtl),
            ),
            child: const Icon(Icons.add, color: Ui.onVolt, size: 24),
          ),
        ));
      }
      final active = i == currentIndex;
      children.add(
        Expanded(
          child: InkWell(
            onTap: items[i].onTap,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                if (active) Container(width: 26, height: 2, color: Ui.volt),
                Padding(
                  padding: const EdgeInsets.only(top: 9),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(items[i].icon, size: 20, color: active ? Ui.ink : Ui.muted),
                      const SizedBox(height: 3),
                      Text(items[i].label.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Ui.display(
                              size: 13, color: active ? Ui.ink : Ui.muted, height: 1.0)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      height: 62,
      decoration: const BoxDecoration(
        color: Ui.surface,
        border: Border(top: BorderSide(color: Ui.hairline)),
      ),
      child: Row(children: children),
    );
  }
}

// ---------------------------------------------------------------------------
// Feedback & state widgets
// ---------------------------------------------------------------------------

/// Flat skeleton block with a gentle opacity pulse (no shimmer gradient).
class UiSkeleton extends StatefulWidget {
  final double width;
  final double height;
  final double radius;
  const UiSkeleton({super.key, this.width = double.infinity, this.height = 12, this.radius = 2});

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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Ui.surface,
        borderRadius: BorderRadius.circular(Ui.rInner),
        border: Border.all(color: Ui.hairline),
      ),
      child: Row(
        children: [
          Container(width: 3, height: 34, color: Ui.red),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message, style: Ui.body(size: 13, weight: FontWeight.w600)),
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
              child: const Text('Retry'),
            ),
        ],
      ),
    );
  }
}

/// Empty state: Oswald title + one-line reason + optional single action.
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
        const SizedBox(height: 4),
        Text(message, style: Ui.body(size: 13, color: Ui.muted)),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 12),
          UiButton(actionLabel!, onTap: onAction, variant: UiButtonVariant.ghost, height: 42, expand: false),
        ],
      ],
    );
  }
}

/// Segmented control: surface2 track (radius 4), selected = amber block with
/// dark ink (radius 2).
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
        borderRadius: BorderRadius.circular(Ui.rCtl),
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
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: on ? Ui.inverse : Colors.transparent,
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Text(
                  labelOf(o).toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Ui.display(
                    size: 15,
                    color: on ? Ui.onInverse : Ui.muted,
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

/// Compact "open slot" tag in squad lists — radius 4, hairline.
class UiOpenSlot extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const UiOpenSlot({super.key, this.label = 'Open slot', this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Ui.rTag),
        border: Border.all(color: Ui.hairline),
      ),
      alignment: Alignment.center,
      child: Text(label.toUpperCase(),
          style: Ui.body(size: 10.5, color: Ui.dim, weight: FontWeight.w600, letterSpacing: 0.35)),
    );
  }
}

/// 30px amber square (radius 4) with an Oswald "J".
class UiLogoMark extends StatelessWidget {
  final double size;
  const UiLogoMark({super.key, this.size = 30});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Ui.volt,
        borderRadius: BorderRadius.circular(4),
      ),
      alignment: Alignment.center,
      child: Text('J', style: Ui.display(size: size * 0.68, color: Ui.onVolt, height: 1.0)),
    );
  }
}
