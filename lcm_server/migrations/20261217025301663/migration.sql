BEGIN;

--
-- CREATE VECTOR EXTENSION IF AVAILABLE
--
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_available_extensions WHERE name = 'vector') THEN
    EXECUTE 'CREATE EXTENSION IF NOT EXISTS vector';
  ELSE
    RAISE EXCEPTION 'Required extension "vector" is not available on this instance. Please install pgvector. For instructions, see https://docs.serverpod.dev/upgrading/upgrade-to-pgvector.';
  END IF;
END
$$;

--
-- ACTION ALTER TABLE
--
ALTER TABLE "answer_check" ADD COLUMN "engine" text;
ALTER TABLE "answer_check" ADD COLUMN "bar" double precision;
ALTER TABLE "answer_check" ADD COLUMN "listing_scores" json;
ALTER TABLE "answer_check" ADD COLUMN "service_scores" json;
--
-- ACTION CREATE TABLE
--
CREATE TABLE "embedding" (
    "id" bigserial PRIMARY KEY,
    "college_id" bigint NOT NULL,
    "kind" text NOT NULL,
    "target_id" bigint NOT NULL,
    "model" text NOT NULL,
    "embedding" vector(768) NOT NULL,
    "fingerprint" text NOT NULL,
    "embedded_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "embedding_target_idx" ON "embedding" USING btree ("kind", "target_id");
CREATE INDEX "embedding_college_kind_idx" ON "embedding" USING btree ("college_id", "kind");

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "embedding"
    ADD CONSTRAINT "embedding_fk_0"
    FOREIGN KEY("college_id")
    REFERENCES "college"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;


--
-- MIGRATION VERSION FOR lcm
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('lcm', '20261217025301663', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261217025301663', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20260824182259319', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260824182259319', "timestamp" = now();


COMMIT;
