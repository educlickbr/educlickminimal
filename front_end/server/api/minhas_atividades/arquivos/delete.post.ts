import { requireAuthenticatedEntity } from "../../../utils/authenticatedEntity";
import { deleteMinhasAtividadesArquivo } from "../../../utils/minhasAtividadesFiles";

export default defineEventHandler(async (event) => {
  const { idEntidade } = await requireAuthenticatedEntity(event);
  const body = await readBody(event);
  const id = typeof body?.fileId === "string" ? body.fileId : "";
  if (!id) throw createError({ statusCode: 400, message: "ID do arquivo não fornecido." });

  return deleteMinhasAtividadesArquivo(event, id, idEntidade);
});
