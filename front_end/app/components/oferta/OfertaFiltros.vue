<script setup lang="ts">
import type { CatalogArea } from "~/composables/useCatalogoPublico";

defineProps<{
    areas: CatalogArea[];
    activeArea: string | null;
    programCount: number;
}>();

const emit = defineEmits<{ select: [areaId: string | null] }>();
</script>

<template>
    <div class="flex items-center justify-between mb-10 overflow-x-auto pb-2">
        <div class="flex gap-2" role="tablist" aria-label="Filtrar por área">
            <button
                type="button"
                role="tab"
                :aria-selected="!activeArea"
                @click="emit('select', null)"
                :class="[
                    'px-4 py-2 rounded-xl text-xs font-bold uppercase tracking-widest transition-all border',
                    !activeArea
                        ? 'bg-primary text-white border-primary shadow-lg shadow-primary/20'
                        : 'bg-div-15 text-secondary/50 border-divider hover:text-text hover:border-primary/20',
                ]"
            >
                Todas
            </button>
            <button
                v-for="area in areas"
                :key="area.id"
                type="button"
                role="tab"
                :aria-selected="activeArea === area.id"
                @click="emit('select', area.id)"
                :class="[
                    'px-4 py-2 rounded-xl text-xs font-bold uppercase tracking-widest transition-all border',
                    activeArea === area.id
                        ? 'bg-primary text-white border-primary shadow-lg shadow-primary/20'
                        : 'bg-div-15 text-secondary/50 border-divider hover:text-text hover:border-primary/20',
                ]"
            >
                {{ area.nome_area }}
            </button>
        </div>
        <span class="text-[10px] font-bold text-secondary/30 uppercase tracking-widest shrink-0 ml-4">
            {{ programCount }} programa(s)
        </span>
    </div>
</template>
