import 'package:flutter/material.dart';

const ink = Color(0xff22193d);
const violet = Color(0xff5c35ce);
const canvas = Color(0xfff8f6ff);
const lilac = Color(0xffeee8ff);
const muted = Color(0xff655a78);
const line = Color(0xffe6dff1);
const lime = Color(0xffe7fb94);
const coral = Color(0xffffc3ad);
const green = Color(0xff28604a);

ThemeData weTimeTheme() => ThemeData(
  useMaterial3: true,
  fontFamily: 'Manrope',
  colorScheme: ColorScheme.fromSeed(seedColor: violet).copyWith(
    primary: violet,
    onPrimary: Colors.white,
    surface: Colors.white,
    onSurface: ink,
    error: const Color(0xffa53142),
  ),
  scaffoldBackgroundColor: canvas,
  textTheme: const TextTheme(
    headlineLarge: TextStyle(
      fontFamily: 'Space Grotesk',
      fontSize: 40,
      height: 1.02,
      letterSpacing: -1.8,
      fontWeight: FontWeight.w700,
    ),
    headlineMedium: TextStyle(
      fontFamily: 'Space Grotesk',
      fontSize: 32,
      height: 1.08,
      letterSpacing: -1.1,
      fontWeight: FontWeight.w700,
    ),
    titleLarge: TextStyle(
      fontFamily: 'Space Grotesk',
      fontSize: 24,
      letterSpacing: -.5,
      fontWeight: FontWeight.w700,
    ),
    titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
    bodyLarge: TextStyle(fontSize: 16, height: 1.45),
    bodyMedium: TextStyle(fontSize: 14, height: 1.4),
    labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
  ).apply(bodyColor: ink, displayColor: ink),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: const BorderSide(color: line),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: const BorderSide(color: line),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(48, 52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
    ),
  ),
  snackBarTheme: SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: ink,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  ),
);

class Brand extends StatelessWidget {
  const Brand({super.key});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: violet,
          borderRadius: BorderRadius.circular(11),
        ),
        child: const Center(child: StarMark(size: 19, color: lime)),
      ),
      const SizedBox(width: 9),
      const Text(
        'WeTime',
        style: TextStyle(
          fontFamily: 'Space Grotesk',
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: -1.25,
        ),
      ),
    ],
  );
}

class StarMark extends StatelessWidget {
  const StarMark({required this.size, required this.color, super.key});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _StarPainter(color));
}

class _StarPainter extends CustomPainter {
  const _StarPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final n = size.width;
    final p = Path()
      ..moveTo(n * .5, 0)
      ..quadraticBezierTo(n * .57, n * .43, n, n * .5)
      ..quadraticBezierTo(n * .57, n * .57, n * .5, n)
      ..quadraticBezierTo(n * .43, n * .57, 0, n * .5)
      ..quadraticBezierTo(n * .43, n * .43, n * .5, 0)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_StarPainter oldDelegate) => color != oldDelegate.color;
}
