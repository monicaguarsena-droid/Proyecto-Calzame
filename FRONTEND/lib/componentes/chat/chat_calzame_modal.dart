import 'package:flutter/material.dart';
import 'package:frontend/cors/colores.dart';
import 'package:frontend/models/productoModel.dart';
import 'package:frontend/pantallas/producto.dart';
import 'package:frontend/servicios/producto_service.dart';
import '../../servicios/chat_calzame_service.dart';
import 'chat_header.dart';
import 'chat_burbujas.dart';
import 'chat_input_field.dart';

class ChatCalzameModal extends StatefulWidget {
  const ChatCalzameModal({super.key});

  @override
  State<ChatCalzameModal> createState() => _ChatCalzameModalState();
}

class _ChatCalzameModalState extends State<ChatCalzameModal> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<Map<String, dynamic>> _mensajes = [
    {
      'role': 'bot',
      'text':
          '¡Hola! Soy Calzado Mar&Paz. Puedo ayudarte con nuestros productos, tallas, precios, disponibilidad y ubicación. ¿Qué te gustaría saber?',
    },
  ];

  bool _cargando = false;

  void _enviarMensaje() async {
    final texto = _controller.text.trim();
    if (texto.isEmpty || _cargando) return;

    _controller.clear();
    final categoria = _categoriaSolicitada(texto);
    setState(() {
      _mensajes.add({'role': 'user', 'text': texto});
      _cargando = true;
    });

    _scrollHaciaAbajo();

    if (categoria != null) {
      await _cargarProductosCategoria(categoria);
      return;
    }

    if (_esConsultaGeneralDeProductos(texto)) {
      setState(() {
        _mensajes.add({
          'role': 'bot',
          'type': 'categories',
          'text': '¿Qué categoría de calzado quieres ver?',
        });
        _cargando = false;
      });
      _scrollHaciaAbajo();
      return;
    }

    final respuesta = await ChatCalzameService.enviarMensaje(texto);

    if (mounted) {
      setState(() {
        _mensajes.add({'role': 'bot', 'text': respuesta});
        _cargando = false;
      });
      _scrollHaciaAbajo();
    }
  }

  String _normalizar(String texto) => texto
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u')
      .replaceAll('ñ', 'n');

  String? _categoriaSolicitada(String texto) {
    final normalizado = _normalizar(texto);
    if (RegExp(r'\b(dama|mujer|femenin[oa]s?)\b').hasMatch(normalizado)) {
      return 'Dama';
    }
    if (RegExp(
      r'\b(caballero|hombre|masculin[oa]s?)\b',
    ).hasMatch(normalizado)) {
      return 'Caballero';
    }
    if (RegExp(r'\b(ninas?|ninos?|infantil(?:es)?)\b').hasMatch(normalizado)) {
      return 'Niñas';
    }
    return null;
  }

  bool _esConsultaGeneralDeProductos(String texto) {
    final normalizado = _normalizar(texto);
    final preguntaPorProductos = RegExp(
      r'\b(calzado|zapatos?|productos?|catalogo)\b',
    ).hasMatch(normalizado);
    final consultaGeneral = RegExp(
      r'\b(que|cuales|catalogo|todos?|ver|mostrar|hay|tienen|tiene|tienes|ofrecen|venden|disponibles)\b',
    ).hasMatch(normalizado);
    final consultaEspecifica = RegExp(
      r'\b(precio|talla|color|stock|descripcion|oferta)\b',
    ).hasMatch(normalizado);
    return preguntaPorProductos && consultaGeneral && !consultaEspecifica;
  }

  Future<void> _cargarProductosCategoria(String categoria) async {
    List<ProductoModel> productos;
    try {
      final catalogo = await ProductoService().obtenerProductos();
      final categoriaNormalizada = _normalizar(categoria);
      productos = catalogo.where((producto) {
        final valor = _normalizar(producto.categoria.trim());
        if (categoriaNormalizada == 'ninas') {
          return const {
            'infantil',
            'nina',
            'ninas',
            'nino',
            'ninos',
          }.contains(valor);
        }
        return valor == categoriaNormalizada;
      }).toList();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _mensajes.add({
          'role': 'bot',
          'text': 'No pude cargar los productos de $categoria: $error',
        });
        _cargando = false;
      });
      _scrollHaciaAbajo();
      return;
    }

    if (!mounted) return;
    setState(() {
      _mensajes.add({
        'role': 'bot',
        'text': productos.isEmpty
            ? 'No hay calzado disponible en la categoría $categoria.'
            : 'Estos son los productos disponibles en $categoria:',
      });
      if (productos.isNotEmpty) {
        _mensajes.add({
          'role': 'bot',
          'type': 'products',
          'products': productos,
        });
      }
      _cargando = false;
    });
    _scrollHaciaAbajo();
  }

  void _seleccionarCategoria(String categoria) {
    if (_cargando) return;
    setState(() {
      _mensajes.add({'role': 'user', 'text': categoria});
      _cargando = true;
    });
    _scrollHaciaAbajo();
    _cargarProductosCategoria(categoria);
  }

  void _abrirProducto(ProductoModel producto) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DetalleProductoScreen(producto: producto),
      ),
    );
  }

  Widget _construirMensaje(Map<String, dynamic> item) {
    if (item['type'] == 'categories') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ChatBurbuja(texto: item['text'] as String, esUsuario: false),
          Padding(
            padding: const EdgeInsets.only(bottom: 12, left: 4),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['Dama', 'Caballero', 'Niñas']
                  .map(
                    (categoria) => ActionChip(
                      label: Text(categoria),
                      onPressed: _cargando
                          ? null
                          : () => _seleccionarCategoria(categoria),
                      backgroundColor: ColoresApp.surface,
                      side: const BorderSide(color: ColoresApp.border),
                      labelStyle: const TextStyle(
                        color: ColoresApp.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      );
    }

    if (item['type'] == 'products') {
      final productos = item['products'] as List<ProductoModel>;
      return Column(
        children: productos
            .map(
              (producto) => _ChatProductoCard(
                producto: producto,
                onTap: () => _abrirProducto(producto),
              ),
            )
            .toList(),
      );
    }

    return ChatBurbuja(
      texto: item['text'] as String,
      esUsuario: item['role'] == 'user',
    );
  }

  void _scrollHaciaAbajo() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      margin: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: ColoresApp.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          const ChatHeader(),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _mensajes.length,
              itemBuilder: (context, index) {
                final item = _mensajes[index];
                return _construirMensaje(item);
              },
            ),
          ),
          if (_cargando)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: ColoresApp.primary,
                    ),
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Calzado Mar&Paz está respondiendo...',
                    style: TextStyle(
                      color: ColoresApp.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ChatInputField(
            controller: _controller,
            cargando: _cargando,
            onEnviar: _enviarMensaje,
          ),
        ],
      ),
    );
  }
}

class _ChatProductoCard extends StatelessWidget {
  final ProductoModel producto;
  final VoidCallback onTap;

  const _ChatProductoCard({required this.producto, required this.onTap});

  String _precio(double valor) {
    final entero = valor.toStringAsFixed(0);
    final agrupado = entero.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return '\$$agrupado COP';
  }

  @override
  Widget build(BuildContext context) {
    final colores = producto.colores.map((color) => color.color).join(', ');
    final tallas = producto.tallas.join(', ');
    final imagen = producto.imagenPrincipal;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: ColoresApp.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: ColoresApp.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: imagen.isEmpty
                        ? Container(
                            width: 82,
                            height: 82,
                            color: ColoresApp.surfaceVariant,
                            child: const Icon(
                              Icons.shopping_bag_outlined,
                              color: ColoresApp.primary,
                            ),
                          )
                        : Image.network(
                            imagen,
                            width: 82,
                            height: 82,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              width: 82,
                              height: 82,
                              color: ColoresApp.surfaceVariant,
                              child: const Icon(
                                Icons.image_not_supported_outlined,
                                color: ColoresApp.primary,
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          producto.nombre,
                          style: const TextStyle(
                            color: ColoresApp.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _precio(producto.precio),
                          style: const TextStyle(
                            color: ColoresApp.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          [
                            producto.categoria,
                            if ((producto.tipoCalzado ?? '').trim().isNotEmpty)
                              producto.tipoCalzado!.trim(),
                          ].join(' · '),
                          style: const TextStyle(
                            color: ColoresApp.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                producto.descripcion.isEmpty
                    ? 'Sin descripción'
                    : producto.descripcion,
                style: const TextStyle(
                  color: ColoresApp.textPrimary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Tallas: ${tallas.isEmpty ? 'No especificadas' : tallas}',
                style: const TextStyle(
                  color: ColoresApp.textSecondary,
                  fontSize: 12,
                ),
              ),
              Text(
                'Colores: ${colores.isEmpty ? 'No especificados' : colores}',
                style: const TextStyle(
                  color: ColoresApp.textSecondary,
                  fontSize: 12,
                ),
              ),
              Text(
                'Disponibles: ${producto.stock}',
                style: const TextStyle(
                  color: ColoresApp.textSecondary,
                  fontSize: 12,
                ),
              ),
              const Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Toca para ver el producto',
                  style: TextStyle(
                    color: ColoresApp.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
