class ShopBreakpoints {
  static const double mobile = 600;
  static const double tablet = 1024;
}

bool isTablet(double width) =>
    width >= ShopBreakpoints.mobile && width < ShopBreakpoints.tablet;

bool isDesktop(double width) => width >= ShopBreakpoints.tablet;
