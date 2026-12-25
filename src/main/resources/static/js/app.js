// 公共脚本：登录态、请求封装、导航渲染、登录/注册表单
let currentUser = null;

async function request(url, options) {
  options = options || {};
  options.headers = Object.assign({ 'Content-Type': 'application/json' }, options.headers || {});
  const resp = await fetch(url, { credentials: 'same-origin', ...options });
  if (resp.status === 401) {
    // 已在登录/注册页时不再跳转，避免页面自我重载形成死循环
    const page = location.pathname;
    if (page !== '/login.html' && page !== '/register.html') {
      const redirect = encodeURIComponent(location.pathname + location.search);
      window.location.href = '/login.html?redirect=' + redirect;
    }
    return null;
  }
  const json = await resp.json().catch(function () { return { code: 500, message: '返回数据解析失败' }; });
  if (json.code !== 200) {
    const err = new Error(json.message || '请求失败');
    err.code = json.code;
    throw err;
  }
  return json.data;
}

function statusText(s) {
  return {
    PENDING: '待审核', APPROVED: '已通过', WAITLIST: '候补中', REJECTED: '已驳回', CANCELED: '已取消',
    PUBLISHED: '招募中', CLOSED: '已结束', CANCELED_ACT: '已取消'
  }[s] || s || '-';
}

// 状态 → 徽章配色
function statusPill(s) {
  const map = {
    PENDING: 'amber', APPROVED: 'green', WAITLIST: 'blue', REJECTED: 'red', CANCELED: 'gray',
    PUBLISHED: 'green', CLOSED: 'gray', CANCELED_ACT: 'red'
  };
  return 'pill pill-' + (map[s] || 'gray');
}

function fmtTime(t) { return t ? t.replace('T', ' ').substring(0, 16) : '-'; }

// 登录成功后的安全回跳：仅允许站内相对路径，防止开放重定向
function loginRedirect() {
  try {
    const r = new URLSearchParams(location.search).get('redirect');
    if (r && r.charAt(0) === '/' && r.charAt(1) !== '/') {
      return r;
    }
  } catch (e) { /* ignore */ }
  return '/activities.html';
}

// 顶部当前菜单高亮
function markActiveNav() {
  const p = location.pathname || '/activities.html';
  document.querySelectorAll('.navlinks a').forEach(function (a) {
    if (a.getAttribute('href') === p) { a.classList.add('active'); }
  });
}

async function initNav() {
  markActiveNav();
  const right = $('#navRight');
  try {
    currentUser = await request('/api/auth/current');
  } catch (e) { currentUser = null; }
  if (currentUser) {
    // 需登录的导航项（我的报名/统计看板）仅在登录后显示，避免游客点击后才被强制跳转
    $('.auth-only').removeClass('d-none');
    const isAdmin = currentUser.role === 'ADMIN';
    if (isAdmin) {
      $('#navAdminAct').removeClass('d-none');
      $('#navAdminReg').removeClass('d-none');
    }
    const name = currentUser.realName || currentUser.username;
    const initial = (name || '?').trim().charAt(0);
    const credit = (currentUser.creditScore === null || currentUser.creditScore === undefined) ? 100 : currentUser.creditScore;
    const creditTone = credit >= 95 ? 'good' : (credit >= 80 ? 'warn' : 'bad');
    right.html(
      '<button class="icon-btn" id="btnNotice" title="站内通知">◎<span class="dot d-none" id="noticeDot">0</span></button>' +
      '<div class="user-chip"><span class="avatar">' + initial + '</span>' +
      '<span class="uname">' + name + '</span>' +
      '<span class="urole">' + (isAdmin ? '管理员' : '学生') + '</span>' +
      '<span class="credit ' + creditTone + '" title="信用分">信用 ' + credit + '</span></div>' +
      '<button class="btn-logout" id="btnLogout">退出</button>');

    $('#btnNotice').on('click', function () { location.href = '/my.html#notice'; });
    $('#btnLogout').on('click', async function () {
      await request('/api/auth/logout', { method: 'POST' });
      window.location.href = '/activities.html';
    });
    try {
      const unread = await request('/api/notices/unread');
      if (unread > 0) { $('#noticeDot').removeClass('d-none').text(unread > 99 ? '99+' : unread); }
    } catch (e) { /* 通知查询失败不影响主流程 */ }
    connectWs();
  } else {
    right.html('<a class="ghost-link" href="/login.html">登录</a>' +
      '<a class="solid-link" href="/register.html">注册</a>');
  }
}

// 登录 / 注册表单提交（仅在对应页面绑定）
function bindAuthForms() {
  const $login = $('#btnLogin');
  if ($login.length) {
    $login.on('click', async function () {
      const username = $('#username').val().trim();
      const password = $('#password').val();
      const $msg = $('#msg'); $msg.text('');
      if (!username || !password) { $msg.text('请输入用户名和密码'); return; }
      try {
        await request('/api/auth/login', { method: 'POST', body: JSON.stringify({ username: username, password: password }) });
        location.href = loginRedirect();
      } catch (e) { $msg.text(e.message || '登录失败'); }
    });
    $('#username,#password').on('keydown', function (e) {
      if (e.key === 'Enter') { $login.trigger('click'); }
    });
  }

  const $reg = $('#btnReg');
  if ($reg.length) {
    $reg.on('click', async function () {
      const body = {
        username: $('#username').val().trim(),
        password: $('#password').val(),
        realName: $('#realName').val().trim(),
        studentNo: $('#studentNo').val().trim(),
        phone: $('#phone').val().trim()
      };
      const $msg = $('#msg'); $msg.text('');
      if (!body.username || !body.password) { $msg.text('用户名和密码必填'); return; }
      if (body.password.length < 6) { $msg.text('密码不少于 6 位'); return; }
      try {
        await request('/api/auth/register', { method: 'POST', body: JSON.stringify(body) });
        alert('注册成功，请登录');
        location.href = '/login.html';
      } catch (e) { $msg.text(e.message || '注册失败'); }
    });
  }
}

// ---------- WebSocket 实时通知 ----------
let wsRetry = 0;
function connectWs() {
  if (!window.WebSocket) { return; }
  const proto = location.protocol === 'https:' ? 'wss://' : 'ws://';
  let ws;
  try { ws = new WebSocket(proto + location.host + '/ws'); } catch (e) { scheduleWsRetry(); return; }
  window.__ws = ws;

  ws.onopen = function () { wsRetry = 0; };
  ws.onmessage = function (ev) {
    let msg;
    try { msg = JSON.parse(ev.data); } catch (e) { return; }
    if (msg.channel === 'ADMIN_EVENT') {
      // 管理页可挂载 window.onAdminEvent 渲染实时动态；其他页面忽略，不打扰管理员
      if (typeof window.onAdminEvent === 'function') {
        try { window.onAdminEvent(msg); } catch (e) { /* 页面渲染异常不影响连接 */ }
      }
      return;
    }
    if (msg.channel !== 'NOTICE') { return; }
    if (typeof msg.unread === 'number') {
      $('#noticeDot').removeClass('d-none').text(msg.unread > 99 ? '99+' : msg.unread);
    }
    showNoticeToast(msg.title, msg.content);
    // 若当前就在“我的报名”页，实时刷新通知列表
    if (typeof loadNotices === 'function' && location.pathname.indexOf('my.html') >= 0) {
      loadNotices();
    }
  };
  ws.onclose = function () { scheduleWsRetry(); };
  ws.onerror = function () { try { ws.close(); } catch (e) {} };
}

function scheduleWsRetry() {
  wsRetry = Math.min(wsRetry + 1, 6);
  setTimeout(connectWs, 3000 * wsRetry);
}

function showNoticeToast(title, content) {
  let $box = $('#wsToastBox');
  if (!$box.length) {
    $box = $('<div id="wsToastBox"></div>').css({
      position: 'fixed', top: '76px', right: '20px', zIndex: 9999,
      display: 'flex', flexDirection: 'column', gap: '10px', width: '320px', maxWidth: '86vw'
    });
    $('body').append($box);
  }
  const $t = $('<div class="ws-toast"></div>').css({
    background: '#fff', border: '1px solid #e6ebf5', borderLeft: '4px solid #6d4aff',
    borderRadius: '12px', boxShadow: '0 14px 40px rgba(40,60,120,.18)',
    padding: '12px 14px', cursor: 'pointer', animation: 'wsSlideIn .25s ease'
  });
  $t.html(
    '<div style="font-weight:700;font-size:14px;color:#1f2a44;margin-bottom:4px"></div>' +
    '<div style="font-size:12.5px;color:#5b6577;line-height:1.6"></div>');
  $t.find('div').eq(0).text('🔔 ' + (title || '新通知'));
  $t.find('div').eq(1).text(content || '');
  $t.on('click', function () { location.href = '/my.html#notice'; });
  $box.append($t);
  setTimeout(function () {
    $t.fadeOut(300, function () { $t.remove(); });
  }, 8000);
}

$(function () {
  if (!document.getElementById('wsToastAnim')) {
    const st = document.createElement('style');
    st.id = 'wsToastAnim';
    st.textContent = '@keyframes wsSlideIn{from{transform:translateX(30px);opacity:0}to{transform:translateX(0);opacity:1}}';
    document.head.appendChild(st);
  }
  window.userReady = initNav();
  bindAuthForms();
});
