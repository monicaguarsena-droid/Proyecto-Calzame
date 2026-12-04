import 'package:flutter/material.dart';
import 'package:frontend/cors/colores.dart';
import 'package:frontend/componentes/imagen_catalogo_placeholder.dart';
import 'package:frontend/models/productoModel.dart';
import 'package:frontend/pantallas/compra.dart';
import 'package:frontend/pantallas/home.dart';
import 'package:frontend/pantallas/favoritos.dart';
import 'package:frontend/pantallas/perfil.dart';
import 'package:frontend/pantallas/producto.dart';
import 'package:frontend/pantallas/inicio_sesion.dart';
import 'package:frontend/servicios/carrito_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

export 'package:frontend/servicios/carrito_service.dart';

class CarritoScreen extends StatefulWidget {
  const CarritoScreen({super.key});

  @override
  State<CarritoScreen> createState() => _CarritoScreenState();
}

class _CarritoScreenState extends State<CarritoScreen> {
  final int _tab = 1;
  bool _cargando = true;
  String? _errorCarga;

  @override
  void initState() {
    super.initState();
    _cargarCarrito();
  }

  Future<void> _cargarCarrito() async {
    setState(() {
      _cargando = true;
      _errorCarga = null;
    });
    try {
      await CarritoService.cargarCarrito();
      if (mounted) setState(() => _cargando = false);
    } catch (error) {
      if (mounted) {
        setState(() {
          _cargando = false;
          _errorCarga = error.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  Future<void> _eliminarItem(ItemCarrito item) async {
    try {
      await CarritoService.eliminar(item);
      if (mounted) setState(() {});
    } catch (error) {
      _mostrarError(error);
    }
  }

  Future<void> _cambiarCantidad(ItemCarrito item, int cantidad) async {
    if (cantidad < 1) {
      await _eliminarItem(item);
      return;
    }
    try {
      await CarritoService.actualizarCantidad(item, cantidad);
      if (mounted) setState(() {});
    } catch (error) {
      _mostrarError(error);
    }
  }

  void _mostrarError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error.toString().replaceFirst('Exception: ', '')),
        backgroundColor: Colors.red,
      ),
    );
  }

  /// Vuelve a la pantalla anterior; si no hay ninguna (se llegó con pushReplacement
  /// desde la barra inferior), va al inicio en vez de cerrar la única pantalla.
  void _volver() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const Home()),
      );
    }
  }

  void _onItemTapped(int index) {
    if (index == _tab) return;

    if (index == 0) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const Home()),
      );
    } else if (index == 2) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const FavoritosScreen()),
      );
    } else if (index == 3) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const PerfilScreen()),
      );
    }
  }

  double get _totalGeneral {
    return CarritoService.itemsCarrito.fold(
      0,
      (sum, item) => sum + (item.precio * item.cantidad),
    );
  }

  double get _ahorroTotal {
    return CarritoService.itemsCarrito.fold(
      0,
      (sum, item) => sum + ((item.precioOriginal - item.precio) * item.cantidad),
    );
  }

  Future<Widget> _compraTrasIniciarSesion() async {
    final items = await CarritoService.cargarCarrito();
    if (items.isEmpty) {
      throw Exception('Tu carrito está vacío.');
    }

    final total = items.fold<double>(
      0,
      (suma, item) => suma + item.precio * item.cantidad,
    );
    return CompraScreen(items: List.of(items), total: total);
  }

  Future<void> _procederAlPago() async {
    if (CarritoService.itemsCarrito.isEmpty) return;

    final preferencias = await SharedPreferences.getInstance();
    final token =
        preferencias.getString('token') ?? preferencias.getString('jwt_token');
    if (!mounted) return;

    if (token == null || token.trim().isEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => Login(
            paginaDespuesDeLogin: _compraTrasIniciarSesion,
          ),
        ),
      );
      return;
    }

    try {
      final pagina = await _compraTrasIniciarSesion();
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => pagina),
      );
    } catch (error) {
      _mostrarError(error);
    }
  }

  /// Abre el detalle con el producto real; si no se encontró, arma uno básico.
  void _abrirDetalle(ItemCarrito item) {
    final producto =
        item.producto ??
        ProductoModel(
          id: item.productoId,
          nombre: item.titulo,
          descripcion: item.subtitulo,
          precio: item.precio,
          imagenes: [item.imagen],
          categoria: '',
          stock: 0,
          tallas: [item.talla],
          colores: const [],
        );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetalleProductoScreen(producto: producto),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColoresApp.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              _header(context),
              const SizedBox(height: 16),
              _subHeader(),
              const SizedBox(height: 16),
              Expanded(
                child: _cargando
                    ? const Center(child: CircularProgressIndicator())
                    : _errorCarga != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _errorCarga!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: ColoresApp.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextButton(
                              onPressed: _cargarCarrito,
                              child: const Text('Reintentar'),
                            ),
                          ],
                        ),
                      )
                    : CarritoService.itemsCarrito.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(
                              Icons.shopping_cart_outlined,
                              size: 64,
                              color: ColoresApp.textSecondary,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'Tu carrito está vacío',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: ColoresApp.primary,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Agrega productos desde el inicio, categorías o favoritos.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: ColoresApp.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        itemCount: CarritoService.itemsCarrito.length,
                        itemBuilder: (context, index) {
                          final item = CarritoService.itemsCarrito[index];
                          return _tarjetaCarritoItem(item);
                        },
                      ),
              ),
              if (!_cargando &&
                  _errorCarga == null &&
                  CarritoService.itemsCarrito.isNotEmpty) ...[
                const SizedBox(height: 12),
                _seccionResumen(),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: _nav(),
    );
  }

  Widget _header(BuildContext context) {
    return Row(
      children: [
        InkWell(
          onTap: _volver,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.arrow_back,
              color: ColoresApp.primary,
              size: 20,
            ),
          ),
        ),
        const SizedBox(width: 12),
        const Text(
          'CARRITO DE COMPRAS',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: ColoresApp.primary,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _subHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Productos agregados',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: ColoresApp.primary,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: ColoresApp.primary.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '${CarritoService.itemsCarrito.length} items',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: ColoresApp.primary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _tarjetaCarritoItem(ItemCarrito item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ColoresApp.border),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _abrirDetalle(item),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: item.imagen.startsWith('http')
                      ? Image.network(
                          item.imagen,
                          width: 85,
                          height: 85,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 85,
                            height: 85,
                            color: ColoresApp.surfaceVariant,
                            child: imagenCatalogoPlaceholder(
                              width: 85,
                              height: 85,
                            ),
                          ),
                        )
                      : imagenCatalogoPlaceholder(width: 85, height: 85),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: ColoresApp.primary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.subtitulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: ColoresApp.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Talla: ${item.talla}  |  Color: ${item.color}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: ColoresApp.primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (item.descuentoPorcentaje > 0) ...[
                        Row(
                          children: [
                            Text(
                              '\$${(item.precioOriginal * item.cantidad).toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: ColoresApp.textSecondary,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${item.descuentoPorcentaje}% OFF',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: ColoresApp.success,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                      ],
                      Text(
                        '\$${(item.precio * item.cantidad).toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: ColoresApp.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 20,
                        color: ColoresApp.error,
                      ),
                      onPressed: () {
                        _eliminarItem(item);
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        InkWell(
                          onTap: () =>
                              _cambiarCantidad(item, item.cantidad - 1),
                          child: Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              border: Border.all(color: ColoresApp.border),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(Icons.remove, size: 13),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            '${item.cantidad}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: CarritoService.puedeIncrementar(item)
                              ? () => _cambiarCantidad(item, item.cantidad + 1)
                              : null,
                          child: Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: CarritoService.puedeIncrementar(item)
                                    ? ColoresApp.border
                                    : Colors.grey.shade300,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(
                              Icons.add,
                              size: 13,
                              color: CarritoService.puedeIncrementar(item)
                                  ? null
                                  : Colors.grey,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _seccionResumen() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ColoresApp.border),
      ),
      child: Column(
        children: [
          if (_ahorroTotal > 0) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Descuento aplicado:',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: ColoresApp.success,
                  ),
                ),
                Text(
                  '-\$${_ahorroTotal.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: ColoresApp.success,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total a pagar:',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: ColoresApp.textSecondary,
                ),
              ),
              Text(
                '\$${_totalGeneral.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: ColoresApp.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _procederAlPago,
              style: ElevatedButton.styleFrom(
                backgroundColor: ColoresApp.primary,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Proceder al pago',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _nav() {
    const items = [
      (Icons.home_outlined, Icons.home, 'Inicio'),
      (Icons.shopping_cart_outlined, Icons.shopping_cart, 'Carrito'),
      (Icons.favorite_border, Icons.favorite, 'Favoritos'),
      (Icons.person_outline, Icons.person, 'Cuenta'),
    ];

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: ColoresApp.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: ColoresApp.border),
        ),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: InkWell(
                  onTap: () => _onItemTapped(i),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      i == 1
                          ? Badge(
                              isLabelVisible: CarritoService.cantidadTotal > 0,
                              label: Text(
                                '${CarritoService.cantidadTotal}',
                              ),
                              backgroundColor: ColoresApp.primary,
                              textColor: Colors.white,
                              child: Icon(
                                _tab == i ? items[i].$2 : items[i].$1,
                                size: 22,
                                color: _tab == i
                                    ? ColoresApp.primary
                                    : ColoresApp.textSecondary,
                              ),
                            )
                          : Icon(
                              _tab == i ? items[i].$2 : items[i].$1,
                              size: 22,
                              color: _tab == i
                                  ? ColoresApp.primary
                                  : ColoresApp.textSecondary,
                            ),
                      const SizedBox(height: 2),
                      Text(
                        items[i].$3,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: _tab == i
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: _tab == i
                              ? ColoresApp.primary
                              : ColoresApp.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
