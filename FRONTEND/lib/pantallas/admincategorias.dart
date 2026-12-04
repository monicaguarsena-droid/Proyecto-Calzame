import 'package:flutter/material.dart';
import 'package:frontend/cors/colores.dart'; 
import 'package:frontend/pantallas/admin_ofertas.dart';
import 'package:frontend/pantallas/adminagregarcategoria.dart';
import 'package:frontend/models/productoModel.dart';
import 'package:frontend/servicios/categorias_service.dart';
import 'package:frontend/servicios/producto_service.dart';

class AdminCategorias extends StatefulWidget {
  const AdminCategorias({super.key});

  @override
  State<AdminCategorias> createState() => _AdminCategoriasState();
}

class _AdminCategoriasState extends State<AdminCategorias> {
  int _tabIndex = 0;
  final _ofertasKey = GlobalKey<AdminOfertasPageState>();

  List<dynamic> _categorias = [];
  List<ProductoModel> _productos = [];
  bool _isLoadingList = false;
  String? _errorProductos;

  Future<void> _actualizarDatos() async {
    if (_tabIndex == 0) {
      await _cargarCategorias();
      return;
    }

    final ofertas = _ofertasKey.currentState;
    if (ofertas != null) await ofertas.recargar();
  }

  String _obtenerImagenUrl(String? urlParcial) {
    if (urlParcial == null || urlParcial.isEmpty) return '';
    if (urlParcial.startsWith('http')) return urlParcial;
    
    // Limpiamos cualquier barra o prefijo extra
    final limpia = urlParcial.startsWith('/') ? urlParcial.substring(1) : urlParcial;
    
    // Si la ruta ya contiene 'upload/', reemplazamos o aseguramos la estructura limpia
    if (limpia.startsWith('upload/')) {
      return 'https://res.cloudinary.com/vicsxzqj/image/$limpia';
    }
    
    // Forzamos la estructura oficial de Cloudinary con tipo 'image' y 'upload'
    return 'https://res.cloudinary.com/vicsxzqj/image/upload/$limpia';
  }

  @override
  void initState() {
    super.initState();
    _cargarCategorias();
  }

  // Método para obtener las categorías desde el backend
  Future<void> _cargarCategorias() async {
    setState(() => _isLoadingList = true);
    try {
      final resultado = await CategoriaService.listar();
      List<ProductoModel> productos = [];
      String? errorProductos;
      try {
        productos = await ProductoService().obtenerProductos();
      } catch (error) {
        errorProductos = error.toString().replaceFirst('Exception: ', '');
      }

      if (!mounted) return;
      setState(() {
        _categorias = resultado;
        _productos = productos;
        _errorProductos = errorProductos;
        _isLoadingList = false;
      });
      if (errorProductos != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se pudieron cargar los productos: $errorProductos'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingList = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al cargar categorías: $e'), backgroundColor: Colors.red),
      );
    }
  }

  String _normalizarTipo(String texto) {
    const mapa = {
      'á': 'a',
      'é': 'e',
      'í': 'i',
      'ó': 'o',
      'ú': 'u',
      'ü': 'u',
      'ñ': 'n',
    };
    var resultado = texto.trim().toLowerCase();
    mapa.forEach((caracter, reemplazo) {
      resultado = resultado.replaceAll(caracter, reemplazo);
    });
    return resultado.replaceAll(RegExp(r'\s+'), ' ');
  }

  List<ProductoModel> _productosDelTipo(Map<String, dynamic> categoria) {
    final tipo = _normalizarTipo((categoria['nombre'] ?? '').toString());
    return _productos
        .where(
          (producto) =>
              _normalizarTipo(producto.tipoCalzado ?? '') == tipo,
        )
        .toList();
  }

  String _textoCantidadProductos(Map<String, dynamic> categoria) {
    if (_errorProductos != null) return 'Productos no disponibles';
    final cantidad = _productosDelTipo(categoria).length;
    return '$cantidad ${cantidad == 1 ? 'producto' : 'productos'}';
  }

  String _formatearPrecio(double valor) {
    final entero = valor.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return '\$$entero COP';
  }

  Widget _itemProducto(ProductoModel producto) {
    final imagen = producto.imagenPrincipal;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: imagen.isEmpty
            ? Container(
                width: 52,
                height: 52,
                color: ColoresApp.surfaceVariant,
                child: const Icon(
                  Icons.shopping_bag_outlined,
                  color: ColoresApp.primary,
                ),
              )
            : Image.network(
                imagen,
                width: 52,
                height: 52,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  width: 52,
                  height: 52,
                  color: ColoresApp.surfaceVariant,
                  child: const Icon(
                    Icons.image_not_supported_outlined,
                    color: ColoresApp.primary,
                  ),
                ),
              ),
      ),
      title: Text(
        producto.nombre,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '${_formatearPrecio(producto.precio)} · Stock: ${producto.stock}',
      ),
    );
  }

  // Modal para ver los detalles de la categoría creada
  void _mostrarDetalles(Map<String, dynamic> cat) {
    final productos = _productosDelTipo(cat);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.75,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    cat['nombre'] ?? '',
                    style: const TextStyle(
                      color: ColoresApp.primary,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(
                        Icons.inventory_2_outlined,
                        color: ColoresApp.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _errorProductos == null
                            ? '${productos.length} productos registrados'
                            : 'No se pudieron cargar los productos',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    cat['descripcion'] ?? 'Sin descripción disponible',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  if (_errorProductos != null)
                    Text(
                      'No se pudieron cargar los productos.\n$_errorProductos',
                      style: TextStyle(color: Colors.grey.shade600),
                    )
                  else if (productos.isEmpty)
                    Text(
                      'No hay productos registrados para este tipo de calzado.',
                      style: TextStyle(color: Colors.grey.shade600),
                    )
                  else
                    ...productos.map(_itemProducto),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ColoresApp.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        'Cerrar',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColoresApp.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _actualizarDatos,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              // 1. Cabecera con botón Atrás
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back, color: ColoresApp.primary),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Gestión del Catálogo',
                        style: TextStyle(
                          color: ColoresApp.primary,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Administra categorías y promociones',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 2. Selector de Pestañas (Categorías / Ofertas)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _tabIndex = 0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: _tabIndex == 0 ? ColoresApp.primary : Colors.transparent,
                            borderRadius: BorderRadius.circular(26),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Categorías de Calzado',
                            style: TextStyle(
                              color: _tabIndex == 0 ? Colors.white : ColoresApp.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _tabIndex = 1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: _tabIndex == 1 ? ColoresApp.primary : Colors.transparent,
                            borderRadius: BorderRadius.circular(26),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Ofertas y Banners',
                            style: TextStyle(
                              color: _tabIndex == 1 ? Colors.white : ColoresApp.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 3. Contador y Botón "Agregar categoría"
              if (_tabIndex == 0) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.inventory_2_outlined, color: ColoresApp.primary, size: 20),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${_categorias.length} categorías activas',
                          style: const TextStyle(
                            color: ColoresApp.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    ElevatedButton.icon(
                      onPressed: () async {
                        final resultado = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AdminAgregarCategoria(),
                          ),
                        );
                        
                        if (resultado == true) {
                          _cargarCategorias();
                        }
                      },
                      icon: const Icon(Icons.add, color: Colors.white, size: 18),
                      label: const Text(
                        'Agregar categoría',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ColoresApp.primary,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],

              // 4. Listado, Mensaje Vacío o Indicador de Carga
              _isLoadingList
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 60.0),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: ColoresApp.primary,
                        ),
                      ),
                    )
                  : (_tabIndex == 0
                      ? (_categorias.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.symmetric(vertical: 60.0),
                              child: Center(
                                child: Column(
                                  children: [
                                    Icon(Icons.category_outlined, size: 60, color: Colors.grey.shade400),
                                    const SizedBox(height: 12),
                                    Text(
                                      'No hay categorías registradas',
                                      style: TextStyle(color: Colors.grey.shade600, fontSize: 15, fontWeight: FontWeight.w500),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Presiona "Agregar categoría" para crear una.',
                                      style: TextStyle(color: Colors.grey, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _categorias.length,
                              itemBuilder: (context, index) {
                                  final cat = _categorias[index];
                                  print('📦 OBJETO CATEGORIA COMPLETO: $cat'); // 👈 Esto te dirá el nombre exacto de la llave de la imagen
                                  
                                  final String? imagenUrl = cat['imagen_url']?.toString();

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.02),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      children: [
                                        InkWell(
                                          onTap: () => _mostrarDetalles(cat),
                                          borderRadius: BorderRadius.circular(12),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(vertical: 4.0),
                                            child: Row(
                                              children: [
                                                // 🖼️ IMAGEN DE LA CATEGORÍA CORREGIDA Y VISIBLE
                                                ClipRRect(
                                                  borderRadius: BorderRadius.circular(12),
                                                  child: imagenUrl != null && imagenUrl.isNotEmpty
                                                      ? Image.network(
                                                          _obtenerImagenUrl(imagenUrl),
                                                          width: 60,
                                                          height: 60,
                                                          fit: BoxFit.cover,
                                                          errorBuilder: (context, error, stackTrace) =>
                                                              const Icon(Icons.broken_image, size: 40),
                                                        )
                                                      : Container(
                                                          width: 60,
                                                          height: 60,
                                                          color: Colors.grey.shade200,
                                                          child: const Icon(Icons.category, color: Colors.grey),
                                                        ),
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        cat['nombre'] ?? '',
                                                        style: const TextStyle(
                                                          color: ColoresApp.primary,
                                                          fontWeight: FontWeight.bold,
                                                          fontSize: 16,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 4),
                                                      Text(
                                                        _textoCantidadProductos(cat),
                                                        style: TextStyle(
                                                          color: Colors.grey.shade600,
                                                          fontSize: 12,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                Container(
                                                  padding: const EdgeInsets.all(6),
                                                  decoration: BoxDecoration(
                                                    color: ColoresApp.primary.withOpacity(0.06),
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: const Icon(
                                                    Icons.chevron_right,
                                                    color: ColoresApp.primary,
                                                    size: 20,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: OutlinedButton.icon(
                                                onPressed: () async {
                                                  final resultado = await Navigator.push(
                                                    context,
                                                    MaterialPageRoute(
                                                      builder: (context) => AdminAgregarCategoria(categoria: cat),
                                                    ),
                                                  );
                                                  
                                                  if (resultado == true) {
                                                    _cargarCategorias();
                                                  }
                                                },
                                                icon: const Icon(Icons.edit_outlined, size: 16),
                                                label: const Text('Editar', style: TextStyle(fontSize: 12)),
                                                style: OutlinedButton.styleFrom(
                                                  foregroundColor: ColoresApp.primary,
                                                  side: BorderSide(color: Colors.grey.shade300),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(12),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: OutlinedButton.icon(
                                                onPressed: () async {
                                                  final idCategoria = cat['id']?.toString();
                                                  if (idCategoria == null) return;

                                                  final confirmar = await showDialog<bool>(
                                                    context: context,
                                                    builder: (context) => AlertDialog(
                                                      title: const Text('Eliminar categoría'),
                                                      content: const Text('¿Estás seguro de que deseas eliminar esta categoría?'),
                                                      actions: [
                                                        TextButton(
                                                          onPressed: () => Navigator.pop(context, false),
                                                          child: const Text('Cancelar'),
                                                        ),
                                                        TextButton(
                                                          onPressed: () => Navigator.pop(context, true),
                                                          child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
                                                        ),
                                                      ],
                                                    ),
                                                  );

                                                  if (confirmar != true) return;

                                                  try {
                                                    await CategoriaService.eliminar(id: idCategoria);
                                                    setState(() {
                                                      _categorias.removeAt(index);
                                                    });

                                                    if (!mounted) return;
                                                    ScaffoldMessenger.of(context).showSnackBar(
                                                      const SnackBar(content: Text('Categoría eliminada con éxito'), backgroundColor: Colors.green),
                                                    );
                                                  } catch (e) {
                                                    if (!mounted) return;
                                                    ScaffoldMessenger.of(context).showSnackBar(
                                                      SnackBar(content: Text('Error al eliminar: $e'), backgroundColor: Colors.red),
                                                    );
                                                  }
                                                },
                                                icon: const Icon(Icons.delete_outline, size: 16),
                                                label: const Text('Eliminar', style: TextStyle(fontSize: 12)),
                                                style: OutlinedButton.styleFrom(
                                                  foregroundColor: ColoresApp.primary,
                                                  side: BorderSide(color: Colors.grey.shade300),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(12),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ))
                      : AdminOfertasPage(key: _ofertasKey)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}