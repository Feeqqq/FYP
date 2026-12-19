import 'package:flutter/material.dart';

import '../theme/ui.dart';

/// "Matchday / Edge" widget kit — flat surfaces + sharp, sport-editorial
/// aggression (condensed uppercase display, solid status blocks, 2px rules,
/// square toggles, one signal accent).
/// Design reference: `~/share/jombola_ui_v4.html`.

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

/// 10.5px uppercase section label (muted by default, +0.14em tracking).
class UiEyebrow extends StatelessWidget {
  final String text;
  final Color color;
  const UiEyebrow(this.text, {super.key, this.color = Ui.muted});

  @override
  Widget build(BuildContext context) {
    return Text(text.toUpperCase(), style: Ui.eyebrow(color: color));
  }
}

/// Condensed uppercase display headline (Barlow Condensed 800).
/// `size` is the pre-condensed scale: 24 → ~31px rendered, 19 → ~24, 15 → ~19.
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
    final rendered = (size * 1.28).clamp(12.0, 46.0);
    return Text(
      text.toUpperCase(),
      textAlign: align,
      maxLines: maxLines ?? 2,
      overflow: TextOverflow.ellipsis,
      style: Ui.display(size: rendered, color: color),
    );
  }
}

/// Tabular condensed numerals (price, score, counter). `size` scaled ×1.2.
class UiNumber extends StatelessWidget {
  final String text;
  final double size;
  final Color color;
  const UiNumber(this.text, {super.key, this.size = 20, this.color = Ui.ink});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Ui.number(size: (size * 1.2).clamp(12.0, 76.0), color: color),
    );
  }
}

// ---------------------------------------------------------------------------
// Buttons
// ---------------------------------------------------------------------------

enum UiButtonVariant { primary, ghost, dark }

/// 52px control, radius 8, condensed uppercase label at w800.
/// Primary = signal orange (only one per screen region). Ghost = 1.5px white
/// outline. Dark = raised surface fill.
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
        side = const BorderSide(color: Ui.ink, width: 1.5);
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
              style: Ui.display(size: 18, color: fg, height: 1.0),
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

/// Square (radius 8) hairline icon button — back, bell, map.
class UiIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final String? badge;
  const UiIconButton(this.icon,
      {super.key, this.onTap, this.size = 36, this.badge});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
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
              constraints: const BoxConstraints(minWidth: 17),
              height: 17,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: Ui.volt,
                borderRadius: BorderRadius.circular(4),
              ),
              alignment: Alignment.center,
              child: Text(badge!,
                  style: Ui.display(size: 13, color: Ui.onVolt, height: 1.0)),
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Chips & tags
// ---------------------------------------------------------------------------

/// 34px sharp filter chip (radius 6, condensed uppercase). Selected = white
/// block with black ink.
class UiChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final double height;
  const UiChip(this.label,
      {super.key, this.selected = false, this.onTap, this.height = 34});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Ui.inverse : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: selected ? Ui.inverse : Ui.hairlineStrong),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          child: Text(
            label.toUpperCase(),
            maxLines: 1,
            style: Ui.display(
              size: 15,
              color: selected ? Ui.onInverse : Ui.muted,
              weight: selected ? FontWeight.w800 : FontWeight.w700,
              height: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}

enum UiTagTone { neutral, volt, blue, orange, live, red }

/// 24px solid status block, radius 4, condensed uppercase.
/// volt = solid green "CHECKED IN / APPROVED / PAID"; orange = pending/unpaid;
/// live = solid signal orange + pulsing dot; red = full/failed; blue = squad;
/// neutral = raised grey.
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
        fg = const Color(0xFF06130B);
        bg = Ui.green;
        break;
      case UiTagTone.blue:
        fg = const Color(0xFF061223);
        bg = Ui.squadBlue;
        break;
      case UiTagTone.orange:
        fg = Ui.onVolt;
        bg = Ui.volt;
        break;
      case UiTagTone.live:
        fg = Ui.onVolt;
        bg = Ui.volt;
        break;
      case UiTagTone.red:
        fg = const Color(0xFF1B0707);
        bg = Ui.red;
        break;
      case UiTagTone.neutral:
        fg = const Color(0xFFC6C9CF);
        bg = Ui.track;
        break;
    }

    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(Ui.rTag)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (tone == UiTagTone.live) ...[
            const _LiveDot(),
            const SizedBox(width: 5),
          ],
          Text(label.toUpperCase(),
              style: Ui.display(size: 14, color: fg, height: 1.0)),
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
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Surfaces
// ---------------------------------------------------------------------------

/// Flat card: surface fill, 1px hairline, radius 12. [accentTop] adds the 3px
/// signal bar on top (used for the "Next up" match). [watermark] is
/// deprecated & ignored — remove it at call sites.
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
          if (accentTop)
            Container(height: 3, color: Ui.volt),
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

/// Flat inner panel (radius 8) — squad blocks, grouped rows.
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

/// 30px circle with condensed initial. [ghost] = dashed "open slot +".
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
        style: Ui.display(size: size * 0.5, color: Ui.ink, height: 1.0, weight: FontWeight.w800),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Progress
// ---------------------------------------------------------------------------

/// 6px flat progress bar (radius 3) — white fill by default, [accent] uses
/// signal orange. Width tweens 200ms ease-out.
class UiProgress extends StatelessWidget {
  final double value; // 0..1
  final double height;
  final bool accent;
  const UiProgress(this.value, {super.key, this.height = 6, this.accent = false});

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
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

/// Condensed uppercase title with a 3px signal tick + optional muted caption.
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
          Text(trailing!.toUpperCase(),
              style: Ui.eyebrow(color: Ui.dim)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Text field
// ---------------------------------------------------------------------------

/// 50px flat input, radius 8, surface2 fill.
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
            constraints: const BoxConstraints(minHeight: 50),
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

/// Flat bottom navigation: surface fill, hairline top rule, 64px. Active item
/// gets a 3px orange top bar + white icon/label (condensed uppercase).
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
              borderRadius: BorderRadius.circular(8),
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
                if (active)
                  Container(width: 28, height: 3, color: Ui.volt),
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(items[i].icon, size: 20, color: active ? Ui.ink : Ui.muted),
                      const SizedBox(height: 3),
                      Text(items[i].label.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Ui.display(
                              size: 13,
                              color: active ? Ui.ink : Ui.muted,
                              weight: FontWeight.w700,
                              height: 1.0)),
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
      height: 64,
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
  const UiSkeleton({super.key, this.width = double.infinity, this.height = 12, this.radius = 4});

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
        borderRadius: BorderRadius.circular(Ui.rCtl),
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

/// Empty state: condensed title + one-line reason + optional single action.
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
          UiButton(actionLabel!, onTap: onAction, variant: UiButtonVariant.ghost, height: 44, expand: false),
        ],
      ],
    );
  }
}

/// Segmented control: surface2 track, selected = white block with black text,
/// condensed uppercase labels.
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
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: on ? Ui.inverse : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  labelOf(o).toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Ui.display(
                    size: 15,
                    color: on ? Ui.onInverse : Ui.muted,
                    weight: on ? FontWeight.w800 : FontWeight.w700,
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

/// Compact "open slot" marker in squad lists.
class UiOpenSlot extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const UiOpenSlot({super.key, this.label = 'Open slot', this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Ui.rTag),
        border: Border.all(color: Ui.hairline),
      ),
      alignment: Alignment.center,
      child: Text(label.toUpperCase(), style: Ui.body(size: 11, color: Ui.dim, weight: FontWeight.w600)),
    );
  }
}

/// 30px accent square with a condensed "J".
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
        borderRadius: BorderRadius.circular(6),
      ),
      alignment: Alignment.center,
      child: Text('J',
          style: Ui.display(size: size * 0.68, color: Ui.onVolt, height: 1.0, weight: FontWeight.w800)),
    );
  }
}
