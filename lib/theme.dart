import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const Color kNavyDark = Color(0xFF1B2431);
const Color kNavy = Color(0xFF2D3B4D);
const Color kNavyLight = Color(0xFF4A5E7A);
const Color kBlue = Color(0xFF5B8AC7);
const Color kInk = Color(0xFF14201C);
const Color kBg = Color(0xFFEEF1EA);
const Color kFilled = Color(0xFFD9F2E0);
const Color kFilledBorder = Color(0xFF8CCFA0);
const Color kEmpty = Color(0xFFFBDEDB);
const Color kEmptyBorder = Color(0xFFE8A29B);
const String kBody = 'Barlow';
const String kCond = 'BarlowCondensed';

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    fontFamily: kBody,
    scaffoldBackgroundColor: kBg,
    colorScheme: ColorScheme.fromSeed(seedColor: kNavy, primary: kNavy, secondary: kBlue),
  );
}

class AppHeader extends StatelessWidget {
  final String title;
  final String sub;
  final bool tall;
  final VoidCallback? onBack;

  const AppHeader({super.key, required this.title, required this.sub, this.tall = false, this.onBack});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      alignment: Alignment.bottomLeft,
      constraints: BoxConstraints(minHeight: tall ? 200 : 92),
      padding: EdgeInsets.fromLTRB(onBack == null ? 22 : 6, top + 14, 22, 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: [kNavyDark, kNavy, kNavyLight]),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (onBack != null)
            IconButton(onPressed: onBack, icon: const Icon(Icons.arrow_back, color: Colors.white)),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(sub.toUpperCase(),
                    style: const TextStyle(
                        fontFamily: kBody, fontWeight: FontWeight.w600, fontSize: 13, letterSpacing: 1.8, color: Colors.white)),
                Text(title.toUpperCase(),
                    style: TextStyle(
                        fontFamily: kCond,
                        fontWeight: FontWeight.w700,
                        fontSize: tall ? 40 : 28,
                        letterSpacing: 1.4,
                        color: Colors.white,
                        height: 1.05)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Image.asset('assets/logo.png', height: tall ? 60 : 36, fit: BoxFit.contain),
        ],
      ),
    );
  }
}

/// Header + scrolling, width-limited body used by every screen.
class PageShell extends StatelessWidget {
  final String title;
  final String sub;
  final bool tall;
  final VoidCallback? onBack;
  final List<Widget> children;

  const PageShell({
    super.key,
    required this.title,
    required this.sub,
    required this.children,
    this.tall = false,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final spaced = <Widget>[];
    for (final c in children) {
      spaced.add(c);
      spaced.add(const SizedBox(height: 14));
    }
    return Scaffold(
      body: Column(
        children: [
          AppHeader(title: title, sub: sub, tall: tall, onBack: onBack),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 40), children: spaced),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum FieldKind { text, time, date, number }

/// Text box that is pale red while empty and pale green once something is typed.
class ColorField extends StatefulWidget {
  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final FieldKind kind;
  final int maxLines;

  const ColorField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.kind = FieldKind.text,
    this.maxLines = 1,
  });

  @override
  State<ColorField> createState() => _ColorFieldState();
}

class _ColorFieldState extends State<ColorField> {
  late final TextEditingController _c = TextEditingController(text: widget.value);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filled = _c.text.trim().isNotEmpty;
    final border = filled ? kFilledBorder : kEmptyBorder;
    OutlineInputBorder ob(Color c, double w) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c, width: w));
    TextInputType type = TextInputType.text;
    List<TextInputFormatter> formatters = [];
    if (widget.kind == FieldKind.time) {
      type = TextInputType.number;
      formatters = [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)];
    } else if (widget.kind == FieldKind.date) {
      type = TextInputType.number;
      formatters = [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)];
    } else if (widget.kind == FieldKind.number) {
      type = const TextInputType.numberWithOptions(decimal: true);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label.toUpperCase(),
            style: const TextStyle(
                fontFamily: kBody, fontWeight: FontWeight.w600, fontSize: 12, letterSpacing: 0.9, color: Color(0xFF4B5D55))),
        const SizedBox(height: 6),
        TextField(
          controller: _c,
          keyboardType: widget.maxLines > 1 ? TextInputType.multiline : type,
          inputFormatters: formatters,
          maxLines: widget.maxLines,
          minLines: 1,
          style: const TextStyle(fontFamily: kBody, fontWeight: FontWeight.w500, fontSize: 17, color: kInk),
          onChanged: (v) {
            widget.onChanged(v);
            setState(() {});
          },
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: filled ? kFilled : kEmpty,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            enabledBorder: ob(border, 1.5),
            focusedBorder: ob(kNavy, 2),
            border: ob(border, 1.5),
          ),
        ),
      ],
    );
  }
}

/// kind: 0 = dark green, 1 = amber, 2 = outline
class BigButton extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final int kind;

  const BigButton({super.key, required this.text, required this.onTap, this.kind = 0});

  @override
  Widget build(BuildContext context) {
    final bg = kind == 1 ? kBlue : (kind == 2 ? Colors.white : kNavy);
    final fg = kind == 2 ? kNavy : Colors.white;
    return SizedBox(
      height: 54,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: kind == 2 ? const BorderSide(color: kNavy, width: 2) : BorderSide.none,
          ),
        ),
        child: Text(text.toUpperCase(),
            style: const TextStyle(fontFamily: kCond, fontWeight: FontWeight.w700, fontSize: 19, letterSpacing: 1.1)),
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Text(text.toUpperCase(),
              style: const TextStyle(
                  fontFamily: kCond, fontWeight: FontWeight.w700, fontSize: 15, letterSpacing: 2.1, color: kNavy)),
          const SizedBox(width: 10),
          const Expanded(child: Divider(thickness: 2, color: Color(0xFFCFD9D2))),
        ],
      ),
    );
  }
}

class EntryCard extends StatelessWidget {
  final String chip;
  final String text;
  final Color chipColor;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const EntryCard({
    super.key,
    required this.chip,
    required this.text,
    required this.onTap,
    this.onDelete,
    this.chipColor = kBlue,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 2,
      shadowColor: const Color(0x3314201C),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 6, 10),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: chipColor, borderRadius: BorderRadius.circular(999)),
                child: Text(chip.toUpperCase(),
                    style: const TextStyle(
                        fontFamily: kCond, fontWeight: FontWeight.w700, fontSize: 13, letterSpacing: 1.2, color: Colors.white)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: kBody, fontWeight: FontWeight.w600, fontSize: 17, color: kInk)),
              ),
              if (onDelete != null)
                IconButton(onPressed: onDelete, icon: const Icon(Icons.delete_outline, color: Color(0xFF8A3B33))),
            ],
          ),
        ),
      ),
    );
  }
}
