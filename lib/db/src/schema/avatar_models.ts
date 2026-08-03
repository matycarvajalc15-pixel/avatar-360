import { pgTable, text, timestamp, uuid } from "drizzle-orm/pg-core";
import { createInsertSchema } from "drizzle-zod";
import { z } from "zod/v4";
import { usersTable } from "./users";
import { jobsTable } from "./jobs";

export const avatarModelsTable = pgTable("avatar_models", {
  id:        uuid("id").primaryKey().defaultRandom(),
  userId:    uuid("user_id").notNull().references(() => usersTable.id, { onDelete: "cascade" }),
  jobId:     uuid("job_id").notNull().references(() => jobsTable.id, { onDelete: "cascade" }),
  name:      text("name").notNull(),
  modelUrl:  text("model_url").notNull(),
  createdAt: timestamp("created_at", { withTimezone: true }).notNull().defaultNow(),
});

export const insertAvatarModelSchema = createInsertSchema(avatarModelsTable).omit({
  id: true,
  createdAt: true,
});

export type InsertAvatarModel = z.infer<typeof insertAvatarModelSchema>;
export type AvatarModel = typeof avatarModelsTable.$inferSelect;
