<script setup lang="ts">
import { onBeforeUnmount, onMounted, ref } from "vue";

interface Point3D {
    x: number;
    y: number;
    z: number;
    tone: "ink" | "purple" | "sage";
    size: number;
    phase: number;
    drift: number;
}

const canvasRef = ref<HTMLCanvasElement | null>(null);

let rafId = 0;
let points: Point3D[] = [];
let targetYaw = 0;
let targetPitch = 0;
let currentYaw = 0;
let currentPitch = 0;
let reducedMotion = false;

/** Gera pontos ao longo de um segmento 3D (wireframe pontilhado estilo nuvem de pontos) */
function addLinePoints(
    list: Point3D[],
    x1: number,
    y1: number,
    z1: number,
    x2: number,
    y2: number,
    z2: number,
    steps: number,
    tone: Point3D["tone"] = "ink",
    jitter = 0.03,
) {
    for (let i = 0; i <= steps; i++) {
        const t = i / Math.max(1, steps);
        const jx = (Math.random() - 0.5) * jitter;
        const jy = (Math.random() - 0.5) * jitter;
        const jz = (Math.random() - 0.5) * jitter;
        list.push({
            x: x1 + (x2 - x1) * t + jx,
            y: y1 + (y2 - y1) * t + jy,
            z: z1 + (z2 - z1) * t + jz,
            tone,
            size: tone === "ink" ? 1.15 : 1.45,
            phase: Math.random() * Math.PI * 2,
            drift: 0.008 + Math.random() * 0.015,
        });
    }
}

/** Gera um prisma / mesa / palco pontilhado em 3D */
function addBox(
    list: Point3D[],
    cx: number,
    cy: number,
    cz: number,
    w: number,
    h: number,
    d: number,
    density: number,
    tone: Point3D["tone"] = "ink",
) {
    const x0 = cx - w / 2;
    const x1 = cx + w / 2;
    const y0 = cy;
    const y1 = cy + h;
    const z0 = cz - d / 2;
    const z1 = cz + d / 2;

    // 4 arestas superiores
    addLinePoints(list, x0, y1, z0, x1, y1, z0, density, tone);
    addLinePoints(list, x1, y1, z0, x1, y1, z1, density, tone);
    addLinePoints(list, x1, y1, z1, x0, y1, z1, density, tone);
    addLinePoints(list, x0, y1, z1, x0, y1, z0, density, tone);

    // 4 pernas / arestas verticais
    const vSteps = Math.max(4, Math.round(density * 0.65));
    addLinePoints(list, x0, y0, z0, x0, y1, z0, vSteps, tone);
    addLinePoints(list, x1, y0, z0, x1, y1, z0, vSteps, tone);
    addLinePoints(list, x1, y0, z1, x1, y1, z1, vSteps, tone);
    addLinePoints(list, x0, y0, z1, x0, y1, z1, vSteps, tone);
}

/** Constrói a cena 3D pontilhada: sala de aula / estúdio cultural não-hierárquico */
function buildClassroomCloud(): Point3D[] {
    const list: Point3D[] = [];

    // 1. Piso arquitetônico amplo cobrindo a tela toda
    for (let gx = -6.4; gx <= 6.4; gx += 0.92) {
        addLinePoints(list, gx, 0, -4.6, gx, 0, 4.6, 20, "ink", 0.045);
    }
    for (let gz = -4.6; gz <= 4.6; gz += 0.92) {
        addLinePoints(list, -6.4, 0, gz, 6.4, 0, gz, 24, "ink", 0.045);
    }

    // 2. Quadro / tela de projeção ao fundo (estúdio / sala livre)
    addLinePoints(list, -2.1, 0.9, -2.7, 2.1, 0.9, -2.7, 26, "purple", 0.025);
    addLinePoints(list, -2.1, 2.45, -2.7, 2.1, 2.45, -2.7, 26, "purple", 0.025);
    addLinePoints(list, -2.1, 0.9, -2.7, -2.1, 2.45, -2.7, 12, "ink", 0.02);
    addLinePoints(list, 2.1, 0.9, -2.7, 2.1, 2.45, -2.7, 12, "ink", 0.02);
    // Anotações / diagrama pontilhado dentro do quadro
    addLinePoints(list, -1.4, 1.95, -2.68, -0.3, 1.95, -2.68, 8, "sage", 0.02);
    addLinePoints(list, -1.4, 1.6, -2.68, 0.5, 1.6, -2.68, 12, "ink", 0.02);
    addLinePoints(list, 0.85, 1.25, -2.68, 1.55, 2.05, -2.68, 9, "purple", 0.02);

    // 3. Mesa central circular / roda de conversa PBL (não-hierárquica)
    const circlePts = 54;
    const tableRadius = 1.15;
    for (let i = 0; i < circlePts; i++) {
        const a = (i / circlePts) * Math.PI * 2;
        const px = Math.cos(a) * tableRadius;
        const pz = Math.sin(a) * tableRadius + 0.15;
        list.push({
            x: px,
            y: 0.72,
            z: pz,
            tone: i % 5 === 0 ? "purple" : "ink",
            size: i % 5 === 0 ? 1.5 : 1.2,
            phase: a,
            drift: 0.01,
        });
    }
    // Pés da mesa central
    for (let i = 0; i < 4; i++) {
        const a = (i / 4) * Math.PI * 2 + Math.PI / 4;
        addLinePoints(
            list,
            Math.cos(a) * 0.72,
            0,
            Math.sin(a) * 0.72 + 0.15,
            Math.cos(a) * 0.72,
            0.72,
            Math.sin(a) * 0.72 + 0.15,
            6,
            "ink",
            0.015,
        );
    }

    // 4. Bancadas / carteiras modulares dispostas em arco aberto
    const desks: [number, number, Point3D["tone"]][] = [
        [-2.35, -0.4, "ink"],
        [2.35, -0.4, "sage"],
        [-2.0, 1.45, "sage"],
        [2.0, 1.45, "ink"],
        [0, 2.15, "purple"],
    ];
    for (const [dx, dz, tone] of desks) {
        addBox(list, dx, 0, dz, 0.95, 0.68, 0.56, 8, tone);
        // Banco/cadeira em frente à bancada
        addBox(list, dx, 0, dz + 0.55, 0.4, 0.42, 0.36, 4, "ink");
    }

    // 5. Luminárias / refletores suspensos (palco + sala cultural)
    const lamps = [-1.6, 0, 1.6];
    for (const lx of lamps) {
        addLinePoints(list, lx, 2.65, -0.2, lx, 3.25, -0.2, 6, "ink", 0.01);
        for (let k = 0; k < 14; k++) {
            const a = (k / 14) * Math.PI * 2;
            list.push({
                x: lx + Math.cos(a) * 0.24,
                y: 2.62,
                z: -0.2 + Math.sin(a) * 0.24,
                tone: k % 2 === 0 ? "purple" : "sage",
                size: 1.35,
                phase: a,
                drift: 0.015,
            });
        }
    }

    // 6. Partículas soltas "derretendo" pela tela inteira
    for (let i = 0; i < 220; i++) {
        const angle = Math.random() * Math.PI * 2;
        const radius = 1.2 + Math.random() * 6.2;
        list.push({
            x: Math.cos(angle) * radius,
            y: -0.2 + Math.random() * 3.8,
            z: Math.sin(angle) * radius,
            tone: i % 4 === 0 ? "purple" : i % 3 === 0 ? "sage" : "ink",
            size: 1.0 + Math.random() * 1.0,
            phase: Math.random() * Math.PI * 2,
            drift: 0.025 + Math.random() * 0.035,
        });
    }

    return list;
}

function drawFrame(timeMs: number) {
    const canvas = canvasRef.value;
    if (!canvas) return;
    const ctx = canvas.getContext("2d");
    if (!ctx) return;

    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    const w = canvas.clientWidth;
    const h = canvas.clientHeight;
    if (canvas.width !== Math.round(w * dpr) || canvas.height !== Math.round(h * dpr)) {
        canvas.width = Math.round(w * dpr);
        canvas.height = Math.round(h * dpr);
    }

    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, w, h);

    const t = reducedMotion ? 0 : timeMs * 0.00055;
    currentYaw += (targetYaw - currentYaw) * 0.045;
    currentPitch += (targetPitch - currentPitch) * 0.045;

    const yaw = -0.34 + Math.sin(t * 0.5) * 0.055 + currentYaw;
    const pitch = 0.36 + Math.cos(t * 0.4) * 0.025 + currentPitch;

    const cosY = Math.cos(yaw);
    const sinY = Math.sin(yaw);
    const cosP = Math.cos(pitch);
    const sinP = Math.sin(pitch);

    const fov = Math.max(w, h) * 0.68;
    const camZ = 6.2;
    const centerX = w * 0.5;
    const centerY = h * 0.54;

    for (let i = 0; i < points.length; i++) {
        const p = points[i]!;
        const floatY = reducedMotion
            ? 0
            : Math.sin(t * 1.4 + p.phase) * p.drift;

        // Rotação Y (yaw)
        const rx = p.x * cosY - p.z * sinY;
        const rz1 = p.x * sinY + p.z * cosY;

        // Rotação X (pitch) — deslocando o centro vertical para y=1.1
        const py = p.y - 1.05 + floatY;
        const ry = py * cosP - rz1 * sinP;
        const rz = py * sinP + rz1 * cosP;

        const depth = camZ + rz;
        if (depth <= 0.5) continue;

        const scale = fov / depth;
        const sx = centerX + rx * scale;
        const sy = centerY - ry * scale;

        if (sx < -20 || sx > w + 20 || sy < -20 || sy > h + 20) continue;

        // Atenuação suave pela profundidade (bem leve, quase dissolvendo no papel claro)
        const depthFade = Math.max(0.1, Math.min(1, 1 - (depth - 3.6) / 7.8));
        const r = Math.max(0.75, p.size * (scale / 122));

        if (p.tone === "purple") {
            ctx.fillStyle = `rgba(78, 69, 213, ${(0.17 * depthFade).toFixed(3)})`;
        } else if (p.tone === "sage") {
            ctx.fillStyle = `rgba(46, 125, 91, ${(0.15 * depthFade).toFixed(3)})`;
        } else {
            ctx.fillStyle = `rgba(27, 28, 26, ${(0.11 * depthFade).toFixed(3)})`;
        }

        ctx.fillRect(sx - r * 0.5, sy - r * 0.5, r, r);
    }

    if (!reducedMotion) {
        rafId = requestAnimationFrame(drawFrame);
    }
}

function onPointerMove(e: PointerEvent) {
    if (reducedMotion) return;
    const nx = e.clientX / Math.max(1, window.innerWidth) - 0.5;
    const ny = e.clientY / Math.max(1, window.innerHeight) - 0.5;
    targetYaw = nx * 0.16;
    targetPitch = ny * 0.09;
}

function onResize() {
    if (reducedMotion) {
        drawFrame(0);
    }
}

onMounted(() => {
    reducedMotion = window.matchMedia(
        "(prefers-reduced-motion: reduce)",
    ).matches;
    points = buildClassroomCloud();
    window.addEventListener("pointermove", onPointerMove, { passive: true });
    window.addEventListener("resize", onResize, { passive: true });
    drawFrame(0);
});

onBeforeUnmount(() => {
    if (rafId) cancelAnimationFrame(rafId);
    window.removeEventListener("pointermove", onPointerMove);
    window.removeEventListener("resize", onResize);
});
</script>

<template>
    <div class="ed-bg-atmosphere" aria-hidden="true">
        <!-- Nuvem de pontos 3D de sala de aula / estúdio cultural ocupando a página toda -->
        <canvas ref="canvasRef" class="ed-bg-canvas" />

        <!-- Textura sutil de grão de papel impresso -->
        <div class="ed-bg-grain" />
    </div>
</template>

<style scoped>
.ed-bg-atmosphere {
    position: fixed;
    inset: 0;
    width: 100vw;
    height: 100dvh;
    z-index: 0;
    pointer-events: none;
    overflow: hidden;
}

.ed-bg-canvas {
    position: absolute;
    inset: 0;
    width: 100%;
    height: 100%;
    display: block;
    opacity: 0.72;
}

.ed-bg-grain {
    position: absolute;
    inset: 0;
    opacity: 0.028;
    background-image: radial-gradient(#1b1c1a 0.65px, transparent 0.65px);
    background-size: 5px 5px;
}
</style>
