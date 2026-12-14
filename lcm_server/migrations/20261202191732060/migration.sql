BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "admin_audit" (
    "id" bigserial PRIMARY KEY,
    "actor_id" bigint NOT NULL,
    "actor_name" text NOT NULL,
    "action" text NOT NULL,
    "target_kind" text,
    "target_id" bigint,
    "college_id" bigint,
    "detail" text,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX "admin_audit_created_idx" ON "admin_audit" USING btree ("created_at");

--
-- ACTION ALTER TABLE
--
ALTER TABLE "college" ADD COLUMN "is_demo" boolean NOT NULL DEFAULT false;
--
-- ACTION ALTER TABLE
--
ALTER TABLE "student" ADD COLUMN "viewing_college_id" bigint;
CREATE INDEX "student_viewing_college_id_idx" ON "student" USING btree ("viewing_college_id");
--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "student"
    ADD CONSTRAINT "student_fk_2"
    FOREIGN KEY("viewing_college_id")
    REFERENCES "college"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- MIGRATION VERSION FOR lcm
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('lcm', '20261202191732060', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261202191732060', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20260824182259319', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260824182259319', "timestamp" = now();


COMMIT;
