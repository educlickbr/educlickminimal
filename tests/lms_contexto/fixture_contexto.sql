ALTER TABLE public.lms_conteudo ADD COLUMN id_arquivo uuid, ADD COLUMN url text;
ALTER TABLE public.lms_conteudo_operacional ADD COLUMN id_area uuid, ADD COLUMN id_componente uuid, ADD COLUMN id_modulo uuid;
ALTER TABLE public.lms_submissao_atividade ADD COLUMN status text, ADD COLUMN id_matricula uuid;
CREATE TABLE public.lms_distribuicao (id_conteudo uuid, id_entidade uuid, id_area uuid, id_componente uuid, id_modulo uuid);
ALTER TABLE public.lms_pergunta ENABLE ROW LEVEL SECURITY;
CREATE POLICY "lms_pergunta: estudante select" ON public.lms_pergunta FOR SELECT TO authenticated USING (public.lms_usuario_eh_estudante());
CREATE POLICY "lms_pergunta: gestor all" ON public.lms_pergunta FOR ALL TO authenticated USING (public.lms_usuario_eh_gestor()) WITH CHECK (public.lms_usuario_eh_gestor());
GRANT ALL ON public.lms_distribuicao TO authenticated;
