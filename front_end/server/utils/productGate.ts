/**
 * Produto esperado pelo deployment do EduClick para cada host.
 *
 * O mapa é server-side e pode ser estendido por EDUCLICK_PRODUCT_BY_HOST
 * (JSON). O browser nunca escolhe o produto esperado.
 */
const DEFAULT_PRODUCT_BY_HOST: Record<string, string> = {
    "educlick.com.br": "academico",
    "www.educlick.com.br": "academico",
    "ensi.educlick.com.br": "academico",
    "www.ensi.educlick.com.br": "academico",
    localhost: "academico",
    "127.0.0.1": "academico",
};

export function normalizeRequestHost(value: unknown): string {
    return String(value || "")
        .trim()
        .toLowerCase()
        .replace(/\.$/, "")
        .replace(/:\d+$/, "");
}

function productMapFromConfig(config: any): Record<string, string> {
    const map = { ...DEFAULT_PRODUCT_BY_HOST };
    const raw = String(config?.expectedProductByHostJson || "").trim();

    if (!raw) return map;

    try {
        const configured = JSON.parse(raw);
        if (!configured || typeof configured !== "object" || Array.isArray(configured)) {
            throw new Error("EDUCLICK_PRODUCT_BY_HOST deve ser um objeto JSON");
        }

        for (const [host, slug] of Object.entries(configured)) {
            const normalizedHost = normalizeRequestHost(host);
            const normalizedSlug = String(slug || "").trim().toLowerCase();
            if (normalizedHost && normalizedSlug) {
                map[normalizedHost] = normalizedSlug;
            }
        }
    } catch (error) {
        console.error("Configuração inválida de EDUCLICK_PRODUCT_BY_HOST:", error);
    }

    return map;
}

export function expectedProductSlugForHost(
    host: unknown,
    config: any,
): string | null {
    const normalizedHost = normalizeRequestHost(host);
    if (!normalizedHost) return null;
    return productMapFromConfig(config)[normalizedHost] || null;
}

export function activeProductForSlug(
    products: unknown,
    expectedSlug: string | null,
): any | null {
    if (!expectedSlug || !Array.isArray(products)) return null;

    const normalizedExpected = expectedSlug.trim().toLowerCase();
    return (
        products.find(
            (product: any) =>
                product?.ativo === true &&
                String(product?.slug || "").trim().toLowerCase() ===
                    normalizedExpected,
        ) || null
    );
}
