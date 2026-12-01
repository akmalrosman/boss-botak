import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/backend.dart';
import '../../models/order.dart';

/// Shows a SnackBar. Errors use the error colour so they stand out.
void showSnack(BuildContext context, String message, {bool error = false}) {
  final scheme = Theme.of(context).colorScheme;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message,
          style: error ? TextStyle(color: scheme.onErrorContainer) : null),
      backgroundColor: error ? scheme.errorContainer : null,
      showCloseIcon: error,
      closeIconColor: error ? scheme.onErrorContainer : null,
    ));
}

/// Runs [action]; shows [success] or the error message as feedback.
Future<bool> runWithFeedback(
  BuildContext context,
  Future<void> Function() action, {
  String? success,
}) async {
  try {
    await action();
    if (context.mounted && success != null) showSnack(context, success);
    return true;
  } on AppException catch (e) {
    if (context.mounted) showSnack(context, e.message, error: true);
  } catch (e) {
    if (context.mounted) showSnack(context, 'Something went wrong: $e', error: true);
  }
  return false;
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  bool destructive = false,
}) async {
  final scheme = Theme.of(context).colorScheme;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: scheme.error, foregroundColor: scheme.onError)
              : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Filled button that shows a spinner and disables itself while [onPressed]
/// is running - instant visual feedback and no double submits.
class LoadingButton extends StatefulWidget {
  const LoadingButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.tonal = false,
    this.expand = true,
  });

  final String label;
  final IconData? icon;
  final Future<void> Function()? onPressed;
  final bool tonal;
  final bool expand;

  @override
  State<LoadingButton> createState() => _LoadingButtonState();
}

class _LoadingButtonState extends State<LoadingButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      await widget.onPressed!();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final onPressed = widget.onPressed == null || _busy ? null : _run;
    final child = _busy
        ? const SizedBox.square(
            dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
        : Text(widget.label);
    final icon = _busy || widget.icon == null ? null : Icon(widget.icon);
    final button = widget.tonal
        ? (icon == null
            ? FilledButton.tonal(onPressed: onPressed, child: child)
            : FilledButton.tonalIcon(onPressed: onPressed, icon: icon, label: child))
        : (icon == null
            ? FilledButton(onPressed: onPressed, child: child)
            : FilledButton.icon(onPressed: onPressed, icon: icon, label: child));
    return Semantics(
      button: true,
      label: _busy ? '${widget.label}, loading' : null,
      child: widget.expand ? SizedBox(width: double.infinity, child: button) : button,
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: CircleAvatar(
                radius: 40,
                backgroundColor: theme.colorScheme.secondaryContainer,
                child: Icon(icon, size: 40, color: theme.colorScheme.onSecondaryContainer),
              ),
            ),
            const SizedBox(height: 16),
            Text(title, style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(message!,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  textAlign: TextAlign.center),
            ],
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}

/// Thin banner telling the user that cached data is being shown.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, required this.visible, this.onRetry});

  final bool visible;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      child: !visible
          ? const SizedBox(width: double.infinity)
          : Semantics(
              liveRegion: true,
              child: Material(
                color: scheme.tertiaryContainer,
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.cloud_off, color: scheme.onTertiaryContainer),
                  title: Text('You are offline - showing saved data',
                      style: TextStyle(color: scheme.onTertiaryContainer)),
                  trailing: onRetry == null
                      ? null
                      : TextButton(onPressed: onRetry, child: const Text('Retry')),
                ),
              ),
            ),
    );
  }
}

class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.max = 999,
    this.min = 0,
    this.label = 'Quantity',
    this.accent = false,
    this.dense = false,
  });

  final int value;
  final int min;
  final int max;
  final String label;
  final ValueChanged<int> onChanged;

  /// Filled with the brand colour (used on product cards).
  final bool accent;
  final bool dense;

  /// Lets the customer type a number instead of tapping + many times
  /// (useful for items sold per piece, e.g. 50 x pepes).
  Future<void> _type(BuildContext context) async {
    final result = await showDialog<int>(
      context: context,
      builder: (_) => _QuantityDialog(label: label, initial: value, max: max),
    );
    if (result != null) onChanged(result);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = accent ? scheme.primary : scheme.surfaceContainerHigh;
    final fg = accent ? scheme.onPrimary : scheme.onSurface;
    final size = dense ? 34.0 : 44.0;

    Widget button(IconData icon, String tip, VoidCallback? onTap) => IconButton(
          tooltip: tip,
          onPressed: onTap,
          icon: Icon(icon, size: dense ? 18 : 20),
          color: fg,
          disabledColor: fg.withValues(alpha: 0.35),
          // Compact version fits inside product cards next to the price.
          style: IconButton.styleFrom(
            minimumSize: Size(size, size),
            fixedSize: Size(size, size),
            padding: EdgeInsets.zero,
            tapTargetSize:
                dense ? MaterialTapTargetSize.shrinkWrap : MaterialTapTargetSize.padded,
          ),
        );

    return Semantics(
      label: '$label $value',
      child: Container(
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            button(value <= 1 && min == 0 ? Icons.delete_outline : Icons.remove, 'Decrease $label',
                value > min ? () => onChanged(value - 1) : null),
            InkWell(
              customBorder: const StadiumBorder(),
              onTap: max > 0 ? () => _type(context) : null,
              child: Tooltip(
                message: 'Type a quantity',
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: dense ? 22 : 28),
                  // Fixed height + widthFactor so it never stretches to fill a bar.
                  child: SizedBox(
                    height: size,
                    child: Center(
                      widthFactor: 1,
                      child: Text('$value',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(color: fg, fontWeight: FontWeight.w800)),
                    ),
                  ),
                ),
              ),
            ),
            button(Icons.add, 'Increase $label', value < max ? () => onChanged(value + 1) : null),
          ],
        ),
      ),
    );
  }
}

/// Owns its text controller so it is disposed only after the dialog closes.
class _QuantityDialog extends StatefulWidget {
  const _QuantityDialog({required this.label, required this.initial, required this.max});
  final String label;
  final int initial;
  final int max;

  @override
  State<_QuantityDialog> createState() => _QuantityDialogState();
}

class _QuantityDialogState extends State<_QuantityDialog> {
  late final _ctrl = TextEditingController(text: '${widget.initial}');
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final n = int.tryParse(_ctrl.text.trim());
    if (n == null || n < 1 || n > widget.max) {
      setState(() => _error = 'Enter 1 to ${widget.max}');
      return;
    }
    Navigator.pop(context, n);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.label),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        keyboardType: TextInputType.number,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: 'Quantity',
          helperText: '${widget.max} available',
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _submit, child: const Text('OK')),
      ],
    );
  }
}

/// Title + optional "see all" style action used for home-page sections.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.subtitle, this.trailing});
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      child: Row(children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: theme.textTheme.titleLarge),
              if (subtitle != null)
                Text(subtitle!,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            ]),
          ),
        ),
        ?trailing,
      ]),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (bg, fg) = switch (status) {
      OrderStatus.pending => (scheme.tertiaryContainer, scheme.onTertiaryContainer),
      OrderStatus.cancelled => (scheme.errorContainer, scheme.onErrorContainer),
      OrderStatus.completed => (scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
      _ => (scheme.primaryContainer, scheme.onPrimaryContainer),
    };
    return _Pill(icon: status.icon, label: status.label, bg: bg, fg: fg);
  }
}

class PaymentChip extends StatelessWidget {
  const PaymentChip({super.key, required this.status});
  final PaymentStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return switch (status) {
      PaymentStatus.paid => _Pill(
          icon: Icons.verified_outlined,
          label: status.label,
          bg: dark ? const Color(0xFF14391F) : const Color(0xFFDDF3E2),
          fg: dark ? const Color(0xFFA6E3B5) : BrandColors.success,
        ),
      PaymentStatus.pendingVerification => _Pill(
          icon: Icons.fact_check_outlined,
          label: 'Verifying receipt',
          bg: scheme.secondaryContainer,
          fg: scheme.onSecondaryContainer,
        ),
      PaymentStatus.unpaid => _Pill(
          icon: Icons.hourglass_bottom,
          label: status.label,
          bg: scheme.surfaceContainerHighest,
          fg: dark ? const Color(0xFFFFC58A) : BrandColors.warning,
        ),
    };
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label, required this.bg, required this.fg});
  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 4),
          Text(label,
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(color: fg, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(text, style: Theme.of(context).textTheme.titleMedium),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Constrains content width on tablets / landscape so lines stay readable.
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child, this.maxWidth = 900});
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      );
}
