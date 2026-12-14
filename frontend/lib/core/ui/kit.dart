import 'package:flutter/material.dart';

/// Small building blocks of the Super-app design (DESIGN §7), shared by screens.

/// Space between form fields, and between a field and what follows it.
const kFieldGap = 20.0;

/// Numbered next steps ("Yang perlu Anda lakukan"): one card, a divider
/// between steps so each step reads as its own item.
class NumberedSteps extends StatelessWidget {
  const NumberedSteps(this.steps, {super.key, this.flat = false});

  final List<String> steps;

  /// Without its own card, for use inside a card that is already there
  /// (an expansion tile); a card in a card drew a double border.
  final bool flat;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final list = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, s) in steps.indexed) ...[
          if (i > 0) const Divider(height: 1, indent: 58),
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${i + 1}',
                      style: t.labelLarge!.copyWith(
                        color: scheme.onPrimary,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                      textScaler: TextScaler.noScaling, // the circle is fixed
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(s, style: t.bodyMedium),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
    return flat ? list : Card(child: list);
  }
}

/// Bottom sheet with one choice per row and a divider between rows (Tema,
/// Jenis). Returns the picked value in a record, or null when dismissed, so a
/// null choice ("Semua") is told apart from closing the sheet.
Future<(T,)?> showOptionSheet<T>(
  BuildContext context, {
  required String title,
  required T current,
  required List<(T, String, IconData?)> options,
}) => showModalBottomSheet<(T,)>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 16),
      child: RadioGroup<T>(
        groupValue: current,
        onChanged: (v) => Navigator.pop(context, (v as T,)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
            const Divider(height: 1),
            for (final (i, (value, label, icon)) in options.indexed) ...[
              if (i > 0) const Divider(height: 1, indent: 24, endIndent: 24),
              RadioListTile<T>(
                value: value,
                title: Text(label),
                secondary: icon == null ? null : Icon(icon),
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              ),
            ],
          ],
        ),
      ),
    ),
  ),
);

/// A form field that opens [showOptionSheet]. Used for every choice list in
/// place of Material's dropdown, whose menu covers the field, has no dividers
/// and cramps long lists (banks, modus).
class OptionField<T> extends StatelessWidget {
  const OptionField({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.label,
    this.sheetTitle,
    this.errorText,
  });

  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;
  final String? label;

  /// Defaults to [label]; give one when the field has no label.
  final String? sheetTitle;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final selected = options.where((o) => o.$1 == value).firstOrNull;
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          final picked = await showOptionSheet<T>(
            context,
            title: sheetTitle ?? label ?? '',
            current: value,
            options: [for (final (v, l) in options) (v, l, null)],
          );
          if (picked != null) onChanged(picked.$1);
        },
        child: InputDecorator(
          isEmpty: selected == null,
          decoration: InputDecoration(
            labelText: label,
            errorText: errorText,
            suffixIcon: const Icon(Icons.expand_more_rounded),
          ),
          child: Text(
            selected?.$2 ?? '',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      ),
    );
  }
}

/// Leading icon on a tinted rounded square, for list rows.
class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.tint, this.color});

  final IconData icon;
  final Color? tint;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: tint ?? scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: color ?? scheme.primary),
    );
  }
}

/// List rows grouped in one card, thin dividers between them.
class MenuGroup extends StatelessWidget {
  const MenuGroup(this.children, {super.key, this.indent = 72});

  final List<Widget> children;

  /// Divider start; 72 lines up with text after a leading icon.
  final double indent;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, c) in children.indexed) ...[
            if (i > 0) Divider(height: 1, indent: indent),
            c,
          ],
        ],
      ),
    );
  }
}

/// Padding of every screen's scrolling content: 20 at the sides, room
/// below the last item so it clears pinned buttons and the nav bar.
const kPagePadding = EdgeInsets.fromLTRB(20, 12, 20, 32);

/// Section title. Sections after the first get a divider line above them so
/// each part of a page is clearly separated (pass [top] 0..15 for the first
/// section, which needs no line).
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.top = 24});

  final String text;

  /// Space above; from 16 up a divider is drawn in the middle of it.
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (top >= 16) ...[
          SizedBox(height: top),
          const Divider(height: 1),
          const SizedBox(height: 20),
        ] else
          SizedBox(height: top),
        Semantics(
          header: true,
          child: Text(text, style: Theme.of(context).textTheme.titleMedium),
        ),
      ],
    ),
  );
}

/// Background and icon colour for a pastel tile. Dark theme swaps them: a
/// muted shade of the icon colour as ground and the pastel as icon, so the
/// tile keeps its hue without a bright slab on a dark screen.
(Color, Color) tintPair(BuildContext context, Color tint, Color color) {
  final scheme = Theme.of(context).colorScheme;
  return scheme.brightness == Brightness.light
      ? (tint, color)
      : (
          Color.alphaBlend(
            color.withValues(alpha: .32),
            scheme.surfaceContainer,
          ),
          tint,
        );
}

/// Tinted card with a large icon, a title and a line under it.
class IllustrationCard extends StatelessWidget {
  const IllustrationCard({
    super.key,
    required this.icon,
    required this.tint,
    required this.color,
    required this.title,
    this.subtitle,
  });

  final IconData icon;
  final Color tint;

  /// Icon colour; dark enough for 3:1 on [tint].
  final Color color;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final light = scheme.brightness == Brightness.light;
    final (bg, fg) = tintPair(context, tint, color);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: light ? .75 : .08),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Icon(icon, size: 38, color: fg),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: t.titleMedium!.copyWith(
                    color: light ? const Color(0xFF111814) : scheme.onSurface,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: t.bodySmall!.copyWith(
                      color: light
                          ? const Color(0xFF4A554F)
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Actions pinned to the bottom of a screen (Scaffold.bottomNavigationBar).
/// Wraps to rows when large text leaves no room side by side.
class BottomActions extends StatelessWidget {
  const BottomActions(this.children, {super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return Material(
      color: scheme.surface,
      child: Container(
        // Scaffold leaves bottomNavigationBar under the keyboard; lift it so
        // "Periksa" stays tappable while typing (seen on device).
        margin: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: scheme.outlineVariant)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: stacked
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, c) in children.indexed) ...[
                        if (i > 0) const SizedBox(height: 8),
                        c,
                      ],
                    ],
                  )
                : Row(
                    children: [
                      for (final (i, c) in children.indexed) ...[
                        if (i > 0) const SizedBox(width: 12),
                        Expanded(child: c),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// "Sri Wahyuni" -> "SW", for avatar circles.
String initialsOf(String name) => RegExp(r'\p{L}', unicode: true)
    .allMatches(name)
    .where(
      (m) =>
          m.start == 0 ||
          !RegExp(r'\p{L}', unicode: true).hasMatch(name[m.start - 1]),
    )
    .take(2)
    .map((m) => m.group(0)!.toUpperCase())
    .join();

/// Avatar circle with initials (or a person icon when there is no name).
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar(this.name, {super.key, this.radius = 24});

  final String? name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CircleAvatar(
      radius: radius,
      backgroundColor: scheme.primaryContainer,
      foregroundColor: scheme.onPrimaryContainer,
      child: name == null
          ? const Icon(Icons.person_rounded)
          : Text(
              initialsOf(name!),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
    );
  }
}

/// App mark: white shield with a check on the brand green (login, Tentang).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: BorderRadius.circular(size * .3),
      ),
      child: Icon(
        Icons.verified_user_rounded,
        size: size * .56,
        color: Theme.of(context).colorScheme.onPrimary,
      ),
    ),
  );
}

/// Something could not load: icon, plain message, and a way to try again.
/// One look for every screen that needs the server.
class ErrorState extends StatelessWidget {
  const ErrorState(this.message, {super.key, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.cloud_off_rounded,
                size: 32,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }
}
