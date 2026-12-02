import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity";

/**
 * GET /api/docentes/docente-detalhes?id=X
 *
 * Retorna dados completos do docente para edição:
 * - user_expandido (nome, email)
 * - aca_docente (valor_hora_aula)
 * - respostas das perguntas globais (CPF, endereço, etc.)
 */
export default defineEventHandler(async (event) => {
    const query = getQuery(event);
    const id = query.id as string;

    if (!id) {
        throw createError({ statusCode: 400, message: "ID é obrigatório." });
    }

    const { client } = await requireAuthenticatedEntity(event);

    // Busca respostas das perguntas globais
    const perguntaIds = [
        "05c0186e-af01-4220-8031-383c8611c4fa", // cpf
        "ebf7837b-545e-45a7-ac0d-55d7b235a2c2", // data_nascimento
        "a918d49a-8ac2-4796-a656-4181897a00d1", // cep
        "745b61c2-161d-4cbb-af1c-e9065d3362f2", // endereco
        "1eebb87e-ec33-4155-be21-cc50f85d7fc5", // numero
        "23a6698e-8e01-4d58-965e-f927b2fb3d31", // complemento
        "b30fee6d-29b4-4bf9-8569-2a141150d10e", // bairro
        "9b638554-16c5-4a1a-aed8-755d85849c6c", // cidade
        "44b8bfef-6ad1-4a18-8f5c-83949895f44f", // estado
    ];

    const { data, error } = await (client.rpc as any)(
        "aca_get_docente_detalhes_admin",
        {
            p_id_docente: id,
            p_pergunta_ids: perguntaIds,
        },
    );

    if (error) {
        throw createError({ statusCode: 500, message: error.message });
    }

    if (!data?.success) {
        throw createError({
            statusCode: 404,
            message: data?.message || "Docente não encontrado.",
        });
    }

    return data;
});
