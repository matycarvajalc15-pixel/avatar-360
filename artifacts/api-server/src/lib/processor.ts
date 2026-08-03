/**
 * Servicio de procesamiento 3D.
 *
 * En producción, delegar a un servicio externo de NeRF/fotogrametría:
 *   - Kiri Engine API: https://kiriengine.app/api-docs
 *   - Polycam API:     https://polycam.io/api
 *   - Rodin (Hyper3D): https://hyper3d.ai
 *
 * Para el prototipo, simula el procesamiento con un delay y retorna
 * una URL pública de un modelo .glb de muestra.
 */
import { db, jobsTable } from "@workspace/db";
import { eq } from "drizzle-orm";
import { logger } from "./logger";

// URL de un modelo .glb público para demostrar el visualizador
const DEMO_MODEL_URL =
  "https://modelviewer.dev/shared-assets/models/Astronaut.glb";

/**
 * Inicia el procesamiento 3D de forma asíncrona.
 * No bloquea la respuesta HTTP — corre en background.
 */
export function startProcessingJob(jobId: string, videoPath: string | null): void {
  // Fire-and-forget intencional
  void runJob(jobId, videoPath);
}

async function runJob(jobId: string, _videoPath: string | null): Promise<void> {
  try {
    // Paso 1 — queued → processing
    await db
      .update(jobsTable)
      .set({ status: "processing", progress: 0.1 })
      .where(eq(jobsTable.id, jobId));

    logger.info({ jobId }, "Job iniciado");

    // Simular pasos del pipeline 3D
    const steps = [0.2, 0.4, 0.6, 0.75, 0.9];
    for (const progress of steps) {
      await sleep(4_000);
      await db
        .update(jobsTable)
        .set({ progress })
        .where(eq(jobsTable.id, jobId));
      logger.info({ jobId, progress }, "Progreso actualizado");
    }

    // ── PUNTO DE INTEGRACIÓN ───────────────────────────────────────
    // Aquí iría la llamada al servicio de NeRF/fotogrametría real:
    //
    //   const modelUrl = await callExternalProcessor(videoPath);
    //
    // Por ahora retornamos el modelo de demostración.
    const modelUrl = DEMO_MODEL_URL;
    // ──────────────────────────────────────────────────────────────

    await sleep(3_000);
    await db
      .update(jobsTable)
      .set({ status: "completed", progress: 1.0, modelUrl })
      .where(eq(jobsTable.id, jobId));

    logger.info({ jobId, modelUrl }, "Job completado");
  } catch (err) {
    logger.error({ jobId, err }, "Job fallido");
    await db
      .update(jobsTable)
      .set({
        status: "failed",
        error: err instanceof Error ? err.message : "Error desconocido",
      })
      .where(eq(jobsTable.id, jobId));
  }
}

function sleep(ms: number): Promise<void> {
  return new Promise((resolve) => setTimeout(resolve, ms));
}
