// Shared by all admin pages: session, API calls and the sidebar.

const TOKEN_KEY = 'adminToken';
const LINKS = [
  { page: 'dashboard', label: 'Dashboard', icon: 'bx-grid-alt' },
  { page: 'doctors', label: 'Doctors', icon: 'bx-user' },
  { page: 'training-data', label: 'Training data', icon: 'bx-upload' },
];
const STATUS_STYLES = {
  pending: 'bg-yellow-100 text-yellow-800',
  approved: 'bg-green-100 text-green-800',
  rejected: 'bg-red-100 text-red-800',
};

function logout() {
  localStorage.removeItem(TOKEN_KEY);
  window.location.href = '/admin/login';
}

async function api(path, options = {}) {
  const response = await fetch(`/admin/api/${path}`, {
    ...options,
    headers: { ...options.headers, Authorization: `Bearer ${localStorage.getItem(TOKEN_KEY)}` },
  });
  if (response.status === 401 || response.status === 422) {
    logout();
    throw new Error('Session expired');
  }
  const data = await response.json();
  if (!response.ok) throw new Error(data.error || 'Request failed');
  return data;
}

const postJson = (path, body) =>
  api(path, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  });

// Names and emails are typed by users, so they are always escaped before display.
function escapeHtml(value) {
  const element = document.createElement('span');
  element.textContent = value;
  return element.innerHTML;
}

const formatDate = (value) =>
  new Date(value).toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' });

const statusBadge = (status) =>
  `<span class="px-2 py-1 rounded-full text-xs font-medium ${STATUS_STYLES[status]}">${status}</span>`;

function showMessage(text, isError = false) {
  const box = document.getElementById('message');
  box.textContent = text;
  box.className = `mb-6 p-3 rounded-md text-sm ${isError ? 'bg-red-100 text-red-800' : 'bg-green-100 text-green-800'}`;
}

function setupPage(page, title) {
  if (!localStorage.getItem(TOKEN_KEY)) {
    logout();
    return;
  }
  const items = LINKS.map(
    (link) => `
      <li>
        <a href="/admin/${link.page}" class="${link.page === page ? 'active' : ''}">
          <i class="bx ${link.icon}"></i><span class="links_name">${link.label}</span>
        </a>
        <span class="tooltip">${link.label}</span>
      </li>`,
  ).join('');

  document.body.insertAdjacentHTML(
    'afterbegin',
    `<div class="sidebar">
      <div class="logo-details">
        <i class="bx bx-plus-medical icon"></i>
        <div class="logo_name">Admin</div>
        <i class="bx bx-menu" id="btn"></i>
      </div>
      <ul class="nav-list">${items}
        <li class="profile">
          <div class="name_job"><div class="name">Administrator</div></div>
          <i class="bx bx-log-out" id="logout" title="Log out"></i>
        </li>
      </ul>
    </div>`,
  );
  document.getElementById('page-title').textContent = title;
  document.getElementById('logout').addEventListener('click', logout);
  document.getElementById('btn').addEventListener('click', () => {
    document.querySelector('.sidebar').classList.toggle('open');
  });
}
