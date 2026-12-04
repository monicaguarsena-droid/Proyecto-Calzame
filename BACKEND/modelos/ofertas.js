import { supabase } from '../config/supabase.js';

export const OfertaModel = {
    async getAll() {
        const { data, error } = await supabase
            .from('ofertas')
            .select('*')
            .order('created_at', { ascending: false });

        if (error) throw error;
        return data;
    },

    async getActivasPorProductos(productos) {
        if (productos.length === 0) return [];
        const { data, error } = await supabase
            .from('ofertas')
            .select('producto_id, tipo_calzado, descuento')
            .eq('estado', 'Activo');

        if (error) throw error;
        const productoIds = new Set(productos.map((producto) => String(producto.id)));
        const tiposCalzado = new Set(
            productos
                .map((producto) => String(producto.TipoCalzado ?? '').trim().toLowerCase())
                .filter(Boolean)
        );
        return (data ?? []).filter((oferta) =>
            productoIds.has(String(oferta.producto_id)) ||
            tiposCalzado.has(String(oferta.tipo_calzado ?? '').trim().toLowerCase())
        );
    },

    async create(ofertaData) {
        const { data, error } = await supabase
            .from('ofertas')
            .insert([ofertaData])
            .select()
            .single();

        if (error) throw error;
        return data;
    },

    async update(id, cambios) {
        const { data, error } = await supabase
            .from('ofertas')
            .update(cambios)
            .eq('id', id)
            .select()
            .single();

        if (error) throw error;
        return data;
    },

    async delete(id) {
        const { data, error } = await supabase
            .from('ofertas')
            .delete()
            .eq('id', id)
            .select()
            .single();

        if (error) throw error;
        return data;
    }
};