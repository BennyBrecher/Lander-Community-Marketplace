BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "staff_invite" (
    "id" bigserial PRIMARY KEY,
    "college_id" bigint NOT NULL,
    "email" text NOT NULL,
    "name" text NOT NULL,
    "keycloak_user_id" uuid NOT NULL,
    "invited_by_id" bigint NOT NULL,
    "invited_by_name" text NOT NULL,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "expires_at" timestamp without time zone NOT NULL,
    "last_sent_at" timestamp without time zone,
    "send_count" bigint NOT NULL DEFAULT 0,
    "accepted_at" timestamp without time zone,
    "revoked_at" timestamp without time zone
);

-- Indexes
CREATE INDEX "staff_invite_email_idx" ON "staff_invite" USING btree ("email");
CREATE INDEX "staff_invite_keycloak_user_id_idx" ON "staff_invite" USING btree ("keycloak_user_id");
CREATE INDEX "staff_invite_college_id_idx" ON "staff_invite" USING btree ("college_id");

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "staff_invite"
    ADD CONSTRAINT "staff_invite_fk_0"
    FOREIGN KEY("college_id")
    REFERENCES "college"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;


--
-- MIGRATION VERSION FOR lcm
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('lcm', '20261220100721142', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261220100721142', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20260824182259319', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260824182259319', "timestamp" = now();


COMMIT;
