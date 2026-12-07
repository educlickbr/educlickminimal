<script setup lang="ts">
import { useMinhasAtividades } from "~/composables/programacao_atividades/useMinhasAtividades";
import ConteudoLinha from "~/components/minhas_atividades/ConteudoLinha.vue";

defineProps<{
    ctx: ReturnType<typeof useMinhasAtividades>;
}>();
</script>

<template>
    <div class="ed-arvore-box flex flex-col overflow-hidden relative min-h-0">
        <div
            class="ed-arvore-head px-4 py-3 border-b flex items-center justify-between gap-2 shrink-0"
        >
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Conteúdos
            </span>
            <slot name="header-right" />
        </div>

        <div
            v-if="ctx.loadingEstrutura.value"
            class="flex-1 flex flex-col items-center justify-center gap-3 py-12"
        >
            <div class="ed-spinner" />
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Carregando...
            </span>
        </div>

        <div
            v-else
            class="flex-1 min-h-0 overflow-y-auto p-3 flex flex-col gap-1.5 ed-scrollbar"
        >
            <!-- Programa -->
            <div class="flex flex-col">
                <button
                    type="button"
                    class="ed-acc-trigger"
                    @click="ctx.toggleSection('programa')"
                >
                    <Icon
                        name="ph:caret-down-bold"
                        class="ed-acc-arrow w-3 h-3"
                        :class="{
                            'ed-acc-arrow--open': ctx.isExpanded('programa'),
                        }"
                    />
                    <Icon
                        name="ph:books-bold"
                        class="w-3.5 h-3.5 shrink-0"
                        style="color: var(--ed-secondary)"
                    />
                    <span class="flex-1 truncate">Programa</span>
                    <span class="ed-acc-count ed-label-sm tabular-nums">
                        {{ ctx.getConteudos("programa").length }}
                    </span>
                </button>
                <div
                    v-if="ctx.isExpanded('programa')"
                    class="ed-acc-content"
                >
                    <div
                        v-if="ctx.isLoadingConteudos('programa')"
                        class="flex items-center gap-2 p-2.5"
                    >
                        <div class="ed-mini-spinner" />
                    </div>
                    <ConteudoLinha
                        v-for="c in ctx.getConteudos('programa')"
                        :key="'prog_' + c.id_conteudo"
                        :item="c"
                        :ativo="
                            ctx.conteudoAtivo.value?.id_conteudo ===
                            c.id_conteudo
                        "
                        @select="ctx.selecionarConteudo(c)"
                    />
                </div>
            </div>

            <!-- Componentes -->
            <div
                v-if="(ctx.estrutura.value?.componentes || []).length > 0"
                class="flex flex-col"
            >
                <button
                    type="button"
                    class="ed-acc-trigger"
                    @click="ctx.togglePasta('componentes')"
                >
                    <Icon
                        name="ph:caret-down-bold"
                        class="ed-acc-arrow w-3 h-3"
                        :class="{
                            'ed-acc-arrow--open': ctx.pastaAberta.componentes,
                        }"
                    />
                    <Icon
                        name="ph:folder-open-bold"
                        class="w-3.5 h-3.5 shrink-0"
                        style="color: var(--ed-secondary)"
                    />
                    <span class="flex-1 truncate">Componentes</span>
                    <span class="ed-acc-count ed-label-sm tabular-nums">
                        {{ ctx.estrutura.value.componentes.length }}
                    </span>
                </button>
                <div
                    v-if="ctx.pastaAberta.componentes"
                    class="ed-acc-content"
                >
                    <div
                        v-for="comp in ctx.estrutura.value.componentes"
                        :key="'comp_' + comp.id"
                        class="flex flex-col"
                    >
                        <button
                            type="button"
                            class="ed-acc-trigger ed-acc-trigger--sub"
                            @click="
                                ctx.toggleSection('componente:' + comp.id)
                            "
                        >
                            <Icon
                                name="ph:caret-down-bold"
                                class="ed-acc-arrow w-2.5 h-2.5"
                                :class="{
                                    'ed-acc-arrow--open': ctx.isExpanded(
                                        'componente:' + comp.id,
                                    ),
                                }"
                            />
                            <span class="flex-1 text-left truncate">
                                {{ comp.nome }}
                            </span>
                            <span class="ed-acc-count ed-label-sm tabular-nums">
                                {{
                                    ctx.getConteudos("componente:" + comp.id)
                                        .length
                                }}
                            </span>
                        </button>
                        <div
                            v-if="ctx.isExpanded('componente:' + comp.id)"
                            class="ed-acc-content"
                        >
                            <div
                                v-if="
                                    ctx.isLoadingConteudos(
                                        'componente:' + comp.id,
                                    )
                                "
                                class="flex items-center gap-2 p-2.5"
                            >
                                <div class="ed-mini-spinner" />
                            </div>
                            <ConteudoLinha
                                v-for="c in ctx.getConteudos(
                                    'componente:' + comp.id,
                                )"
                                :key="'comp_' + c.id_conteudo"
                                :item="c"
                                :ativo="
                                    ctx.conteudoAtivo.value?.id_conteudo ===
                                    c.id_conteudo
                                "
                                @select="ctx.selecionarConteudo(c)"
                            />
                        </div>
                    </div>
                </div>
            </div>

            <!-- Módulos/Ciclos -->
            <div
                v-if="(ctx.estrutura.value?.modulos || []).length > 0"
                class="flex flex-col"
            >
                <button
                    type="button"
                    class="ed-acc-trigger"
                    @click="ctx.togglePasta('modulos')"
                >
                    <Icon
                        name="ph:caret-down-bold"
                        class="ed-acc-arrow w-3 h-3"
                        :class="{
                            'ed-acc-arrow--open': ctx.pastaAberta.modulos,
                        }"
                    />
                    <Icon
                        name="ph:folder-open-bold"
                        class="w-3.5 h-3.5 shrink-0"
                        style="color: var(--ed-secondary)"
                    />
                    <span class="flex-1 truncate">Módulos/Ciclos</span>
                    <span class="ed-acc-count ed-label-sm tabular-nums">
                        {{ ctx.estrutura.value.modulos.length }}
                    </span>
                </button>
                <div v-if="ctx.pastaAberta.modulos" class="ed-acc-content">
                    <div
                        v-for="mod in ctx.estrutura.value.modulos"
                        :key="'mod_' + mod.id"
                        class="flex flex-col"
                    >
                        <button
                            type="button"
                            class="ed-acc-trigger ed-acc-trigger--sub"
                            @click="ctx.toggleSection('modulo:' + mod.id)"
                        >
                            <Icon
                                name="ph:caret-down-bold"
                                class="ed-acc-arrow w-2.5 h-2.5"
                                :class="{
                                    'ed-acc-arrow--open': ctx.isExpanded(
                                        'modulo:' + mod.id,
                                    ),
                                }"
                            />
                            <span class="flex-1 text-left truncate">
                                {{ mod.nome }}
                            </span>
                            <span class="ed-acc-count ed-label-sm tabular-nums">
                                {{
                                    ctx.getConteudos("modulo:" + mod.id)
                                        .length + ctx.aulasDoModulo(mod.id).length
                                }}
                            </span>
                        </button>
                        <div
                            v-if="ctx.isExpanded('modulo:' + mod.id)"
                            class="ed-acc-content"
                        >
                            <div
                                v-if="
                                    ctx.isLoadingConteudos('modulo:' + mod.id)
                                "
                                class="flex items-center gap-2 p-2.5"
                            >
                                <div class="ed-mini-spinner" />
                            </div>
                            <ConteudoLinha
                                v-for="c in ctx.getConteudos(
                                    'modulo:' + mod.id,
                                )"
                                :key="'mod_' + c.id_conteudo"
                                :item="c"
                                :ativo="
                                    ctx.conteudoAtivo.value?.id_conteudo ===
                                    c.id_conteudo
                                "
                                @select="ctx.selecionarConteudo(c)"
                            />

                            <!-- Aulas do módulo -->
                            <div
                                v-if="ctx.aulasDoModulo(mod.id).length > 0"
                                class="flex flex-col ml-2 mt-2 mb-1"
                            >
                                <span
                                    class="ed-label-sm uppercase mb-1 flex items-center gap-1"
                                    style="color: var(--ed-on-surface-variant)"
                                >
                                    <Icon
                                        name="ph:calendar-blank-bold"
                                        class="w-3 h-3"
                                    />
                                    <span>Aulas</span>
                                </span>
                                <div
                                    v-for="aula in ctx.aulasDoModulo(mod.id)"
                                    :key="'aula_' + aula.id"
                                    class="flex flex-col"
                                >
                                    <button
                                        type="button"
                                        class="ed-acc-trigger ed-acc-trigger--sub"
                                        @click="
                                            ctx.toggleSection(
                                                'calendario:' + aula.id,
                                            )
                                        "
                                    >
                                        <Icon
                                            name="ph:caret-down-bold"
                                            class="ed-acc-arrow w-2.5 h-2.5"
                                            :class="{
                                                'ed-acc-arrow--open':
                                                    ctx.isExpanded(
                                                        'calendario:' + aula.id,
                                                    ),
                                            }"
                                        />
                                        <span class="flex-1 text-left truncate">
                                            {{ aula.nome }}
                                        </span>
                                        <span
                                            class="ed-acc-count ed-label-sm tabular-nums"
                                        >
                                            {{
                                                ctx.getConteudos(
                                                    "calendario:" + aula.id,
                                                ).length
                                            }}
                                        </span>
                                    </button>
                                    <div
                                        v-if="
                                            ctx.isExpanded(
                                                'calendario:' + aula.id,
                                            )
                                        "
                                        class="ed-acc-content"
                                    >
                                        <div
                                            v-if="
                                                ctx.isLoadingConteudos(
                                                    'calendario:' + aula.id,
                                                )
                                            "
                                            class="flex items-center gap-2 p-2.5"
                                        >
                                            <div class="ed-mini-spinner" />
                                        </div>
                                        <ConteudoLinha
                                            v-for="c in ctx.getConteudos(
                                                'calendario:' + aula.id,
                                            )"
                                            :key="'aula_' + c.id_conteudo"
                                            :item="c"
                                            :ativo="
                                                ctx.conteudoAtivo.value
                                                    ?.id_conteudo ===
                                                c.id_conteudo
                                            "
                                            @select="ctx.selecionarConteudo(c)"
                                        />
                                    </div>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </div>
</template>

<style scoped>
.ed-arvore-box {
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
}

.ed-arvore-head {
    border-color: var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
}

.ed-acc-trigger {
    display: flex;
    align-items: center;
    gap: 8px;
    width: 100%;
    padding: 9px 12px;
    border-radius: 4px;
    border: 1px solid transparent;
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface);
    font-size: 13px;
    font-weight: 600;
    cursor: pointer;
    transition:
        background-color 140ms ease-out,
        border-color 140ms ease-out;
    text-align: left;
}

.ed-acc-trigger:hover {
    background-color: var(--ed-surface-container);
    border-color: var(--ed-outline-variant);
}

.ed-acc-trigger--sub {
    padding: 7px 10px;
    font-size: 12px;
    background-color: transparent;
}

.ed-acc-arrow {
    flex-shrink: 0;
    color: var(--ed-on-surface-variant);
    transition: transform 150ms ease-out;
}

.ed-acc-arrow--open {
    transform: rotate(180deg);
}

.ed-acc-count {
    margin-left: auto;
    padding: 1px 6px;
    border-radius: 2px;
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
    flex-shrink: 0;
}

.ed-acc-content {
    display: flex;
    flex-direction: column;
    gap: 2px;
    padding: 4px 0 4px 14px;
    border-left: 1px solid var(--ed-outline-variant);
    margin-left: 8px;
}

.ed-mini-spinner {
    width: 14px;
    height: 14px;
    border-radius: 9999px;
    border: 2px solid var(--ed-outline-variant);
    border-top-color: var(--ed-secondary);
    animation: edMiniSpin 0.8s linear infinite;
}

@keyframes edMiniSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
