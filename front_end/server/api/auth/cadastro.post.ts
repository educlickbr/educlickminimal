import { getRequestHost, getRequestURL } from 'h3'
import { serverSupabaseClient, serverSupabaseUser } from '#supabase/server'
import { normalizeRequestHost } from '../../utils/productGate'

/**
 * POST /api/auth/cadastro
 * Body: { nome?, sobrenome? }
 *
 * Finaliza o autocadastro depois que o Supabase Auth já criou uma sessão.
 * O BFF deriva o auth.uid() no banco e resolve a entidade pelo host da
 * requisição; IDs, papel e e-mail enviados pelo navegador não são aceitos.
 */
export default defineEventHandler(async (event) => {
    const user = await serverSupabaseUser(event)

    if (!user) {
        throw createError({
            statusCode: 401,
            message: 'Sessão autenticada obrigatória para concluir o cadastro.',
        })
    }

    const client = await serverSupabaseClient(event)
    const body = await readBody<{ nome?: string; sobrenome?: string }>(event)
    const requestUrl = getRequestURL(event)
    const host = normalizeRequestHost(getRequestHost(event) || requestUrl.hostname)

    if (!host) {
        throw createError({
            statusCode: 400,
            message: 'Domínio da entidade não identificado.',
        })
    }

    // Resolver público: retorna apenas branding/produto mínimo e funciona
    // para uma sessão recém-criada que ainda não possui vínculo de entidade.
    const { data: entidade, error: entidadeError } = await (client as any).rpc(
        'app_resolver_entidade_por_dominio',
        { p_dominio: host },
    )

    if (entidadeError || !entidade?.id) {
        throw createError({
            statusCode: 403,
            message: 'Não foi possível resolver a entidade para este domínio.',
        })
    }

    const { data: identidade, error: identidadeError } = await (client as any).rpc(
        'auth_onboard_self_identity',
        {
            p_nome: body?.nome || user.user_metadata?.nome || null,
            p_sobrenome: body?.sobrenome || user.user_metadata?.sobrenome || null,
        },
    )

    if (identidadeError || !identidade?.success) {
        throw createError({
            statusCode: 422,
            message: identidadeError?.message || identidade?.message || 'Não foi possível criar a identidade do usuário.',
        })
    }

    const { data: vinculo, error: vinculoError } = await (client as any).rpc(
        'auth_onboard_self_entity',
        {
            p_dominio: host,
        },
    )

    if (vinculoError || !vinculo?.success) {
        throw createError({
            statusCode: 422,
            message: vinculoError?.message || vinculo?.message || 'Não foi possível vincular o usuário à entidade.',
        })
    }

    return { success: true }
})
