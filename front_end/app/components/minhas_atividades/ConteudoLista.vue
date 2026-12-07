<script setup lang="ts">
import ConteudoLinha from "~/components/minhas_atividades/ConteudoLinha.vue";

defineProps<{
    secoes: { chave: string; nome: string; itens: any[] }[];
    ativoId: string | null;
}>();

const emit = defineEmits<{
    abrir: [item: any];
}>();
</script>

<template>
    <div class="flex flex-col gap-4">
        <!-- Seções agrupadas -->
        <div
            v-for="sec in secoes"
            :key="sec.chave"
            class="flex flex-col gap-1"
        >
            <div class="ed-secao-header">
                <Icon
                    name="ph:folder-open-bold"
                    class="w-3.5 h-3.5 shrink-0"
                    style="color: var(--ed-secondary)"
                />
                <span class="ed-label-sm uppercase truncate">
                    {{ sec.nome }}
                </span>
                <span class="ed-secao-count ed-label-sm tabular-nums">
                    {{ sec.itens.length }}
                </span>
            </div>
            <ConteudoLinha
                v-for="c in sec.itens"
                :key="sec.chave + '_' + c.id_conteudo"
                :item="c"
                :ativo="ativoId === c.id_conteudo"
                @select="emit('abrir', c)"
            />
        </div>

        <!-- Vazio -->
        <div
            v-if="secoes.length === 0"
            class="ed-empty-box flex flex-col items-center justify-center gap-2 py-12 px-6 text-center"
        >
            <Icon
                name="ph:files-bold"
                class="w-8 h-8"
                style="color: var(--ed-outline)"
            />
            <p class="text-sm font-semibold" style="color: var(--ed-on-surface)">
                Nenhum conteúdo encontrado
            </p>
            <p
                class="ed-label-sm uppercase mt-0.5"
                style="color: var(--ed-on-surface-variant)"
            >
                Ajuste os filtros ou aguarde o carregamento
            </p>
        </div>
    </div>
</template>

<style scoped>
.ed-secao-header {
    display: flex;
    align-items: center;
    gap: 6px;
    padding: 6px 8px 4px;
    color: var(--ed-on-surface-variant);
    border-bottom: 1px solid var(--ed-outline-variant);
    margin-bottom: 4px;
}

.ed-secao-count {
    margin-left: auto;
    padding: 1px 6px;
    border-radius: 2px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface);
    flex-shrink: 0;
}

.ed-empty-box {
    border: 1px dashed var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
}
</style>
