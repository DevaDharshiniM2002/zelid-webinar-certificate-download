const express = require("express");
const cors = require("cors");
const multer = require("multer");
const XLSX = require("xlsx");
const path = require("path");
const fs = require("fs");
require("dotenv").config();

const app = express();
const PORT = process.env.PORT || 5000;

// ── In-memory dataset ────────────────────────────────────────────────────────
let participantDataset = [];

// ── Parse Excel helper (no header row — col0=UserID, col1=Name) ──────────────
function parseExcel(filePath) {
  const workbook = XLSX.readFile(filePath);
  const sheet = workbook.Sheets[workbook.SheetNames[0]];
  const rows = XLSX.utils.sheet_to_json(sheet, { header: 1, defval: "" });
  return rows
    .filter((r) => r[0] && r[1])
    .map((r) => ({
      UserID: String(r[0]).trim().toUpperCase(),
      Name: String(r[1]).trim(),
    }));
}

// ── Auto-load sample dataset on startup ──────────────────────────────────────
const DATASET_PATH = path.join(__dirname, "..", "certificates", "sample id.xlsx");
try {
  if (fs.existsSync(DATASET_PATH)) {
    participantDataset = parseExcel(DATASET_PATH);
    console.log(`📋  Auto-loaded ${participantDataset.length} participants from sample id.xlsx`);
  }
} catch (err) {
  console.warn("⚠️  Could not auto-load dataset:", err.message);
}

// ── Middleware ────────────────────────────────────────────────────────────────
app.use(cors({ origin: ["http://localhost:3001", "http://127.0.0.1:3001"] }));
app.use(express.json());

// ── Multer ────────────────────────────────────────────────────────────────────
const uploadsDir = path.join(__dirname, "uploads");
if (!fs.existsSync(uploadsDir)) fs.mkdirSync(uploadsDir);

const storage = multer.diskStorage({
  destination: (req, file, cb) => cb(null, uploadsDir),
  filename: (req, file, cb) => cb(null, `dataset_${Date.now()}${path.extname(file.originalname)}`),
});

const upload = multer({
  storage,
  fileFilter: (req, file, cb) => {
    if (file.originalname.match(/\.(xlsx|xls)$/i)) cb(null, true);
    else cb(new Error("Only .xlsx and .xls files are allowed."));
  },
  limits: { fileSize: 5 * 1024 * 1024 },
});

// ── Routes ────────────────────────────────────────────────────────────────────

app.get("/api/health", (req, res) => {
  res.json({ status: "ok", participants: participantDataset.length });
});

// Upload new dataset (Admin)
app.post("/api/upload", upload.single("dataset"), (req, res) => {
  if (!req.file) return res.status(400).json({ error: "No file uploaded." });
  try {
    const parsed = parseExcel(req.file.path);
    if (!parsed.length) {
      fs.unlinkSync(req.file.path);
      return res.status(400).json({ error: "No valid data found. Ensure the file has UserID and Name columns." });
    }
    participantDataset = parsed;
    // Persist to certificates folder
    fs.copyFileSync(req.file.path, DATASET_PATH);
    fs.unlinkSync(req.file.path);
    res.json({ message: `${participantDataset.length} participants loaded.`, count: participantDataset.length });
  } catch (err) {
    if (fs.existsSync(req.file.path)) fs.unlinkSync(req.file.path);
    res.status(500).json({ error: "Failed to parse the Excel file." });
  }
});

// Get all participants (Admin)
app.get("/api/participants", (req, res) => {
  res.json({ participants: participantDataset, count: participantDataset.length });
});

// Find participant by UserID
app.get("/api/participant/:userId", (req, res) => {
  const id = String(req.params.userId).trim().toUpperCase();
  const participant = participantDataset.find((p) => p.UserID === id);
  if (!participant) return res.status(404).json({ error: "User ID not found. Please check and try again." });
  res.json({ participant });
});

// Clear dataset (Admin)
app.delete("/api/participants", (req, res) => {
  participantDataset = [];
  res.json({ message: "Dataset cleared." });
});

// ── Error handler ─────────────────────────────────────────────────────────────
app.use((err, req, res, next) => {
  res.status(400).json({ error: err.message || "Something went wrong." });
});

app.listen(PORT, () => {
  console.log(`✅  Zelid Tech API running at http://localhost:${PORT}`);
});
