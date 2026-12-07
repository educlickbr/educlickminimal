<script setup lang="ts">
import { onMounted, ref, watch } from "vue";
import { useFormularios } from "~/composables/formularios/useFormularios";

definePageMeta({ layout: false });

const tabs = [
    { key: "perguntas", label: "BANCO DE PERGUNTAS" },
    { key: "configuracoes", label: "FORMULÁRIOS" },
];

const route = useRoute();
const router = useRouter();
const initialTab =
    typeof route.query.tab === "string" &&
    tabs.some((t) => t.key === route.query.tab)
        ? route.query.tab
        : "perguntas";

const activeTab = ref(initialTab);

function setActiveTab(k: string) {
    activeTab.value = k;
    router.replace({ query: { ...route.query, tab: k } });
}

const formulariosCtx = useFormularios();

onMounted(async () => {
    const q = typeof route.query.tab === "string" ? route.query.tab : null;
    if (q && tabs.some((t) => t.key === q)) activeTab.value = q;
    await formulariosCtx.init();
    if (activeTab.value === "configuracoes") {
        await formulariosCtx.initConfiguracoes();
    }
});

watch(activeTab, async (val) => {
    if (val === "configuracoes") await formulariosCtx.initConfiguracoes();
});
</script>

<template>
    <NuxtLayout name="wide-02">
        <template #header-tabs>
            <EdTabs
                :modelValue="activeTab"
                :options="tabs"
                ariaLabel="Seções de formulários"
                @update:modelValue="setActiveTab"
            />
        </template>

        <template #header-actions>
            <button
                v-if="activeTab === 'perguntas'"
                type="button"
                class="ed-btn-primary inline-flex items-center gap-2 px-4 py-2 text-xs sm:text-sm"
                @click="formulariosCtx.perguntasCtx.openNova()"
            >
                <Icon name="ph:plus-bold" class="w-3.5 h-3.5" />
                <span>Nova Pergunta</span>
            </button>
            <button
                v-if="
                    activeTab === 'configuracoes' &&
                    formulariosCtx.formView.value === 'list'
                "
                type="button"
                class="ed-btn-primary inline-flex items-center gap-2 px-4 py-2 text-xs sm:text-sm"
                @click="formulariosCtx.novoFormulario()"
            >
                <Icon name="ph:plus-bold" class="w-3.5 h-3.5" />
                <span>Novo Formulário</span>
            </button>
        </template>

        <FormulariosTabPerguntas
            v-if="activeTab === 'perguntas'"
            :perguntasCtx="formulariosCtx.perguntasCtx"
        />
        <FormulariosTabConfiguracoes
            v-if="activeTab === 'configuracoes'"
            :ctx="formulariosCtx"
        />
    </NuxtLayout>
</template>
