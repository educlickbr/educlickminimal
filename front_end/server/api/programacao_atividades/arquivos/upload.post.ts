import { requireProgramacaoMutation } from '../../../utils/programacaoAtividadesAuth';
import { uploadProgramacaoArquivo } from '../../../utils/programacaoAtividadesFiles';

export default defineEventHandler(async (event) => {
  const { idEntidade, userExpandidoId } = await requireProgramacaoMutation(event);
  const body = await readMultipartFormData(event);
  const file = body?.find((item) => item.name === "file");
  if (!file?.data) throw createError({ statusCode: 400, message: "Nenhum arquivo enviado." });

  return uploadProgramacaoArquivo(event, {
    filename: file.filename,
    type: file.type,
    data: file.data,
  }, idEntidade, userExpandidoId);
});
