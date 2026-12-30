/// Colours, type and the small pieces every page uses.
library;

import 'package:material_ui/material_ui.dart';

import 'bridge.dart';

const accent = Color(0xFFFF4A1C), onAccent = Color(0xFF16181A);

class Tone extends ThemeExtension<Tone> {
  const Tone(this.bg, this.card, this.ink, this.soft, this.line, this.bad);
  final Color bg, card, ink, soft, line, bad;
  static const light = Tone(Color(0xFFEDF0F1), Color(0xFFFFFFFF), Color(0xFF16181A), Color(0xFF596166), Color(0xFFD3D9DB), Color(0xFFB3261E));
  static const dark = Tone(Color(0xFF141618), Color(0xFF1F2326), Color(0xFFF1F3F4), Color(0xFFA7AFB4), Color(0xFF353B3F), Color(0xFFFF8A78));
  @override
  Tone copyWith() => this;
  @override
  Tone lerp(Tone? o, double t) => t < .5 ? this : o ?? this;
}

extension Look on BuildContext {
  Tone get tone => Theme.of(this).extension<Tone>()!;
  TextStyle get h1 => TextStyle(fontFamily: 'Archivo Wide', fontSize: 32, height: 1.06, letterSpacing: -.6, color: tone.ink);
  TextStyle get h2 => TextStyle(fontFamily: 'Archivo Wide', fontSize: 19, height: 1.2, letterSpacing: -.2, color: tone.ink);
  TextStyle get h3 => TextStyle(fontWeight: FontWeight.w600, fontSize: 17, height: 1.3, color: tone.ink);
  TextStyle get body => TextStyle(fontSize: 16, height: 1.45, color: tone.ink);
  TextStyle get soft => TextStyle(fontSize: 16, height: 1.45, color: tone.soft);
  TextStyle get small => TextStyle(fontSize: 14.5, height: 1.4, color: tone.soft);
  bool get calm => MediaQuery.disableAnimationsOf(this);
}

ThemeData themeFor(Brightness b) {
  final t = b == Brightness.light ? Tone.light : Tone.dark;
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Archivo',
    scaffoldBackgroundColor: t.bg,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: b, primary: t.ink, onPrimary: t.bg, surface: t.card, onSurface: t.ink),
    textSelectionTheme: TextSelectionThemeData(cursorColor: accent, selectionColor: accent.withValues(alpha: .3), selectionHandleColor: accent),
    pageTransitionsTheme: PageTransitionsTheme(builders: {for (final p in TargetPlatform.values) p: const _Lift()}),
    extensions: [t],
  );
}

/// Pages rise with some weight and settle.
class _Lift extends PageTransitionsBuilder {
  const _Lift();
  @override
  Widget buildTransitions<T>(PageRoute<T> r, BuildContext c, Animation<double> a, Animation<double> b, Widget child) {
    if (c.calm) return FadeTransition(opacity: a, child: child);
    final e = CurvedAnimation(parent: a, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    return SlideTransition(position: Tween(begin: const Offset(0, .12), end: Offset.zero).animate(e), child: FadeTransition(opacity: e, child: child));
  }
}

/// Something you can press. It sinks a little under the finger.
class Press extends StatefulWidget {
  const Press({super.key, required this.onTap, required this.child, this.label, this.checked, this.selected, this.sink = .97});
  final VoidCallback? onTap;
  final Widget child;
  final String? label;
  final bool? checked, selected;
  final double sink;
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _down = false, _focus = false;
  void _tap() {
    Bridge.tap();
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: widget.checked == null,
    checked: widget.checked,
    selected: widget.selected,
    label: widget.label,
    excludeSemantics: widget.label != null,
    onTap: widget.onTap == null ? null : _tap,
    child: FocusableActionDetector(
      enabled: widget.onTap != null,
      mouseCursor: SystemMouseCursors.click,
      onShowFocusHighlight: (f) => setState(() => _focus = f),
      actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => _tap())},
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: widget.onTap == null ? null : _tap,
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        child: AnimatedScale(
          scale: _down ? widget.sink : 1,
          duration: Duration(milliseconds: _down ? 70 : 260),
          curve: _down ? Curves.easeOut : Curves.easeOutBack,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: _focus ? Border.all(color: context.tone.ink, width: 3) : null),
            child: widget.child,
          ),
        ),
      ),
    ),
  );
}

enum Kind { main, line, danger }

class Btn extends StatelessWidget {
  const Btn(this.text, this.onTap, {super.key, this.kind = Kind.main});
  final String text;
  final VoidCallback? onTap;
  final Kind kind;
  @override
  Widget build(BuildContext context) {
    final t = context.tone;
    return Press(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: switch (kind) { Kind.main => accent, Kind.line => t.card, Kind.danger => t.bad },
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, height: 1.2, color: switch (kind) { Kind.main => onAccent, Kind.line => t.ink, Kind.danger => t.bg }),
        ),
      ),
    );
  }
}

/// A text link with the accent under it.
class LinkText extends StatelessWidget {
  const LinkText(this.text, this.onTap, {super.key});
  final String text;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Press(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Align(alignment: Alignment.centerLeft, widthFactor: 1, heightFactor: 1, child: Container(
        padding: const EdgeInsets.only(bottom: 2),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: accent, width: 2.5))),
        child: Text(text, style: context.h3.copyWith(fontSize: 16)),
      )),
    ),
  );
}

/// Rows on one card, with thin lines between them.
class Rows extends StatelessWidget {
  const Rows(this.children, {super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(color: context.tone.card, borderRadius: BorderRadius.circular(20)),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (final (i, c) in children.indexed) ...[
          if (i > 0) Container(height: 1, margin: const EdgeInsets.only(left: 16), color: context.tone.line),
          c,
        ],
      ],
    ),
  );
}

class RowItem extends StatelessWidget {
  const RowItem(this.title, {super.key, this.sub, this.end, this.lead, this.onTap, this.checked, this.titleStyle});
  final String title;
  final String? sub, end;
  final Widget? lead;
  final VoidCallback? onTap;
  final bool? checked;
  final TextStyle? titleStyle;
  @override
  Widget build(BuildContext context) {
    final row = Container(
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          if (checked != null) ...[Tick(checked!), const SizedBox(width: 14)],
          if (lead != null) ...[lead!, const SizedBox(width: 14)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: titleStyle ?? context.h3.copyWith(fontSize: 16.5)),
                if (sub != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(sub!, style: context.small)),
              ],
            ),
          ),
          if (end != null) ...[
            const SizedBox(width: 12),
            ConstrainedBox(constraints: const BoxConstraints(maxWidth: 130), child: Text(end!, textAlign: TextAlign.end, style: context.small.copyWith(color: context.tone.ink, fontWeight: FontWeight.w600))),
          ] else if (onTap != null && checked == null) ...[
            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, color: context.tone.soft, size: 22),
          ],
        ],
      ),
    );
    return onTap == null ? MergeSemantics(child: row) : Press(onTap: onTap, checked: checked, sink: .985, child: row);
  }
}

class Tick extends StatelessWidget {
  const Tick(this.on, {super.key, this.size = 28});
  final bool on;
  final double size;
  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 180),
    width: size,
    height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: on ? accent : Colors.transparent, border: Border.all(color: on ? accent : context.tone.soft, width: 2)),
    child: AnimatedScale(
      scale: on ? 1 : 0,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutBack,
      child: Icon(Icons.check_rounded, size: size * .68, color: onAccent),
    ),
  );
}

class Note extends StatelessWidget {
  const Note({super.key, this.title, required this.body, this.link, this.onLink, this.strong = false});
  final String? title, link;
  final String body;
  final VoidCallback? onLink;
  final bool strong;
  @override
  Widget build(BuildContext context) {
    final ink = strong ? onAccent : context.tone.ink;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.fromLTRB(18, 16, 18, link == null ? 16 : 6),
      decoration: BoxDecoration(color: strong ? accent : context.tone.card, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(title!, style: context.h3.copyWith(color: ink))),
          Text(body, style: context.body.copyWith(color: ink)),
          if (link != null)
            strong
                ? Press(onTap: onLink, child: Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(link!, style: context.h3.copyWith(fontSize: 16, color: ink, decoration: TextDecoration.underline))))
                : LinkText(link!, onLink!),
        ],
      ),
    );
  }
}

class Choice extends StatelessWidget {
  const Choice(this.title, this.on, this.onTap, {super.key, this.sub, this.wide = false, this.radio = true});
  final String title;
  final String? sub;
  final bool on, wide, radio;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final ink = on ? onAccent : context.tone.ink;
    return Press(
      onTap: onTap,
      checked: on,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: wide ? double.infinity : null,
        constraints: const BoxConstraints(minHeight: 48),
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: sub == null ? 13 : 12),
        decoration: BoxDecoration(color: on ? accent : context.tone.card, borderRadius: BorderRadius.circular(16)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: wide ? CrossAxisAlignment.start : CrossAxisAlignment.center,
          children: [
            Text(title, style: context.h3.copyWith(fontSize: 16, color: ink)),
            if (sub != null) Text(sub!, style: context.small.copyWith(color: on ? onAccent : context.tone.soft)),
          ],
        ),
      ),
    );
  }
}

/// Minus, a number, plus.
class Stepper2 extends StatelessWidget {
  const Stepper2({super.key, required this.value, required this.unit, required this.onLess, required this.onMore, this.onTap, this.active = false});
  final String value, unit;
  final VoidCallback onLess, onMore;
  final VoidCallback? onTap;
  final bool active;
  @override
  Widget build(BuildContext context) {
    Widget b(IconData i, String l, VoidCallback f) => Press(
      onTap: f,
      label: '$l $unit',
      sink: .86,
      child: SizedBox(width: 46, height: 64, child: Icon(i, size: 26, color: context.tone.ink)),
    );
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(color: context.tone.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: active ? accent : context.tone.card, width: 2.5)),
      child: Row(
        children: [
          b(Icons.remove_rounded, 'Less', onLess),
          Expanded(
            child: Press(
              onTap: onTap,
              child: Column(
                children: [
                  FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: TextStyle(fontFamily: 'Archivo Wide', fontSize: 27, height: 1.1, color: context.tone.ink))),
                  Text(unit, style: context.small.copyWith(height: 1.2)),
                ],
              ),
            ),
          ),
          b(Icons.add_rounded, 'More', onMore),
        ],
      ),
    );
  }
}

/// A full page with a close button, its own scrolling and a fixed foot.
class Sheet extends StatelessWidget {
  const Sheet({super.key, this.head = '', required this.children, this.foot = const [], this.onClose, this.progress, this.controller, this.top});
  final String head;
  final List<Widget> children, foot;
  final VoidCallback? onClose;
  final double? progress;
  final ScrollController? controller;

  /// Stays above the scrolling part, edge to edge.
  final Widget? top;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 8, 4),
                child: Row(
                  children: [
                    Expanded(child: Text(head, style: context.h3)),
                    Press(
                      label: 'Close',
                      onTap: onClose ?? () => Navigator.of(context).maybePop(),
                      child: SizedBox(width: 48, height: 48, child: Icon(Icons.close_rounded, color: context.tone.ink, size: 26)),
                    ),
                  ],
                ),
              ),
              if (progress != null) Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Progress(progress!)),
              ?top,
              Expanded(child: ListView(controller: controller, padding: const EdgeInsets.fromLTRB(20, 14, 20, 28), children: children)),
              if (foot.isNotEmpty) Foot(foot),
            ],
          ),
        ),
      ),
    ),
  );
}

class Foot extends StatelessWidget {
  const Foot(this.children, {super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(20, 10, 20, 14 + MediaQuery.paddingOf(context).bottom * .6),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [for (final (i, c) in children.indexed) ...[if (i > 0) const SizedBox(height: 10), c]],
    ),
  );
}

/// Buttons side by side, the second one wider.
class Pair extends StatelessWidget {
  const Pair(this.a, this.b, {super.key});
  final Widget a, b;
  @override
  Widget build(BuildContext context) => Row(children: [Expanded(child: a), const SizedBox(width: 10), Expanded(flex: 2, child: b)]);
}

class Progress extends StatelessWidget {
  const Progress(this.value, {super.key});
  final double value;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      height: 6,
      decoration: BoxDecoration(color: context.tone.line, borderRadius: BorderRadius.circular(3)),
      alignment: Alignment.centerLeft,
      child: AnimatedFractionallySizedBox(
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        widthFactor: value.clamp(0, 1),
        child: Container(decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(3))),
      ),
    ),
  );
}

/// A small picture of an exercise.
class MovePic extends StatelessWidget {
  const MovePic(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(14),
    child: Image.asset('assets/moves/$id.webp', width: 60, height: 60, excludeFromSemantics: true),
  );
}

Widget gap(double h) => SizedBox(height: h);
Widget h2(BuildContext c, String t) => Padding(padding: const EdgeInsets.only(top: 30, bottom: 12), child: Semantics(header: true, child: Text(t, style: c.h2)));

Future<T?> go<T>(BuildContext c, Widget page) => Navigator.of(c).push<T>(MaterialPageRoute(builder: (_) => page));

Future<T?> ask<T>(BuildContext c, String title, List<Widget> Function(BuildContext c) body) => showModalBottomSheet<T>(
  context: c,
  isScrollControlled: true,
  backgroundColor: c.tone.bg,
  constraints: const BoxConstraints(maxWidth: 560),
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
  builder: (c) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 26, 20, 16 + MediaQuery.viewInsetsOf(c).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [Semantics(header: true, child: Text(title, style: c.h1.copyWith(fontSize: 25))), gap(10), ...body(c)],
      ),
    ),
  ),
);

void toast(BuildContext c, String t) => ScaffoldMessenger.of(c)
  ..clearSnackBars()
  ..showSnackBar(SnackBar(
    content: Text(t, style: TextStyle(color: c.tone.bg, fontFamily: 'Archivo', fontSize: 16)),
    backgroundColor: c.tone.ink,
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    duration: const Duration(milliseconds: 2600),
  ));

/// Sits above the app so that a screen which calls [Watch.on] redraws when saved data changes.
class Watch extends InheritedNotifier<Listenable> {
  const Watch({super.key, required super.notifier, required super.child});
  static void on(BuildContext c) => c.dependOnInheritedWidgetOfExactType<Watch>();
}

/// A line that opens to show more.
class Fold extends StatefulWidget {
  const Fold(this.title, {super.key, required this.child, this.open = false});
  final String title;
  final Widget child;
  final bool open;
  @override
  State<Fold> createState() => _FoldState();
}

class _FoldState extends State<Fold> {
  late bool _open = widget.open;
  @override
  void didUpdateWidget(Fold old) {
    super.didUpdateWidget(old);
    if (old.open && !widget.open) _open = false; // the first set is done, they know it now
  }

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 10),
    decoration: BoxDecoration(color: context.tone.card, borderRadius: BorderRadius.circular(20)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: _open,
          child: Press(
            onTap: () => setState(() => _open = !_open),
            sink: .985,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                Expanded(child: Text(widget.title, style: context.h3)),
                AnimatedRotation(turns: _open ? .5 : 0, duration: const Duration(milliseconds: 220), child: Icon(Icons.expand_more_rounded, color: context.tone.ink)),
              ]),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: _open ? Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 18), child: widget.child) : const SizedBox(width: double.infinity),
        ),
      ],
    ),
  );
}
