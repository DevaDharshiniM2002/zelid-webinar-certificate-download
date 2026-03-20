

const DOWNLOAD_DELAY_MS = 2200;

const els = {
  form: document.getElementById("downloadForm"),
  input: document.getElementById("userIdInput"),
  btn: document.getElementById("downloadBtn"),
  year: document.getElementById("year"),

  loadingRow: document.getElementById("loadingRow"),
  toast: document.getElementById("messageToast"),
  toastText: document.getElementById("messageText"),
};

function normalizeUserId(raw) {
  return String(raw || "")
    .trim()
    .toUpperCase()
    .replace(/\s+/g, "");
}

function setLoading(isLoading) {
  els.loadingRow.classList.toggle("hidden", !isLoading);
  els.btn.disabled = isLoading;
  els.input.disabled = isLoading;
  if (isLoading) hideToast();
}

function showToast(message, variant) {
  els.toastText.textContent = message;
  els.toast.classList.remove("hidden", "success", "error");
  els.toast.classList.add(variant);
}

function hideToast() {
  els.toast.classList.add("hidden");
}

function triggerDownload(relativePath, downloadName) {
  const link = document.createElement("a");
  link.href = relativePath;
  link.download = downloadName || "";
  document.body.appendChild(link);
  link.click();
  link.remove();
}

async function fileExists(url) {
  try {
    const res = await fetch(url, { method: "HEAD", cache: "no-store" });
    return res.ok;
  } catch {
    return false;
  }
}

async function handleDownload(userId) {
  const record = CERTIFICATE_MAP[userId];
  if (!record) {
    showToast("Invalid User ID. Please check and try again.", "error");
    return;
  }

  const certPath = `./certificates/${record.file}`;

  // Helpful error if someone forgets to add the certificate file.
  const exists = await fileExists(certPath);
  if (!exists) {
    showToast(
      "Certificate file missing. Please contact support or add it to the certificates folder.",
      "error",
    );
    return;
  }

  setLoading(true);

  await new Promise((r) => setTimeout(r, DOWNLOAD_DELAY_MS));

  setLoading(false);
  showToast("Certificate Downloaded Successfully", "success");

  // Trigger browser download (works best when served via a local server).
  triggerDownload(certPath, record.file);
}

els.year.textContent = String(new Date().getFullYear());

els.form.addEventListener("submit", async (e) => {
  e.preventDefault();
  const userId = normalizeUserId(els.input.value);

  if (!userId) {
    showToast("Please enter your User ID.", "error");
    els.input.focus();
    return;
  }

  try {
    await handleDownload(userId);
  } finally {
    // Keep UI responsive even if something unexpected happens.
  }
});

