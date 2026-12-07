import crypto from "node:crypto";
import { DeleteObjectCommand, PutObjectCommand, S3Client } from "@aws-sdk/client-s3";
import type { H3Event } from "h3";
import { serverSupabaseClient } from "#supabase/server";
import { generateSafeFileName } from "./fileUtils";

export const PROGRAMACAO_ARQUIVOS_ESCOPO = "programacao_atividades";

type ArquivoRecord = {
  id: string;
  path: string | null;
  nome_original: string | null;
  id_entidade: string | null;
  criado_por: string | null;
  escopo: string | null;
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

async function getArquivo(client: any, id: string): Promise<ArquivoRecord> {
  const { data, error } = await client
    .from("global_arquivos")
    .select("id, path, nome_original, id_entidade, criado_por, escopo")
    .eq("id", id)
    .single();

  if (error || !data?.path) {
    throw createError({ statusCode: 404, message: "Arquivo não encontrado." });
  }

  return data as ArquivoRecord;
}

function assertArquivoDaProgramacao(arquivo: ArquivoRecord, idEntidade: string) {
  if (arquivo.id_entidade !== idEntidade || arquivo.escopo !== PROGRAMACAO_ARQUIVOS_ESCOPO) {
    throw createError({ statusCode: 403, message: "Arquivo fora do escopo da Programação de Atividades." });
  }
}

export async function signProgramacaoArquivo(
  event: H3Event,
  id: string,
  idEntidade: string,
) {
  const client = await serverSupabaseClient(event);
  const arquivo = await getArquivo(client, id);
  assertArquivoDaProgramacao(arquivo, idEntidade);

  const workerUrl = process.env.WORKER_URL;
  const secret = process.env.WORKER_AUTH_SECRET;
  if (!workerUrl || !secret) {
    throw createError({ statusCode: 500, message: "Configuração do Worker ausente no .env" });
  }

  const signature = crypto.createHmac("sha256", secret).update(arquivo.path as string).digest("hex");
  const signedUrl = `${workerUrl.replace(/\/$/, "")}/${arquivo.path}?token=${signature}`;

  return { signedUrl, nomeOriginal: arquivo.nome_original ?? "" };
}

export async function uploadProgramacaoArquivo(
  event: H3Event,
  file: { filename?: string; type?: string; data: Buffer },
  idEntidade: string,
  userExpandidoId: string,
) {
  if (!file.filename) {
    throw createError({ statusCode: 400, message: "Arquivo inválido." });
  }

  const fileInfo = generateSafeFileName(file.filename);
  const key = `${PROGRAMACAO_ARQUIVOS_ESCOPO}/${fileInfo.uuidName}`;
  const { client: storage, bucket } = r2Client();

  try {
    await storage.send(new PutObjectCommand({
      Bucket: bucket,
      Key: key,
      Body: file.data,
      ContentType: file.type,
    }));
  } catch (error) {
    console.error("Erro no upload R2 da Programação:", error);
    throw createError({ statusCode: 500, message: "Erro ao enviar arquivo para o R2." });
  }

  const client = await serverSupabaseClient(event);
  const { data, error } = await client
    .from("global_arquivos")
    .insert({
      path: key,
      tamanho_bytes: file.data.length,
      mimetype: file.type,
      nome_original: fileInfo.originalName,
      escopo: PROGRAMACAO_ARQUIVOS_ESCOPO,
      id_entidade: idEntidade,
      criado_por: userExpandidoId,
    } as any)
    .select()
    .single();

  if (error) {
    console.error("Erro ao gravar arquivo da Programação:", error);
    throw createError({ statusCode: 500, message: "Arquivo subiu pro R2, mas erro ao salvar no banco." });
  }

  return {
    success: true,
    message: "Upload concluído com sucesso.",
    key,
    originalName: fileInfo.originalName,
    uuidName: fileInfo.uuidName,
    dbRecord: data,
  };
}

export async function deleteProgramacaoArquivo(
  event: H3Event,
  id: string,
  idEntidade: string,
  userExpandidoId: string,
) {
  const client = await serverSupabaseClient(event);
  const arquivo = await getArquivo(client, id);
  assertArquivoDaProgramacao(arquivo, idEntidade);

  if (arquivo.criado_por !== userExpandidoId) {
    throw createError({ statusCode: 403, message: "Sem permissão para deletar este arquivo." });
  }

  const { client: storage, bucket } = r2Client();
  try {
    await storage.send(new DeleteObjectCommand({ Bucket: bucket, Key: arquivo.path as string }));
  } catch (error) {
    console.error("Erro ao deletar arquivo R2 da Programação:", error);
    throw createError({ statusCode: 500, message: "Erro ao remover arquivo físico do R2." });
  }

  const { error } = await client.from("global_arquivos").delete().eq("id", id);
  if (error) {
    throw createError({ statusCode: 500, message: "Arquivo removido do R2, mas erro ao apagar do banco." });
  }

  return { success: true, message: "Arquivo deletado com sucesso." };
}
