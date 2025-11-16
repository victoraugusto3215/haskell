const API_URL = (typeof __API_URL__ !== 'undefined') ? __API_URL__ : 'http://localhost:8080/api/compound';

const form = document.getElementById('form');
const errorEl = document.getElementById('error');
const outputEl = document.getElementById('output');
const amountEl = document.getElementById('amount');
const detailsEl = document.getElementById('details');

function parseNumberBRish(s) {
  const cleaned = s.replace(/\s/g, '').replace(',', '.');
  return Number(cleaned);
}

form.addEventListener('submit', async (ev) => {
  ev.preventDefault();
  errorEl.textContent = '';
  outputEl.style.display = 'none';
  detailsEl.innerHTML = '';

  const principal = parseNumberBRish(document.getElementById('principal').value);
  const rate = parseNumberBRish(document.getElementById('rate').value);
  const timesPerYear = parseInt(document.getElementById('timesPerYear').value, 10);
  const years = parseNumberBRish(document.getElementById('years').value);

  if (!principal || principal <= 0) { errorEl.textContent = 'Principal inválido'; return; }

  const payload = { principal, rate, timesPerYear, years };

  try {
    const resp = await fetch(API_URL, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(payload),
      mode: 'cors'
    });

    if (!resp.ok) {
      const errJson = await resp.json().catch(() => null);
      errorEl.textContent = errJson?.error || ('Erro ' + resp.status);
      return;
    }

    const data = await resp.json();
    const br = new Intl.NumberFormat('pt-BR', { style: 'currency', currency: 'BRL' });

    amountEl.textContent = br.format(data.amount);

    detailsEl.innerHTML += `<li>Principal: ${br.format(data.principal)}</li>`;
    detailsEl.innerHTML += `<li>Taxa anual: ${(Number(data.rate)*100).toFixed(2)}%</li>`;
    detailsEl.innerHTML += `<li>Vezes/ano: ${data.timesPerYear}</li>`;
    detailsEl.innerHTML += `<li>Anos: ${data.years}</li>`;

    outputEl.style.display = 'block';
  } catch (err) {
    errorEl.textContent = 'Falha ao conectar ao backend.';
  }
});
