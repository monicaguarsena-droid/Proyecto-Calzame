import {
    agregarAlCarrito,
    obtenerCarritoPorUsuario,
    actualizarCantidadCarrito,
    eliminarItemCarrito,
    vaciarCarritoUsuario
} from '../modelos/carrito.js';
import { supabase } from '../config/supabase.js';

// El carrito se asocia al id del usuario (usuarios.id), que nunca es nulo.
// La cédula puede ser NULL (por ejemplo, usuarios registrados con Google).
const usuarioCarritoId = (req) =>
    req.usuario?.id ?? req.usuario?.userId ?? req.usuario?.usuario_id;

const validarStockDisponible = async ({ usuarioId, productoId, cantidad, itemId }) => {
    const { data: carrito, error: errorCarrito } =
        await obtenerCarritoPorUsuario(usuarioId);
    if (errorCarrito) {
        return { error: 'Error al consultar el carrito', detalle: errorCarrito.message, status: 500 };
    }

    const itemActual = itemId === undefined
        ? null
        : carrito?.find((item) => String(item.id) === String(itemId));
    if (itemId !== undefined && !itemActual) {
        return { error: 'No se encontró el producto en el carrito', status: 404 };
    }
    const esAumento = itemId === undefined || cantidad > Number(itemActual.cantidad);

    const idProducto = productoId ?? itemActual.producto_id;
    const { data: producto, error: errorProducto } = await supabase
        .from('Productos')
        .select('Precio, Stock')
        .eq('id', idProducto)
        .maybeSingle();
    if (errorProducto) {
        return { error: 'Error al consultar el producto', detalle: errorProducto.message, status: 500 };
    }
    if (!producto) {
        return { error: 'No se encontró el producto seleccionado', status: 404 };
    }

    const cantidadEnCarrito = (carrito ?? []).reduce((total, item) => {
        if (
            String(item.producto_id) !== String(idProducto) ||
            (itemId !== undefined && String(item.id) === String(itemId))
        ) {
            return total;
        }
        return total + Number(item.cantidad);
    }, 0);
    const stock = Number(producto.Stock) || 0;
    if (stock <= 0 && esAumento) {
        return { error: 'Este producto está agotado.', status: 409 };
    }
    if (cantidadEnCarrito + cantidad > stock && esAumento) {
        const disponible = Math.max(0, stock - cantidadEnCarrito);
        return {
            error: disponible > 0
                ? `Solo quedan ${disponible} pares disponibles.`
                : 'Ya agregaste al carrito todo el stock disponible.',
            status: 409
        };
    }

    return { producto };
};

export const postItemCarrito = async (req, res) => {
    try {
        const { producto_id, cantidad = 1, talla = 'Única', color = 'Único' } = req.body;
        const productoIdNumero = Number(producto_id);
        const cantidadNumero = Number(cantidad);

        if (!Number.isInteger(productoIdNumero) || !Number.isInteger(cantidadNumero) || cantidadNumero < 1) {
            return res.status(400).json({ error: 'El producto y una cantidad válida son obligatorios' });
        }

        const usuarioId = usuarioCarritoId(req);
        if (usuarioId === undefined || usuarioId === null || usuarioId === '') {
            console.error('❌ Carrito: el token no trae el id del usuario. req.usuario =', req.usuario);
            return res.status(401).json({ error: 'No se pudo identificar al usuario desde el token' });
        }

        const validacionStock = await validarStockDisponible({
            usuarioId,
            productoId: productoIdNumero,
            cantidad: cantidadNumero
        });
        if (validacionStock.error) {
            return res.status(validacionStock.status).json({
                error: validacionStock.error,
                ...(validacionStock.detalle ? { detalle: validacionStock.detalle } : {})
            });
        }

        const { data, error, actualizado } = await agregarAlCarrito({
            usuario_id: usuarioId,
            producto_id: productoIdNumero,
            cantidad: cantidadNumero,
            precio: Number(validacionStock.producto.Precio),
            talla,
            color
        });
        if (error) {
            console.error('❌ Carrito: falló el guardado. usuario_id =', usuarioId, '| error =', error);
            return res.status(500).json({ error: 'Error al agregar producto al carrito', detalle: error.message });
        }

        // 200 si ya existía el mismo producto/talla/color y se sumó la cantidad; 201 si es nuevo
        return res
            .status(actualizado ? 200 : 201)
            .json({ message: 'Producto agregado al carrito', item: data });
    } catch (error) {
        console.error('❌ Carrito: error inesperado', error);
        return res.status(500).json({ error: error.message });
    }
};

export const getCarritoUsuario = async (req, res) => {
    try {
        const { data, error } = await obtenerCarritoPorUsuario(usuarioCarritoId(req));
        if (error) {
            console.error('❌ Carrito: error al obtener', error);
            return res.status(500).json({ error: 'Error al obtener el carrito', detalle: error.message });
        }
        return res.status(200).json({ carrito: data ?? [] });
    } catch (error) {
        return res.status(500).json({ error: error.message });
    }
};

export const putItemCarrito = async (req, res) => {
    try {
        const cantidad = Number(req.body.cantidad);
        if (!Number.isInteger(cantidad) || cantidad < 1) {
            return res.status(400).json({ error: 'La cantidad debe ser un entero mayor que cero' });
        }
        const usuarioId = usuarioCarritoId(req);
        const validacionStock = await validarStockDisponible({
            usuarioId,
            cantidad,
            itemId: req.params.id
        });
        if (validacionStock.error) {
            return res.status(validacionStock.status).json({
                error: validacionStock.error,
                ...(validacionStock.detalle ? { detalle: validacionStock.detalle } : {})
            });
        }
        const { data, error } = await actualizarCantidadCarrito(
            req.params.id,
            usuarioId,
            cantidad
        );
        if (error) {
            return res.status(500).json({ error: 'Error al actualizar la cantidad', detalle: error.message });
        }
        if (!data) return res.status(404).json({ error: 'No se encontró el producto en el carrito' });
        return res.status(200).json({ item: data });
    } catch (error) {
        return res.status(500).json({ error: error.message });
    }
};

export const deleteItemCarrito = async (req, res) => {
    try {
        const { data, error } = await eliminarItemCarrito(
            req.params.id,
            usuarioCarritoId(req)
        );
        if (error) {
            return res.status(500).json({ error: 'Error al eliminar el producto del carrito', detalle: error.message });
        }
        if (!data) return res.status(404).json({ error: 'No se encontró el producto en el carrito' });
        return res.status(200).json({ message: 'Producto eliminado del carrito' });
    } catch (error) {
        return res.status(500).json({ error: error.message });
    }
};

export const deleteCarritoUsuario = async (req, res) => {
    try {
        const { error } = await vaciarCarritoUsuario(usuarioCarritoId(req));
        if (error) {
            return res.status(500).json({ error: 'Error al vaciar el carrito', detalle: error.message });
        }
        return res.status(200).json({ message: 'Carrito vaciado' });
    } catch (error) {
        return res.status(500).json({ error: error.message });
    }
};