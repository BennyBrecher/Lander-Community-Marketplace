BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "major" (
    "id" bigserial PRIMARY KEY,
    "name" text NOT NULL,
    "former_names" json NOT NULL,
    "sort_order" bigint NOT NULL,
    "retired_at" timestamp without time zone,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "major_name_idx" ON "major" USING btree ("name");

--
-- ACTION ALTER TABLE
--
ALTER TABLE "notification" ADD COLUMN "staff_reason" text;

--
-- MIGRATION VERSION FOR lcm
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('lcm', '20261228092049024', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261228092049024', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20260824182259319', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260824182259319', "timestamp" = now();


COMMIT;
