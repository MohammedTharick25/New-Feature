const number = new Intl.NumberFormat('en-US');
const dollars = new Intl.NumberFormat('en-US', { style: 'currency', currency: 'USD', maximumFractionDigits: 0 });
const $ = (id) => document.getElementById(id);
let dashboard;
let windowStart;
let windowEnd;
const dateOptions = { month: 'short', day: 'numeric' };

async function loadData() {
  $('refresh').classList.add('loading');
  $('refresh').setAttribute('aria-busy', 'true');
  try {
    const response = await fetch('/api/usage', { cache: 'no-store' });
    if (!response.ok) throw new Error(`Usage API returned ${response.status}`);
    dashboard = await response.json();
    const dates = dashboard.rows.map((row) => row.date).sort();
    windowEnd = dates.at(-1);
    windowStart = shiftDate(windowEnd, -6) < dates[0] ? dates[0] : shiftDate(windowEnd, -6);
    $('fromDate').min = dates[0]; $('fromDate').max = dates.at(-1);
    $('toDate').min = dates[0]; $('toDate').max = dates.at(-1);
    const filter = $('serviceFilter');
    filter.innerHTML = '<option value="all">All services</option>' + dashboard.services.map((name) => `<option value="${escapeHtml(name)}">${escapeHtml(title(name))}</option>`).join('');
    $('latestLabel').textContent = formatDate(dates.at(-1), true);
    render();
  } catch (error) {
    $('chart').innerHTML = '<div class="chart-loading">Could not load usage data. Check the server and refresh.</div>';
    $('serviceRows').innerHTML = '<tr><td colspan="7" class="empty-row">The usage API is unavailable.</td></tr>';
  } finally {
    $('refresh').classList.remove('loading');
    $('refresh').removeAttribute('aria-busy');
  }
}

function render() {
  if (!dashboard) return;
  $('fromDate').value = windowStart;
  $('toDate').value = windowEnd;
  const service = $('serviceFilter').value;
  const current = selectRows(dashboard.rows, windowStart, windowEnd, service);
  const length = dayCount(windowStart, windowEnd);
  const previousEnd = shiftDate(windowStart, -1);
  const previousStart = shiftDate(previousEnd, -(length - 1));
  const allDates = dashboard.rows.map((row) => row.date).sort();
  const previousIsAvailable = previousStart >= allDates[0] && previousEnd <= allDates.at(-1);
  const previous = previousIsAvailable ? selectRows(dashboard.rows, previousStart, previousEnd, service) : [];
  const now = summarize(current);
  const before = previous.length ? summarize(previous) : null;

  $('footerPeriod').textContent = `${formatDate(windowStart).toUpperCase()} — ${formatDate(windowEnd).toUpperCase()}`;
  $('requestsValue').textContent = number.format(now.requests);
  $('errorValue').textContent = now.errorRate.toFixed(2);
  $('spendValue').textContent = dollars.format(now.spend);
  renderDelta('requestsChange', now.requests, before?.requests, 'percent', 'higher');
  renderDelta('errorChange', now.errorRate, before?.errorRate, 'points', 'lower');
  renderDelta('spendChange', now.spend, before?.spend, 'percent', 'lower');
  $('compareText').textContent = previous.length
    ? `Compared with ${formatDate(previousStart)} – ${formatDate(previousEnd)}`
    : 'There is no earlier matching window in this dataset.';
  $('compareWindow').textContent = previous.length ? `${length} days` : 'NO BASELINE';

  const selectedDays = uniqueDates(current);
  renderSignal(current);
  renderChart(current, selectedDays);
  renderHealth(serviceStats(current));
  renderTable(current);
}

function selectRows(rows, from, to, service) {
  return rows.filter((row) => row.date >= from && row.date <= to && (service === 'all' || row.service === service));
}

function summarize(rows) {
  const requests = rows.reduce((sum, row) => sum + row.requests, 0);
  const errors = rows.reduce((sum, row) => sum + row.errors, 0);
  const spend = rows.reduce((sum, row) => sum + (row.cost_usd ?? 0), 0);
  return { requests, errors, spend, errorRate: requests ? 100 * errors / requests : 0 };
}

function serviceStats(rows) {
  const groups = new Map();
  rows.forEach((row) => {
    const entry = groups.get(row.service) || { service: row.service, region: row.region, requests: 0, errors: 0, spend: 0, latency: [], daily: [] };
    entry.requests += row.requests;
    entry.errors += row.errors;
    entry.spend += row.cost_usd ?? 0;
    if (row.p95_ms !== null) entry.latency.push(row.p95_ms);
    entry.daily.push(row);
    groups.set(row.service, entry);
  });
  return [...groups.values()].map((entry) => ({ ...entry,
    errorRate: entry.requests ? 100 * entry.errors / entry.requests : 0,
    avgLatency: entry.latency.length ? entry.latency.reduce((a, b) => a + b, 0) / entry.latency.length : null,
  })).sort((a, b) => b.errorRate - a.errorRate);
}

function renderDelta(id, current, previous, mode, goodDirection) {
  const node = $(id);
  node.className = 'delta';
  if (previous === undefined || previous === null) {
    node.textContent = 'No prior data'; node.setAttribute('aria-label', 'No previous period data available'); node.classList.add('unavailable'); return;
  }
  const change = current - previous;
  const value = mode === 'points'
    ? `${change >= 0 ? '+' : '−'}${Math.abs(change).toFixed(2)} pp`
    : `${change >= 0 ? '+' : '−'}${Math.abs(previous ? change / previous * 100 : 0).toFixed(1)}%`;
  node.textContent = `${change >= 0 ? '↑' : '↓'} ${value}`;
  const direction = change === 0 ? 'unchanged' : change > 0 ? 'increased' : 'decreased';
  const spokenValue = mode === 'points' ? `${Math.abs(change).toFixed(2)} percentage points` : `${Math.abs(previous ? change / previous * 100 : 0).toFixed(1)} percent`;
  node.setAttribute('aria-label', `${direction} by ${spokenValue} compared with the previous period`);
  if (change === 0) node.classList.add('neutral');
  else node.classList.add((change > 0) === (goodDirection === 'higher') ? 'favorable' : 'unfavorable');
}

function renderSignal(rows) {
  const stats = serviceStats(rows);
  const lead = stats[0];
  if (!lead) { $('signalText').textContent = 'No service data is available in this date window.'; return; }
  $('signalText').innerHTML = `<strong>${escapeHtml(title(lead.service))}</strong> has the highest error rate in this window at <strong>${lead.errorRate.toFixed(2)}%</strong>, across ${number.format(lead.requests)} requests.`;
}

function renderChart(rows, dates) {
  const daily = dates.map((date) => {
    const values = rows.filter((row) => row.date === date);
    return { date, requests: values.reduce((sum, row) => sum + row.requests, 0), errors: values.reduce((sum, row) => sum + row.errors, 0) };
  });
  const maxRequests = Math.max(1, ...daily.map((row) => row.requests));
  const maxErrors = Math.max(1, ...daily.map((row) => row.errors));
  $('chartRequestTotal').textContent = number.format(daily.reduce((sum, row) => sum + row.requests, 0));
  $('chartErrorTotal').textContent = number.format(daily.reduce((sum, row) => sum + row.errors, 0));
  $('yTop').textContent = compact(maxRequests);
  $('yMid').textContent = compact(maxRequests / 2);
  $('chart').innerHTML = daily.map((day) => `<div class="day-column" aria-hidden="true" title="${formatDate(day.date)} · ${number.format(day.requests)} requests · ${number.format(day.errors)} errors"><span class="day-bar requests-bar" style="height:${Math.max(2, day.requests / maxRequests * 100)}%"></span><span class="day-bar errors-bar" style="height:${Math.max(2, day.errors / maxErrors * 100)}%"></span></div>`).join('');
  $('chartDescription').textContent = daily.length
    ? `Daily requests and errors from ${formatDate(daily[0].date)} to ${formatDate(daily.at(-1).date)}. Requests and errors use separate scales. ${daily.map((day) => `${formatDate(day.date)}: ${number.format(day.requests)} requests and ${number.format(day.errors)} errors.`).join(' ')}`
    : 'No daily request or error data is available for this selection.';
  $('chartLabels').innerHTML = '';
  [0, Math.floor((dates.length - 1) / 2), dates.length - 1].filter((value, index, values) => values.indexOf(value) === index).forEach((index) => {
    const label = document.createElement('span'); label.textContent = formatDate(dates[index]); $('chartLabels').appendChild(label);
  });
}

function renderHealth(stats) {
  if (!stats.length) { $('healthList').innerHTML = '<li class="empty-row">No services in this window.</li>'; return; }
  const max = Math.max(0.1, ...stats.map((service) => service.errorRate));
  $('healthList').innerHTML = stats.map((service, index) => `<li class="health-row" aria-label="${escapeHtml(title(service.service))}, ${service.errorRate.toFixed(2)} percent error rate"><span class="health-rank" aria-hidden="true">${String(index + 1).padStart(2, '0')}</span><span class="health-name">${escapeHtml(title(service.service))}</span><span class="health-track" aria-hidden="true"><i class="health-fill ${service.errorRate > 1 ? 'watch' : ''}" style="width:${Math.max(3, service.errorRate / max * 100)}%"></i></span><span class="health-value">${service.errorRate.toFixed(2)}%</span></li>`).join('');
}

function renderTable(rows) {
  const query = $('searchInput').value.trim().toLowerCase();
  const stats = serviceStats(rows).filter((item) => !query || item.service.includes(query) || item.region.toLowerCase().includes(query));
  $('rowCount').innerHTML = `<span aria-hidden="true">${String(stats.length).padStart(2, '0')}</span><span class="sr-only">${stats.length} services shown</span>`;
  if (!stats.length) { $('serviceRows').innerHTML = '<tr><td colspan="7" class="empty-row">No services match this search.</td></tr>'; return; }
  $('serviceRows').innerHTML = stats.map((item) => `<tr><td><div class="service-cell"><span class="service-avatar" aria-hidden="true">${escapeHtml(item.service.slice(0, 1).toUpperCase())}</span><b>${escapeHtml(title(item.service))}</b></div></td><td class="region-cell">${escapeHtml(item.region)}</td><td class="num-cell">${number.format(item.requests)}</td><td class="num-cell"><span class="rate-value ${item.errorRate > 1 ? 'attention' : ''}"><i aria-hidden="true"></i>${item.errorRate.toFixed(2)}%</span></td><td class="num-cell">${item.avgLatency === null ? 'Not available' : `${number.format(Math.round(item.avgLatency))} ms`}</td><td class="num-cell">${dollars.format(item.spend)}</td><td>${sparkline(item.daily)}</td></tr>`).join('');
}

function sparkline(rows) {
  const max = Math.max(1, ...rows.map((row) => row.requests));
  const points = rows.map((row, index) => `${rows.length < 2 ? 33 : index * 66 / (rows.length - 1)},${18 - row.requests / max * 15}`).join(' ');
  return `<svg class="sparkline" viewBox="0 0 66 20" preserveAspectRatio="none" aria-hidden="true" focusable="false"><polyline points="${points}" fill="none" stroke="#418d70" stroke-width="1.6" vector-effect="non-scaling-stroke"/></svg>`;
}

function uniqueDates(rows) { return [...new Set(rows.map((row) => row.date))].sort(); }
function dayCount(from, to) { return Math.round((Date.parse(`${to}T00:00:00Z`) - Date.parse(`${from}T00:00:00Z`)) / 86400000) + 1; }
function shiftDate(date, amount) { const value = new Date(`${date}T00:00:00Z`); value.setUTCDate(value.getUTCDate() + amount); return value.toISOString().slice(0, 10); }
function formatDate(date, year = false) { return new Date(`${date}T12:00:00Z`).toLocaleDateString('en-US', year ? { ...dateOptions, year: 'numeric' } : dateOptions); }
function compact(value) { return value >= 1000000 ? `${(value / 1000000).toFixed(1)}m` : `${Math.round(value / 1000)}k`; }
function title(value) { return value.split('-').map((part) => part[0].toUpperCase() + part.slice(1)).join('-'); }
function escapeHtml(value) { return String(value).replace(/[&<>"']/g, (char) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[char]); }

document.querySelectorAll('.preset').forEach((button) => button.addEventListener('click', () => {
  if (!dashboard) return;
  const dates = dashboard.rows.map((row) => row.date).sort();
  windowEnd = dates.at(-1);
  windowStart = shiftDate(windowEnd, -(Number(button.dataset.days) - 1));
  if (windowStart < dates[0]) windowStart = dates[0];
  document.querySelectorAll('.preset').forEach((item) => {
    const active = item === button;
    item.classList.toggle('active', active);
    item.setAttribute('aria-pressed', String(active));
  });
  render();
}));
$('applyDates').addEventListener('click', () => {
  if (!dashboard) return;
  const from = $('fromDate').value; const to = $('toDate').value;
  const dates = dashboard.rows.map((row) => row.date).sort();
  if (!from || !to || from > to || from < dates[0] || to > dates.at(-1)) {
    $('fromDate').setCustomValidity('Choose a valid start date before the end date.');
    $('fromDate').reportValidity(); return;
  }
  $('fromDate').setCustomValidity(''); windowStart = from; windowEnd = to;
  document.querySelectorAll('.preset').forEach((item) => { item.classList.remove('active'); item.setAttribute('aria-pressed', 'false'); });
  render();
});
$('fromDate').addEventListener('input', () => $('fromDate').setCustomValidity(''));
$('serviceFilter').addEventListener('change', render);
$('searchInput').addEventListener('input', render);
$('refresh').addEventListener('click', loadData);
function syncSectionNavigation() {
  const target = window.location.hash || '#main-content';
  document.querySelectorAll('.nav-link').forEach((link) => {
    const current = link.getAttribute('href') === target;
    link.classList.toggle('selected', current);
    if (current) link.setAttribute('aria-current', 'location');
    else link.removeAttribute('aria-current');
  });
}
window.addEventListener('hashchange', syncSectionNavigation);
syncSectionNavigation();
loadData();
