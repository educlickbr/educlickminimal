<script setup lang="ts">
defineProps<{ areaCount: number; nomeEntidade: string }>();
</script>

<template>
    <section class="relative py-20 px-6 overflow-hidden" aria-labelledby="oferta-title">
        <div class="absolute inset-0 bg-gradient-to-b from-primary/5 via-transparent to-transparent opacity-30" />
        <div class="absolute top-0 right-0 w-96 h-96 bg-primary/10 rounded-full blur-3xl -translate-y-1/2 translate-x-1/2" />
        <div class="max-w-6xl mx-auto relative z-10 text-center">
            <span class="inline-block px-4 py-1.5 rounded-full bg-primary/10 border border-primary/20 text-primary text-[10px] font-black uppercase tracking-widest mb-6">
                {{ areaCount }} Área(s) disponíveis
            </span>
            <h1 id="oferta-title" class="text-4xl md:text-6xl font-black mb-6 tracking-tight">
                Cursos e <span class="text-primary">Formações</span>
            </h1>
            <p class="text-lg text-secondary/60 max-w-2xl mx-auto leading-relaxed">
                Escolha sua área, inscreva-se e transforme seu futuro com a {{ nomeEntidade }}
            </p>
        </div>
    </section>
</template>
