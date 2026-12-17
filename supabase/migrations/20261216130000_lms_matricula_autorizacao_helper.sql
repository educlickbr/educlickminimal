-- A checagem inicial da RPC em lote atravessava a RLS de aca_matricula e,
-- por sua vez, as policies de user_expandido. Mantemos a RPC de conteúdos
-- como SECURITY INVOKER e isolamos somente essa decisão booleana em um helper
-- sem retorno de dados.
create or replace function public.lms_matricula_autorizada(
    p_id_matricula uuid,
    p_id_programa uuid,
    p_id_entidade uuid
) returns boolean
language sql
stable
security definer
set search_path to 'public', 'pg_temp'
as $function$
    select auth.uid() is not null
       and exists (
           select 1
           from public.aca_matricula as m
           where m.id = p_id_matricula
             and m.id_programa = p_id_programa
             and m.id_entidade = p_id_entidade
             and m.id_usuario = public.lms_user_expandido_id()
       );
$function$;

revoke all on function public.lms_matricula_autorizada(uuid, uuid, uuid)
    from public, anon, service_role;
grant execute on function public.lms_matricula_autorizada(uuid, uuid, uuid)
    to authenticated;

create or replace function public.lms_get_conteudos_do_aluno_lote(
    p_id_programa uuid, p_id_entidade uuid, p_id_matricula uuid, p_escopos jsonb
) returns jsonb
language plpgsql security invoker
set search_path to 'public', 'pg_temp'
as $function$
declare
    v_resultado jsonb;
begin
    if not public.lms_matricula_autorizada(
        p_id_matricula, p_id_programa, p_id_entidade
    ) then
        return jsonb_build_object('success', false, 'code', 'ACESSO_NEGADO', 'message', 'Acesso negado');
    end if;
    if jsonb_typeof(p_escopos) is distinct from 'array' then
        return jsonb_build_object('success', false, 'code', 'ESCOPOS_INVALIDOS', 'message', 'Escopos inválidos');
    end if;
    if jsonb_array_length(p_escopos) > 200 then
        return jsonb_build_object('success', false, 'code', 'ESCOPOS_INVALIDOS', 'message', 'Escopos inválidos');
    end if;
    if exists (
        select 1 from jsonb_array_elements(p_escopos) e
        where jsonb_typeof(e) is distinct from 'object'
          or e->>'tipo' not in ('programa','area','componente','modulo','ciclo','calendario')
          or e->>'tipo' is null or e->>'id' is null or e->>'chave' is null
    ) or (select count(*) <> count(distinct e->>'chave') from jsonb_array_elements(p_escopos) e) then
        return jsonb_build_object('success', false, 'code', 'ESCOPOS_INVALIDOS', 'message', 'Escopos inválidos');
    end if;

    with escopos as materialized (
        select e->>'chave' as chave, e->>'tipo' as tipo, (e->>'id')::uuid as id
        from jsonb_array_elements(p_escopos) e
    ), operacionais as materialized (
        select e.chave, op.*
        from escopos e
        join public.lms_conteudo_operacional op on op.id_entidade = p_id_entidade
          and (op.id_programa = p_id_programa
            or (op.id_programa is null
              and exists (select 1 from public.lms_conteudo item where item.id = op.id_conteudo and item.tipo = 'avaliacao')
              and (op.id_ciclo in (select cp.id_ciclo from public.aca_ciclo_programa cp where cp.id_programa = p_id_programa)
                or op.id_calendario in (select cal.id from public.aca_calendario cal join public.aca_ciclo_programa cp on cp.id_ciclo = cal.id_ciclo where cp.id_programa = p_id_programa))))
          and ((e.tipo = 'programa' and op.id_area is null and op.id_componente is null and op.id_modulo is null and op.id_ciclo is null and op.id_calendario is null)
            or (e.tipo = 'area' and op.id_area = e.id)
            or (e.tipo = 'componente' and op.id_componente = e.id)
            or (e.tipo = 'modulo' and op.id_modulo = e.id)
            or (e.tipo = 'ciclo' and op.id_ciclo = e.id)
            or (e.tipo = 'calendario' and op.id_calendario = e.id))
    ), fonte as (
        select op.chave, case when c.tipo = 'avaliacao' then op.id else null::uuid end as id_conteudo_operacional,
               op.id_conteudo, c.titulo, c.tipo, c.descricao, c.id_arquivo, c.url,
               op.ativo, op.data_disponivel, op.data_entrega_limite, op.duracao_minutos, op.tentativas_permitidas, 0 as prioridade
        from operacionais op join public.lms_conteudo c on c.id = op.id_conteudo
        union all
        select e.chave, null::uuid, d.id_conteudo, c.titulo, c.tipo, c.descricao, c.id_arquivo, c.url,
               true, null::timestamptz, null::timestamptz, null::integer, null::integer, 1
        from escopos e
        join public.lms_distribuicao d on d.id_entidade = p_id_entidade
          and ((e.tipo = 'area' and d.id_area = e.id) or (e.tipo = 'componente' and d.id_componente = e.id) or (e.tipo = 'modulo' and d.id_modulo = e.id))
        join public.lms_conteudo c on c.id = d.id_conteudo
        where c.tipo <> 'avaliacao' or not exists (
            select 1 from operacionais op where op.chave = e.chave and op.id_conteudo = d.id_conteudo and op.ativo = true
        )
    ), conteudos_escopo as materialized (
        select distinct on (chave,id_conteudo,id_conteudo_operacional) * from fonte
        order by chave,id_conteudo,id_conteudo_operacional,prioridade
    ), agrupados as (
        select ce.chave, jsonb_agg(jsonb_build_object(
            'id_conteudo',ce.id_conteudo,'id_conteudo_operacional',ce.id_conteudo_operacional,
            'titulo',ce.titulo,'tipo',ce.tipo,'descricao',ce.descricao,'id_arquivo',ce.id_arquivo,'url',ce.url,
            'status_visibilidade',case when ce.data_disponivel is not null and ce.data_disponivel > now() then 'agendado'
                when ce.tipo in ('atividade','avaliacao') and ce.data_entrega_limite is not null and ce.data_entrega_limite < now() then 'prazo_encerrado'
                else 'disponivel' end,
            'data_disponivel',ce.data_disponivel,'data_entrega_limite',ce.data_entrega_limite,
            'duracao_minutos',ce.duracao_minutos,'tentativas_permitidas',ce.tentativas_permitidas,
            'atividade_status',atividade.status,'atividade_nota',atividade.nota,'atividade_tentativa',atividade.tentativa,
            'atividade_texto',atividade.texto_resposta,'atividade_arquivo',atividade.id_arquivo_envio,
            'avaliacao_status',avaliacao.status,'avaliacao_nota',avaliacao.nota_total,'avaliacao_tentativa',avaliacao.tentativa,
            'concluido',case when ce.tipo = 'avaliacao' then coalesce(avaliacao.status in ('entregue','corrigido'),false) else coalesce(progresso.concluido,false) end
        ) order by ce.titulo) as conteudos
        from conteudos_escopo ce
        left join lateral (
            select status,nota,tentativa,texto_resposta,id_arquivo_envio from public.lms_submissao_atividade
            where id_conteudo = ce.id_conteudo and id_matricula = p_id_matricula order by tentativa desc limit 1
        ) atividade on true
        left join lateral (
            select status,nota_total,tentativa from public.lms_submissao_avaliacao
            where id_conteudo = ce.id_conteudo and id_matricula = p_id_matricula
              and id_conteudo_operacional is not distinct from ce.id_conteudo_operacional order by tentativa desc limit 1
        ) avaliacao on true
        left join public.lms_progresso_aluno progresso on progresso.id_conteudo = ce.id_conteudo and progresso.id_matricula = p_id_matricula
        where ce.ativo = true
        group by ce.chave
    )
    select coalesce(jsonb_object_agg(e.chave,coalesce(a.conteudos,'[]'::jsonb)),'{}'::jsonb)
    into v_resultado from escopos e left join agrupados a on a.chave = e.chave;
    return jsonb_build_object('success',true,'escopos',v_resultado);
end;
$function$;

revoke all on function public.lms_get_conteudos_do_aluno_lote(uuid, uuid, uuid, jsonb) from public, anon, service_role;
grant execute on function public.lms_get_conteudos_do_aluno_lote(uuid, uuid, uuid, jsonb) to authenticated;
