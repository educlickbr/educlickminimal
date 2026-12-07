import {
  signMinhasAtividadesArquivo,
  type MinhasAtividadesArquivoContext,
} from "../../../utils/minhasAtividadesFiles";
import { requireAuthenticatedEntity } from "../../../utils/authenticatedEntity";

export default defineEventHandler(async (event) => {
  const query = getQuery(event);
  const id = typeof query.id === "string" ? query.id : "";
  const requestedEntity = typeof query.id_entidade === "string" ? query.id_entidade : undefined;
  if (!id) throw createError({ statusCode: 400, message: "id do arquivo é obrigatório" });

  const { idEntidade } = await requireAuthenticatedEntity(event, requestedEntity);
  const idPrograma = typeof query.id_programa === "string" ? query.id_programa : "";
  const idMatricula = typeof query.id_matricula === "string" ? query.id_matricula : "";
  const escopoTipo = typeof query.escopo_tipo === "string" ? query.escopo_tipo : "";
  const escopoId = typeof query.escopo_id === "string" ? query.escopo_id : "";
  const recurso = typeof query.recurso === "string" ? query.recurso : "";
  const recursoId = typeof query.recurso_id === "string" ? query.recurso_id : "";

  const context = idPrograma && idMatricula && escopoTipo && escopoId && recurso && recursoId
    ? {
        idPrograma,
        idMatricula,
        escopoTipo,
        escopoId,
        recurso: recurso as MinhasAtividadesArquivoContext["recurso"],
        recursoId,
      }
    : undefined;

  return signMinhasAtividadesArquivo(event, id, idEntidade, context);
});
