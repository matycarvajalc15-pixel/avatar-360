import { Router, type IRouter } from "express";
import multer from "multer";
import path from "path";
import os from "os";
import { db, jobsTable, avatarModelsTable } from "@workspace/db";
import { eq, and, desc } from "drizzle-orm";
import { requireAuth } from "../middlewares/requireAuth";
import { startProcessingJob } from "../lib/processor";

const router: IRouter = Router();

// ── Multer: almacenar video en /tmp ──────────────────────────────
const upload = multer({
  dest: os.tmpdir(),
  limits: { fileSize: 500 * 1024 * 1024 }, // 500 MB
  fileFilter(_req, file, cb) {
    const ext = path.extname(file.originalname).toLowerCase();
    if ([".mp4", ".mov", ".avi", ".webm"].includes(ext)) {
      cb(null, true);
    } else {
      cb(new Error("Solo se aceptan archivos de video (.mp4, .mov, .avi, .webm)"));
    }
  },
});

// ── POST /avatar/upload ──────────────────────────────────────────
router.post(
  "/avatar/upload",
  requireAuth,
  upload.single("video"),
  async (req, res): Promise<void> => {
    const userId = req.user!.userId;

    if (!req.file) {
      res.status(400).json({ error: "Se requiere un archivo de video" });
      return;
    }

    // Crear job en DB
    const [job] = await db
      .insert(jobsTable)
      .values({
        userId,
        status: "queued",
        progress: 0,
        videoPath: req.file.path,
      })
      .returning();

    // Iniciar procesamiento en background (fire-and-forget)
    startProcessingJob(job.id, req.file.path);

    req.log.info({ jobId: job.id, userId }, "Video recibido, job iniciado");

    res.status(202).json({
      jobId: job.id,
      message: "Video recibido. El procesamiento ha comenzado.",
    });
  },
);

// ── GET /avatar/job/:jobId ───────────────────────────────────────
router.get("/avatar/job/:jobId", requireAuth, async (req, res): Promise<void> => {
  const userId = req.user!.userId;
  const rawId  = Array.isArray(req.params.jobId)
    ? req.params.jobId[0]
    : req.params.jobId;

  const [job] = await db
    .select()
    .from(jobsTable)
    .where(and(eq(jobsTable.id, rawId), eq(jobsTable.userId, userId)));

  if (!job) {
    res.status(404).json({ error: "Job no encontrado" });
    return;
  }

  // Si el job se completó, asegurar que el modelo esté guardado en DB
  if (job.status === "completed" && job.modelUrl) {
    const [existing] = await db
      .select({ id: avatarModelsTable.id })
      .from(avatarModelsTable)
      .where(eq(avatarModelsTable.jobId, job.id));

    if (!existing) {
      const date = new Date();
      const months = ["ene","feb","mar","abr","may","jun","jul","ago","sep","oct","nov","dic"];
      const name = `Avatar ${date.getDate()} ${months[date.getMonth()]} ${date.getFullYear()}`;

      await db.insert(avatarModelsTable).values({
        userId,
        jobId:    job.id,
        name,
        modelUrl: job.modelUrl,
      });
    }
  }

  res.json({
    jobId:     job.id,
    status:    job.status,
    progress:  job.progress,
    modelUrl:  job.modelUrl ?? null,
    error:     job.error    ?? null,
    createdAt: job.createdAt.toISOString(),
    updatedAt: job.updatedAt.toISOString(),
  });
});

// ── GET /avatar/models ───────────────────────────────────────────
router.get("/avatar/models", requireAuth, async (req, res): Promise<void> => {
  const userId = req.user!.userId;

  const models = await db
    .select()
    .from(avatarModelsTable)
    .where(eq(avatarModelsTable.userId, userId))
    .orderBy(desc(avatarModelsTable.createdAt));

  const months = ["ene","feb","mar","abr","may","jun","jul","ago","sep","oct","nov","dic"];

  res.json(
    models.map((m) => {
      const d = m.createdAt;
      return {
        id:       m.id,
        name:     m.name,
        modelUrl: m.modelUrl,
        date:     `${d.getDate()} ${months[d.getMonth()]} ${d.getFullYear()}`,
        jobId:    m.jobId,
      };
    }),
  );
});

export default router;
