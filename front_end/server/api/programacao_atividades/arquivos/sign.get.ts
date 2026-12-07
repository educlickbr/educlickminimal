import { requireProgramacaoEntity } from '../../../utils/programacaoAtividadesAuth';
import { signProgramacaoArquivo } from '../../../utils/programacaoAtividadesFiles';

export default defineEventHandler(async (event) => {
  const query = getQuery(event);
  const id = typeof query.id === "string" ? query.id : "";
  const requestedEntity = typeof query.id_entidade === "string" ? query.id_entidade : null;
  if (!id) throw createError({ statusCode: 400, message: "id do arquivo é obrigatório" });

  const { idEntidade } = await requireProgramacaoEntity(event, requestedEntity);
  return signProgramacaoArquivo(event, id, idEntidade);
});
