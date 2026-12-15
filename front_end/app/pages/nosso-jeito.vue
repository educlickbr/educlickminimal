<script setup lang="ts">
import { EDUCLICK_PORTAL_PAGES } from "~/composables/public/useEduclickLandingData";

definePageMeta({ layout: false });

const page = EDUCLICK_PORTAL_PAGES["nosso-jeito"];
</script>

<template>
    <LandingInstitucionalEduclickSubpageShell :page="page" />
</template>
