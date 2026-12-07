<script setup lang="ts">
import { computed } from "vue";

const props = defineProps<{
    isEdit?: boolean;
    origem: string | null;
    idCurso: string | null;
    idArea: string | null;
    estrategia: string;
    descricao: string;
    descricoesMultiplas: Record<string, string>;
    ciclosSelecionados: string[];
    ciclosEncontrados: any[];
    listCursos: any[];
    listAreas: any[];
    temOverlapping: boolean;
    gratuito: boolean;
    exigeProcessoSeletivo: boolean;
}>();

const emit = defineEmits<{
    "update:estrategia": [val: string];
    "update:idArea": [val: string | null];
    "update:descricao": [val: string];
    "update:descricaoMultipla": [cId: string, val: string];
    "update:gratuito": [val: boolean];
    "update:exigeProcessoSeletivo": [val: boolean];
}>();

const opcoesCursosEdit = computed(() => [
    { value: "", label: "Nenhum curso (Ciclo Isolado)" },
    ...props.listCursos.map((c) => ({
        value: c.id,
        label: c.nome_curso,
    })),
]);

const opcoesAreas = computed(() => [
    { value: "", label: "SELECIONE A ÁREA..." },
    ...props.listAreas.map((a) => ({
        value: a.id,
        label: a.nome_area,
    })),
]);

const areaModel = computed({
    get: () => props.idArea || "",
    set: (v: string) => {
        emit("update:idArea", v || null);
    },
});
</script>

<template>
    <div class="flex flex-col gap-5 min-w-0">
        <!-- Aviso de overlapping -->
        <div v-if="temOverlapping" class="ed-warning-box">
            <Icon
                name="ph:warning-circle-bold"
                class="w-4 h-4 shrink-0 mt-0.5"
            />
            <div class="min-w-0">
                <p class="ed-label-sm uppercase font-semibold mb-0.5">
                    AVISO DE CALENDÁRIO
                </p>
                <p class="text-xs leading-relaxed">
                    Foram selecionados ciclos que ocorrem numa mesma faixa de
                    datas.
                </p>
            </div>
        </div>

        <!-- Estratégia de agrupamento -->
        <section
            v-if="!isEdit && ciclosSelecionados.length > 1"
            class="flex flex-col gap-3"
        >
            <h4
                class="ed-section-title ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                ESTRATÉGIA DE AGRUPAMENTO
            </h4>
            <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <label
                    class="ed-estrategia-option"
                    :class="{
                        'ed-estrategia-option--active': estrategia === 'unica',
                    }"
                >
                    <input
                        type="radio"
                        :checked="estrategia === 'unica'"
                        class="sr-only"
                        @change="$emit('update:estrategia', 'unica')"
                    />
                    <div
                        class="ed-radio-dot"
                        :class="{
                            'ed-radio-dot--active': estrategia === 'unica',
                        }"
                    >
                        <div
                            v-if="estrategia === 'unica'"
                            class="ed-radio-dot-inner"
                        />
                    </div>
                    <div class="min-w-0">
                        <span class="ed-label-sm uppercase font-semibold block">
                            OFERTA ÚNICA
                        </span>
                        <span
                            class="text-xs"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            1 programa com todos os ciclos
                        </span>
                    </div>
                </label>

                <label
                    class="ed-estrategia-option"
                    :class="{
                        'ed-estrategia-option--active-warning':
                            estrategia === 'separada',
                    }"
                >
                    <input
                        type="radio"
                        :checked="estrategia === 'separada'"
                        class="sr-only"
                        @change="$emit('update:estrategia', 'separada')"
                    />
                    <div
                        class="ed-radio-dot"
                        :class="{
                            'ed-radio-dot--active-warning':
                                estrategia === 'separada',
                        }"
                    >
                        <div
                            v-if="estrategia === 'separada'"
                            class="ed-radio-dot-inner ed-radio-dot-inner--warning"
                        />
                    </div>
                    <div class="min-w-0">
                        <span class="ed-label-sm uppercase font-semibold block">
                            OFERTAS MÚLTIPLAS
                        </span>
                        <span
                            class="text-xs tabular-nums"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            {{ ciclosSelecionados.length }} programas distintos
                        </span>
                    </div>
                </label>
            </div>
        </section>

        <!-- Identificação visual -->
        <section class="flex flex-col gap-4">
            <h4
                class="ed-section-title ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                IDENTIFICAÇÃO VISUAL
            </h4>

            <!-- Curso vinculado (edit) -->
            <div v-if="isEdit" class="ed-field-group">
                <span class="ed-field-label ed-label-sm uppercase">
                    CURSO VINCULADO
                </span>
                <EdDropdown
                    :modelValue="idCurso || ''"
                    :options="opcoesCursosEdit"
                    disabled
                    aria-label="Curso vinculado"
                    variant="outlined"
                />
            </div>

            <!-- Área acadêmica -->
            <div class="ed-field-group">
                <span class="ed-field-label ed-label-sm uppercase">
                    ÁREA ACADÊMICA
                </span>
                <div v-if="origem === 'curso'" class="ed-readonly-box">
                    Herdada automaticamente do curso vinculado
                </div>
                <EdDropdown
                    v-else
                    v-model="areaModel"
                    :options="opcoesAreas"
                    aria-label="Área acadêmica"
                    variant="outlined"
                />
            </div>

            <!-- Natureza Comercial -->
            <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
                <!-- Gratuito toggle -->
                <div class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        NATUREZA
                    </span>
                    <button
                        type="button"
                        class="ed-toggle-btn"
                        :class="{ 'ed-toggle-btn--active': gratuito }"
                        @click="$emit('update:gratuito', !gratuito)"
                    >
                        <span
                            class="ed-toggle-dot"
                            :class="{ 'ed-toggle-dot--active': gratuito }"
                        />
                        <span class="text-sm font-semibold">
                            {{ gratuito ? "Gratuito" : "Pago" }}
                        </span>
                    </button>
                </div>

                <!-- Exige processo seletivo toggle -->
                <div class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        INGRESSO
                    </span>
                    <button
                        type="button"
                        class="ed-toggle-btn"
                        :class="{
                            'ed-toggle-btn--active': exigeProcessoSeletivo,
                        }"
                        @click="
                            $emit(
                                'update:exigeProcessoSeletivo',
                                !exigeProcessoSeletivo,
                            )
                        "
                    >
                        <span
                            class="ed-toggle-dot"
                            :class="{
                                'ed-toggle-dot--active': exigeProcessoSeletivo,
                            }"
                        />
                        <span class="text-sm font-semibold">
                            {{
                                exigeProcessoSeletivo
                                    ? "Processo Seletivo"
                                    : "Matrícula Direta"
                            }}
                        </span>
                    </button>
                </div>
            </div>

            <!-- Nome(s) da oferta -->
            <div class="ed-field-group">
                <span class="ed-field-label ed-label-sm uppercase">
                    {{
                        estrategia === "separada" &&
                        ciclosSelecionados.length > 1 &&
                        !isEdit
                            ? "NOMES DAS OFERTAS *"
                            : "NOME DA OFERTA *"
                    }}
                </span>

                <!-- Múltiplos nomes (separada) -->
                <div
                    v-if="
                        estrategia === 'separada' &&
                        ciclosSelecionados.length > 1 &&
                        !isEdit
                    "
                    class="flex flex-col gap-3"
                >
                    <div
                        v-for="cId in ciclosSelecionados"
                        :key="cId"
                        class="ed-nome-multiplo"
                    >
                        <span
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-secondary)"
                        >
                            {{
                                ciclosEncontrados.find((c: any) => c.id === cId)
                                    ?.modulo_nome || "Módulo"
                            }}
                        </span>
                        <input
                            type="text"
                            :value="descricoesMultiplas[cId]"
                            class="ed-input"
                            @input="
                                $emit(
                                    'update:descricaoMultipla',
                                    cId,
                                    ($event.target as HTMLInputElement).value,
                                )
                            "
                        />
                    </div>
                </div>

                <!-- Nome único -->
                <input
                    v-else
                    type="text"
                    :value="descricao"
                    placeholder="Ex: Formação Fullstack — 2026.1"
                    class="ed-input"
                    @input="
                        $emit(
                            'update:descricao',
                            ($event.target as HTMLInputElement).value,
                        )
                    "
                />
            </div>
        </section>
    </div>
</template>

<style scoped>
.ed-section-title {
    padding-bottom: 8px;
    border-bottom: 1px solid var(--ed-outline-variant);
}

.ed-warning-box {
    display: flex;
    align-items: flex-start;
    gap: 10px;
    padding: 12px 14px;
    border-radius: 4px;
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
    border: 1px solid var(--ed-warning);
}

.ed-estrategia-option {
    display: flex;
    align-items: flex-start;
    gap: 12px;
    padding: 12px 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    cursor: pointer;
    transition: border-color 100ms ease-out, background-color 100ms ease-out;
}

.ed-estrategia-option:hover {
    border-color: var(--ed-on-surface);
}

.ed-estrategia-option--active {
    border-color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
}

.ed-estrategia-option--active-warning {
    border-color: var(--ed-warning);
    background-color: var(--ed-warning-container);
}

.ed-radio-dot {
    width: 18px;
    height: 18px;
    border-radius: 9999px;
    flex-shrink: 0;
    margin-top: 2px;
    border: 1px solid var(--ed-border-strong);
    background-color: var(--ed-surface-lowest);
    display: flex;
    align-items: center;
    justify-content: center;
}

.ed-radio-dot--active {
    border-color: var(--ed-secondary);
}

.ed-radio-dot--active-warning {
    border-color: var(--ed-warning);
}

.ed-radio-dot-inner {
    width: 8px;
    height: 8px;
    border-radius: 9999px;
    background-color: var(--ed-secondary);
}

.ed-radio-dot-inner--warning {
    background-color: var(--ed-warning);
}

.ed-field-group {
    display: flex;
    flex-direction: column;
    gap: 6px;
}

.ed-field-label {
    color: var(--ed-on-surface-variant);
}

.ed-readonly-box {
    padding: 9px 12px;
    border-radius: 4px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
    font-size: 13px;
    font-style: italic;
}

.ed-toggle-btn {
    display: flex;
    align-items: center;
    gap: 10px;
    width: 100%;
    padding: 9px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface-variant);
    text-align: left;
    cursor: pointer;
    transition: border-color 100ms ease-out, background-color 100ms ease-out,
        color 100ms ease-out;
}

.ed-toggle-btn:hover {
    border-color: var(--ed-on-surface);
}

.ed-toggle-btn--active {
    border-color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-toggle-dot {
    width: 18px;
    height: 18px;
    border-radius: 9999px;
    flex-shrink: 0;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-lowest);
    position: relative;
}

.ed-toggle-dot::after {
    content: "";
    position: absolute;
    top: 3px;
    left: 3px;
    width: 10px;
    height: 10px;
    border-radius: 9999px;
    background-color: var(--ed-outline);
}

.ed-toggle-dot--active {
    border-color: var(--ed-secondary);
}

.ed-toggle-dot--active::after {
    background-color: var(--ed-secondary);
}

.ed-nome-multiplo {
    display: flex;
    flex-direction: column;
    gap: 6px;
    padding: 12px;
    border-radius: 4px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
}

.ed-input {
    width: 100%;
    padding: 9px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant) !important;
    background-color: var(--ed-surface-lowest) !important;
    color: var(--ed-on-surface) !important;
    font-family: var(--ed-font-body);
    font-size: 14px;
    line-height: 20px;
}

.ed-input:focus {
    border-color: var(--ed-border-strong) !important;
    outline: none !important;
}
</style>
