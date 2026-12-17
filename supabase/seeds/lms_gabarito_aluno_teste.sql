-- Fixture explícita para o projeto EduClick de testes; não é migration.
-- Aplicar manualmente apenas no ambiente de testes. Não altera provas existentes.
-- A avaliação fica no nível do programa e aceita novas tentativas.
BEGIN;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.aca_matricula m
    JOIN public.user_expandido u ON u.id = m.id_usuario
    WHERE m.id = 'd59e7dd4-188d-4bd5-807d-998aeee80284'
      AND m.id_programa = '4c157c1f-e4d8-490b-b546-991ac81ab487'
      AND m.id_entidade = '00ca60ea-6667-482d-8a96-09b877707b08'
      AND lower(u.email) = 'aluno@educlick.com.br' AND m.status = 'ativa'
  ) THEN
    RAISE EXCEPTION 'Matrícula de teste esperada não encontrada; seed cancelado';
  END IF;
  IF EXISTS (SELECT 1 FROM public.lms_conteudo WHERE id = 'd76656b3-c4a9-4745-b6bf-7e9a5031f179'
    AND (titulo <> 'Avaliação de teste — gabarito' OR id_entidade <> '00ca60ea-6667-482d-8a96-09b877707b08')) THEN
    RAISE EXCEPTION 'Identificador da fixture já utilizado por outro conteúdo';
  END IF;
END $$;

INSERT INTO public.lms_conteudo (id,id_entidade,tipo,titulo,descricao)
VALUES ('d76656b3-c4a9-4745-b6bf-7e9a5031f179','00ca60ea-6667-482d-8a96-09b877707b08',
        'avaliacao','Avaliação de teste — gabarito','Prova de teste com correção automática e duas questões.')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.lms_avaliacao (id,id_conteudo,nome,autoavaliacao,ordem_perguntas)
VALUES ('8253d729-8076-4a75-945d-470182c689d1','d76656b3-c4a9-4745-b6bf-7e9a5031f179',
        'Avaliação de teste — gabarito',true,'fixa')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.lms_pergunta (id,id_avaliacao,tipo,enunciado,pontuacao,ordem,obrigatoria)
VALUES
 ('8341a1f8-ec8d-4e02-a873-610f97b453ca','8253d729-8076-4a75-945d-470182c689d1','multipla_escolha','Quanto é 2 + 2?',5,1,true),
 ('f88e0b2a-a650-4e53-88db-40ea4cfaa867','8253d729-8076-4a75-945d-470182c689d1','multipla_escolha','Quantas horas há em um dia?',5,2,true)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.lms_resposta_possivel (id,id_pergunta,texto,ordem)
VALUES
 ('630cb3e5-7f4b-41e9-9330-afc886737b38','8341a1f8-ec8d-4e02-a873-610f97b453ca','4',1),
 ('26e6c365-3bfc-4522-a0bb-6026642a2748','8341a1f8-ec8d-4e02-a873-610f97b453ca','5',2),
 ('c3f339b0-2aa0-4a15-8bcc-740280a598c8','f88e0b2a-a650-4e53-88db-40ea4cfaa867','12 horas',1),
 ('85901159-bdc8-46bc-a6d5-e35bb5c1e410','f88e0b2a-a650-4e53-88db-40ea4cfaa867','24 horas',2)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.lms_gabarito (id_resposta_possivel,correta)
VALUES ('630cb3e5-7f4b-41e9-9330-afc886737b38',true),('26e6c365-3bfc-4522-a0bb-6026642a2748',false),
       ('c3f339b0-2aa0-4a15-8bcc-740280a598c8',false),('85901159-bdc8-46bc-a6d5-e35bb5c1e410',true)
ON CONFLICT (id_resposta_possivel) DO NOTHING;

INSERT INTO public.lms_conteudo_operacional (id,id_entidade,id_conteudo,id_programa,ativo,tentativas_permitidas)
VALUES ('33afe587-459c-4c46-b972-887e5a6571e7','00ca60ea-6667-482d-8a96-09b877707b08',
        'd76656b3-c4a9-4745-b6bf-7e9a5031f179','4c157c1f-e4d8-490b-b546-991ac81ab487',true,NULL)
ON CONFLICT (id) DO NOTHING;

COMMIT;
