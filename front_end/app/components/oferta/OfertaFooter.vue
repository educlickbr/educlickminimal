<script setup lang="ts">
defineProps<{ logoUrl: string; nomeEntidade: string }>();
</script>

<template>
    <footer class="py-12 border-t border-divider text-center bg-background">
        <div class="flex items-center justify-center gap-3 mb-6">
            <img :src="logoUrl" :alt="nomeEntidade" class="h-6 w-auto rounded" />
            <span class="text-sm font-bold text-text">{{ nomeEntidade }}</span>
        </div>
        <p class="text-[10px] text-secondary/40">&copy; 2026 {{ nomeEntidade }}. Todos os direitos reservados.</p>
    </footer>
</template>
