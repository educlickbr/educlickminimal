export interface EditorialPdfKpi {
    label: string;
    value: string | number;
    hint?: string;
}

export interface EditorialPdfTable {
    title: string;
    columns: Array<{
        label: string;
        align?: "left" | "right" | "center";
        mono?: boolean;
    }>;
    rows: Array<Array<string | number>>;
    emptyText?: string;
}

export interface EditorialPdfBar {
    label: string;
    value: number;
    detail?: string;
    percentage: number;
}

export interface EditorialPdfBarSection {
    title: string;
    items: EditorialPdfBar[];
}

export interface EditorialPdfOptions {
    title: string;
    eyebrow?: string;
    entityName?: string;
    brandColor?: string;
    kpis?: EditorialPdfKpi[];
    bars?: EditorialPdfBarSection[];
    tables?: EditorialPdfTable[];
}

function escapeHtml(value: unknown): string {
    return String(value ?? "")
        .replace(/&/g, "&amp;")
        .replace(/</g, "&lt;")
        .replace(/>/g, "&gt;")
        .replace(/"/g, "&quot;")
        .replace(/'/g, "&#39;");
}

export function buildEditorialReportHtml(opts: EditorialPdfOptions): string {
    const brandColor = opts.brandColor || "#4E45D5";
    const generatedAt = new Date().toLocaleString("pt-BR", {
        timeZone: "America/Sao_Paulo",
    });

    const kpisHtml =
        opts.kpis && opts.kpis.length > 0
            ? `
            <section class="kpis">
                ${opts.kpis
                    .map(
                        (k) => `
                    <div class="kpi-card">
                        <div class="kpi-label">${escapeHtml(k.label)}</div>
                        <div class="kpi-value">${escapeHtml(k.value)}</div>
                        ${
                            k.hint
                                ? `<div class="kpi-hint">${escapeHtml(k.hint)}</div>`
                                : ""
                        }
                    </div>
                `,
                    )
                    .join("")}
            </section>
        `
            : "";

    const barsHtml =
        opts.bars && opts.bars.length > 0
            ? opts.bars
                  .map(
                      (section) => `
                <section class="section">
                    <h2>${escapeHtml(section.title)}</h2>
                    ${
                        section.items.length === 0
                            ? `<p class="empty">Sem dados registrados.</p>`
                            : `<div class="bars-list">
                                ${section.items
                                    .map(
                                        (item) => `
                                    <div class="bar-row">
                                        <div class="bar-head">
                                            <span class="bar-label">${escapeHtml(item.label)}</span>
                                            <span class="bar-val">${escapeHtml(item.detail ?? item.value)}</span>
                                        </div>
                                        <div class="bar-track">
                                            <div class="bar-fill" style="width:${Math.max(0, Math.min(100, item.percentage))}%"></div>
                                        </div>
                                    </div>
                                `,
                                    )
                                    .join("")}
                            </div>`
                    }
                </section>
            `,
                  )
                  .join("")
            : "";

    const tablesHtml =
        opts.tables && opts.tables.length > 0
            ? opts.tables
                  .map((tbl) => {
                      const thead = tbl.columns
                          .map(
                              (col) =>
                                  `<th class="${col.align || "left"}">${escapeHtml(col.label)}</th>`,
                          )
                          .join("");
                      const tbody =
                          tbl.rows.length > 0
                              ? tbl.rows
                                    .map(
                                        (row) => `
                                        <tr>
                                            ${row
                                                .map((cell, idx) => {
                                                    const col = tbl.columns[idx];
                                                    const cls = [
                                                        col?.align || "left",
                                                        col?.mono ? "mono" : "",
                                                    ]
                                                        .filter(Boolean)
                                                        .join(" ");
                                                    return `<td class="${cls}">${escapeHtml(cell)}</td>`;
                                                })
                                                .join("")}
                                        </tr>
                                    `,
                                    )
                                    .join("")
                              : `<tr><td colspan="${tbl.columns.length}" class="empty">${escapeHtml(tbl.emptyText || "Nenhum registro encontrado.")}</td></tr>`;

                      return `
                        <section class="section">
                            <h2>${escapeHtml(tbl.title)}</h2>
                            <table>
                                <thead><tr>${thead}</tr></thead>
                                <tbody>${tbody}</tbody>
                            </table>
                        </section>
                    `;
                  })
                  .join("")
            : "";

    return `<!DOCTYPE html>
<html lang="pt-BR">
<head>
    <meta charset="utf-8" />
    <title>${escapeHtml(opts.title)}</title>
    <style>
        * { margin: 0; padding: 0; box-sizing: border-box; }
        body {
            font-family: "Inter", "Segoe UI", system-ui, -apple-system, sans-serif;
            color: #1B1C1A;
            background: #FFFFFF;
            padding: 24px 32px;
            font-size: 11px;
            line-height: 1.45;
        }
        .header {
            display: flex;
            justify-content: space-between;
            align-items: flex-end;
            gap: 16px;
            padding-bottom: 14px;
            margin-bottom: 18px;
            border-bottom: 2px solid #1B1C1A;
        }
        .eyebrow {
            font-family: "JetBrains Mono", ui-monospace, monospace;
            font-size: 10px;
            letter-spacing: 0.08em;
            text-transform: uppercase;
            color: ${escapeHtml(brandColor)};
            font-weight: 600;
            margin-bottom: 4px;
        }
        h1 {
            font-size: 20px;
            font-weight: 800;
            letter-spacing: -0.02em;
            color: #1B1C1A;
        }
        .meta {
            text-align: right;
            font-family: "JetBrains Mono", ui-monospace, monospace;
            font-size: 10px;
            color: #444748;
            line-height: 1.5;
        }
        .kpis {
            display: grid;
            grid-template-columns: repeat(4, minmax(0, 1fr));
            border: 1px solid #1B1C1A;
            border-radius: 3px;
            margin-bottom: 20px;
        }
        .kpi-card {
            padding: 10px 12px;
            border-right: 1px solid #C4C7C7;
        }
        .kpi-card:last-child { border-right: none; }
        .kpi-label {
            font-family: "JetBrains Mono", ui-monospace, monospace;
            font-size: 9px;
            text-transform: uppercase;
            letter-spacing: 0.07em;
            color: #444748;
        }
        .kpi-value {
            font-size: 22px;
            font-weight: 800;
            margin-top: 2px;
            font-variant-numeric: tabular-nums;
        }
        .kpi-hint {
            font-size: 10px;
            color: #444748;
            margin-top: 2px;
        }
        .section {
            margin-bottom: 20px;
            page-break-inside: avoid;
        }
        h2 {
            font-family: "JetBrains Mono", ui-monospace, monospace;
            font-size: 11px;
            text-transform: uppercase;
            letter-spacing: 0.07em;
            color: #1B1C1A;
            padding-bottom: 6px;
            margin-bottom: 10px;
            border-bottom: 1px solid #C4C7C7;
        }
        .bars-list {
            display: flex;
            flex-direction: column;
            gap: 8px;
        }
        .bar-row {
            display: flex;
            flex-direction: column;
            gap: 3px;
        }
        .bar-head {
            display: flex;
            justify-content: space-between;
            font-size: 10px;
        }
        .bar-label { font-weight: 600; }
        .bar-val {
            font-family: "JetBrains Mono", ui-monospace, monospace;
            color: #444748;
            font-variant-numeric: tabular-nums;
        }
        .bar-track {
            height: 6px;
            background: #EFEEEA;
            border-radius: 2px;
            overflow: hidden;
        }
        .bar-fill {
            height: 100%;
            background: ${escapeHtml(brandColor)};
        }
        table {
            width: 100%;
            border-collapse: collapse;
            border: 1px solid #C4C7C7;
            font-size: 10px;
        }
        th {
            background: #1B1C1A;
            color: #FFFFFF;
            font-family: "JetBrains Mono", ui-monospace, monospace;
            font-size: 9px;
            text-transform: uppercase;
            letter-spacing: 0.06em;
            padding: 7px 8px;
            font-weight: 600;
        }
        td {
            padding: 6px 8px;
            border-bottom: 1px solid #E3E2DF;
            vertical-align: top;
        }
        tr:nth-child(even) td { background: #FAF9F5; }
        .left { text-align: left; }
        .right { text-align: right; }
        .center { text-align: center; }
        .mono {
            font-family: "JetBrains Mono", ui-monospace, monospace;
            font-variant-numeric: tabular-nums;
        }
        .empty {
            text-align: center;
            color: #747878;
            padding: 12px;
            font-style: italic;
        }
        .footer {
            margin-top: 24px;
            padding-top: 8px;
            border-top: 1px solid #C4C7C7;
            display: flex;
            justify-content: space-between;
            font-family: "JetBrains Mono", ui-monospace, monospace;
            font-size: 9px;
            color: #747878;
            text-transform: uppercase;
        }
        @media print {
            body { padding: 12px 16px; -webkit-print-color-adjust: exact; print-color-adjust: exact; }
            .section { page-break-inside: avoid; }
        }
    </style>
</head>
<body>
    <header class="header">
        <div>
            ${opts.eyebrow ? `<div class="eyebrow">${escapeHtml(opts.eyebrow)}</div>` : ""}
            <h1>${escapeHtml(opts.title)}</h1>
        </div>
        <div class="meta">
            ${opts.entityName ? `<div>${escapeHtml(opts.entityName)}</div>` : ""}
            <div>Gerado em ${escapeHtml(generatedAt)}</div>
        </div>
    </header>
    ${kpisHtml}
    ${barsHtml}
    ${tablesHtml}
    <footer class="footer">
        <span>EduClick · Gestão Acadêmica</span>
        <span>Documento gerado para impressão / PDF</span>
    </footer>
</body>
</html>`;
}

export function printEditorialReport(opts: EditorialPdfOptions): void {
    if (typeof window === "undefined") return;
    const html = buildEditorialReportHtml(opts);

    const iframe = document.createElement("iframe");
    Object.assign(iframe.style, {
        position: "fixed",
        right: "0",
        bottom: "0",
        width: "0",
        height: "0",
        border: "0",
    });
    document.body.appendChild(iframe);

    const doc = iframe.contentDocument || iframe.contentWindow?.document;
    if (!doc) {
        if (iframe.parentNode) iframe.parentNode.removeChild(iframe);
        return;
    }

    doc.write(html);
    doc.close();

    setTimeout(() => {
        iframe.contentWindow?.focus();
        iframe.contentWindow?.print();
        setTimeout(() => {
            if (iframe.parentNode) iframe.parentNode.removeChild(iframe);
        }, 1200);
    }, 120);
}
