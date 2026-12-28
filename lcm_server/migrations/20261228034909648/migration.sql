BEGIN;

--
-- ACTION ALTER TABLE
--
ALTER TABLE "listing" ADD COLUMN "majors" json;
--
-- ACTION ALTER TABLE
--
ALTER TABLE "notification" ADD COLUMN "subject_title" text;

--
-- MIGRATION VERSION FOR lcm
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('lcm', '20261228034909648', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261228034909648', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20260824182259319', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260824182259319', "timestamp" = now();


COMMIT;
