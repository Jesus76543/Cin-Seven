import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/app.dart';
import 'package:mobile/core/motion/cinema_motion.dart';
import 'package:mobile/widgets/cinema_loader.dart';
import 'package:mobile/widgets/cinema_projector_navbar.dart';
import 'package:mobile/widgets/cinema_skeletons.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
    'CinSevenApp renders clean AppBar, Taquilla/Dulcería flow and Mi Cine tab',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(
        const CinSevenApp(
          skipNetworkInit: true,
          showIntroOnStart: false,
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      // Projector navbar with renamed 4th tab "Mi Cine"
      expect(find.byType(CinemaProjectorNavbar), findsOneWidget);
      expect(find.byIcon(Icons.search), findsOneWidget);
      expect(find.text('Explorar'), findsOneWidget);
      expect(find.text('Taquilla'), findsOneWidget);
      expect(find.text('Mi lista'), findsOneWidget);
      expect(find.text('Mi Cine'), findsOneWidget);

      // Taquilla has Cartelera y preventa + Dulcería
      await tester.tap(find.text('Taquilla'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Cartelera y preventa'), findsOneWidget);
      expect(find.text('Dulcería'), findsOneWidget);

      // Open Dulcería -> Categories menu -> scroll & tap Palomitas
      await tester.tap(find.text('Dulcería'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.drag(find.text('Dulcería'), const Offset(0, -240));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Palomitas'), findsOneWidget);
      await tester.tap(find.text('Palomitas'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Palomitas clásicas'), findsOneWidget);

      // Switch to Mi Cine (Mis boletos, Club, Acerca de)
      await tester.tap(find.text('Mi Cine'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Mis boletos'), findsOneWidget);
      expect(find.text('Club'), findsOneWidget);
      expect(find.text('Acerca de'), findsOneWidget);

      await tester.tap(find.text('Club'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('CIN SEVEN · CLUB'), findsOneWidget);
    },
  );

  testWidgets(
    'Reduced motion settles cleanly with skeletons, check and 35mm loader',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    HeroBannerSkeleton(),
                    SizedBox(height: 12),
                    CinemaFilmReelLoader(label: 'Cargando carrete…'),
                    SizedBox(height: 12),
                    AnimatedCinemaCheck(),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Cargando carrete…'), findsOneWidget);
    },
  );
}
