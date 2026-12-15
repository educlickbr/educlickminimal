<script setup lang="ts">
import { EDUCLICK_PORTAL_PAGES } from "~/composables/public/useEduclickLandingData";

definePageMeta({ layout: false });

const page = EDUCLICK_PORTAL_PAGES["sob-medida"];
</script>

<template>
    <LandingInstitucionalEduclickSubpageShell :page="page">
        <template #extra="{ activeItem }">
            <div v-if="activeItem.letter === 'C'" class="pt-1">
                <NuxtLink to="/sp-escola-de-danca" class="ed-home-slash-btn">
                    <span class="ed-home-slash-prefix" aria-hidden="true">/</span>
                    <span class="ed-home-slash-label">
                        Ler o relato completo da SP Escola de Dança
                    </span>
                </NuxtLink>
            </div>
        </template>
    </LandingInstitucionalEduclickSubpageShell>
</template>
