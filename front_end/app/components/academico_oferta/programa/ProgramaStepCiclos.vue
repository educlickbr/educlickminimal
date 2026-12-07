<script setup lang="ts">
import { computed } from "vue";

const props = defineProps<{
    origem: string | null;
    idCurso: string | null;
    ciclosSelecionados: string[];
    listCursos: any[];
    ciclosEncontrados: any[];
    loadingCiclos: boolean;
    modulosPendentesCurso: string[];
    formatDateShort: (d: string) => string;
}>();

const emit = defineEmits<{
    "update:idCurso": [value: string | null];
    "update:ciclosSelecionados": [value: string[]];
    fetchCursoCiclos: [];
}>();

const opcoesCursos = computed(() => [
    { value: "", label: "SELECIONE UM CURSO..." },
    ...props.listCursos.map((c) => ({
        value: c.id,
        label: c.nome_curso,
    })),
]);

const cursoModel = computed({
    get: () => props.idCurso || "",
    set: (v: string) => {
        emit("update:idCurso", v || null);
        emit("fetchCursoCiclos");
    },
});

function toggleCiclo(id: string, checked: boolean) {
    const updated = checked
        ? [...props.ciclosSelecionados, id]
        : props.ciclosSelecionados.filter((c) => c !== id);
    emit("update:ciclosSelecionados", updated);
}
</script>

<template>
    <div class="flex flex-col gap-5 min-w-0">
        <!-- Seletor de Curso (origem: curso) -->
        <div v-if="origem === 'curso'" class="ed-field-group">
            <span class="ed-field-label ed-label-sm uppercase">
                CURSO BASE
            </span>
            <EdDropdown
                v-model="cursoModel"
                :options="opcoesCursos"
                aria-label="Curso base"
                variant="outlined"
            />
        </div>

        <!-- Loading ciclos -->
        <div
            v-if="loadingCiclos"
            class="py-10 flex flex-col items-center justify-center gap-3"
        >
            <div class="ed-spinner" />
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Buscando ciclos disponíveis...
            </span>
        </div>

        <!-- Lista de ciclos -->
        <div
            v-else-if="ciclosEncontrados.length > 0"
            class="flex flex-col gap-3"
        >
            <div class="flex items-center justify-between gap-2 flex-wrap">
                <div class="flex items-center gap-2">
                    <Icon
                        name="ph:check-circle-bold"
                        class="w-4 h-4"
                        style="color: var(--ed-success)"
                    />
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        CICLOS DISPONÍVEIS
                    </span>
                </div>
                <span class="ed-count-badge ed-label-sm uppercase tabular-nums">
                    {{ ciclosSelecionados.length }} /
                    {{ ciclosEncontrados.length }} SELECIONADOS
                </span>
            </div>

            <div class="flex flex-col gap-2">
                <label
                    v-for="ciclo in ciclosEncontrados"
                    :key="ciclo.id"
                    class="ed-ciclo-item"
                    :class="{
                        'ed-ciclo-item--selected':
                            ciclosSelecionados.includes(ciclo.id),
                    }"
                >
                    <div class="pt-0.5 shrink-0">
                        <input
                            type="checkbox"
                            :value="ciclo.id"
                            :checked="ciclosSelecionados.includes(ciclo.id)"
                            class="sr-only"
                            @change="
                                toggleCiclo(
                                    ciclo.id,
                                    ($event.target as HTMLInputElement).checked,
                                )
                            "
                        />
                        <div class="ed-checkbox-box">
                            <Icon
                                v-if="ciclosSelecionados.includes(ciclo.id)"
                                name="ph:check-bold"
                                class="w-3 h-3"
                            />
                        </div>
                    </div>

                    <div class="flex-1 min-w-0 flex flex-col gap-1">
                        <p class="text-sm font-semibold truncate">
                            {{ ciclo.modulo_nome }}
                        </p>
                        <p
                            class="text-xs truncate"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            {{ ciclo.descricao || "Sem descrição" }}
                        </p>
                        <div
                            class="flex items-center gap-1.5 ed-label-sm tabular-nums mt-0.5"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            <Icon name="ph:calendar-blank-bold" class="w-3.5 h-3.5" />
                            <span>
                                {{ formatDateShort(ciclo.data_ini) }} →
                                {{ formatDateShort(ciclo.data_fim) }}
                            </span>
                        </div>
                    </div>
                </label>
            </div>

            <!-- Aviso de matriz incompleta -->
            <div
                v-if="origem === 'curso' && modulosPendentesCurso.length > 0"
                class="ed-warning-box"
            >
                <Icon
                    name="ph:warning-circle-bold"
                    class="w-4 h-4 shrink-0 mt-0.5"
                />
                <div class="min-w-0">
                    <p class="ed-label-sm uppercase font-semibold mb-0.5">
                        MATRIZ INCOMPLETA
                    </p>
                    <p class="text-xs leading-relaxed">
                        Existem módulos deste curso sem nenhum ciclo programado
                        disponível.
                    </p>
                </div>
            </div>
        </div>

        <!-- Vazio -->
        <div
            v-else-if="(origem === 'curso' && idCurso) || origem === 'ciclo'"
            class="ed-empty-box"
        >
            <Icon
                name="ph:calendar-blank-bold"
                class="w-7 h-7 mb-2"
                style="color: var(--ed-outline)"
            />
            <p class="text-xs" style="color: var(--ed-on-surface-variant)">
                Nenhum ciclo programado encontrado
            </p>
        </div>
    </div>
</template>

<style scoped>
.ed-field-group {
    display: flex;
    flex-direction: column;
    gap: 6px;
}

.ed-field-label {
    color: var(--ed-on-surface-variant);
}

.ed-count-badge {
    padding: 2px 8px;
    border-radius: 2px;
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-ciclo-item {
    display: flex;
    align-items: flex-start;
    gap: 12px;
    padding: 12px 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
    cursor: pointer;
    transition: border-color 100ms ease-out, background-color 100ms ease-out;
}

.ed-ciclo-item:hover {
    border-color: var(--ed-on-surface);
}

.ed-ciclo-item--selected {
    border-color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
}

.ed-checkbox-box {
    width: 18px;
    height: 18px;
    border-radius: 2px;
    border: 1px solid var(--ed-border-strong);
    background-color: var(--ed-surface-lowest);
    color: var(--ed-on-primary);
    display: flex;
    align-items: center;
    justify-content: center;
    transition: background-color 100ms ease-out, border-color 100ms ease-out;
}

.ed-ciclo-item--selected .ed-checkbox-box {
    border-color: var(--ed-primary);
    background-color: var(--ed-primary);
    color: var(--ed-on-primary);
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

.ed-empty-box {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    padding: 32px 16px;
    border: 1px dashed var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
    text-align: center;
}
</style>
