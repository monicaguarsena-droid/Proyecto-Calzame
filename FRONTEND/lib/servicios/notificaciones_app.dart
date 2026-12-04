import 'dart:async';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:frontend/models/productoModel.dart';
import 'package:frontend/pantallas/adminpedido.dart';
import 'package:frontend/pantallas/detalle_pedido.dart';
import 'package:frontend/pantallas/editar_producto.dart';
import 'package:frontend/pantallas/pedido.dart';
import 'package:frontend/servicios/carrito_service.dart';
import 'package:frontend/servicios/pedido_service.dart';
import 'package:frontend/servicios/producto_service.dart';

class NotificacionesApp {
  static final FlutterLocalNotificationsPlugin _locales =
      FlutterLocalNotificationsPlugin();
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();
  static final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();
  static StreamSubscription<RemoteMessage>? _suscripcion;
  static Future<void>? _inicializacion;
  static Map<String, dynamic>? _notificacionPendiente;

  static Future<void> inicializar() => _inicializacion ??= kIsWeb
      ? Future<void>.value()
      : _configurarNotificaciones();

  static Future<void> _configurarNotificaciones() async {
    const canal = AndroidNotificationChannel(
      'calzame_notifications',
      'Notificaciones',
      description: 'Notificaciones de pedidos de Calzado Mar&Paz',
      importance: Importance.high,
    );

    await _locales.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: _alTocarNotificacionLocal,
    );
    final detalleInicio = await _locales.getNotificationAppLaunchDetails();
    final payloadInicio = detalleInicio?.notificationResponse?.payload;
    if (detalleInicio?.didNotificationLaunchApp == true &&
        payloadInicio != null &&
        payloadInicio.isNotEmpty) {
      _notificacionPendiente = _decodificarPayload(payloadInicio);
    }

    await _locales
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(canal);

    _suscripcion ??= FirebaseMessaging.onMessage.listen(_mostrar);
    FirebaseMessaging.onMessageOpenedApp.listen(
      (mensaje) => _alTocarNotificacion(mensaje.data),
    );

    final mensajeInicial = await FirebaseMessaging.instance.getInitialMessage();
    if (_notificacionPendiente == null && mensajeInicial != null) {
      _notificacionPendiente = mensajeInicial.data;
    }
  }

  static void procesarNotificacionPendiente() {
    final datos = _notificacionPendiente;
    if (datos == null) return;
    _notificacionPendiente = null;
    _alTocarNotificacion(datos);
  }

  static void _alTocarNotificacionLocal(NotificationResponse respuesta) {
    final payload = respuesta.payload;
    if (payload == null || payload.isEmpty) return;
    _alTocarNotificacion(_decodificarPayload(payload));
  }

  static Map<String, dynamic> _decodificarPayload(String payload) {
    try {
      final datos = jsonDecode(payload);
      if (datos is Map) return Map<String, dynamic>.from(datos);
      throw const FormatException(
        'El contenido de la notificación no es válido.',
      );
    } on FormatException catch (error) {
      _mostrarError(error.message);
      return <String, dynamic>{};
    }
  }

  static void _alTocarNotificacion(Map<String, dynamic> datos) {
    final tipo = datos['tipo']?.toString();
    if (!{
      'pedido_recibido',
      'estado_pedido',
      'nueva_compra',
      'pedido_nuevo',
      'pedido_pendiente',
      'stock_bajo',
    }.contains(tipo)) {
      return;
    }

    if (navigatorKey.currentState == null) {
      _notificacionPendiente = datos;
      return;
    }

    switch (tipo) {
      case 'pedido_recibido':
      case 'estado_pedido':
        unawaited(_abrirDetallePedido(datos));
        return;
      case 'nueva_compra':
      case 'pedido_nuevo':
      case 'pedido_pendiente':
        _abrirPedidosAdmin();
        return;
      case 'stock_bajo':
        unawaited(_abrirProductoStockBajo(datos));
        return;
    }
  }

  static void _abrirPedidosAdmin() {
    navigatorKey.currentState?.pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(builder: (_) => const PedidosAdmin()),
      (_) => false,
    );
  }

  static Future<void> _abrirProductoStockBajo(
    Map<String, dynamic> datos,
  ) async {
    final id = (datos['productoId'] ?? '').toString().trim();
    if (id.isEmpty) {
      _mostrarError(
        'La notificación no contiene el identificador del producto.',
      );
      return;
    }

    try {
      final productos = await ProductoService().obtenerProductos();
      ProductoModel? productoEncontrado;
      for (final producto in productos) {
        if (producto.id == id) {
          productoEncontrado = producto;
          break;
        }
      }
      if (productoEncontrado == null) {
        throw Exception('No se encontró el producto con stock bajo.');
      }

      final producto = productoEncontrado;
      final navigator = navigatorKey.currentState;
      if (navigator == null) {
        _notificacionPendiente = datos;
        return;
      }

      navigator.pushAndRemoveUntil<void>(
        MaterialPageRoute<void>(
          builder: (_) => EditarProductoScreen(
            producto: {
              'id': producto.id,
              'nombre': producto.nombre,
              'categoria': producto.categoria,
              'tipo_calzado': producto.tipoCalzado ?? '',
              'precio': producto.precio,
              'stock': producto.stock,
              'descripcion': producto.descripcion,
              'tallas': producto.tallas,
            },
          ),
        ),
        (_) => false,
      );
    } catch (error) {
      _mostrarError(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  static Future<void> _abrirDetallePedido(Map<String, dynamic> datos) async {
    final id = int.tryParse((datos['pedidoId'] ?? '').toString());
    if (id == null) {
      _mostrarError('La notificación no contiene un número de pedido válido.');
      return;
    }

    try {
      final pedidos = await PedidosService.listarMios();
      PedidoAdminModel? pedidoEncontrado;
      for (final pedido in pedidos) {
        if (pedido.id == id) {
          pedidoEncontrado = pedido;
          break;
        }
      }
      if (pedidoEncontrado == null) {
        throw Exception('No se encontró el pedido #$id en tu historial.');
      }

      final pedido = pedidoEncontrado;
      final detalle = Pedido(
        idPedido: 'ORD-${pedido.id}',
        fechaHora: pedido.fecha ?? DateTime.now(),
        items: pedido.detalles
            .map(
              (item) => ItemCarrito(
                id: '',
                productoId: '',
                imagen: item.imagen,
                titulo: item.producto,
                subtitulo: 'Talla ${item.talla}  •  Color ${item.color}',
                precio: item.precioUnitario,
                talla: item.talla,
                color: item.color,
                cantidad: item.cantidad,
              ),
            )
            .toList(),
        total: pedido.total,
        metodoPago: pedido.metodoPago.isEmpty
            ? 'No registrado'
            : pedido.metodoPago,
        direccion: 'Tienda CalzaMe - Calle Principal #12-34, Garzón, Huila',
        telefono: pedido.celular.isEmpty ? 'No registrado' : pedido.celular,
        nombreCliente: pedido.cliente,
        estado: pedido.estado,
      );

      navigatorKey.currentState?.pushAndRemoveUntil<void>(
        MaterialPageRoute<void>(
          builder: (_) => DetallePedidoScreen(pedido: detalle),
        ),
        (_) => false,
      );
    } catch (error) {
      _mostrarError(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  static void _mostrarError(String mensaje) {
    scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: Colors.red),
    );
    debugPrint('No se pudo abrir el pedido desde la notificación: $mensaje');
  }

  static Future<void> _mostrar(RemoteMessage mensaje) async {
    final notificacion = mensaje.notification;
    if (notificacion == null) return;

    await _locales.show(
      mensaje.hashCode,
      notificacion.title,
      notificacion.body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'calzame_notifications',
          'Notificaciones',
          channelDescription: 'Notificaciones de pedidos de Calzado Mar&Paz',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: jsonEncode(mensaje.data),
    );
  }
}
