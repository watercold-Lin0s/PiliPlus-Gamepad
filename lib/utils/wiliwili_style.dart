// ignore_for_file: prefer_const_constructors, unnecessary_const
import 'package:material_ui/material_ui.dart';

/// wiliwili 风格视觉规范（仅样式，不触碰业务/网络/账号逻辑）
abstract final class WiliStyle {
  static const Color pink = Color(0xFFFB7299);
  static const Color pinkDeep = Color(0xFFE85C88);
  static const Color cyan = Color(0xFF2FB6EC);

  static const Color darkCanvas = Color(0xFF1A1A1D);
  static const Color darkSurface = Color(0xFF242428);
  static const Color darkSurfaceLow = Color(0xFF1F1F23);
  static const Color darkSurfaceHigh = Color(0xFF2E2E34);

  static const Color lightCanvas = Color(0xFFF4F4F7);
  static const Color lightSurface = Color(0xFFFFFFFF);

  static const double radius = 12;
  static const double smallRadius = 8;

  static ColorScheme scheme(ColorScheme base) {
    final dark = base.brightness == Brightness.dark;
    return base.copyWith(
      primary: pink,
      onPrimary: Colors.white,
      primaryContainer: dark ? const Color(0x3DFB7299) : const Color(0xFFFCE4EC),
      onPrimaryContainer: dark ? const Color(0xFFFFD6E3) : const Color(0xFF8C2B4F),
      secondary: cyan,
      onSecondary: Colors.white,
      secondaryContainer: dark ? const Color(0x332FB6EC) : const Color(0xFFDFF4FD),
      onSecondaryContainer: dark ? const Color(0xFFCDEEFF) : const Color(0xFF124963),
      tertiary: pinkDeep,
      onTertiary: Colors.white,
      surface: dark ? darkSurface : lightSurface,
      onSurface: dark ? const Color(0xFFF0F0F3) : const Color(0xFF1C1C20),
      surfaceTint: pink,
      surfaceContainerLowest: dark ? darkCanvas : lightSurface,
      surfaceContainerLow: dark ? darkSurfaceLow : const Color(0xFFFAFAFC),
      surfaceContainer: dark ? darkSurface : lightSurface,
      surfaceContainerHigh: dark ? darkSurfaceHigh : const Color(0xFFF1F1F5),
      surfaceContainerHighest: dark ? const Color(0xFF383840) : const Color(0xFFE8E8EE),
      onSurfaceVariant: dark ? const Color(0xFFB4B4C0) : const Color(0xFF5F5F6B),
      outline: dark ? const Color(0xFF45454E) : const Color(0xFFD6D6DE),
      outlineVariant: dark ? const Color(0xFF34343B) : const Color(0xFFE8E8EE),
      error: const Color(0xFFF05E7A),
    );
  }

  static ThemeData apply(ThemeData base) {
    final scheme = base.colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final canvas = dark ? darkCanvas : lightCanvas;
    final surface = scheme.surface;
    final onSurface = scheme.onSurface;
    final muted = scheme.onSurfaceVariant;
    const border = Radius.circular(radius);

    return base.copyWith(
      scaffoldBackgroundColor: canvas,
      canvasColor: canvas,
      focusColor: pink.withValues(alpha: 0.14),
      hoverColor: pink.withValues(alpha: 0.08),
      splashColor: pink.withValues(alpha: 0.16),
      highlightColor: cyan.withValues(alpha: 0.1),
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 0,
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: onSurface,
        ),
        iconTheme: IconThemeData(color: onSurface, size: 22),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainer,
        surfaceTintColor: const Color(0x00000000),
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(border)),
        clipBehavior: Clip.antiAlias,
      ),
      tabBarTheme: TabBarThemeData(
        indicator: const UnderlineTabIndicator(
          borderSide: BorderSide(color: pink, width: 3),
          insets: EdgeInsets.symmetric(horizontal: 18),
        ),
        indicatorSize: TabBarIndicatorSize.label,
        labelColor: pink,
        unselectedLabelColor: muted,
        labelStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
        dividerColor: scheme.outlineVariant.withValues(alpha: 0.5),
        overlayColor: WidgetStatePropertyAll(pink.withValues(alpha: 0.1)),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: surface,
        selectedIconTheme: const IconThemeData(color: pink, size: 26),
        unselectedIconTheme: IconThemeData(color: muted, size: 23),
        selectedLabelTextStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: pink),
        unselectedLabelTextStyle: TextStyle(fontSize: 12, color: muted),
        indicatorColor: pink.withValues(alpha: 0.14),
        indicatorShape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
        useIndicator: true,
        elevation: 0,
      ),
      navigationDrawerTheme: NavigationDrawerThemeData(
        backgroundColor: surface,
        indicatorColor: pink.withValues(alpha: 0.16),
        indicatorShape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
          fontSize: 13,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w400,
          color: states.contains(WidgetState.selected) ? pink : muted,
        )),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? pink : muted,
          size: 24,
        )),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: pink.withValues(alpha: 0.16),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? pink : muted,
          size: 24,
        )),
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w400,
          color: states.contains(WidgetState.selected) ? pink : muted,
        )),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: pink,
        unselectedItemColor: muted,
        selectedIconTheme: const IconThemeData(size: 24),
        unselectedIconTheme: const IconThemeData(size: 22),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: pink,
          foregroundColor: Colors.white,
          disabledBackgroundColor: pink.withValues(alpha: 0.35),
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(smallRadius))),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: pink,
          side: BorderSide(color: pink.withValues(alpha: 0.6)),
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(smallRadius))),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: pink,
          overlayColor: pink.withValues(alpha: 0.1),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        selectedColor: pink.withValues(alpha: dark ? 0.22 : 0.14),
        side: BorderSide(color: scheme.outlineVariant),
        labelStyle: TextStyle(fontSize: 13, color: onSurface),
        checkmarkColor: pink,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(smallRadius))),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        hintStyle: TextStyle(fontSize: 14, color: muted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: const BorderSide(color: cyan, width: 2),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.6),
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: onSurface),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(smallRadius))),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: dark ? const Color(0xE6383840) : const Color(0xE6505058),
          borderRadius: const BorderRadius.all(Radius.circular(6)),
        ),
        textStyle: const TextStyle(fontSize: 12, color: Colors.white),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: muted,
        titleTextStyle: TextStyle(fontSize: 15, color: onSurface),
        subtitleTextStyle: TextStyle(fontSize: 12, color: muted),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(smallRadius))),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? Colors.white : muted),
        trackColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? pink : scheme.surfaceContainerHighest),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: pink,
        thumbColor: pink,
        overlayColor: pink.withValues(alpha: 0.15),
        inactiveTrackColor: scheme.surfaceContainerHighest,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: pink),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: pink,
        foregroundColor: Colors.white,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
      ),
    );
  }
}
