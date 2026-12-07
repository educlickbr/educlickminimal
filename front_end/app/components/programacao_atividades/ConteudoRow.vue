<template>
    <div
        class="conteudo-row"
        :class="{ 'row--off': !item.ativo, 'row--destaque': item.destaque }"
    >
        <button
            v-if="item.id_arquivo"
            type="button"
            @click="props.onOpenFile?.(item.id_arquivo)"
            class="file-btn"
            title="Abrir arquivo"
        >
            <Icon name="ph:file-arrow-down-bold" class="w-3.5 h-3.5" />
        </button>
        <div v-else class="file-placeholder" />

        <div class="info-container">
            <span class="titulo" :class="{ destaque: item.destaque }">
                {{ item.titulo || item.conteudo_titulo }}
            </span>
            <div class="tags-container">
                <span class="tipo" :class="'tipo--' + item.tipo">
                    {{ item.tipo === "avaliacao" ? "questionário" : item.tipo }}
                </span>
                <span v-if="item.herdado" class="badge">Distribuição</span>
            </div>
        </div>

        <button
            type="button"
            @click="$emit('toggle')"
            class="toggle-switch-btn"
            :class="item.ativo ? 'on' : 'off'"
        >
            <span class="toggle-label">{{ item.ativo ? "Ativo" : "Oculto" }}</span>
            <div class="toggle-track">
                <div class="toggle-thumb" />
            </div>
        </button>

        <button
            type="button"
            @click="$emit('destaque')"
            class="star-btn"
            :class="{ 'star-btn--on': item.destaque }"
            :title="item.destaque ? 'Remover destaque' : 'Destacar'"
        >
            <Icon
                :name="item.destaque ? 'ph:star-fill' : 'ph:star-bold'"
                class="w-3.5 h-3.5"
            />
        </button>
    </div>
</template>

<script setup lang="ts">
const props = defineProps<{
    item: any;
    onOpenFile?: (id: string) => void | Promise<void>;
}>();

defineEmits<{
    toggle: [];
    destaque: [];
}>();
</script>

<style scoped>
.conteudo-row {
    display: flex;
    align-items: center;
    gap: 8px;
    padding: 7px 10px;
    border-radius: 4px;
    transition: all 0.2s ease;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
    margin: 2px 0;
}
.conteudo-row:hover {
    background-color: var(--ed-surface-container);
    border-color: var(--ed-secondary);
}
.row--off {
    opacity: 0.55;
    filter: grayscale(35%);
}
.row--destaque {
    background-color: color-mix(in srgb, var(--ed-warning-container) 35%, var(--ed-card-bg));
    border-color: var(--ed-warning);
}

.info-container {
    display: flex;
    flex-direction: column;
    flex: 1;
    min-width: 0;
    overflow: hidden;
    gap: 3px;
    justify-content: center;
}
.tags-container {
    display: flex;
    align-items: center;
    gap: 6px;
    flex-wrap: wrap;
}
.file-placeholder {
    width: 22px;
    height: 22px;
    flex-shrink: 0;
}

.toggle-switch-btn {
    display: flex;
    align-items: center;
    gap: 6px;
    border: none;
    background: transparent;
    cursor: pointer;
    padding: 0;
    margin-left: auto;
    margin-right: 2px;
    flex-shrink: 0;
}
.toggle-label {
    font-family: var(--ed-font-mono);
    font-size: 9px;
    font-weight: 600;
    text-transform: uppercase;
    letter-spacing: 0.05em;
    color: var(--ed-on-surface-variant);
    transition: color 0.15s ease;
}
.toggle-switch-btn.on .toggle-label {
    color: var(--ed-secondary);
}
.toggle-track {
    width: 24px;
    height: 14px;
    border-radius: 7px;
    background-color: var(--ed-outline-variant);
    position: relative;
    transition: background-color 0.2s ease;
}
.toggle-switch-btn.on .toggle-track {
    background-color: var(--ed-secondary);
}
.toggle-thumb {
    width: 10px;
    height: 10px;
    border-radius: 5px;
    background-color: var(--ed-on-primary);
    position: absolute;
    top: 2px;
    left: 2px;
    transition: transform 0.2s ease;
}
.toggle-switch-btn.on .toggle-thumb {
    transform: translateX(10px);
}

.tipo {
    font-family: var(--ed-font-mono);
    font-size: 9px;
    font-weight: 600;
    text-transform: uppercase;
    letter-spacing: 0.06em;
    padding: 1px 6px;
    border-radius: 2px;
    flex-shrink: 0;
}
.tipo--material {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}
.tipo--atividade {
    background-color: var(--ed-warning-container);
    color: var(--ed-warning);
}
.tipo--avaliacao {
    background-color: var(--ed-success-container);
    color: var(--ed-success);
}

.titulo {
    font-size: 0.75rem;
    font-weight: 600;
    color: var(--ed-on-surface);
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
}
.titulo.destaque {
    color: var(--ed-warning);
    font-weight: 700;
}

.file-btn {
    width: 22px;
    height: 22px;
    flex-shrink: 0;
    border: none;
    background: transparent;
    cursor: pointer;
    display: flex;
    align-items: center;
    justify-content: center;
    border-radius: 4px;
    color: var(--ed-on-surface-variant);
    transition: all 0.15s ease;
}
.file-btn:hover {
    color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
}

.star-btn {
    width: 22px;
    height: 22px;
    flex-shrink: 0;
    border: none;
    background: transparent;
    cursor: pointer;
    display: flex;
    align-items: center;
    justify-content: center;
    border-radius: 4px;
    color: var(--ed-on-surface-variant);
    transition: all 0.15s ease;
}
.star-btn:hover,
.star-btn--on {
    color: var(--ed-warning);
    background-color: var(--ed-warning-container);
}

.badge {
    font-family: var(--ed-font-mono);
    font-size: 9px;
    font-weight: 600;
    text-transform: uppercase;
    letter-spacing: 0.04em;
    padding: 1px 6px;
    border-radius: 2px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
    flex-shrink: 0;
}
</style>
