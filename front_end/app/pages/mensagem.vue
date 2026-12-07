<script setup lang="ts">
import { useAppStore } from "../../stores/app";
import EdAuthShell from "~/components/auth/EdAuthShell.vue";

definePageMeta({
    layout: false,
    pageTransition: {
        name: "fade",
        mode: "out-in",
    },
});

const store = useAppStore();
const router = useRouter();
const entityName = ref<string | null>(null);

onMounted(async () => {
    if (!store.statusMessage.message) {
        router.push("/auth/login");
        return;
    }

    const { aplicarTemaDaEntidadePublica } = useTemaEntidade();
    const aplicouEntidade = await aplicarTemaDaEntidadePublica();
    if (aplicouEntidade?.success) {
        entityName.value = aplicouEntidade.entidade?.nome || null;
        const docTheme = document.documentElement.getAttribute("data-theme");
        store.isDark = docTheme !== "light";
    } else {
        store.initTheme();
    }
});

const iconName = computed(() => {
    switch (store.statusMessage.type) {
        case "success":
            return "ph:check-circle-bold";
        case "error":
            return "ph:warning-circle-bold";
        default:
            return "ph:info-bold";
    }
});

const statusStyleClass = computed(() => {
    switch (store.statusMessage.type) {
        case "success":
            return "ed-status-icon--success";
        case "error":
            return "ed-status-icon--error";
        default:
            return "ed-status-icon--info";
    }
});

const handleAction = () => {
    if (store.statusMessage.actionPath) {
        router.push(store.statusMessage.actionPath);
    } else {
        router.push("/");
    }
};
</script>

<template>
    <EdAuthShell
        eyebrow="NOTIFICAÇÃO"
        :entity-name="entityName"
        back-to="/auth/login"
        back-label="Login"
    >
        <div class="flex flex-col items-center text-center gap-5 py-2">
            <div class="ed-status-icon" :class="statusStyleClass">
                <Icon :name="iconName" class="w-7 h-7" />
            </div>

            <div class="flex flex-col gap-2">
                <h1
                    v-if="store.statusMessage.title"
                    class="ed-font-headline text-2xl tracking-tight"
                    style="color: var(--ed-on-surface)"
                >
                    {{ store.statusMessage.title }}
                </h1>

                <p
                    class="text-xs sm:text-sm leading-relaxed"
                    style="color: var(--ed-on-surface-variant)"
                >
                    {{ store.statusMessage.message }}
                </p>
            </div>

            <button
                type="button"
                class="ed-btn-primary w-full py-3.5 px-6 mt-2 ed-label-md uppercase"
                @click="handleAction"
            >
                {{ store.statusMessage.actionLabel || "Continuar" }}
            </button>
        </div>
    </EdAuthShell>
</template>

<style scoped>
.ed-status-icon {
    width: 56px;
    height: 56px;
    border-radius: 4px;
    display: flex;
    align-items: center;
    justify-content: center;
    border: 1px solid var(--ed-outline-variant);
}

.ed-status-icon--success {
    border-color: var(--ed-success);
    background-color: var(--ed-success-container);
    color: var(--ed-on-success-container);
}

.ed-status-icon--error {
    border-color: var(--ed-error);
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
}

.ed-status-icon--info {
    border-color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.fade-enter-active,
.fade-leave-active {
    transition: opacity 0.3s ease;
}

.fade-enter-from,
.fade-leave-to {
    opacity: 0;
}
</style>
