BEGIN;

--
-- ACTION ALTER TABLE
--
ALTER TABLE "looking_for_post" DROP COLUMN "settled_rating";

--
-- MIGRATION VERSION FOR lcm
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('lcm', '20261215074324657', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261215074324657', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20260824182259319', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260824182259319', "timestamp" = now();


COMMIT;
