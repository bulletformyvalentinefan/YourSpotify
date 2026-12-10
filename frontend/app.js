const form = document.querySelector("#search-form");
const input = document.querySelector("#query");
const statusEl = document.querySelector("#status");
const resultsEl = document.querySelector("#results");

const DEBOUNCE_MS = 300;

let controller;
let debounceTimer;
let ticket = 0;
let currentPlayer = null;

// El Enter ya no hace falta: se busca mientras se escribe.
form.addEventListener("submit", (event) => event.preventDefault());

input.addEventListener("input", () => {
  clearTimeout(debounceTimer);

  const query = input.value.trim().toLowerCase();
  if (!query) {
    controller?.abort();
    stopPlayer();
    resultsEl.replaceChildren();
    setStatus("");
    return;
  }

  debounceTimer = setTimeout(() => search(query), DEBOUNCE_MS);
});

async function search(query) {
  controller?.abort();
  controller = new AbortController();
  const request = ++ticket;
  setStatus("Buscando…");

  let response;
  try {
    response = await fetch(`/api/search?q=${encodeURIComponent(query)}`, {
      signal: controller.signal,
    });
  } catch (error) {
    if (error.name !== "AbortError" && request === ticket) {
      setStatus("No se pudo conectar con el servidor.");
    }
    return;
  }

  const body = await response.json().catch(() => null);
  if (request !== ticket) return;

  if (!response.ok || !body) {
    setStatus(body?.error ?? "Algo salió mal. Intenta de nuevo.");
    return;
  }

  stopPlayer();
  resultsEl.replaceChildren();

  if (body.results.length === 0) {
    setStatus(`Sin resultados para “${body.query}”.`);
    return;
  }

  setStatus("");
  body.results.forEach((track, index) => render(track, index));
}

function render(track, index) {
  const row = document.createElement("article");
  row.className = "track";

  const num = document.createElement("span");
  num.className = "num";
  num.textContent = String(index + 1).padStart(2, "0");

  const cover = document.createElement("img");
  cover.className = "cover";
  cover.src = track.cover;
  cover.alt = "";
  cover.width = 48;
  cover.height = 48;
  cover.loading = "lazy";

  const info = document.createElement("div");
  info.className = "info";
  const title = document.createElement("h2");
  title.className = "title";
  title.textContent = track.title;
  const meta = document.createElement("p");
  meta.className = "meta";
  meta.textContent = [track.artist, track.album].filter(Boolean).join(" · ");
  info.append(title, meta);

  const button = document.createElement("button");
  button.type = "button";
  button.className = "play";
  button.setAttribute("aria-label", `Reproducir ${track.title}`);
  button.setAttribute("aria-pressed", "false");

  const progress = document.createElement("div");
  progress.className = "progress";
  progress.setAttribute("aria-hidden", "true");
  const fill = document.createElement("span");
  fill.className = "progress-fill";
  progress.append(fill);

  row.append(num, cover, info, button, progress);
  wirePlayer({ row, button, fill, track });
  resultsEl.append(row);
}

function wirePlayer({ row, button, fill, track }) {
  row.addEventListener("click", () => {
    if (currentPlayer?.trackId === track.id) {
      if (currentPlayer.audio.paused) {
        currentPlayer.audio.play().catch(playError);
      } else {
        currentPlayer.audio.pause();
      }
      return;
    }

    stopPlayer();

    const audio = new Audio(track.preview);
    audio.preload = "none";
    currentPlayer = { audio, trackId: track.id };

    audio.addEventListener("play", () => {
      button.classList.add("is-playing");
      button.setAttribute("aria-pressed", "true");
    });
    audio.addEventListener("pause", () => {
      button.classList.remove("is-playing");
      button.setAttribute("aria-pressed", "false");
    });
    audio.addEventListener("timeupdate", () => {
      if (!audio.duration) return;
      fill.style.width = `${(audio.currentTime / audio.duration) * 100}%`;
    });
    audio.addEventListener("ended", () => {
      fill.style.width = "0%";
      currentPlayer = null;
    });
    audio.addEventListener("error", playError);

    audio.play().catch(playError);
  });
}

function stopPlayer() {
  if (!currentPlayer) return;
  currentPlayer.audio.pause();
  currentPlayer = null;
}

function playError() {
  setStatus("No se pudo reproducir el preview.");
}

function setStatus(message) {
  statusEl.textContent = message;
}
