import { requireProgramacaoMutation } from '../../../utils/programacaoAtividadesAuth';
import { deleteProgramacaoArquivo } from '../../../utils/programacaoAtividadesFiles';

export default defineEventHandler(async (event) => {
  const { idEntidade, userExpandidoId } = await requireProgramacaoMutation(event);
  const body = await readBody(event);
  const id = typeof body?.fileId === "string" ? body.fileId : "";
  if (!id) throw createError({ statusCode: 400, message: "ID do arquivo não fornecido." });

  return deleteProgramacaoArquivo(event, id, idEntidade, userExpandidoId);
});
