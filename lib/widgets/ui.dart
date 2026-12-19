import 'package:flutter/material.dart';

import '../theme/ui.dart';

/// "Matchday" widget kit. Flat surfaces, hairline borders, one signal accent.
/// Screens build from these — never hardcode colours, sizes or radii.
/// Design reference: `~/share/jombola_ui_v3.html`.

// ---------------------------------------------------------------------------
// Background
// ---------------------------------------------------------------------------

/// Flat canvas. No gradient, no glow, no texture.
class UiBackground extends StatelessWidget {
  final Widget child;
  const UiBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(color: Ui.canvas, child: child);
  }
}

// ---------------------------------------------------------------------------
// Text
// ---------------------------------------------------------------------------

/// 11px section label (muted). Sentence case as passed.
class UiEyebrow extends StatelessWidget {
  final String text;
  final Color color;
  const UiEyebrow(this.text, {super.key, this.color = Ui.muted});

  @override
  Widget build(BuildContext context) {
    return Text(text, style: Ui.eyebrow(color: color));
  }
}

/// Inter Tight 700 headline. Recommended scale: 26 (page) · 19 (card) · 15 (row).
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
    return Text(
      text,
      textAlign: align,
      maxLines: maxLines ?? 2,
      overflow: TextOverflow.ellipsis,
      style: Ui.display(size: size, color: color),
    );
  }
}

/// Tabular numeral display (price, score, counter).
class UiNumber extends StatelessWidget {
  final String text;
  final double size;
  final Color color;
  const UiNumber(this.text, {super.key, this.size = 20, this.color = Ui.ink});

  @override
  Widget build(BuildContext context) {
    return Text(text, style: Ui.number(size: size, color: color));
  }
}

// ---------------------------------------------------------------------------
// Buttons
// ---------------------------------------------------------------------------

enum UiButtonVariant { primary, ghost, dark }

/// 48px control, radius 10. Primary = signal fill + white ink (only one per
/// screen region). Ghost = hairline outline. Dark = raised surface fill.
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
    this.height = 48,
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
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Ui.body(size: 14, color: fg, weight: FontWeight.w600),
            ),
          ),
        if (arrow && !busy) ...[
          const SizedBox(width: 6),
          Icon(Icons.arrow_forward_rounded, size: 18, color: fg),
        ],
      ],
    );

    return Opacity(
      opacity: enabled ? 1 : 0.5,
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

/// Circular hairline icon button — back, bell, map.
class UiIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final String? badge;
  const UiIconButton(this.icon,
      {super.key, this.onTap, this.size = 32, this.badge});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: Colors.transparent,
          shape: CircleBorder(side: const BorderSide(color: Ui.hairline)),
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
            top: -4,
            right: -4,
            child: Container(
              constraints: const BoxConstraints(minWidth: 16),
              height: 16,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: Ui.volt,
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: Text(badge!,
                  style: Ui.body(
                      size: 9, color: Ui.onVolt, weight: FontWeight.w700, height: 1.0)),
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Chips & tags
// ---------------------------------------------------------------------------

/// 32px pill filter chip. Selected = ink fill, dark text.
class UiChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final double height;
  const UiChip(this.label,
      {super.key, this.selected = false, this.onTap, this.height = 32});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Ui.ink : Colors.transparent,
      shape: StadiumBorder(
          side: BorderSide(color: selected ? Ui.ink : Ui.hairlineStrong)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            style: Ui.body(
              size: 12,
              weight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? const Color(0xFF111214) : Ui.muted,
            ),
          ),
        ),
      ),
    );
  }
}

enum UiTagTone { neutral, volt, blue, orange, live, red }

/// 22px status chip, radius 6, no outline.
/// volt = success/positive (checked in, approved, paid); orange = pending/unpaid;
/// live = orange dot + "Live"; red = full/failed.
class UiTag extends StatelessWidget {
  final String label;
  final UiTagTone tone;
  const UiTag(this.label, {super.key, this.tone = UiTagTone.neutral});

  @override
  Widget build(BuildContext context) {
    Color fg;
    Color bg;
    switch (tone) {
      case UiTagTone.volt:
        fg = const Color(0xFF6FD69E);
        bg = Ui.greenDim;
        break;
      case UiTagTone.blue:
        fg = Ui.squadBlueTint;
        bg = Ui.squadBlueDim;
        break;
      case UiTagTone.orange:
        fg = Ui.heatTint;
        bg = Ui.heatDim;
        break;
      case UiTagTone.live:
        fg = Ui.heatTint;
        bg = Ui.heatDim;
        break;
      case UiTagTone.red:
        fg = const Color(0xFFFF8A8A);
        bg = Ui.redDim;
        break;
      case UiTagTone.neutral:
        fg = Ui.muted;
        bg = Ui.surface2;
        break;
    }

    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (tone == UiTagTone.live) ...[
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(color: Ui.volt, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
          ],
          Text(label,
              style: Ui.body(
                  size: 11, color: fg, weight: FontWeight.w600, letterSpacing: 0.1)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Surfaces
// ---------------------------------------------------------------------------

/// Flat card: surface fill, 1px hairline border, radius 14. No gradient, no
/// shadow. [watermark] is deprecated and ignored — remove it at call sites.
class UiCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final String? watermark;
  final VoidCallback? onTap;
  final bool gradient;
  const UiCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.watermark,
    this.onTap,
    this.gradient = true,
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
      child: Padding(padding: padding, child: child),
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

/// Flat inner panel (radius 10) — squad blocks, grouped rows, inputs wrapper.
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

/// 28px circle with initial. [ghost] renders the dashed "open slot +".
class UiAvatar extends StatelessWidget {
  final String initial;
  final Color? color;
  final double size;
  final bool ghost;
  const UiAvatar(this.initial,
      {super.key, this.color, this.size = 28, this.ghost = false});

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
        style: Ui.display(size: size * 0.4, color: Ui.ink, height: 1.0, weight: FontWeight.w600),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Progress
// ---------------------------------------------------------------------------

/// 4px progress line. Neutral ink fill by default; [accent] uses the signal
/// colour (used for the next-match fill). Animates width over 200ms.
class UiProgress extends StatelessWidget {
  final double value; // 0..1
  final double height;
  final bool accent;
  const UiProgress(this.value, {super.key, this.height = 4, this.accent = false});

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(Ui.rPill),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            const ColoredBox(color: Ui.surface2, child: SizedBox.expand()),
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

/// Row title (Inter Tight 600, 15) + optional muted caption.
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
        UiTitle(title, size: size, maxLines: 1),
        if (trailing != null)
          Text(trailing!, style: Ui.body(size: 11, color: Ui.dim, weight: FontWeight.w500)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Text field
// ---------------------------------------------------------------------------

/// 48px flat input, radius 10, surface2 fill.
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
          style: Ui.body(size: 14, color: Ui.ink, weight: FontWeight.w400),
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

/// Flat bottom navigation bar: surface fill, hairline top border, 60px.
/// Active item = ink; inactive = muted. Optional square accent FAB in the
/// centre when [onFabTap] is set (4-item layout only).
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
            width: 36,
            height: 36,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: Ui.volt,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.add, color: Ui.onVolt, size: 22),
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
                Icon(items[i].icon, size: 20, color: active ? Ui.ink : Ui.muted),
                const SizedBox(height: 3),
                Text(items[i].label,
                    style: Ui.body(
                        size: 10.5,
                        color: active ? Ui.ink : Ui.muted,
                        weight: active ? FontWeight.w600 : FontWeight.w500,
                        height: 1.1)),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      height: 60,
      decoration: const BoxDecoration(
        color: Ui.surface,
        border: Border(top: BorderSide(color: Ui.hairline)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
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
  const UiSkeleton({super.key, this.width = double.infinity, this.height = 12, this.radius = 6});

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

/// Inline error banner: "Couldn't load matches" + Retry.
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
        borderRadius: BorderRadius.circular(Ui.rCtl),
        border: Border.all(color: Ui.hairline),
      ),
      child: Row(
        children: [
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

/// Empty state: title + one-line reason + optional single action.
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
        Text(title, style: Ui.display(size: 17)),
        const SizedBox(height: 4),
        Text(message, style: Ui.body(size: 13, color: Ui.muted)),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 12),
          UiButton(actionLabel!, onTap: onAction, variant: UiButtonVariant.ghost, height: 40, expand: false),
        ],
      ],
    );
  }
}

/// Segmented control: surface2 track, selected = ink fill with dark text.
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
                  color: on ? Ui.ink : Colors.transparent,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  labelOf(o),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Ui.body(
                    size: 13,
                    color: on ? const Color(0xFF111214) : Ui.muted,
                    weight: on ? FontWeight.w600 : FontWeight.w500,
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

/// Compact "open slot" marker in squad lists.
class UiOpenSlot extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const UiOpenSlot({super.key, this.label = 'Open slot', this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Ui.hairline),
      ),
      alignment: Alignment.center,
      child: Text(label, style: Ui.body(size: 11, color: Ui.dim)),
    );
  }
}

/// 28px accent square with "J".
class UiLogoMark extends StatelessWidget {
  final double size;
  const UiLogoMark({super.key, this.size = 28});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Ui.volt,
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Text('J',
          style: Ui.display(size: size * 0.56, color: Ui.onVolt, weight: FontWeight.w700, height: 1.0)),
    );
  }
}
