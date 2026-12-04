alter table public.ofertas
    add column if not exists tipo_calzado text;

create index if not exists ofertas_tipo_calzado_activo_idx
    on public.ofertas (tipo_calzado)
    where estado = 'Activo' and tipo_calzado is not null;

notify pgrst, 'reload schema';
