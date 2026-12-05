import 'package:flutter/material.dart';

/// Renkler referans ekran görüntülerinden örneklendi.
/// Açık ve karanlık tema aynı tasarım dilini paylaşır; [dark] uygulama
/// kökünde sistem/kullanıcı tercihine göre ayarlanır.
class C {
  static bool dark = false;
  static Color get page => dark ? const Color(0xFF0E0D12) : const Color(0xFFFBFAFD);
  static Color get ink => dark ? const Color(0xFFF2F0F7) : const Color(0xFF0B0A0F);
  static Color get label => dark ? const Color(0xFFA68BFF) : const Color(0xFF6D4ECF);
  static Color get grey => dark ? const Color(0xFF9D9AA8) : const Color(0xFF8A8890);
  static Color get greyLight => dark ? const Color(0xFF6E6B78) : const Color(0xFFB4B2B9);
  static const navTop = Color(0xFFBDA7FA);
  static const navBase = Color(0xFFAC91FA);
  static Color get accent => dark ? const Color(0xFF9479FF) : const Color(0xFF784CF9);
  static Color get panel => dark ? const Color(0xFF1C1B22) : const Color(0xFFF2F1F6);
  /// Beyaz yüzeyler (giriş kutuları, yuvarlak düğmeler)
  static Color get surface => dark ? const Color(0xFF1C1B22) : Colors.white;
  /// Siyah ana düğmeler
  static Color get button => dark ? const Color(0xFF34313F) : Colors.black;
  static Color get line => dark ? const Color(0xFF2A2931) : const Color(0xFFE9E8EE);
}

/// Malzeme paletleri: aydınlık, ana renk, koyu kenar, sedef ışığı, zemin gölgesi.
class Pal {
  final Color light, base, dark, sheen, shadow;
  final double sheenStrength;
  const Pal(this.light, this.base, this.dark, this.sheen, this.shadow,
      {this.sheenStrength = 0.5});

  static const purple = Pal(Color(0xFF6C51A8), Color(0xFF554090),
      Color(0xFF34245E), Color(0xFFC6B4F2), Color(0xFF9C86E8),
      sheenStrength: 0.42);
  static const purpleBand = Pal(Color(0xFF6A51A0), Color(0xFF4C3585),
      Color(0xFF3A2770), Color(0xFFB9A6F0), Color(0xFF9C86E8));
  static const red = Pal(Color(0xFF8E3E7E), Color(0xFF6E2462),
      Color(0xFF3E0F38), Color(0xFFE3A6D6), Color(0xFFD69BC9),
      sheenStrength: 0.35);
  static const gold = Pal(Color(0xFFA483C9), Color(0xFF7F5CAE),
      Color(0xFF3F2766), Color(0xFFE3D2F7), Color(0xFFB79BDD));
  static const goldBand = Pal(Color(0xFFA88AE8), Color(0xFF8E6FD8),
      Color(0xFF6C51B8), Color(0xFFE6DCFF), Color(0xFFC2AEF3),
      sheenStrength: 0.3);
  static const redBand = Pal(Color(0xFFB867B8), Color(0xFF9C4FA3),
      Color(0xFF7A3584), Color(0xFFF0C2F0), Color(0xFFE0A9E6),
      sheenStrength: 0.3);
  static const greenBand = Pal(Color(0xFF7E78E0), Color(0xFF6460C8),
      Color(0xFF4A45A6), Color(0xFFD2D0FF), Color(0xFFADA9F0),
      sheenStrength: 0.3);
  static const green = Pal(Color(0xFF5F57B0), Color(0xFF463F93),
      Color(0xFF27215E), Color(0xFFC9C4F2), Color(0xFF9C95DD));
  static const blue = Pal(Color(0xFF8E8FD6), Color(0xFF7071BF),
      Color(0xFF474890), Color(0xFFD8D9FA), Color(0xFFA9AAE6));
  static const navy = Pal(Color(0xFF43397E), Color(0xFF2F2763),
      Color(0xFF1A143D), Color(0xFF9C90D8), Color(0xFF8C80CC));
  static const deepGreen = Pal(Color(0xFF6E4A9E), Color(0xFF553480),
      Color(0xFF301B4E), Color(0xFFC7B1EA), Color(0xFFA68ED6));
  static const pink = Pal(Color(0xFFD9B6E8), Color(0xFFC79BDD),
      Color(0xFFA57CC0), Color(0xFFF3E3FB), Color(0xFFD8BCEB));
  static const lilac = Pal(Color(0xFF8E6BC9), Color(0xFF6C51B0),
      Color(0xFF4A378A), Color(0xFFCDBBF5), Color(0xFFB09CEB));
  static const ochre = Pal(Color(0xFFA27BB8), Color(0xFF85609E),
      Color(0xFF5E3F78), Color(0xFFE7D2F2), Color(0xFFC9AEDB));
  static const rose = Pal(Color(0xFFB576C7), Color(0xFF9558AB),
      Color(0xFF5A2C70), Color(0xFFEBC6F5), Color(0xFFD9A8E8));
  static const amber = Pal(Color(0xFF9A8CC8), Color(0xFF7A6AAE),
      Color(0xFF45397A), Color(0xFFDDD5F5), Color(0xFFB9AEE3));
  static const plum = Pal(Color(0xFF9A5BA8), Color(0xFF7B3E8E),
      Color(0xFF4A1F5B), Color(0xFFE5BDEB), Color(0xFFDDA8E6));
  static const charcoal = Pal(Color(0xFF26252B), Color(0xFF1D1C22),
      Color(0xFF141318), Color(0xFF3A3940), Color(0xFFB9B8BE),
      sheenStrength: 0.12);
}

class T {
  static const _sans = 'Figtree';
  static const _disp = 'InterTight';
  static const _mono = 'PlexMono';

  static TextStyle get sectionLabel => TextStyle(
      fontFamily: _sans,
      fontWeight: FontWeight.w800,
      fontSize: 9.4,
      letterSpacing: 0.15,
      color: C.label,
      height: 1.2);
  static TextStyle get display => TextStyle(
      fontFamily: _disp,
      fontWeight: FontWeight.w900,
      fontSize: 30.5,
      letterSpacing: -0.6,
      height: 1.1,
      color: C.ink);
  static TextStyle get monoTitle => TextStyle(
      fontFamily: _mono,
      fontWeight: FontWeight.w500,
      fontSize: 19.2,
      letterSpacing: 0.15,
      height: 1.2,
      color: C.ink);
  static TextStyle get monoTitleBold => TextStyle(
      fontFamily: _mono,
      fontWeight: FontWeight.w700,
      fontSize: 19.2,
      letterSpacing: 0.15,
      height: 1.2,
      color: C.ink);
  static TextStyle get monoCard => TextStyle(
      fontFamily: _mono,
      fontWeight: FontWeight.w500,
      fontSize: 14,
      letterSpacing: 0.2,
      color: Colors.white);
  static TextStyle get tabLabel => TextStyle(
      fontFamily: _mono,
      fontWeight: FontWeight.w700,
      fontSize: 10.5,
      letterSpacing: 2.2,
      color: Colors.white);
  static TextStyle get cardBody => TextStyle(
      fontFamily: _disp,
      fontWeight: FontWeight.w800,
      fontSize: 18.4,
      height: 1.38,
      letterSpacing: -0.05,
      color: Colors.white);
  static TextStyle get body => TextStyle(
      fontFamily: _sans,
      fontWeight: FontWeight.w400,
      fontSize: 12.8,
      height: 1.4,
      color: C.grey);
  static TextStyle get small => TextStyle(
      fontFamily: _sans,
      fontWeight: FontWeight.w400,
      fontSize: 9.4,
      color: Colors.white70);
  static TextStyle get bandKicker => TextStyle(
      fontFamily: _sans,
      fontWeight: FontWeight.w800,
      fontSize: 8.6,
      letterSpacing: 1.1,
      color: Color(0xCCFFFFFF));
  static TextStyle get bandTitle => TextStyle(
      fontFamily: _sans,
      fontWeight: FontWeight.w700,
      fontSize: 13.8,
      letterSpacing: -0.1,
      color: Colors.white);
  static TextStyle get bandSub => TextStyle(
      fontFamily: _sans,
      fontWeight: FontWeight.w400,
      fontSize: 10.6,
      color: Color(0xE6FFFFFF));
  static TextStyle get heading => TextStyle(
      fontFamily: _sans,
      fontWeight: FontWeight.w700,
      fontSize: 14.6,
      letterSpacing: -0.1,
      color: C.ink);
  static TextStyle get nav => TextStyle(
      fontFamily: _sans,
      fontWeight: FontWeight.w500,
      fontSize: 13.4,
      color: Colors.white);
}
