import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frontend/cors/colores.dart';
import 'package:frontend/models/productoModel.dart';
import 'package:frontend/servicios/ofertas_service.dart';
import 'package:frontend/servicios/producto_service.dart';
import 'package:image_picker/image_picker.dart';

class AdminOfertasScreen extends StatefulWidget {
  const AdminOfertasScreen({super.key});

  @override
  State<AdminOfertasScreen> createState() => _AdminOfertasScreenState();
}

class _AdminOfertasScreenState extends State<AdminOfertasScreen> {
  final _ofertasKey = GlobalKey<AdminOfertasPageState>();

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: ColoresApp.background,
    appBar: AppBar(
      title: const Text('Ofertas y banners'),
      foregroundColor: ColoresApp.primary,
      backgroundColor: ColoresApp.background,
    ),
    body: SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          await _ofertasKey.currentState?.recargar();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: AdminOfertasPage(key: _ofertasKey),
        ),
      ),
    ),
  );
}

class AdminOfertasPage extends StatefulWidget {
  const AdminOfertasPage({super.key});

  @override
  State<AdminOfertasPage> createState() => AdminOfertasPageState();
}

class AdminOfertasPageState extends State<AdminOfertasPage> {
  late Future<List<dynamic>> _ofertasFuture;

  @override
  void initState() {
    super.initState();
    _cargarOfertas();
  }

  void _cargarOfertas() {
    _ofertasFuture = OfertasService.listar();
  }

  Future<void> recargar() async {
    final ofertas = OfertasService.listar();
    setState(() => _ofertasFuture = ofertas);
    try {
      await ofertas;
    } catch (error) {
      debugPrint(
        'No se pudieron actualizar las ofertas administrativas: $error',
      );
    }
  }

  Future<void> _editarOferta({Map<String, dynamic>? oferta}) async {
    late final List<ProductoModel> productos;
    try {
      productos = await ProductoService().obtenerProductos();
    } catch (error) {
      _mostrarMensaje(
        'No se pudieron cargar los calzados: $error',
        error: true,
      );
      return;
    }
    if (!mounted) return;
    if (productos.isEmpty) {
      _mostrarMensaje(
        'Agrega calzados antes de crear una oferta.',
        error: true,
      );
      return;
    }

    final titulo = TextEditingController(text: oferta?['titulo']?.toString());
    final descuento = TextEditingController(
      text: oferta?['descuento']?.toString(),
    );
    final descripcion = TextEditingController(
      text: oferta?['descripcion']?.toString(),
    );
    final tag = TextEditingController(text: oferta?['tag']?.toString());
    final productoIdActual = oferta?['producto_id']?.toString();
    final tiposCalzado =
        productos
            .map((producto) => (producto.tipoCalzado ?? '').trim())
            .where((tipo) => tipo.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    final tipoCalzadoActual = oferta?['tipo_calzado']?.toString();
    String tipoObjetivo =
        tipoCalzadoActual != null && tipoCalzadoActual.trim().isNotEmpty
        ? 'tipo_calzado'
        : 'producto';
    String? productoSeleccionado =
        productos.any((producto) => producto.id == productoIdActual)
        ? productoIdActual
        : null;
    String? tipoCalzadoSeleccionado = tiposCalzado.contains(tipoCalzadoActual)
        ? tipoCalzadoActual
        : null;

    File? imagen;
    bool guardando = false;
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (modalContext, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(modalContext).viewInsets.bottom + 20,
          ),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    oferta == null ? 'Nueva oferta' : 'Editar oferta',
                    style: const TextStyle(
                      color: ColoresApp.primary,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _selectorImagen(
                    modalContext,
                    imagen: imagen,
                    imagenActual: oferta?['imagen_url']?.toString(),
                    alSeleccionar: (archivo) {
                      if (modalContext.mounted) {
                        setModalState(() {
                          imagen = archivo;
                        });
                      }
                    },
                  ),
                  if (oferta == null && imagen == null)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'Selecciona la foto de la oferta.',
                        style: TextStyle(color: Colors.red, fontSize: 12),
                      ),
                    ),
                  const SizedBox(height: 14),
                  _campo(titulo, 'Título de la oferta', obligatorio: true),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    key: const ValueKey('tipo-objetivo-oferta'),
                    initialValue: tipoObjetivo,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Aplicar oferta a',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'producto',
                        child: Text('Un solo producto'),
                      ),
                      DropdownMenuItem(
                        value: 'tipo_calzado',
                        child: Text('Tipo de calzado'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value == null || !modalContext.mounted) return;
                      setModalState(() {
                        tipoObjetivo = value;
                        productoSeleccionado = null;
                        tipoCalzadoSeleccionado = null;
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  if (tipoObjetivo == 'producto')
                    DropdownButtonFormField<String>(
                      key: const ValueKey('producto-oferta'),
                      initialValue: productoSeleccionado,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Calzado con descuento',
                        border: OutlineInputBorder(),
                      ),
                      items: productos
                          .map(
                            (producto) => DropdownMenuItem(
                              value: producto.id,
                              child: Text(
                                producto.nombre,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (modalContext.mounted) {
                          setModalState(() => productoSeleccionado = value);
                        }
                      },
                      validator: (value) =>
                          tipoObjetivo == 'producto' &&
                              (value == null || value.isEmpty)
                          ? 'Selecciona el calzado de esta oferta'
                          : null,
                    )
                  else
                    DropdownButtonFormField<String>(
                      key: const ValueKey('tipo-calzado-oferta'),
                      initialValue: tipoCalzadoSeleccionado,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Tipo de calzado en oferta',
                        border: OutlineInputBorder(),
                      ),
                      items: tiposCalzado
                          .map(
                            (tipo) => DropdownMenuItem(
                              value: tipo,
                              child: Text(tipo),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (modalContext.mounted) {
                          setModalState(() => tipoCalzadoSeleccionado = value);
                        }
                      },
                      validator: (value) =>
                          tipoObjetivo == 'tipo_calzado' &&
                              (value == null || value.isEmpty)
                          ? 'Selecciona el tipo de calzado de esta oferta'
                          : null,
                    ),
                  const SizedBox(height: 10),
                  _campo(
                    descuento,
                    'Descuento % (Ej. 20)',
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Ingresa el descuento';
                      }
                      final numero = int.tryParse(value);
                      if (numero == null || numero < 1 || numero > 100) {
                        return 'Debe ser un número entre 1 y 100';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  _campo(tag, 'Etiqueta del banner (ej. NUEVA COLECCIÓN)'),
                  const SizedBox(height: 10),
                  _campo(descripcion, 'Descripción', maxLines: 2),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: guardando
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              if (oferta == null && imagen == null) {
                                setModalState(() {});
                                return;
                              }

                              if (modalContext.mounted) {
                                setModalState(() {
                                  guardando = true;
                                });
                              }

                              try {
                                await OfertasService.guardar(
                                  id: oferta?['id']?.toString(),
                                  imagen: imagen,
                                  campos: {
                                    'titulo': titulo.text.trim(),
                                    'descuento': descuento.text.trim(),
                                    'tipo_objetivo': tipoObjetivo,
                                    'producto_id': tipoObjetivo == 'producto'
                                        ? productoSeleccionado
                                        : '',
                                    'tipo_calzado':
                                        tipoObjetivo == 'tipo_calzado'
                                        ? tipoCalzadoSeleccionado
                                        : '',
                                    'tag': tag.text.trim().isEmpty
                                        ? 'OFERTA'
                                        : tag.text.trim(),
                                    'descripcion': descripcion.text.trim(),
                                  },
                                );

                                if (!mounted || !sheetContext.mounted) return;

                                Navigator.pop(sheetContext);
                                setState(() {
                                  _cargarOfertas();
                                });
                                _mostrarMensaje(
                                  oferta == null
                                      ? 'Oferta guardada.'
                                      : 'Oferta actualizada.',
                                );
                              } catch (error) {
                                if (modalContext.mounted) {
                                  setModalState(() {
                                    guardando = false;
                                  });
                                }
                                _mostrarMensaje(error.toString(), error: true);
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ColoresApp.primary,
                        foregroundColor: Colors.white,
                      ),
                      child: guardando
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              oferta == null
                                  ? 'Guardar oferta'
                                  : 'Guardar cambios',
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _selectorImagen(
    BuildContext context, {
    required File? imagen,
    required String? imagenActual,
    required ValueChanged<File> alSeleccionar,
  }) {
    return InkWell(
      onTap: () async {
        final origen = await showModalBottomSheet<ImageSource>(
          context: context,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          builder: (sheetContext) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    'Seleccionar foto de la oferta',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.photo_library_outlined,
                    color: ColoresApp.primary,
                  ),
                  title: const Text('Elegir de la galería'),
                  onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.camera_alt_outlined,
                    color: ColoresApp.primary,
                  ),
                  title: const Text('Tomar con la cámara'),
                  onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
                ),
              ],
            ),
          ),
        );
        if (origen == null || !context.mounted) return;

        try {
          final seleccion = await ImagePicker().pickImage(
            source: origen,
            imageQuality: 85,
          );
          if (seleccion != null && context.mounted) {
            alSeleccionar(File(seleccion.path));
          }
        } catch (error) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('No se pudo seleccionar la imagen: $error'),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 145,
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: ColoresApp.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ColoresApp.border),
        ),
        child: imagen != null
            ? Image.file(imagen, fit: BoxFit.cover)
            : imagenActual != null && imagenActual.isNotEmpty
            ? Image.network(
                imagenActual,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _placeholderImagen(),
              )
            : _placeholderImagen(),
      ),
    );
  }

  Widget _placeholderImagen() => const Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.add_photo_alternate_outlined,
          size: 30,
          color: ColoresApp.primary,
        ),
        SizedBox(height: 6),
        Text('Seleccionar foto de la oferta'),
      ],
    ),
  );

  Widget _campo(
    TextEditingController controller,
    String etiqueta, {
    bool obligatorio = false,
    int maxLines = 1,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
    String? suffixText,
  }) => TextFormField(
    controller: controller,
    maxLines: maxLines,
    keyboardType: keyboardType,
    inputFormatters: inputFormatters,
    decoration: InputDecoration(
      labelText: etiqueta,
      border: const OutlineInputBorder(),
      suffixText: suffixText,
    ),
    validator:
        validator ??
        (value) {
          if (obligatorio && (value == null || value.trim().isEmpty)) {
            return 'Este campo es obligatorio';
          }
          return null;
        },
  );

  void _eliminarOferta(Map<String, dynamic> oferta) {
    () async {
      try {
        await OfertasService.eliminar(id: oferta['id'].toString());
        if (!mounted) return;
        setState(() {
          _cargarOfertas();
        });
        _mostrarMensaje('Oferta eliminada.');
      } catch (error) {
        _mostrarMensaje(error.toString(), error: true);
      }
    }();
  }

  void _mostrarMensaje(String mensaje, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        backgroundColor: error ? Colors.red : Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Ofertas activas',
              style: TextStyle(
                color: ColoresApp.primary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            ElevatedButton.icon(
              onPressed: () => _editarOferta(),
              icon: const Icon(Icons.add),
              label: const Text('Agregar'),
              style: ElevatedButton.styleFrom(
                backgroundColor: ColoresApp.primary,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<dynamic>>(
          future: _ofertasFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Text(
                'No se pudieron cargar las ofertas: ${snapshot.error}',
              );
            }
            final ofertas = snapshot.data ?? [];
            if (ofertas.isEmpty) {
              return const Text('Aún no hay ofertas publicadas.');
            }
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: ofertas.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final oferta = ofertas[index];
                final imagen = oferta['imagen_url']?.toString() ?? '';
                return Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: ColoresApp.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 150,
                        width: double.infinity,
                        color: ColoresApp.background,
                        child: imagen.isEmpty
                            ? _placeholderImagen()
                            : Image.network(
                                imagen,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => _placeholderImagen(),
                              ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              oferta['descuento']?.toString() ?? '',
                              style: const TextStyle(
                                color: ColoresApp.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              oferta['titulo']?.toString() ?? '',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              oferta['tipo_calzado']
                                          ?.toString()
                                          .trim()
                                          .isNotEmpty ==
                                      true
                                  ? 'Tipo de calzado: ${oferta['tipo_calzado']}'
                                  : 'Producto individual',
                              style: const TextStyle(
                                color: ColoresApp.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(oferta['descripcion']?.toString() ?? ''),
                            Row(
                              children: [
                                TextButton.icon(
                                  onPressed: () =>
                                      _editarOferta(oferta: oferta),
                                  icon: const Icon(Icons.edit_outlined),
                                  label: const Text('Editar'),
                                ),
                                TextButton.icon(
                                  onPressed: () => _eliminarOferta(oferta),
                                  icon: const Icon(Icons.delete_outline),
                                  label: const Text('Eliminar'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}
