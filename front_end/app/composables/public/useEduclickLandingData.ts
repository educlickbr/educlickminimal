export interface EduclickSectionItem {
    letter: "A" | "B" | "C" | "D";
    title: string;
    summary: string;
    detail: string;
    highlights: string[];
    badge: string;
    accent?: "lilac" | "lime" | "yellow";
    metricLabel?: string;
    metricValue?: string;
}

export type EduclickPortalSlug =
    | "para-quem"
    | "nosso-jeito"
    | "so-no-educlick"
    | "sob-medida";

export interface EduclickPortalPage {
    slug: EduclickPortalSlug;
    num: string;
    numberLabel: string;
    title: string;
    intro: string;
    path: string;
    items: EduclickSectionItem[];
}

export const EDUCLICK_PORTAL_PAGES: Record<EduclickPortalSlug, EduclickPortalPage> = {
    "para-quem": {
        slug: "para-quem",
        num: "1.",
        numberLabel: "01 / PARA QUEM",
        title: "Para quem",
        intro: "O EduClick não foi feito para o mercado genérico de ERPs escolares. Ele foi construído para instituições culturais, escolas livres, escolas técnicas e projetos de ensino que operam fora das caixas tradicionais.",
        path: "/para-quem",
        items: [
            {
                letter: "A",
                title: "Escolas Livres",
                summary:
                    "Ballet, dança, música, teatro, cinema, fotografia e artes visuais que não cabem em planilhas seriadas.",
                detail: "Escolas livres operam com ciclos vivos, oficinas abertas, níveis técnicos dinâmicos e professores que atuam no mercado cultural. O EduClick nasce exatamente dessa rotina — sem tentar transformar um estúdio ou ateliê em um colégio tradicional.",
                highlights: [
                    "Cursos livres, formações continuadas, residências e oficinas no mesmo núcleo",
                    "Trilhas flexíveis sem amarrar tudo a séries anuais e notas bimestrais",
                    "Gestão integrada de estúdios, salas de ensaio e apresentações de fim de ciclo",
                ],
                badge: "ESCOLAS LIVRES",
                accent: "lime",
                metricValue: "100%",
                metricLabel: "Pensado para o setor",
            },
            {
                letter: "B",
                title: "Institutos e Centros Culturais",
                summary:
                    "Institutos, fundações e equipamentos culturais — do coletivo independente ao porte de um SESC.",
                detail: "Espaços culturais não dão apenas aulas: publicam editais, organizam mostras, controlam bilheteria, estoque de brindes e escalas de equipe por turno. Aqui a secretaria acadêmica e a produção cultural falam a mesma língua.",
                highlights: [
                    "Editais públicos e processos seletivos com formulários configuráveis e bancas",
                    "Operação completa de mostras, festivais, mesas e programação ao vivo",
                    "Múltiplas unidades, espaços e frentes de programação sob controle unificado",
                ],
                badge: "INSTITUTOS CULTURAIS",
                accent: "lilac",
                metricValue: "1 núcleo",
                metricLabel: "Ensino + programação",
            },
            {
                letter: "C",
                title: "Ensino Baseado em Problema (PBL)",
                summary:
                    "Aprendizagem baseada em problemas, grupos dinâmicos e avaliação formativa não-hierárquica.",
                detail: "Quando a pedagogia parte de projetos coletivos e investigação real, sistemas tradicionais travam a coordenação. O EduClick acompanha grupos de trabalho, registros formativos e jornadas diferentes acontecendo juntas na mesma sala.",
                highlights: [
                    "Formação dinâmica de grupos de trabalho e acompanhamento por projeto",
                    "Avaliação formativa e rubricas próprias sem depender de médias engessadas",
                    "Estudantes de ciclos distintos compartilhando o mesmo módulo sem atrito",
                ],
                badge: "ENSINO ATIVO · PBL",
                accent: "yellow",
                metricValue: "Zero",
                metricLabel: "Camisa de força",
            },
            {
                letter: "D",
                title: "Escolas Técnicas e Modelos Híbridos",
                summary:
                    "Quando parte da instituição segue grade estruturada ou técnica, mas sem ficar refém de um sistema fechado.",
                detail: "Ter liberdade pedagógica não impede de operar cursos técnicos ou regulares com rigor. No EduClick, basta empilhar os módulos em sequência para rodar um curso estruturado — convivendo lado a lado com oficinas e extensão livre.",
                highlights: [
                    "Convivência natural entre cursos técnicos, seriados e programas livres na mesma base",
                    "Histórico acadêmico, frequência e certificação organizados sem retrabalho",
                    "Regras próprias por curso ou área sem precisar trocar de sistema",
                ],
                badge: "TÉCNICO OU HÍBRIDO",
                accent: "lilac",
                metricValue: "6 níveis",
                metricLabel: "Estrutura modular",
            },
        ],
    },
    "nosso-jeito": {
        slug: "nosso-jeito",
        num: "2.",
        numberLabel: "02 / O NOSSO JEITO",
        title: "O nosso jeito",
        intro: "Outros sistemas até prometem diário, matrícula e calendário — mas obrigam a sua equipe a trabalhar como uma escola engessada. Aqui cada peça foi desenhada para a vida real de quem ensina e produz cultura.",
        path: "/nosso-jeito",
        items: [
            {
                letter: "A",
                title: "Estrutura Modular",
                summary:
                    "Separa o gabarito pedagógico das turmas acontecendo no tempo — mesma sala, jornadas diferentes.",
                detail: "Você cadastra Área, Componente, Módulo e Curso uma única vez e combina em Ciclos e Programas vivos. Alunos do 1º ciclo (extensão) e do 3º ciclo (formação) podem cursar o mesmo módulo na mesma sala, cada um na sua trilha.",
                highlights: [
                    "Gabarito reutilizável em 6 níveis: Área, Componente, Módulo, Curso, Ciclo e Programa",
                    "Atualizou uma ementa ou material na base, todas as turmas conectadas acompanham",
                    "Funciona tanto para trilhas livres e não-hierárquicas quanto para grades seriadas",
                ],
                badge: "GABARITO VS. TURMA VIVA",
                accent: "lilac",
                metricValue: "6 níveis",
                metricLabel: "Blocos reutilizáveis",
            },
            {
                letter: "B",
                title: "Diário Inteligente",
                summary:
                    "Chamada com geolocalização, envio de justificativa e atestado, abono automático e compensação de nota.",
                detail: "Tudo o que escolas livres e culturais já fazem no dia a dia — e que conhecemos de perto há anos — resolvido sem pilha de papel nem planilhas paralelas na secretaria.",
                highlights: [
                    "Chamada rápida com opção de validação por geolocalização em sala ou estúdio",
                    "O próprio estudante envia justificativa ou atestado direto pelo portal",
                    "Abono automatizado no diário e fluxo integrado para trabalhos de compensação de nota e falta",
                ],
                badge: "ROTINA DE SALA",
                accent: "lime",
                metricValue: "Auto",
                metricLabel: "Abono & compensação",
            },
            {
                letter: "C",
                title: "Editais, Matrícula e Cobrança",
                summary:
                    "Motor de formulários configuráveis, envio de documentos, bancas, contratos e cobrança integrada.",
                detail: "Da abertura do edital à matrícula confirmada, todo o percurso acontece no mesmo sistema. Sem formulário externo desconectado, sem conferência manual de PDF em e-mail.",
                highlights: [
                    "Motor próprio de formulários configuráveis para cada edital, curso ou bolsa",
                    "Envio de documentação, triagem e avaliação por bancas organizadas em painel único",
                    "Assinatura de contratos e cobrança à vista, parcelada ou recorrente integrada à matrícula",
                ],
                badge: "PONTA A PONTA",
                accent: "yellow",
                metricValue: "1 fluxo",
                metricLabel: "Do edital ao contrato",
            },
            {
                letter: "D",
                title: "Espaços e Substituição Docente",
                summary:
                    "Reserva de salas e estúdios com calendário inteligente e motor automático de substituição de professores.",
                detail: "Em escolas de arte, dança, música e cinema, os professores estão ativos no mercado — e imprevistos de última hora acontecem. O calendário identifica conflitos do docente no mesmo dia e o motor de substituição inteligente automatiza a troca com agilidade.",
                highlights: [
                    "Reserva de salas, estúdios e equipamentos sem choque de horário",
                    "Calendário que sinaliza imediatamente se o mesmo docente já atua no dia",
                    "Motor de substituição inteligente para acionar e atribuir substitutos e auxiliares sem caos",
                ],
                badge: "ZERO CONFLITO",
                accent: "lilac",
                metricValue: "Motor",
                metricLabel: "Substituição inteligente",
            },
        ],
    },
    "so-no-educlick": {
        slug: "so-no-educlick",
        num: "3.",
        numberLabel: "03 / SÓ NO EDUCLICK",
        title: "Só no EduClick",
        intro: "Recursos que nasceram dentro da operação cultural e que nenhum sistema escolar genérico oferece — integrando palco, som, estoque e produção ao mesmo núcleo acadêmico.",
        path: "/so-no-educlick",
        items: [
            {
                letter: "A",
                title: "Mesa de Evento Ao Vivo",
                summary:
                    "Escaleta na esteira, cronômetro regressivo e recálculo automático de atraso em tempo real.",
                detail: "Mostras, espetáculos, festivais e seminários fazem parte do coração da instituição — mas nenhum ERP escolar olha para isso. No EduClick, a programação entra na esteira e o operador conduz o palco ao vivo sem depender de cronômetro no celular.",
                highlights: [
                    "Escaleta completa com etapas, trocas de palco, falas e buffers técnicos",
                    "Cronômetro regressivo por bloco com alertas visuais de tempo",
                    "Recálculo automático do horário de encerramento quando alguma etapa atrasa ou adianta",
                ],
                badge: "PALCO & PRODUÇÃO",
                accent: "lime",
                metricValue: "Ao vivo",
                metricLabel: "Recálculo automático",
            },
            {
                letter: "B",
                title: "Áudio, Slides e Palco",
                summary:
                    "Disparo de músicas e efeitos sonoros com transição suave direto no navegador, telão e teleprompter.",
                detail: "Centralize trilhas, vinhetas, apresentações e roteiros no mesmo painel da escaleta. Com um clique, o operador dispara o som com transição suave e envia a imagem certa para o telão ou monitor de palco.",
                highlights: [
                    "Disparo de trilhas e efeitos sonoros com transição suave direto do navegador",
                    "Envio imediato de slides, vídeos e imagens para telão e segundo monitor",
                    "Teleprompter integrado ao roteiro da etapa para apoio a mediadores e apresentadores",
                ],
                badge: "SOM & TELÃO",
                accent: "lilac",
                metricValue: "1 clique",
                metricLabel: "Áudio + projeção",
            },
            {
                letter: "C",
                title: "Estoque e Brindes",
                summary:
                    "Controle de insumos, produtos e brindes para mostras, festas, vendas e festivais.",
                detail: "Quando a instituição produz catálogos, camisetas, ingressos físicos, kits de abertura ou insumos de oficina, tudo fica amarrado ao evento e à operação — sem planilhas soltas na bilheteria.",
                highlights: [
                    "Controle de entradas, saídas e saldo de brindes, produtos e insumos por evento",
                    "Acompanhamento de distribuição e vendas em mostras, festas e festivais",
                    "Visibilidade rápida do que precisa ser reposto antes de abrir as portas",
                ],
                badge: "CULTURA & FESTIVAIS",
                accent: "yellow",
                metricValue: "Integrado",
                metricLabel: "Insumos & brindes",
            },
            {
                letter: "D",
                title: "Equipes e Turnos",
                summary:
                    "Escala de colaboradores por turno e distribuição de tarefas de produção no mesmo lugar.",
                detail: "Produzir um evento envolve bilheteria, som, palco, recepção e montagem. Organize quem está escalado em cada turno e acompanhe as tarefas de pré-produção e execução junto da escaleta.",
                highlights: [
                    "Escala de colaboradores e monitores organizada por turno e frente de atuação",
                    "Listas de tarefas vinculadas às etapas do evento com responsáveis claros",
                    "Menos ruído em grupos de mensagem e controle real durante toda a programação",
                ],
                badge: "OPERAÇÃO DE EQUIPE",
                accent: "lime",
                metricValue: "Turnos",
                metricLabel: "Escala & tarefas",
            },
        ],
    },
    "sob-medida": {
        slug: "sob-medida",
        num: "4.",
        numberLabel: "04 / SOB MEDIDA",
        title: "Sob medida",
        intro: "O básico pronto desde o primeiro dia. O que torna a sua instituição única, moldado ao seu fluxo pela casa/0 — sem deformar a sua pedagogia para caber no software.",
        path: "/sob-medida",
        items: [
            {
                letter: "A",
                title: "Base pronta no dia 1",
                summary:
                    "Você não parte do zero: toda a espinha dorsal acadêmica e cultural já nasce funcionando.",
                detail: "Em vez de esperar meses por um software feito do zero — ou se contentar com um sistema fechado que trava a equipe — você começa imediatamente com um núcleo maduro e testado em operação real.",
                highlights: [
                    "Estrutura modular, diário inteligente, processos seletivos, salas e portal prontos",
                    "Implantação ágil sem precisar paralisar a rotina da secretaria",
                    "Interface limpa, pensada para coordenação, docentes e estudantes",
                ],
                badge: "DIA 1",
                accent: "lime",
                metricValue: "Pronto",
                metricLabel: "Para operar",
            },
            {
                letter: "B",
                title: "Evolução pela casa/0",
                summary:
                    "Paredes modulares: relatórios, regras e fluxos são moldados à rotina real da instituição.",
                detail: "O EduClick é mantido e evoluído pela engenharia de processos da casa/0 — nascida dentro da coordenação de uma escola livre. Quando a sua instituição cria um novo formato de curso, edital ou relatório, o sistema acompanha.",
                highlights: [
                    "Relatórios específicos para direção, conselhos, editais e prestação de contas",
                    "Fluxos de matrícula, avaliação e operação desenhados junto com a sua equipe",
                    "Evolução contínua com quem entende a realidade de educação e cultura",
                ],
                badge: "CASA/0",
                accent: "lilac",
                metricValue: "Sob medida",
                metricLabel: "Fluxos & relatórios",
            },
            {
                letter: "C",
                title: "Na prática: SP Escola de Dança",
                summary:
                    "Três anos evoluindo juntos na Microsoft e a migração natural para uma esteira dedicada no EduClick.",
                detail: "A SP Escola de Dança já trabalhava conosco havia três anos dentro do ecossistema Microsoft. Quando as limitações da plataforma apareceram, avaliamos juntos e migramos a operação para o EduClick — mantendo a base pronta e construindo uma esteira dedicada às regras reais da escola, da secretaria na ponta à gestão de bolsas.",
                highlights: [
                    "Processo seletivo com fluxos distintos por área e fichas impressas para acesso inclusivo",
                    "Avaliação conceitual vinculada à frequência, com contestação e projeto de recuperação no sistema",
                    "Diário que diferencia atestado médico, justificativa profissional e trabalho de compensação de falta",
                    "Módulos exclusivos de optativas em contraturno, gestão de bolsas e relatório de fardamento em 5 segundos",
                ],
                badge: "OPERAÇÃO REAL",
                accent: "yellow",
                metricValue: "4 anos",
                metricLabel: "De parceria real",
            },
            {
                letter: "D",
                title: "Sem amarras",
                summary:
                    "Sem licença por aluno, sem contrato engessado — construído para crescer junto com a escola.",
                detail: "Sistemas tradicionais punem a instituição toda vez que uma turma enche ou um novo projeto cultural ganha escala. Nossa relação é transparente, previsível e feita para durar.",
                highlights: [
                    "Sem cobrança punitiva por quantidade de estudantes matriculados",
                    "Sem contratos engessados de longo prazo que prendem a instituição",
                    "Autonomia real sobre seus dados, processos e ritmo de crescimento",
                ],
                badge: "TRANSPARÊNCIA",
                accent: "lime",
                metricValue: "Zero",
                metricLabel: "Licença por aluno",
            },
        ],
    },
};

export const EDUCLICK_PORTALS_LIST: EduclickPortalPage[] = [
    EDUCLICK_PORTAL_PAGES["para-quem"],
    EDUCLICK_PORTAL_PAGES["nosso-jeito"],
    EDUCLICK_PORTAL_PAGES["so-no-educlick"],
    EDUCLICK_PORTAL_PAGES["sob-medida"],
];
