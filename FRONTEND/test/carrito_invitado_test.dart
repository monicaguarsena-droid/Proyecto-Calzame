import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/pantallas/carrito.dart';
import 'package:frontend/models/productoModel.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    CarritoService.itemsCarrito.clear();
    await CarritoService.cargarCarrito();
  });

  test('permite gestionar el carrito sin iniciar sesión', () async {
    await CarritoService.agregarProducto(
      productoId: '42',
      imagen: '',
      titulo: 'Sandalia',
      subtitulo: 'Dama',
      precioStr: '25000',
      talla: '37',
      color: 'Negro',
    );
    await CarritoService.agregarProducto(
      productoId: '42',
      imagen: '',
      titulo: 'Sandalia',
      subtitulo: 'Dama',
      precioStr: '25000',
      talla: '37',
      color: 'Negro',
    );
    await CarritoService.agregarProducto(
      productoId: '42',
      imagen: '',
      titulo: 'Sandalia',
      subtitulo: 'Dama',
      precioStr: '25000',
      talla: '38',
      color: 'Negro',
    );

    expect(CarritoService.itemsCarrito, hasLength(2));
    expect(CarritoService.itemsCarrito.first.cantidad, 2);

    await CarritoService.actualizarCantidad(
      CarritoService.itemsCarrito.first,
      3,
    );
    await CarritoService.eliminar(CarritoService.itemsCarrito.last);

    expect(CarritoService.itemsCarrito, hasLength(1));
    expect(CarritoService.itemsCarrito.single.cantidad, 3);

    await CarritoService.vaciar();
    expect(CarritoService.itemsCarrito, isEmpty);
  });

  test('no permite agregar más pares que el stock disponible', () async {
    final producto = ProductoModel(
      id: '42',
      nombre: 'Sandalia',
      categoria: 'Dama',
      precio: 25000,
      stock: 1,
      descripcion: '',
      tallas: ['37'],
      imagenes: const [],
      colores: const [],
    );

    await CarritoService.agregarProducto(
      productoId: producto.id,
      imagen: '',
      titulo: producto.nombre,
      subtitulo: 'Dama',
      precioStr: '25000',
      talla: '37',
      producto: producto,
    );

    await expectLater(
      CarritoService.agregarProducto(
        productoId: producto.id,
        imagen: '',
        titulo: producto.nombre,
        subtitulo: 'Dama',
        precioStr: '25000',
        talla: '37',
        producto: producto,
      ),
      throwsA(isA<Exception>()),
    );
    await expectLater(
      CarritoService.actualizarCantidad(
        CarritoService.itemsCarrito.single,
        2,
      ),
      throwsA(isA<Exception>()),
    );
    expect(CarritoService.itemsCarrito.single.cantidad, 1);
  });

  testWidgets('pide iniciar sesión al confirmar una compra invitada', (
    tester,
  ) async {
    await CarritoService.agregarProducto(
      productoId: '42',
      imagen: '',
      titulo: 'Sandalia',
      subtitulo: 'Dama',
      precioStr: '25000',
    );

    await tester.pumpWidget(const MaterialApp(home: CarritoScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Proceder al pago'));
    await tester.pumpAndSettle();

    expect(find.text('¡Bienvenido!'), findsOneWidget);
  });
}
