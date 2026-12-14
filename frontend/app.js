"use strict";

/* BugTracker Lite — Fase 3. JavaScript puro con Fetch API.
   Consume la API REST en http://localhost:8080/api (Fase 2).
   Contrato de errores: el backend responde JSON {message, errors?}.
   - 400 (validación)  -> se muestran los `errors[]` campo a campo
   - 404 (ID inexistente) -> se muestra `message`
   - red caída          -> "No se pudo conectar con el servidor"
*/

const API_BASE = "http://localhost:8080/api";
const STATUSES = ["OPEN", "IN_PROGRESS", "RESOLVED", "CLOSED"];
const SEVERITIES = ["LOW", "MEDIUM", "HIGH", "CRITICAL"];

const $ = (selector) => document.querySelector(selector);

const els = {
  summaryValues: Object.fromEntries(SEVERITIES.map((s) => [s, $(`#summary-${s}`)])),
  form: $("#ticket-form"),
  title: $("#title"),
  description: $("#description"),
  severity: $("#severity"),
  project: $("#project"),
  reporter: $("#reporter"),
  formMessage: $("#form-message"),
  globalMessage: $("#global-message"),
  filterStatus: $("#filter-status"),
  filterSeverity: $("#filter-severity"),
  resultCount: $("#result-count"),
  ticketsBody: $("#tickets-body"),
};

/* ---------------- Utilidades ---------------- */

/** Escapa texto antes de insertarlo en el DOM: previene XSS con títulos. */
function escapeHtml(value) {
  return String(value ?? "")
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#39;");
}

function showMessage(el, text, type) {
  el.textContent = text;
  el.hidden = !text;
  el.className = `message message--${type}`;
}

function clearMessage(el) {
  el.hidden = true;
  el.textContent = "";
}

/** Traduce la respuesta de error del backend a un mensaje legible. */
function errorTextFromBody(body, fallback) {
  if (body && Array.isArray(body.errors) && body.errors.length > 0) {
    return body.errors.join(" · ");
  }
  if (body && body.message) {
    return body.message;
  }
  return fallback;
}

/** fetch + lectura segura del JSON. Devuelve {ok, status, body}. */
async function fetchJson(url, options) {
  let response;
  try {
    response = await fetch(url, options);
  } catch {
    throw new Error("No se pudo conectar con el servidor. ¿Está corriendo Spring Boot en el puerto 8080?");
  }
  const text = await response.text();
  let body = null;
  try {
    body = text ? JSON.parse(text) : null; // 204 No Content -> body null
  } catch {
    body = null;
  }
  return { ok: response.ok, status: response.status, body };
}

/* ---------------- Resumen (GET /api/tickets/summary) ---------------- */

async function loadSummary() {
  const { ok, body } = await fetchJson(`${API_BASE}/tickets/summary`);
  if (!ok) {
    throw new Error(errorTextFromBody(body, "No se pudo cargar el resumen."));
  }
  for (const severity of SEVERITIES) {
    els.summaryValues[severity].textContent = String(body[severity] ?? 0);
  }
}

/* ---------------- Opciones del formulario (GET /users, /projects) ---------------- */

function fillSelect(select, items, labelOf) {
  select.innerHTML = "";
  for (const item of items) {
    const option = document.createElement("option");
    option.value = String(item.id);
    option.textContent = labelOf(item);
    select.appendChild(option);
  }
}

async function loadFormOptions() {
  const [usersRes, projectsRes] = await Promise.all([
    fetchJson(`${API_BASE}/users`),
    fetchJson(`${API_BASE}/projects`),
  ]);
  if (!usersRes.ok) throw new Error(errorTextFromBody(usersRes.body, "No se pudieron cargar los usuarios."));
  if (!projectsRes.ok) throw new Error(errorTextFromBody(projectsRes.body, "No se pudieron cargar los proyectos."));

  fillSelect(els.reporter, usersRes.body, (u) => `${u.name} (${u.role})`);
  fillSelect(els.project, projectsRes.body, (p) => p.name);
}

/* ---------------- Listado con filtros (GET /api/tickets?...) ---------------- */

function severityBadge(severity) {
  const safe = SEVERITIES.includes(severity) ? severity : "MEDIUM";
  return `<span class="badge badge--${safe.toLowerCase()}">${escapeHtml(severity)}</span>`;
}

function statusSelect(ticket) {
  const options = STATUSES
    .map((s) => `<option value="${s}"${s === ticket.status ? " selected" : ""}>${s}</option>`)
    .join("");
  return `<label class="sr-only" for="status-${ticket.id}">Estado del ticket ${ticket.id}</label>
          <select id="status-${ticket.id}" data-ticket-id="${ticket.id}">${options}</select>`;
}

function renderTickets(tickets) {
  els.resultCount.textContent = `${tickets.length} ticket(s)`;

  if (tickets.length === 0) {
    els.ticketsBody.innerHTML = `<tr><td colspan="7">Sin resultados para los filtros seleccionados.</td></tr>`;
    return;
  }

  els.ticketsBody.innerHTML = tickets.map((t) => `
    <tr>
      <td>${escapeHtml(t.id)}</td>
      <td>${escapeHtml(t.title)}</td>
      <td>${severityBadge(t.severity)}</td>
      <td>${statusSelect(t)}</td>
      <td>${escapeHtml(t.project?.name ?? "—")}</td>
      <td>${escapeHtml(t.reporter?.name ?? "—")}</td>
      <td><button type="button" class="btn btn--danger" data-delete-id="${escapeHtml(t.id)}">Eliminar</button></td>
    </tr>`).join("");
}

async function loadTickets() {
  const params = new URLSearchParams();
  if (els.filterStatus.value) params.set("status", els.filterStatus.value);
  if (els.filterSeverity.value) params.set("severity", els.filterSeverity.value);
  const query = params.toString() ? `?${params.toString()}` : "";

  const { ok, body } = await fetchJson(`${API_BASE}/tickets${query}`);
  if (!ok) {
    throw new Error(errorTextFromBody(body, "No se pudieron cargar los tickets."));
  }
  renderTickets(body);
}

/** Recarga resumen + tabla (tras POST/PATCH/DELETE). */
async function refreshDashboard() {
  await Promise.all([loadSummary(), loadTickets()]);
}

/* ---------------- Crear ticket (POST) ---------------- */

els.form.addEventListener("submit", async (event) => {
  event.preventDefault();
  clearMessage(els.formMessage);

  const payload = {
    title: els.title.value.trim(),
    description: els.description.value.trim(),
    severity: els.severity.value,
    project: { id: Number(els.project.value) },
    reporter: { id: Number(els.reporter.value) },
  };

  try {
    const { ok, status, body } = await fetchJson(`${API_BASE}/tickets`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(payload),
    });

    if (!ok) {
      showMessage(els.formMessage,
        `Error ${status}: ${errorTextFromBody(body, "No se pudo crear el ticket.")}`, "error");
      return;
    }

    showMessage(els.formMessage,
      `Ticket creado correctamente (ID ${body.id}, estado ${body.status}).`, "success");
    els.form.reset();
    els.severity.value = "MEDIUM";
    await loadFormOptions(); // reset() deja los selects en la primera opción
    await refreshDashboard();
  } catch (error) {
    showMessage(els.formMessage, error.message, "error");
  }
});

/* ---------------- Filtros ---------------- */

for (const control of [els.filterStatus, els.filterSeverity]) {
  control.addEventListener("change", async () => {
    clearMessage(els.globalMessage);
    try {
      await loadTickets();
    } catch (error) {
      showMessage(els.globalMessage, error.message, "error");
    }
  });
}

/* ---------------- PATCH estado + DELETE (delegación de eventos) ---------------- */

els.ticketsBody.addEventListener("change", async (event) => {
  const select = event.target.closest("select[data-ticket-id]");
  if (!select) return;
  clearMessage(els.globalMessage);
  const id = select.dataset.ticketId;

  try {
    const { ok, status, body } = await fetchJson(`${API_BASE}/tickets/${id}/status`, {
      method: "PATCH",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ status: select.value }),
    });
    if (!ok) {
      showMessage(els.globalMessage,
        `Error ${status}: ${errorTextFromBody(body, "No se pudo actualizar el estado.")}`, "error");
      await loadTickets(); // revierte el select al estado real del servidor
      return;
    }
    showMessage(els.globalMessage, `Ticket ${id} actualizado a ${select.value}.`, "success");
    await refreshDashboard();
  } catch (error) {
    showMessage(els.globalMessage, error.message, "error");
    await loadTickets().catch(() => undefined);
  }
});

els.ticketsBody.addEventListener("click", async (event) => {
  const button = event.target.closest("button[data-delete-id]");
  if (!button) return;
  clearMessage(els.globalMessage);
  const id = button.dataset.deleteId;
  if (!window.confirm(`¿Eliminar el ticket #${id}? Esta acción no se puede deshacer.`)) return;

  try {
    const { ok, status, body } = await fetchJson(`${API_BASE}/tickets/${id}`, { method: "DELETE" });
    if (!ok) {
      showMessage(els.globalMessage,
        `Error ${status}: ${errorTextFromBody(body, "No se pudo eliminar el ticket.")}`, "error");
      return;
    }
    showMessage(els.globalMessage, `Ticket ${id} eliminado.`, "success");
    await refreshDashboard();
  } catch (error) {
    showMessage(els.globalMessage, error.message, "error");
  }
});

/* ---------------- Arranque ---------------- */

(async function init() {
  try {
    await loadFormOptions();
  } catch (error) {
    showMessage(els.globalMessage, error.message, "error");
  }
  try {
    await Promise.all([loadSummary(), loadTickets()]);
  } catch (error) {
    showMessage(els.globalMessage, error.message, "error");
    els.ticketsBody.innerHTML = `<tr><td colspan="7">${escapeHtml(error.message)}</td></tr>`;
  }
})();
