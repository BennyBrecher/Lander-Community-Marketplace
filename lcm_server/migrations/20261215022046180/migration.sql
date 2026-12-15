BEGIN;

--
-- ACTION ALTER TABLE
--
ALTER TABLE "listing" ADD COLUMN "sold_to_id" bigint;
ALTER TABLE "listing" ADD COLUMN "sale_outcome" text;
ALTER TABLE "listing" ADD COLUMN "sale_marked_at" timestamp without time zone;
CREATE INDEX "listing_sold_to_idx" ON "listing" USING btree ("sold_to_id");
--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "listing"
    ADD CONSTRAINT "listing_fk_3"
    FOREIGN KEY("sold_to_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- MIGRATION VERSION FOR lcm
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('lcm', '20261215022046180', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261215022046180', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20260824182259319', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260824182259319', "timestamp" = now();


COMMIT;
