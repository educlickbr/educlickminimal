<script setup lang="ts">
/**
 * LandingContato.vue - Canais Oficiais de Atendimento da ENSI (.ed-shell)
 */
</script>

<template>
    <section id="contato" class="ensi-section">
        <div class="max-w-7xl mx-auto px-4 sm:px-8 py-16 sm:py-24 space-y-12">
            <!-- Cabeçalho -->
            <div class="max-w-2xl space-y-4">
                <span class="ensi-badge ed-label-sm uppercase inline-block px-3 py-1">
                    Fale conosco
                </span>
                <h2 class="ed-font-headline text-3xl sm:text-4xl tracking-tight uppercase ensi-title">
                    Canais Oficiais de Atendimento
                </h2>
                <p class="text-base leading-relaxed ensi-body">
                    Estamos à disposição para atender você. Entre em contato pelos nossos canais oficiais:
                </p>
            </div>

            <!-- Cards de Contatos Reais -->
            <div class="grid grid-cols-1 md:grid-cols-3 gap-6">
                <!-- Card 1: WhatsApp -->
                <a
                    href="https://wa.me/5511944998004"
                    target="_blank"
                    rel="noopener noreferrer"
                    class="ensi-contact-card p-6 flex flex-col justify-between gap-4 no-underline group"
                >
                    <div class="space-y-3">
                        <div class="ensi-icon-box w-11 h-11 flex items-center justify-center">
                            <Icon name="ph:whatsapp-logo-bold" class="w-5 h-5" />
                        </div>
                        <p class="ed-label-sm uppercase ensi-accent">WhatsApp</p>
                        <p class="ed-font-headline text-lg ensi-title ensi-contact-highlight">
                            (11) 94499-8004
                        </p>
                        <p class="text-sm ensi-body">
                            Atendimento direto com nossa equipe.
                        </p>
                    </div>
                </a>

                <!-- Card 2: E-mail -->
                <a
                    href="mailto:contato@ensi.com.br"
                    class="ensi-contact-card p-6 flex flex-col justify-between gap-4 no-underline group"
                >
                    <div class="space-y-3">
                        <div class="ensi-icon-box w-11 h-11 flex items-center justify-center">
                            <Icon name="ph:envelope-simple-bold" class="w-5 h-5" />
                        </div>
                        <p class="ed-label-sm uppercase ensi-accent">E-mail de atendimento</p>
                        <p class="ed-font-headline text-lg ensi-title ensi-contact-highlight break-all">
                            contato@ensi.com.br
                        </p>
                        <p class="text-sm ensi-body">
                            Dúvidas acadêmicas e institucionais.
                        </p>
                    </div>
                </a>

                <!-- Card 3: Endereço Oficial -->
                <div class="ensi-contact-card p-6 flex flex-col justify-between gap-4">
                    <div class="space-y-3">
                        <div class="ensi-icon-box w-11 h-11 flex items-center justify-center">
                            <Icon name="ph:map-pin-bold" class="w-5 h-5" />
                        </div>
                        <p class="ed-label-sm uppercase ensi-accent">Endereço</p>
                        <div class="space-y-1">
                            <p class="ed-font-headline text-base ensi-title">
                                Rua Pascoal da Ribeira, 152
                            </p>
                            <p class="text-sm ensi-body">
                                Acesso pela Rua Tomás Vila Real
                            </p>
                            <p class="text-sm ensi-body">
                                Jardim Consórcio, São Paulo - SP
                            </p>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </section>
</template>

<style scoped>
.ensi-section {
    background-color: var(--ed-surface-low);
    border-top: 1px solid var(--ed-outline-variant);
}

.ensi-badge {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    border-radius: 2px;
}

.ensi-title {
    color: var(--ed-on-surface);
}

.ensi-body {
    color: var(--ed-on-surface-variant);
}

.ensi-accent {
    color: var(--ed-secondary);
}

.ensi-icon-box {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    border-radius: 4px;
}

.ensi-contact-card {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    transition: border-color 140ms ease-out;
}

a.ensi-contact-card:hover {
    border-color: var(--ed-border-strong);
}

a.ensi-contact-card:hover .ensi-contact-highlight {
    color: var(--ed-secondary);
}
</style>
