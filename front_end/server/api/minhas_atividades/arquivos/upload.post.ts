import { requireAuthenticatedEntity } from "../../../utils/authenticatedEntity";
import { uploadMinhasAtividadesArquivo } from "../../../utils/minhasAtividadesFiles";

export default defineEventHandler(async (event) => {
  const { idEntidade } = await requireAuthenticatedEntity(event);
  const body = await readMultipartFormData(event);
  const file = body?.find((item) => item.name === "file");
  if (!file?.data) throw createError({ statusCode: 400, message: "Nenhum arquivo enviado." });

  return uploadMinhasAtividadesArquivo(event, {
    filename: file.filename,
    type: file.type,
    data: file.data,
  }, idEntidade);
});
