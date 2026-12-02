"use strict";

document.addEventListener("DOMContentLoaded", () => {
    initTheme();
    initMobileNavClose();
    initSearch();
    initCopyButtons();
    initDependencyGraph();
});

/* Tema Claro / Escuro */
function initTheme() {
    const btn = document.querySelector("#theme-toggle");
    const root = document.documentElement;
    if (!btn) return;

    const apply = (theme) => {
        root.dataset.bsTheme = theme;
        btn.textContent = theme === "dark" ? "☀ Light" : "☾ Dark";
        btn.setAttribute("aria-label", theme === "dark" ? "Ativar tema claro" : "Ativar tema escuro");
    };

    let current = "dark";
    try {
        current = localStorage.getItem("cloud-lab-theme") || "dark";
    } catch { }
    apply(current);

    btn.addEventListener("click", () => {
        current = root.dataset.bsTheme === "dark" ? "light" : "dark";
        apply(current);
        try {
            localStorage.setItem("cloud-lab-theme", current);
        } catch { }
    });
}

/* Fecha Offcanvas no mobile ao clicar em um link */
function initMobileNavClose() {
    const offcanvasEl = document.querySelector("#sidebarMenu");
    if (!offcanvasEl || !window.bootstrap) return;

    offcanvasEl.querySelectorAll("a.nav-link").forEach((link) => {
        link.addEventListener("click", () => {
            bootstrap.Offcanvas.getInstance(offcanvasEl)?.hide();
        });
    });
}

/* Busca local de conteúdo (oculta links e categorias vazias) */
function initSearch() {
    const input = document.querySelector("#content-search");
    const status = document.querySelector("#search-status");
    if (!input) return;

    const normalize = (str) =>
        str.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();

    const items = Array.from(document.querySelectorAll("main > section[id]")).map((sec) => ({
        sec,
        text: normalize(sec.textContent),
        link: document.querySelector(`#sidebar-nav a[href="#${sec.id}"]`)
    }));

    const categories = document.querySelectorAll("#sidebar-nav .nav-category");

    input.addEventListener("input", () => {
        const terms = normalize(input.value.trim()).split(/\s+/).filter(Boolean);
        let matches = 0;

        items.forEach(({ sec, text, link }) => {
            const visible = terms.every((t) => text.includes(t));
            sec.classList.toggle("d-none", !visible);
            link?.classList.toggle("d-none", !visible);
            if (visible) matches++;
        });

        categories.forEach((cat) => {
            cat.classList.toggle("d-none", terms.length > 0);
        });

        if (status) {
            status.textContent = terms.length ? `${matches} seção(ões) encontrada(s)` : "";
        }
    });

    input.addEventListener("keydown", (e) => {
        if (e.key === "Escape" && input.value) {
            input.value = "";
            input.dispatchEvent(new Event("input"));
        }
    });
}

/* Botões de copiar comando (com fallback HTTP porta 80) */
function initCopyButtons() {
    document.querySelectorAll("pre > code").forEach((code) => {
        const pre = code.parentElement;
        const wrapper = document.createElement("div");
        wrapper.className = "code-block position-relative my-3";

        const btn = document.createElement("button");
        btn.type = "button";
        btn.className = "btn btn-sm btn-outline-secondary position-absolute top-0 end-0 m-2 py-0 px-2";
        btn.textContent = "Copiar";

        pre.before(wrapper);
        wrapper.append(btn, pre);

        let timer;
        btn.addEventListener("click", async () => {
            clearTimeout(timer);
            let ok = false;

            if (window.isSecureContext && navigator.clipboard) {
                try {
                    await navigator.clipboard.writeText(code.textContent);
                    ok = true;
                } catch { }
            }

            if (!ok) {
                const ta = Object.assign(document.createElement("textarea"), { value: code.textContent });
                ta.style.cssText = "position:fixed;left:-9999px";
                document.body.append(ta);
                ta.select();
                try { ok = document.execCommand("copy"); } catch { }
                ta.remove();
            }

            btn.textContent = ok ? "Copiado!" : "Use Ctrl+C";
            btn.classList.replace("btn-outline-secondary", ok ? "btn-success" : "btn-warning");

            timer = setTimeout(() => {
                btn.textContent = "Copiar";
                btn.classList.remove("btn-success", "btn-warning");
                btn.classList.add("btn-outline-secondary");
            }, 2000);
        });
    });
}

/* Grafo interativo dos módulos Terraform */
function initDependencyGraph() {
    const graph = document.querySelector("#dependency-graph");
    const info = document.querySelector("#graph-info");
    if (!graph || !info) return;

    const modules = {
        network: ["01. Network", "VPC, subnets públicas, Internet Gateway e roteamento. Fornece conectividade para Security, ALB e ECS."],
        security: ["02. Security", "Security Groups e regras de comunicação. Consome a VPC do módulo Network e atende ALB e ECS."],
        storage: ["03. Storage", "Bucket S3 privado, configuração e arquivos estáticos. Fornece referências para IAM e ECS."],
        iam: ["04. IAM", "Execution Role, Task Role e políticas de acesso. Autoriza o agente ECS e a leitura dos artefatos S3."],
        logging: ["05. Logging", "CloudWatch Log Group e retenção dos logs. Fornece o destino dos logs da tarefa ECS."],
        alb: ["06. ALB", "Application Load Balancer, Target Group e Listener. Depende de Network e Security."],
        ecs: ["07. ECS", "Cluster, Task Definition e Service Fargate. Integra rede, segurança, storage, IAM, logging e ALB."]
    };

    const nodes = graph.querySelectorAll("[data-module]");

    const select = (name) => {
        const data = modules[name];
        if (!data) return;

        nodes.forEach((n) => {
            const active = n.dataset.module === name;
            n.classList.toggle("selected", active);
            n.setAttribute("aria-pressed", String(active));
        });

        info.innerHTML = `<strong class="text-accent">${data[0]}</strong><p class="small text-body-secondary my-1">${data[1]}</p><a href="#module-${name}" class="small">Ver detalhes do módulo</a>`;
    };

    nodes.forEach((node) => {
        node.addEventListener("click", () => select(node.dataset.module));
        node.addEventListener("keydown", (e) => {
            if (e.key === "Enter" || e.key === " ") {
                e.preventDefault();
                select(node.dataset.module);
            }
        });
    });

    select("network");
}