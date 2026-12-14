BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "service_view" (
    "id" bigserial PRIMARY KEY,
    "student_id" bigint NOT NULL,
    "service_id" bigint NOT NULL,
    "viewed_on" timestamp without time zone NOT NULL,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "service_view_day_idx" ON "service_view" USING btree ("student_id", "service_id", "viewed_on");
CREATE INDEX "service_view_service_id_idx" ON "service_view" USING btree ("service_id");

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "service_view"
    ADD CONSTRAINT "service_view_fk_0"
    FOREIGN KEY("student_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "service_view"
    ADD CONSTRAINT "service_view_fk_1"
    FOREIGN KEY("service_id")
    REFERENCES "service"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;


--
-- MIGRATION VERSION FOR lcm
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('lcm', '20261213185418566', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261213185418566', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20260824182259319', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260824182259319', "timestamp" = now();


COMMIT;
