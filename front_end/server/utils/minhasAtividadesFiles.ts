import crypto from "node:crypto";
import { DeleteObjectCommand, PutObjectCommand, S3Client } from "@aws-sdk/client-s3";
import type { H3Event } from "h3";
import { serverSupabaseClient } from "#supabase/server";
import { generateSafeFileName } from "./fileUtils";

export const MINHAS_ATIVIDADES_ARQUIVOS_ESCOPO = "minhas_atividades";

export type MinhasAtividadesArquivoContext = {
  idPrograma: string;
  idMatricula: string;
  escopoTipo: string;
  escopoId: string;
  recurso: "conteudo" | "atividade" | "avaliacao" | "pergunta" | "alternativa";
  recursoId: string;
};

function r2Client() {
  const accessKeyId = process.env.R2_ACCESS_KEY_ID;
  const secretAccessKey = process.env.R2_SECRET_ACCESS_KEY;
  const endpoint = process.env.R2_ENDPOINT;
  const bucket = process.env.R2_BUCKET;

  if (!accessKeyId || !secretAccessKey || !endpoint || !bucket) {
    throw createError({ statusCode: 500, message: "Credenciais R2 não configuradas." });
  }

  return {
    client: new S3Client({
      region: "auto",
      endpoint,
      credentials: { accessKeyId, secretAccessKey },
    }),
    bucket,
  };
}

function throwRpcFailure(data: any, fallback: string): never {
  throw createError({ statusCode: 403, message: data?.message || fallback });
}

async function rpcArquivo(
  event: H3Event,
  name: string,
  args: Record<string, unknown>,
) {
  const client = await serverSupabaseClient(event);
  const { data, error } = await (client.rpc as any)(name, args);
  if (error) throw createError({ statusCode: 500, message: error.message });
  if (!data?.success) throwRpcFailure(data, "Operação de arquivo não autorizada");
  return data as any;
}

export async function signMinhasAtividadesArquivo(
  event: H3Event,
  fileId: string,
  idEntidade: string,
  context?: MinhasAtividadesArquivoContext,
) {
  const data = await rpcArquivo(event, "lms_aluno_autorizar_arquivo", {
    p_id_arquivo: fileId,
    p_id_entidade: idEntidade,
    p_id_programa: context?.idPrograma || null,
    p_id_matricula: context?.idMatricula || null,
    p_escopo_tipo: context?.escopoTipo || null,
    p_escopo_id: context?.escopoId || null,
    p_recurso: context?.recurso || null,
    p_recurso_id: context?.recursoId || null,
  });

  const workerUrl = process.env.WORKER_URL;
  const secret = process.env.WORKER_AUTH_SECRET;
  if (!workerUrl || !secret) {
    throw createError({ statusCode: 500, message: "Configuração do Worker ausente no .env" });
  }

  const signature = crypto.createHmac("sha256", secret).update(data.path).digest("hex");
  const signedUrl = `${workerUrl.replace(/\/$/, "")}/${data.path}?token=${signature}`;
  return { signedUrl, nomeOriginal: data.nome_original ?? "" };
}

export async function uploadMinhasAtividadesArquivo(
  event: H3Event,
  file: { filename?: string; type?: string; data: Buffer },
  idEntidade: string,
) {
  if (!file.filename) throw createError({ statusCode: 400, message: "Arquivo inválido." });

  const fileInfo = generateSafeFileName(file.filename);
  const key = `${MINHAS_ATIVIDADES_ARQUIVOS_ESCOPO}/${fileInfo.uuidName}`;
  const { client: storage, bucket } = r2Client();

  try {
    await storage.send(new PutObjectCommand({
      Bucket: bucket,
      Key: key,
      Body: file.data,
      ContentType: file.type,
    }));
  } catch (error) {
    console.error("Erro no upload R2 de Minhas Atividades:", error);
    throw createError({ statusCode: 500, message: "Erro ao enviar arquivo para o R2." });
  }

  try {
    const data = await rpcArquivo(event, "lms_aluno_registrar_arquivo", {
      p_path: key,
      p_tamanho_bytes: file.data.length,
      p_mimetype: file.type || null,
      p_nome_original: fileInfo.originalName,
      p_id_entidade: idEntidade,
    });

    return {
      success: true,
      message: "Upload concluído com sucesso.",
      key,
      originalName: fileInfo.originalName,
      uuidName: fileInfo.uuidName,
      dbRecord: data.dbRecord,
    };
  } catch (error) {
    try {
      await storage.send(new DeleteObjectCommand({ Bucket: bucket, Key: key }));
    } catch (cleanupError) {
      console.error("Não foi possível limpar upload rejeitado do R2:", cleanupError);
    }
    throw error;
  }
}

export async function deleteMinhasAtividadesArquivo(
  event: H3Event,
  fileId: string,
  idEntidade: string,
) {
  const autorizado = await rpcArquivo(event, "lms_aluno_autorizar_arquivo", {
    p_id_arquivo: fileId,
    p_id_entidade: idEntidade,
  });

  const { client: storage, bucket } = r2Client();
  try {
    await storage.send(new DeleteObjectCommand({ Bucket: bucket, Key: autorizado.path }));
  } catch (error) {
    console.error("Erro ao deletar arquivo R2 de Minhas Atividades:", error);
    throw createError({ statusCode: 500, message: "Erro ao remover arquivo físico do R2." });
  }

  await rpcArquivo(event, "lms_aluno_remover_arquivo", { p_id_arquivo: fileId });
  return { success: true, message: "Arquivo removido com sucesso." };
}
