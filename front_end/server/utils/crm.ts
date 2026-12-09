const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

export function assertCrmUuid(value: unknown, field = "id") {
    const normalized = String(value || "").trim();
    if (!UUID_RE.test(normalized)) {
        throw createError({
            statusCode: 400,
            message: `${field} inválido.`,
        });
    }
    return normalized;
}

export function throwCrmRpcError(error: any): never {
    const rawMessage = String(error?.message || "");
    const normalized = rawMessage.toLowerCase();

    let statusCode = 500;
    if (normalized.includes("não autenticado")) statusCode = 401;
    else if (
        normalized.includes("acesso administrativo") ||
        normalized.includes("entidade ativa") ||
        normalized.includes("não pertence")
    ) statusCode = 403;
    else if (
        normalized.includes("não encontrado") ||
        normalized.includes("inválid") ||
        normalized.includes("obrigatóri") ||
        normalized.includes("nenhuma alteração") ||
        normalized.includes("devem ser")
    ) statusCode = 400;

    throw createError({
        statusCode,
        message:
            statusCode === 500
                ? "Não foi possível concluir a operação do CRM."
                : rawMessage,
    });
}

