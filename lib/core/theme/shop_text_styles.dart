import 'package:flutter/cupertino.dart';
import 'package:google_fonts/google_fonts.dart';

import 'shop_colors.dart';

class ShopTextStyles {
  static TextStyle body({
    double size = 14,
    FontWeight weight = FontWeight.w500,
  }) {
    return GoogleFonts.dmSans(
      fontSize: size,
      fontWeight: weight,
      color: ShopColors.textPrimary,
      height: 1.3,
    );
  }

  static TextStyle title({
    double size = 18,
    FontWeight weight = FontWeight.w700,
  }) {
    return GoogleFonts.dmSans(
      fontSize: size,
      fontWeight: weight,
      color: ShopColors.textPrimary,
      height: 1.2,
    );
  }

  static TextStyle number({
    double size = 20,
    FontWeight weight = FontWeight.w700,
  }) {
    return GoogleFonts.spaceGrotesk(
      fontSize: size,
      fontWeight: weight,
      color: ShopColors.textPrimary,
      height: 1.1,
    );
  }

  static TextStyle caption({
    double size = 12,
    FontWeight weight = FontWeight.w500,
  }) {
    return GoogleFonts.dmSans(
      fontSize: size,
      fontWeight: weight,
      color: ShopColors.textSecondary,
      height: 1.2,
    );
  }
}
