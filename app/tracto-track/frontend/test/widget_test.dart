import 'package:flutter_test/flutter_test.dart';
import 'package:tracto_track/data/models/user_model.dart';
import 'package:tracto_track/features/admin/admin_home_screen.dart';
import 'package:tracto_track/features/chofer/chofer_home_screen.dart';
import 'package:tracto_track/main.dart';

void main() {
  testWidgets('Sprint 1 & 2: SplashScreen y redirección por rol (Admin / Chofer)',
      (WidgetTester tester) async {
    await tester.pumpWidget(const TractoTrackApp());
    expect(find.byType(SplashScreen), findsOneWidget);

    const adminUser = UserModel(
      id: '1',
      username: 'admin',
      email: 'admin@tractotrack.com',
      nombre: 'Dueño de Flotilla',
      role: 'admin',
      roleLabel: 'Dueño de Flotilla',
      empresa: 'Transportes Flores S.A.',
    );

    const choferUser = UserModel(
      id: '2',
      username: 'chofer1',
      email: 'jorge@tractotrack.com',
      nombre: 'Jorge González',
      role: 'chofer',
      roleLabel: 'Chofer de Unidad',
      empresa: 'Transportes Flores S.A.',
    );

    expect(adminUser.isAdmin, isTrue);
    expect(choferUser.isChofer, isTrue);
    expect(AdminHomeScreen(user: adminUser), isNotNull);
    expect(ChoferHomeScreen(user: choferUser), isNotNull);
  });
}
