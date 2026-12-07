const state = {
  token: localStorage.getItem("bt_token"),
  user: JSON.parse(localStorage.getItem("bt_user") || "null"),
  teams: [],
  teamId: null,
  projects: [],
  projectId: null,
  board: [],
  activeIssue: null,
  socket: null,
  view: "board"
};

const $ = (sel) => document.querySelector(sel);
const $$ = (sel) => Array.from(document.querySelectorAll(sel));

function toast(msg) {
  const el = $("#toast");
  el.textContent = msg;
  el.classList.remove("hidden");
  clearTimeout(toast._t);
  toast._t = setTimeout(() => el.classList.add("hidden"), 3000);
}

async function api(path, options = {}) {
  const headers = options.headers || {};
  if (state.token) headers["Authorization"] = `Bearer ${state.token}`;
  if (!(options.body instanceof FormData) && options.body && !headers["Content-Type"]) {
    headers["Content-Type"] = "application/json";
  }

  const res = await fetch(`/api/v1${path}`, { ...options, headers });
  const text = await res.text();
  let data = null;
  try { data = text ? JSON.parse(text) : null; } catch { data = text; }

  if (!res.ok) {
    throw new Error((data && data.error) || `Request failed (${res.status})`);
  }
  return data;
}

// ==================== AUTH ====================
$$("[data-auth-tab]").forEach((btn) => {
  btn.addEventListener("click", () => {
    $$("[data-auth-tab]").forEach((b) => b.classList.remove("active"));
    btn.classList.add("active");
    const isLogin = btn.dataset.authTab === "login";
    $("#login-form").classList.toggle("hidden", !isLogin);
    $("#register-form").classList.toggle("hidden", isLogin);
  });
});

$("#login-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const body = Object.fromEntries(new FormData(e.target));
  try {
    const data = await api("/auth/login", { method: "POST", body: JSON.stringify(body) });
    saveSession(data.token, data.user);
    await initApp();
  } catch (err) { toast(err.message); }
});

$("#register-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const body = Object.fromEntries(new FormData(e.target));
  try {
    const data = await api("/auth/register", { method: "POST", body: JSON.stringify(body) });
    saveSession(data.token, data.user);
    await initApp();
  } catch (err) { toast(err.message); }
});

$("#logout-btn").addEventListener("click", () => {
  localStorage.removeItem("bt_token");
  localStorage.removeItem("bt_user");
  if (state.socket) state.socket.close();
  state.token = null;
  state.user = null;
  $("#app-view").classList.add("hidden");
  $("#auth-view").classList.remove("hidden");
});

function saveSession(token, user) {
  state.token = token;
  state.user = user;
  localStorage.setItem("bt_token", token);
  localStorage.setItem("bt_user", JSON.stringify(user));
}

// ==================== WORKSPACE ====================
async function initApp() {
  if (!state.token) return;
  $("#auth-view").classList.add("hidden");
  $("#app-view").classList.remove("hidden");
  $("#user-name").textContent = state.user?.name || "User";
  $("#user-email").textContent = state.user?.email || "";
  $("#user-avatar").textContent = (state.user?.name || "U")[0].toUpperCase();

  await loadTeams();
  await refreshUnreadBadge();
}

async function loadTeams() {
  state.teams = await api("/teams");
  const select = $("#team-select");
  select.innerHTML = state.teams.map((t) => `<option value="${t.id}">${escapeHtml(t.name)}</option>`).join("");
  if (state.teams.length > 0) {
    state.teamId = state.teams[0].id;
    select.value = state.teamId;
    await loadProjects();
  } else {
    state.teamId = null;
    state.projects = [];
    state.projectId = null;
    state.board = [];
    renderProjects();
    renderBoard();
  }
}

$("#team-select").addEventListener("change", async (e) => {
  state.teamId = Number(e.target.value);
  await loadProjects();
});

$("#new-team-btn").addEventListener("click", async () => {
  const name = prompt("New team name:");
  if (!name) return;
  try {
    await api("/teams", { method: "POST", body: JSON.stringify({ name }) });
    toast("Team created");
    await loadTeams();
  } catch (err) { toast(err.message); }
});

async function loadProjects() {
  if (!state.teamId) return;
  state.projects = await api(`/teams/${state.teamId}/projects`);
  state.projectId = state.projects[0]?.id || null;
  renderProjects();
  if (state.projectId) {
    connectBoardCable(state.projectId);
    await refreshCurrentView();
  } else {
    $("#kanban-board").innerHTML = `<p class="muted">Create a project to start tracking issues.</p>`;
  }
}

function renderProjects() {
  const list = $("#project-list");
  list.innerHTML = state.projects.map((p) => `
    <li>
      <button class="nav-item ${p.id === state.projectId ? "active" : ""}" data-project-id="${p.id}">
        ${escapeHtml(p.name)}
      </button>
    </li>
  `).join("");

  $$("[data-project-id]").forEach((btn) => {
    btn.addEventListener("click", async () => {
      state.projectId = Number(btn.dataset.projectId);
      renderProjects();
      connectBoardCable(state.projectId);
      await refreshCurrentView();
    });
  });
}

$("#new-project-btn").addEventListener("click", async () => {
  if (!state.teamId) return toast("Create a team first");
  const name = prompt("Project name:");
  if (!name) return;
  try {
    await api(`/teams/${state.teamId}/projects`, { method: "POST", body: JSON.stringify({ name }) });
    toast("Project created");
    await loadProjects();
  } catch (err) { toast(err.message); }
});

// ==================== NAVIGATION ====================
$$("[data-view]").forEach((btn) => {
  btn.addEventListener("click", async () => {
    $$("[data-view]").forEach((b) => b.classList.remove("active"));
    btn.classList.add("active");
    state.view = btn.dataset.view;
    $$(".view-pane").forEach((pane) => pane.classList.add("hidden"));
    $(`#view-${state.view}`).classList.remove("hidden");
    $("#view-title").textContent = btn.textContent.replace(/\d+$/, "").trim();
    await refreshCurrentView();
  });
});

async function refreshCurrentView() {
  if (state.view === "board") await loadBoard();
  if (state.view === "bookmarks") await loadBookmarks();
  if (state.view === "sprints") await loadSprints();
  if (state.view === "settings") await loadSettings();
  if (state.view === "analytics") await loadAnalytics();
  if (state.view === "notifications") await loadNotifications();
  if (state.view === "profile") await loadProfile();
  if (state.view === "admin") await loadAdmin();
}

// ==================== KANBAN BOARD & LIVE CABLE ====================
function connectBoardCable(projectId) {
  if (state.socket) state.socket.close();
  const proto = location.protocol === "https:" ? "wss" : "ws";
  const ws = new WebSocket(`${proto}://${location.host}/cable?token=${encodeURIComponent(state.token)}`);
  state.socket = ws;

  ws.onopen = () => {
    ws.send(JSON.stringify({
      command: "subscribe",
      identifier: JSON.stringify({ channel: "BoardChannel", project_id: projectId })
    }));
    $("#live-status").textContent = "Live";
    $("#live-status").className = "status-pill online";
  };

  ws.onmessage = (event) => {
    const msg = JSON.parse(event.data);
    if (msg.message && msg.message.board) {
      state.board = msg.message.board;
      if (state.view === "board") renderBoard();
    }
  };

  ws.onclose = () => {
    $("#live-status").textContent = "Offline";
    $("#live-status").className = "status-pill offline";
  };
}

async function loadBoard() {
  if (!state.teamId || !state.projectId) return;
  state.board = await api(`/teams/${state.teamId}/projects/${state.projectId}/board`);
  renderBoard();
}

function renderBoard() {
  const query = ($("#search-input").value || "").toLowerCase();
  const el = $("#kanban-board");

  if (!state.teamId) {
    el.innerHTML = `
      <div class="panel stack" style="max-width:480px;margin:40px auto;text-align:center">
        <h3>Welcome to BugTrackr!</h3>
        <p class="muted">You don't have a team or project yet. Set up your first workspace with 3 default Kanban columns in one click.</p>
        <div class="pill-row" style="justify-content:center">
          <button class="btn btn-primary" onclick="quickSetupWorkspace()">Quick Setup: Create My First Workspace</button>
        </div>
      </div>
    `;
    return;
  }

  if (!state.projectId) {
    el.innerHTML = `
      <div class="panel stack" style="max-width:480px;margin:40px auto;text-align:center">
        <h3>No Projects Yet</h3>
        <p class="muted">Create your first project to unlock your Kanban board (To Do, In Progress, Done).</p>
        <div class="pill-row" style="justify-content:center">
          <button class="btn btn-primary" onclick="document.getElementById('new-project-btn').click()">+ Create Project</button>
        </div>
      </div>
    `;
    return;
  }

  if (!state.board.length) {
    el.innerHTML = `<p class="muted">No columns yet. Click "+ Column" to create To Do, In Progress, or Done.</p>`;
    return;
  }

  el.innerHTML = state.board.map((col) => {
    const issues = (col.issues || []).filter((i) => !query || i.title.toLowerCase().includes(query));
    return `
      <div class="kanban-col" data-col-id="${col.id}">
        <div class="col-header">
          <h3>${escapeHtml(col.name)}</h3>
          <span class="col-count">${issues.length}</span>
        </div>
        <div class="col-cards">
          ${issues.map((issue) => `
            <div class="issue-card" draggable="true" data-issue-id="${issue.id}">
              <h4>${escapeHtml(issue.title)}</h4>
              <div class="card-meta">
                <span>#${issue.id}</span>
                ${issue.priority ? `<span class="prio prio-${issue.priority}">${issue.priority}</span>` : ""}
              </div>
            </div>
          `).join("")}
        </div>
      </div>
    `;
  }).join("");

  $$(".issue-card").forEach((card) => {
    card.addEventListener("dragstart", (e) => e.dataTransfer.setData("text/plain", card.dataset.issueId));
    card.addEventListener("click", () => openIssueModal(Number(card.dataset.issueId)));
  });

  $$(".kanban-col").forEach((colEl) => {
    colEl.addEventListener("dragover", (e) => { e.preventDefault(); colEl.classList.add("drag-over"); });
    colEl.addEventListener("dragleave", () => colEl.classList.remove("drag-over"));
    colEl.addEventListener("drop", async (e) => {
      e.preventDefault();
      colEl.classList.remove("drag-over");
      const issueId = e.dataTransfer.getData("text/plain");
      const columnId = Number(colEl.dataset.colId);
      try {
        await api(`/teams/${state.teamId}/projects/${state.projectId}/issues/${issueId}/move`, {
          method: "PATCH",
          body: JSON.stringify({ column_id: columnId })
        });
        await loadBoard();
      } catch (err) { toast(err.message); }
    });
  });
}

$("#search-input").addEventListener("input", renderBoard);

$("#new-column-btn").addEventListener("click", async () => {
  if (!state.projectId) return toast("Select a project first");
  const name = prompt("Column name (e.g. Todo, In Progress, Done):");
  if (!name) return;
  try {
    await api(`/teams/${state.teamId}/projects/${state.projectId}/columns`, {
      method: "POST",
      body: JSON.stringify({ name })
    });
    await loadBoard();
  } catch (err) { toast(err.message); }
});

window.quickSetupWorkspace = async () => {
  try {
    const teamName = state.user?.name ? `${state.user.name}'s Team` : "My Team";
    const team = await api("/teams", { method: "POST", body: JSON.stringify({ name: teamName }) });
    await api(`/teams/${team.id}/projects`, {
      method: "POST",
      body: JSON.stringify({ name: "Main Project", description: "Default Kanban workspace" })
    });
    toast("Workspace created with To Do, In Progress, and Done columns!");
    await loadTeams();
  } catch (err) { toast(err.message); }
};

$$("[data-close-create-modal]").forEach((el) => {
  el.addEventListener("click", () => $("#create-issue-modal").classList.add("hidden"));
});

$("#new-issue-btn").addEventListener("click", () => {
  if (!state.teamId || !state.projectId) {
    return toast("Click 'Quick Setup' or create a team & project first");
  }
  if (!state.board.length) {
    return toast("Create a column first using '+ Column'");
  }
  const colSelect = $("#create-issue-column");
  colSelect.innerHTML = state.board.map((c) => `<option value="${c.id}">${escapeHtml(c.name)}</option>`).join("");
  $("#create-issue-form").reset();
  $("#create-issue-modal").classList.remove("hidden");
});

$("#create-issue-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const raw = Object.fromEntries(new FormData(e.target));
  const payload = {
    title: raw.title,
    description: raw.description,
    priority: raw.priority,
    column_id: Number(raw.column_id)
  };
  if (raw.due_date) payload.due_date = raw.due_date;

  try {
    await api(`/teams/${state.teamId}/projects/${state.projectId}/issues`, {
      method: "POST",
      body: JSON.stringify(payload)
    });
    $("#create-issue-modal").classList.add("hidden");
    toast("Issue created!");
    await loadBoard();
  } catch (err) { toast(err.message); }
});

$("#export-csv-btn").addEventListener("click", async () => {
  if (!state.projectId) return toast("Select a project first");
  try {
    const res = await fetch(`/api/v1/teams/${state.teamId}/projects/${state.projectId}/export?export_format=csv`, {
      headers: { Authorization: `Bearer ${state.token}` }
    });
    const blob = await res.blob();
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url;
    a.download = `project-${state.projectId}-issues.csv`;
    a.click();
    URL.revokeObjectURL(url);
  } catch (err) { toast(err.message); }
});

// ==================== ISSUE MODAL ====================
$$("[data-close-modal]").forEach((el) => el.addEventListener("click", () => $("#issue-modal").classList.add("hidden")));

$$("[data-issue-tab]").forEach((btn) => {
  btn.addEventListener("click", () => {
    $$("[data-issue-tab]").forEach((b) => b.classList.remove("active"));
    btn.classList.add("active");
    $$("[id^='issue-tab-']").forEach((p) => p.classList.add("hidden"));
    $(`#issue-tab-${btn.dataset.issueTab}`).classList.remove("hidden");
  });
});

async function openIssueModal(issueId) {
  const base = `/teams/${state.teamId}/projects/${state.projectId}/issues/${issueId}`;
  const issue = await api(base);
  state.activeIssue = issue;

  $("#modal-issue-id").textContent = `#${issue.id}`;
  $("#modal-issue-title").textContent = issue.title;
  const form = $("#edit-issue-form");
  form.title.value = issue.title || "";
  form.description.value = issue.description || "";
  form.priority.value = issue.priority || "medium";
  form.due_date.value = issue.due_date ? issue.due_date.slice(0, 16) : "";

  $("#issue-modal").classList.remove("hidden");
  await Promise.all([loadIssueSubtasks(), loadIssueComments(), loadIssueWorklogs(), loadIssueExtras(), loadIssueActivity()]);
}

$("#edit-issue-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const body = Object.fromEntries(new FormData(e.target));
  try {
    await api(`/teams/${state.teamId}/projects/${state.projectId}/issues/${state.activeIssue.id}`, {
      method: "PATCH",
      body: JSON.stringify(body)
    });
    toast("Issue updated");
    await loadBoard();
    await loadIssueActivity();
  } catch (err) { toast(err.message); }
});

$("#delete-issue-btn").addEventListener("click", async () => {
  if (!confirm("Delete this issue?")) return;
  try {
    await api(`/teams/${state.teamId}/projects/${state.projectId}/issues/${state.activeIssue.id}`, { method: "DELETE" });
    $("#issue-modal").classList.add("hidden");
    toast("Issue deleted");
    await loadBoard();
  } catch (err) { toast(err.message); }
});

$("#toggle-watch-btn").addEventListener("click", async () => {
  const path = `/teams/${state.teamId}/projects/${state.projectId}/issues/${state.activeIssue.id}/watchers`;
  const watching = $("#toggle-watch-btn").dataset.watching === "true";
  try {
    await api(path, { method: watching ? "DELETE" : "POST" });
    $("#toggle-watch-btn").dataset.watching = String(!watching);
    $("#toggle-watch-btn").textContent = watching ? "Watch" : "Unwatch";
    toast(watching ? "Stopped watching" : "Watching issue");
  } catch (err) { toast(err.message); }
});

async function loadIssueComments() {
  const comments = await api(`/teams/${state.teamId}/projects/${state.projectId}/issues/${state.activeIssue.id}/comments`);
  $("#comments-list").innerHTML = comments.length
    ? comments.map((c) => `<div class="row-item"><span>${escapeHtml(c.body)}</span><small class="muted">${new Date(c.created_at).toLocaleString()}</small></div>`).join("")
    : `<p class="muted">No comments yet.</p>`;
}

$("#comment-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const body = e.target.body.value;
  try {
    await api(`/teams/${state.teamId}/projects/${state.projectId}/issues/${state.activeIssue.id}/comments`, {
      method: "POST",
      body: JSON.stringify({ body })
    });
    e.target.reset();
    await loadIssueComments();
    await loadIssueActivity();
  } catch (err) { toast(err.message); }
});

async function loadIssueWorklogs() {
  const data = await api(`/teams/${state.teamId}/projects/${state.projectId}/issues/${state.activeIssue.id}/worklogs`);
  $("#worklog-summary").textContent = `Total logged: ${data.total_minutes}m (${data.total_hours}h)`;
  $("#worklogs-list").innerHTML = data.worklogs.length
    ? data.worklogs.map((w) => `<div class="row-item"><span><strong>${w.minutes}m</strong> — ${escapeHtml(w.note || "Work")}</span><small class="muted">${escapeHtml(w.user.name)}</small></div>`).join("")
    : `<p class="muted">No time logged yet.</p>`;
}

$("#worklog-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const body = Object.fromEntries(new FormData(e.target));
  try {
    await api(`/teams/${state.teamId}/projects/${state.projectId}/issues/${state.activeIssue.id}/worklogs`, {
      method: "POST",
      body: JSON.stringify(body)
    });
    e.target.reset();
    await loadIssueWorklogs();
  } catch (err) { toast(err.message); }
});

async function loadIssueExtras() {
  const base = `/teams/${state.teamId}/projects/${state.projectId}/issues/${state.activeIssue.id}`;
  const [labels, deps, files, watchers] = await Promise.all([
    api(`${base}/labels`),
    api(`${base}/dependencies`),
    api(`${base}/attachments`),
    api(`${base}/watchers`)
  ]);

  const isWatching = watchers.some((u) => u.id === state.user?.id);
  $("#toggle-watch-btn").dataset.watching = String(isWatching);
  $("#toggle-watch-btn").textContent = isWatching ? "Unwatch" : "Watch";

  $("#issue-labels-list").innerHTML = labels.length
    ? labels.map((l) => `<span class="color-pill" style="background:${l.color}">${escapeHtml(l.name)}</span>`).join("")
    : `<span class="muted">No labels applied</span>`;

  $("#issue-deps-list").innerHTML = deps.blocked_by.length
    ? deps.blocked_by.map((b) => `<div class="row-item"><span>Blocked by #${b.id}: ${escapeHtml(b.title)}</span></div>`).join("")
    : `<p class="muted">No blocking issues.</p>`;

  $("#issue-files-list").innerHTML = files.length
    ? files.map((f) => `<div class="row-item"><a href="${f.url}" target="_blank" style="color:#93c5fd">${escapeHtml(f.filename)}</a><small class="muted">${Math.round(f.byte_size / 1024)} KB</small></div>`).join("")
    : `<p class="muted">No attachments.</p>`;
}

$("#dep-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  try {
    await api(`/teams/${state.teamId}/projects/${state.projectId}/issues/${state.activeIssue.id}/dependencies`, {
      method: "POST",
      body: JSON.stringify({ blocker_id: Number(e.target.blocker_id.value) })
    });
    e.target.reset();
    await loadIssueExtras();
  } catch (err) { toast(err.message); }
});

$("#file-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const formData = new FormData(e.target);
  try {
    await api(`/teams/${state.teamId}/projects/${state.projectId}/issues/${state.activeIssue.id}/attachments`, {
      method: "POST",
      body: formData
    });
    e.target.reset();
    await loadIssueExtras();
    toast("File uploaded");
  } catch (err) { toast(err.message); }
});

async function loadIssueActivity() {
  const logs = await api(`/teams/${state.teamId}/projects/${state.projectId}/issues/${state.activeIssue.id}/activities`);
  $("#activity-list").innerHTML = logs.length
    ? logs.map((a) => `<div class="row-item"><span><strong>${escapeHtml(a.user.name)}</strong> ${escapeHtml(a.action)}</span><small class="muted">${new Date(a.created_at).toLocaleString()}</small></div>`).join("")
    : `<p class="muted">No activity recorded.</p>`;
}

// ==================== SPRINTS, LABELS, WEBHOOKS, ANALYTICS, NOTIFICATIONS, ADMIN ====================
async function loadSprints() {
  if (!state.projectId) return;
  const sprints = await api(`/teams/${state.teamId}/projects/${state.projectId}/sprints`);
  $("#sprints-list").innerHTML = sprints.length
    ? sprints.map((s) => `
      <div class="panel stack">
        <div class="panel-header">
          <strong>${escapeHtml(s.name)}</strong>
          <span class="prio prio-${s.status === "active" ? "high" : "low"}">${s.status}</span>
        </div>
        <p class="muted">${escapeHtml(s.goal || "No goal set")}</p>
        <p class="muted">Progress: ${s.progress.completed_issues} / ${s.progress.total_issues} done</p>
        <div class="pill-row">
          ${s.status === "planned" ? `<button class="btn btn-primary btn-sm" onclick="sprintAction(${s.id}, 'start')">Start</button>` : ""}
          ${s.status === "active" ? `<button class="btn btn-secondary btn-sm" onclick="sprintAction(${s.id}, 'complete')">Complete</button>` : ""}
        </div>
      </div>
    `).join("")
    : `<p class="muted">No sprints yet.</p>`;
}

window.sprintAction = async (id, action) => {
  try {
    await api(`/teams/${state.teamId}/projects/${state.projectId}/sprints/${id}/${action}`, { method: "PATCH" });
    await loadSprints();
  } catch (err) { toast(err.message); }
};

$("#new-sprint-btn").addEventListener("click", async () => {
  const name = prompt("Sprint name (e.g. Sprint 1):");
  if (!name) return;
  const goal = prompt("Sprint goal:") || "";
  try {
    await api(`/teams/${state.teamId}/projects/${state.projectId}/sprints`, {
      method: "POST",
      body: JSON.stringify({ name, goal })
    });
    await loadSprints();
  } catch (err) { toast(err.message); }
});

async function loadSettings() {
  if (!state.projectId) return;
  const labels = await api(`/teams/${state.teamId}/projects/${state.projectId}/labels`);
  $("#labels-list").innerHTML = labels.length
    ? labels.map((l) => `<div class="row-item"><span class="color-pill" style="background:${l.color}">${escapeHtml(l.name)}</span><small class="muted">${l.color}</small></div>`).join("")
    : `<p class="muted">No labels yet.</p>`;

  try {
    const hooks = await api(`/teams/${state.teamId}/projects/${state.projectId}/webhooks`);
    $("#webhooks-list").innerHTML = hooks.length
      ? hooks.map((h) => `<div class="row-item"><span>${escapeHtml(h.url)}</span><small class="muted">${h.events.join(", ")}</small></div>`).join("")
      : `<p class="muted">No webhooks configured.</p>`;
  } catch (err) {
    $("#webhooks-list").innerHTML = `<p class="muted">${escapeHtml(err.message)}</p>`;
  }
}

$("#new-label-btn").addEventListener("click", async () => {
  const name = prompt("Label name:");
  if (!name) return;
  const color = prompt("Hex color (e.g. #ef4444):", "#3b82f6") || "#3b82f6";
  try {
    await api(`/teams/${state.teamId}/projects/${state.projectId}/labels`, {
      method: "POST",
      body: JSON.stringify({ name, color })
    });
    await loadSettings();
  } catch (err) { toast(err.message); }
});

$("#new-webhook-btn").addEventListener("click", async () => {
  const url = prompt("Webhook HTTPS URL:");
  if (!url) return;
  try {
    const hook = await api(`/teams/${state.teamId}/projects/${state.projectId}/webhooks`, {
      method: "POST",
      body: JSON.stringify({ url, events: ["issue.created", "issue.moved"] })
    });
    alert(`Webhook created! Save this signing secret:\n${hook.secret}`);
    await loadSettings();
  } catch (err) { toast(err.message); }
});

async function loadAnalytics() {
  if (!state.projectId) return;
  const data = await api(`/teams/${state.teamId}/projects/${state.projectId}/analytics`);
  $("#analytics-grid").innerHTML = `
    <div class="stat-card"><small>Total Issues</small><strong>${data.total_issues}</strong></div>
    <div class="stat-card"><small>Overdue</small><strong>${data.overdue_issues}</strong></div>
    <div class="stat-card"><small>Unassigned</small><strong>${data.unassigned_issues}</strong></div>
    <div class="stat-card"><small>Logged Time</small><strong>${(data.total_logged_minutes / 60).toFixed(1)}h</strong></div>
  `;
  $("#analytics-breakdowns").innerHTML = `
    <div class="panel stack">
      <h3>By Column</h3>
      ${Object.entries(data.by_column).map(([k, v]) => `<div class="row-item"><span>${escapeHtml(k)}</span><strong>${v}</strong></div>`).join("")}
    </div>
    <div class="panel stack">
      <h3>By Priority</h3>
      ${Object.entries(data.by_priority).map(([k, v]) => `<div class="row-item"><span class="prio prio-${k}">${k}</span><strong>${v}</strong></div>`).join("")}
    </div>
  `;
}

async function refreshUnreadBadge() {
  const unread = await api("/notifications/unread");
  const badge = $("#unread-badge");
  badge.textContent = unread.length;
  badge.classList.toggle("hidden", unread.length === 0);
}

async function loadNotifications() {
  const items = await api("/notifications");
  $("#notifications-list").innerHTML = items.length
    ? items.map((n) => `<div class="row-item"><span>${escapeHtml(n.notifiable_type)} #${n.notifiable_id}</span><small class="muted">${n.read_at ? "Read" : "Unread"}</small></div>`).join("")
    : `<p class="muted">You're all caught up!</p>`;
  await refreshUnreadBadge();
}

$("#mark-all-read-btn").addEventListener("click", async () => {
  await api("/notifications/mark_all_read", { method: "PATCH" });
  await loadNotifications();
});

async function loadAdmin() {
  try {
    const [dash, users] = await Promise.all([api("/admin/dashboard"), api("/admin/users")]);
    $("#admin-stats").innerHTML = `
      <div class="stat-card"><small>Users</small><strong>${dash.stats.total_users}</strong></div>
      <div class="stat-card"><small>Teams</small><strong>${dash.stats.total_teams}</strong></div>
      <div class="stat-card"><small>Projects</small><strong>${dash.stats.total_projects}</strong></div>
      <div class="stat-card"><small>Issues</small><strong>${dash.stats.total_issues}</strong></div>
    `;
    $("#admin-users-list").innerHTML = users.map((u) => `
      <div class="row-item">
        <span><strong>${escapeHtml(u.name)}</strong> (${escapeHtml(u.email)}) ${u.admin ? "· Admin" : ""} ${u.banned ? "· Banned" : ""}</span>
      </div>
    `).join("");
  } catch (err) {
    $("#admin-stats").innerHTML = "";
    $("#admin-users-list").innerHTML = `<p class="muted">${escapeHtml(err.message)}</p>`;
  }
}

function escapeHtml(str) {
  return String(str || "").replace(/[&<>"']/g, (m) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", "\"": "&quot;", "'": "&#39;" }[m]));
}

// ==================== THEME, SUBTASKS, CLONE, BOOKMARKS, SEARCH, PROFILE ====================
function applyTheme(theme) {
  document.documentElement.dataset.theme = theme;
  localStorage.setItem("bt_theme", theme);
  const btn = $("#theme-toggle-btn");
  if (btn) btn.textContent = theme === "light" ? "Dark Theme" : "Light Theme";
}
applyTheme(localStorage.getItem("bt_theme") || "dark");
$("#theme-toggle-btn").addEventListener("click", () => {
  applyTheme(document.documentElement.dataset.theme === "light" ? "dark" : "light");
});

async function loadIssueSubtasks() {
  const data = await api(`/teams/${state.teamId}/projects/${state.projectId}/issues/${state.activeIssue.id}/subtasks`);
  $("#subtask-summary").textContent = `Progress: ${data.completed}/${data.total} (${data.percent}%)`;
  $("#subtasks-list").innerHTML = data.subtasks.length
    ? data.subtasks.map((s) => `
      <div class="row-item">
        <label style="flex-direction:row;align-items:center;gap:8px;color:var(--text);cursor:pointer">
          <input type="checkbox" ${s.completed ? "checked" : ""} onchange="toggleSubtask(${s.id})" />
          <span style="${s.completed ? "text-decoration:line-through;opacity:0.6" : ""}">${escapeHtml(s.title)}</span>
        </label>
      </div>
    `).join("")
    : `<p class="muted">No subtasks yet.</p>`;
}

window.toggleSubtask = async (id) => {
  try {
    await api(`/teams/${state.teamId}/projects/${state.projectId}/issues/${state.activeIssue.id}/subtasks/${id}/toggle`, { method: "PATCH" });
    await loadIssueSubtasks();
  } catch (err) { toast(err.message); }
};

$("#subtask-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  try {
    await api(`/teams/${state.teamId}/projects/${state.projectId}/issues/${state.activeIssue.id}/subtasks`, {
      method: "POST",
      body: JSON.stringify({ title: e.target.title.value })
    });
    e.target.reset();
    await loadIssueSubtasks();
  } catch (err) { toast(err.message); }
});

$("#clone-issue-btn").addEventListener("click", async () => {
  try {
    await api(`/teams/${state.teamId}/projects/${state.projectId}/issues/${state.activeIssue.id}/clone`, { method: "POST" });
    toast("Issue cloned!");
    await loadBoard();
  } catch (err) { toast(err.message); }
});

$("#toggle-bookmark-btn").addEventListener("click", async () => {
  try {
    await api("/bookmarks", { method: "POST", body: JSON.stringify({ issue_id: state.activeIssue.id }) });
    toast("Issue bookmarked!");
  } catch (err) { toast(err.message); }
});

async function loadBookmarks() {
  const items = await api("/bookmarks");
  $("#bookmarks-list").innerHTML = items.length
    ? items.map((b) => `
      <div class="row-item">
        <span><strong>#${b.issue_id}</strong> ${escapeHtml(b.title)} <small class="muted">(${escapeHtml(b.project_name)} · ${escapeHtml(b.column)})</small></span>
        <button class="btn btn-ghost btn-sm" onclick="removeBookmark(${b.issue_id})">Remove</button>
      </div>
    `).join("")
    : `<p class="muted">No bookmarked issues yet.</p>`;
}

window.removeBookmark = async (issueId) => {
  await api(`/bookmarks/${issueId}`, { method: "DELETE" });
  await loadBookmarks();
};

$("#global-search-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const q = e.target.q.value;
  try {
    const data = await api(`/search?q=${encodeURIComponent(q)}`);
    const parts = [];
    if (data.projects.length) {
      parts.push(`<h4>Projects (${data.projects.length})</h4>` + data.projects.map((p) => `<div class="row-item"><strong>${escapeHtml(p.name)}</strong><small class="muted">${escapeHtml(p.description || "")}</small></div>`).join(""));
    }
    if (data.issues.length) {
      parts.push(`<h4>Issues (${data.issues.length})</h4>` + data.issues.map((i) => `<div class="row-item"><span><strong>#${i.id}</strong> ${escapeHtml(i.title)}</span><small class="muted">${escapeHtml(i.project_name)} · ${escapeHtml(i.column)}</small></div>`).join(""));
    }
    if (data.comments.length) {
      parts.push(`<h4>Comments (${data.comments.length})</h4>` + data.comments.map((c) => `<div class="row-item"><span>${escapeHtml(c.body)}</span><small class="muted">${escapeHtml(c.author)} on #${c.issue_id}</small></div>`).join(""));
    }
    $("#global-search-results").innerHTML = parts.length ? parts.join("") : `<p class="muted">No matches found for "${escapeHtml(q)}".</p>`;
  } catch (err) { toast(err.message); }
});

async function loadProfile() {
  const data = await api("/profile");
  const form = $("#profile-form");
  form.name.value = data.name || "";
  form.email.value = data.email || "";
}

$("#profile-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  try {
    const updated = await api("/profile", { method: "PATCH", body: JSON.stringify(Object.fromEntries(new FormData(e.target))) });
    saveSession(state.token, { id: updated.id, name: updated.name, email: updated.email });
    $("#user-name").textContent = updated.name;
    $("#user-email").textContent = updated.email;
    toast("Profile updated!");
  } catch (err) { toast(err.message); }
});

$("#password-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  try {
    await api("/profile/password", { method: "PATCH", body: JSON.stringify(Object.fromEntries(new FormData(e.target))) });
    e.target.reset();
    toast("Password updated!");
  } catch (err) { toast(err.message); }
});

initApp();
