<script setup lang="ts">
import { computed, ref, watch } from "vue";

const props = defineProps<{
    modelValue: boolean;
    cicloId: string;
    componenteNome: string;
    idModuloComponente: string;
    idComponente: string | null;
    docentesElegiveis: any[];
    docentesAtuais: any[];
    jaTemTitular: boolean;
    saving: boolean;
}>();

const emit = defineEmits<{
    (e: "update:modelValue", v: boolean): void;
    (e: "save", idDocente: string, tipo: string): void;
}>();

const busca = ref("");
const selectedId = ref<string | null>(null);
const tipoSelecionado = ref<string>("titular");

function getDocenteNome(doc: any): string {
    return doc?.nome || doc?.nome_completo || "—";
}

const docentesFiltrados = computed(() => {
    const q = busca.value.toLowerCase().trim();
    if (!q) return props.docentesElegiveis;
    return props.docentesElegiveis.filter((d: any) => {
        const nome = getDocenteNome(d).toLowerCase();
        const email = String(d?.email || "").toLowerCase();
        return nome.includes(q) || email.includes(q);
    });
});

const opcoesPapel = computed(() => {
    const base = [
        { value: "substituto", label: "SUBSTITUTO" },
        { value: "auxiliar", label: "AUXILIAR" },
    ];
    if (props.jaTemTitular) {
        return base;
    }
    return [{ value: "titular", label: "TITULAR" }, ...base];
});

watch(
    () => props.modelValue,
    (v) => {
        if (v) {
            busca.value = "";
            selectedId.value = null;
            tipoSelecionado.value = props.jaTemTitular
                ? "substituto"
                : "titular";
        } else {
            selectedId.value = null;
        }
    },
    { immediate: true },
);

watch(
    () => props.jaTemTitular,
    (hasTitular) => {
        if (hasTitular && tipoSelecionado.value === "titular") {
            tipoSelecionado.value = "substituto";
        }
    },
);

function toggleSelect(id: string) {
    selectedId.value = selectedId.value === id ? null : id;
}

function confirmar() {
    if (!selectedId.value) return;
    emit("save", selectedId.value, tipoSelecionado.value);
}

function tipoConfig(tipo: string) {
    switch (tipo) {
        case "titular":
            return { cls: "ed-chip--titular", label: "Titular" };
        case "substituto":
            return { cls: "ed-chip--substituto", label: "Substituto" };
        case "auxiliar":
            return { cls: "ed-chip--auxiliar", label: "Auxiliar" };
        default:
            return { cls: "ed-chip--default", label: tipo || "Outro" };
    }
}

function jaAtribuido(docId: string): string | null {
    const a = props.docentesAtuais.find((d: any) => d.id_docente === docId);
    return a?.tipo || null;
}
</script>

<template>
    <EdModal
        :modelValue="modelValue"
        title="Atribuir Docente"
        eyebrow="ATRIBUIÇÃO DOCENTE"
        :subtitle="componenteNome"
        size="md"
        closeButtonClass="ds-modal-close-btn"
        @update:modelValue="emit('update:modelValue', $event)"
    >
        <!-- Aviso quando já possui titular -->
        <div v-if="jaTemTitular" class="ed-warning-box">
            <Icon
                name="ph:warning-circle-bold"
                class="w-5 h-5 shrink-0 mt-0.5"
            />
            <div class="flex flex-col gap-0.5">
                <span class="ed-label-sm uppercase font-semibold">
                    TITULAR JÁ DEFINIDO
                </span>
                <p class="text-xs leading-relaxed">
                    Este componente já possui um Titular. Você pode adicionar
                    Substituto ou Auxiliar.
                </p>
            </div>
        </div>

        <!-- 01 / Papel na atribuição -->
        <section class="flex flex-col gap-3">
            <div class="ed-section-head">
                <h3 class="ed-label-md uppercase">01 / PAPEL NA ATRIBUIÇÃO</h3>
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    FUNÇÃO DOCENTE
                </span>
            </div>

            <div class="flex flex-col gap-1.5">
                <label class="ed-field-label ed-label-sm uppercase">
                    SELECIONAR PAPEL
                </label>
                <EdDropdown
                    v-model="tipoSelecionado"
                    :options="opcoesPapel"
                    ariaLabel="Papel do docente na atribuição"
                    variant="outlined"
                />
            </div>
        </section>

        <!-- 02 / Buscar e selecionar docente -->
        <section class="flex flex-col gap-3">
            <div class="ed-section-head">
                <h3 class="ed-label-md uppercase">02 / DOCENTES ELEGÍVEIS</h3>
                <span class="ed-count-pill ed-label-sm uppercase tabular-nums">
                    {{ docentesFiltrados.length }} DISPONÍVEL(IS)
                </span>
            </div>

            <!-- Busca -->
            <div class="relative flex items-center">
                <Icon
                    name="ph:magnifying-glass-bold"
                    class="ed-search-icon w-4 h-4"
                />
                <input
                    v-model="busca"
                    type="text"
                    placeholder="Buscar docente por nome ou email..."
                    aria-label="Buscar docente por nome ou email"
                    class="ed-input ed-input--search"
                />
            </div>

            <!-- Lista de docentes -->
            <div class="ed-docentes-list ed-scrollbar">
                <div
                    v-for="doc in docentesFiltrados"
                    :key="doc.id"
                    role="option"
                    :aria-selected="selectedId === doc.id"
                    tabindex="0"
                    class="ed-docente-card"
                    :class="{ 'ed-docente-card--selected': selectedId === doc.id }"
                    @click="toggleSelect(doc.id)"
                    @keydown.space.prevent="toggleSelect(doc.id)"
                    @keydown.enter.prevent="toggleSelect(doc.id)"
                >
                    <div class="ed-docente-bar" aria-hidden="true" />

                    <div class="ed-docente-avatar">
                        <span>{{
                            getDocenteNome(doc).charAt(0).toUpperCase()
                        }}</span>
                    </div>

                    <div class="flex-1 min-w-0">
                        <div class="flex items-center gap-2 min-w-0">
                            <p class="ed-docente-name truncate">
                                {{ getDocenteNome(doc) }}
                            </p>
                            <span
                                v-if="jaAtribuido(doc.id)"
                                class="ed-doc-atribuido ed-label-sm uppercase shrink-0"
                                :class="tipoConfig(jaAtribuido(doc.id)!).cls"
                            >
                                <span
                                    class="ed-doc-badge-dot"
                                    aria-hidden="true"
                                />
                                {{ tipoConfig(jaAtribuido(doc.id)!).label }}
                            </span>
                        </div>
                        <p class="ed-docente-email truncate">
                            {{ doc.email || "—" }}
                        </p>
                    </div>

                    <div
                        class="ed-docente-check"
                        :class="{
                            'ed-docente-check--active': selectedId === doc.id,
                        }"
                    >
                        <Icon
                            v-if="selectedId === doc.id"
                            name="ph:check-bold"
                            class="w-3 h-3"
                        />
                    </div>
                </div>

                <div v-if="docentesFiltrados.length === 0" class="ed-docentes-empty">
                    <Icon
                        name="ph:users-three-light"
                        class="w-8 h-8 mb-2"
                        style="color: var(--ed-outline)"
                    />
                    <span class="ed-label-sm uppercase">
                        Nenhum docente encontrado
                    </span>
                </div>
            </div>
        </section>

        <template #footer>
            <div class="flex items-center justify-end gap-2.5 w-full">
                <button
                    type="button"
                    class="ed-btn-secondary px-4 py-2"
                    :disabled="saving"
                    @click="emit('update:modelValue', false)"
                >
                    Cancelar
                </button>
                <button
                    type="button"
                    class="ed-btn-primary px-5 py-2 inline-flex items-center gap-2"
                    :disabled="!selectedId || saving"
                    @click="confirmar"
                >
                    <span v-if="saving" class="ed-btn-spinner" />
                    <span>{{
                        saving ? "Salvando..." : "Atribuir Docente"
                    }}</span>
                </button>
            </div>
        </template>
    </EdModal>
</template>

<style scoped>
.ed-warning-box {
    display: flex;
    align-items: flex-start;
    gap: 10px;
    padding: 12px 14px;
    border-radius: 4px;
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
    border: 1px solid var(--ed-outline-variant);
}

.ed-section-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
    padding-bottom: 8px;
    border-bottom: 1px solid var(--ed-outline-variant);
    color: var(--ed-secondary);
}

.ed-field-label {
    color: var(--ed-on-surface-variant);
}

.ed-count-pill {
    padding: 2px 8px;
    border-radius: 2px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
}

.ed-search-icon {
    position: absolute;
    left: 12px;
    color: var(--ed-on-surface-variant);
    pointer-events: none;
}

.ed-input {
    width: 100%;
    padding: 9px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant) !important;
    background-color: var(--ed-surface-lowest) !important;
    color: var(--ed-on-surface) !important;
    font-family: var(--ed-font-body);
    font-size: 13px;
    line-height: 18px;
    box-shadow: none !important;
}

.ed-input--search {
    padding-left: 36px !important;
}

.ed-input::placeholder {
    color: var(--ed-outline) !important;
}

.ed-input:focus {
    border-color: var(--ed-border-strong) !important;
    outline: none !important;
}

.ed-docentes-list {
    display: flex;
    flex-direction: column;
    gap: 8px;
    max-height: 260px;
    overflow-y: auto;
    padding-right: 2px;
}

.ed-docente-card {
    position: relative;
    display: flex;
    align-items: center;
    gap: 12px;
    padding: 11px 14px 11px 16px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    cursor: pointer;
    overflow: hidden;
    transition: border-color 100ms ease-out, background-color 100ms ease-out;
}

.ed-docente-card:hover {
    border-color: var(--ed-on-surface);
    background-color: var(--ed-surface-container);
}

.ed-docente-card--selected {
    border-color: var(--ed-secondary) !important;
    background-color: var(--ed-secondary-container) !important;
}

.ed-docente-bar {
    position: absolute;
    left: 0;
    top: 0;
    bottom: 0;
    width: 3px;
    background-color: var(--ed-secondary);
    opacity: 0;
    transition: opacity 100ms ease-out;
}

.ed-docente-card--selected .ed-docente-bar {
    opacity: 1;
}

.ed-docente-avatar {
    width: 36px;
    height: 36px;
    border-radius: 4px;
    flex-shrink: 0;
    background-color: var(--ed-surface-lowest);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface);
    font-family: var(--ed-font-display);
    font-size: 14px;
    font-weight: 700;
    display: flex;
    align-items: center;
    justify-content: center;
}

.ed-docente-name {
    font-family: var(--ed-font-body);
    font-size: 14px;
    line-height: 18px;
    font-weight: 600;
    color: var(--ed-on-surface);
}

.ed-docente-email {
    font-size: 12px;
    line-height: 16px;
    color: var(--ed-on-surface-variant);
    margin-top: 1px;
}

.ed-doc-atribuido {
    display: inline-flex;
    align-items: center;
    gap: 5px;
    padding: 2px 7px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    font-size: 10px;
    line-height: 12px;
}

.ed-doc-badge-dot {
    width: 5px;
    height: 5px;
    border-radius: 9999px;
    flex-shrink: 0;
}

.ed-chip--titular {
    background-color: var(--ed-success-container);
    border-color: color-mix(in srgb, var(--ed-success) 35%, transparent);
    color: var(--ed-on-success-container);
}
.ed-chip--titular .ed-doc-badge-dot {
    background-color: var(--ed-success);
}

.ed-chip--substituto {
    background-color: var(--ed-warning-container);
    border-color: color-mix(in srgb, var(--ed-warning) 35%, transparent);
    color: var(--ed-on-warning-container);
}
.ed-chip--substituto .ed-doc-badge-dot {
    background-color: var(--ed-warning);
}

.ed-chip--auxiliar {
    background-color: var(--ed-secondary-container);
    border-color: color-mix(in srgb, var(--ed-secondary) 35%, transparent);
    color: var(--ed-on-secondary-container);
}
.ed-chip--auxiliar .ed-doc-badge-dot {
    background-color: var(--ed-secondary);
}

.ed-chip--default {
    background-color: var(--ed-surface-container);
    border-color: var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
}
.ed-chip--default .ed-doc-badge-dot {
    background-color: var(--ed-outline);
}

.ed-docente-check {
    width: 20px;
    height: 20px;
    border-radius: 2px;
    flex-shrink: 0;
    border: 1px solid var(--ed-outline);
    background-color: var(--ed-surface-lowest);
    display: flex;
    align-items: center;
    justify-content: center;
    transition: background-color 100ms ease-out, border-color 100ms ease-out;
}

.ed-docente-check--active {
    background-color: var(--ed-primary);
    border-color: var(--ed-primary);
    color: var(--ed-on-primary);
}

.ed-docentes-empty {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    padding: 32px 16px;
    border: 1px dashed var(--ed-outline-variant);
    border-radius: 4px;
    color: var(--ed-on-surface-variant);
}

.ed-btn-spinner {
    width: 14px;
    height: 14px;
    border-radius: 9999px;
    border: 2px solid var(--ed-outline-variant);
    border-top-color: var(--ed-on-primary);
    animation: edSpin 0.8s linear infinite;
}

@keyframes edSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
