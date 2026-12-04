import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:login_rive_animation/app_colors.dart';
import 'package:login_rive_animation/firebase_options.dart';
import 'package:login_rive_animation/screens/login_screen.dart';
import 'package:login_rive_animation/supabase_options.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supa;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseOptions);
  await supa.Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  // Tema global: todas las pantallas toman de aquí colores, bordes y botones
  ThemeData _buildTheme() {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          surface: AppColors.background,
        ).copyWith(
          primary: AppColors.primary,
          onPrimary: Colors.white,
          outline: AppColors.ink,
          outlineVariant: const Color(0xFFE8D5DD),
        );

    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide(color: color, width: width),
        );

    // Textos: Nunito (cuerpo, fácil de leer) y Playfair Display (títulos)
    final nunito = GoogleFonts.nunito().fontFamily;
    final playfair = GoogleFonts.playfairDisplay().fontFamily;
    final base = ThemeData(fontFamily: nunito).textTheme;
    TextStyle? title(TextStyle? s) =>
        s?.copyWith(fontFamily: playfair, fontWeight: FontWeight.w700);
    final textTheme = base
        .copyWith(
          displayLarge: title(base.displayLarge),
          displayMedium: title(base.displayMedium),
          displaySmall: title(base.displaySmall),
          headlineLarge: title(base.headlineLarge),
          headlineMedium: title(base.headlineMedium),
          headlineSmall: title(base.headlineSmall),
          titleLarge: title(base.titleLarge),
          titleMedium: title(base.titleMedium),
        )
        .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink);

    return ThemeData(
      colorScheme: scheme,
      fontFamily: nunito,
      textTheme: textTheme,
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: GoogleFonts.playfairDisplay(
          color: AppColors.ink,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      ),
      // Tarjetas azul pastel, planas y muy redondeadas
      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      // Campos blancos tipo pastilla con borde suave
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 16,
        ),
        border: border(scheme.outlineVariant),
        enabledBorder: border(scheme.outlineVariant),
        focusedBorder: border(AppColors.primary, 1.8),
        errorBorder: border(scheme.error),
        focusedErrorBorder: border(scheme.error, 1.8),
      ),
      // Botón principal: azul pastel con texto oscuro
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.ink,
          minimumSize: const Size.fromHeight(50),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          minimumSize: const Size.fromHeight(50),
          shape: const StadiumBorder(),
          side: const BorderSide(color: AppColors.ink),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.primary),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.pink,
        foregroundColor: AppColors.ink,
        elevation: 0,
        shape: StadiumBorder(),
      ),
      // Chips con borde; el seleccionado se pone rosa
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: const BorderSide(color: AppColors.primary),
        backgroundColor: Colors.white,
        selectedColor: AppColors.primary,
        showCheckmark: false,
        labelStyle: TextStyle(
          fontWeight: FontWeight.w600,
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? Colors.white
                : AppColors.ink,
          ),
        ),
      ),
      searchBarTheme: SearchBarThemeData(
        elevation: const WidgetStatePropertyAll(0),
        backgroundColor: const WidgetStatePropertyAll(Colors.white),
        side: WidgetStatePropertyAll(BorderSide(color: scheme.outlineVariant)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Gestor Veterinaria',
      theme: _buildTheme(),
      scrollBehavior: const _NoStretchScrollBehavior(),
      home: const LoginScreen(),
    );
  }
}

class _NoStretchScrollBehavior extends MaterialScrollBehavior {
  const _NoStretchScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}
