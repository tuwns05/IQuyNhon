CREATE TABLE "emergency_types" (
	"id" serial PRIMARY KEY NOT NULL,
	"code" varchar(50) NOT NULL,
	"name" varchar(255) NOT NULL,
	"category_id" integer NOT NULL,
	"response_minutes" integer NOT NULL,
	"safety_tip" text,
	"is_active" boolean DEFAULT true NOT NULL,
	CONSTRAINT "emergency_types_code_unique" UNIQUE("code"),
	CONSTRAINT "emergency_types_response_minutes_check" CHECK ("emergency_types"."response_minutes" > 0)
);
--> statement-breakpoint
CREATE TABLE "emergency_events" (
	"id" serial PRIMARY KEY NOT NULL,
	"name" varchar(255) NOT NULL,
	"event_type" varchar(30) NOT NULL,
	"affected_wards" jsonb NOT NULL,
	"starts_at" timestamp with time zone NOT NULL,
	"ends_at" timestamp with time zone,
	"created_by_user_id" integer NOT NULL,
	CONSTRAINT "emergency_events_event_type_check" CHECK ("emergency_events"."event_type" IN ('STORM', 'FLOOD', 'OTHER')),
	CONSTRAINT "emergency_events_time_range_check" CHECK ("emergency_events"."ends_at" IS NULL OR "emergency_events"."ends_at" >= "emergency_events"."starts_at")
);
--> statement-breakpoint
CREATE TABLE "report_upvotes" (
	"report_id" integer NOT NULL,
	"user_id" integer NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "report_upvotes_pk" PRIMARY KEY("report_id","user_id")
);
--> statement-breakpoint
CREATE TABLE "rescue_requests" (
	"id" serial PRIMARY KEY NOT NULL,
	"event_id" integer NOT NULL,
	"citizen_id" integer NOT NULL,
	"contact_phone" varchar(30) NOT NULL,
	"lat" double precision NOT NULL,
	"lng" double precision NOT NULL,
	"address" text,
	"people_count" integer DEFAULT 1 NOT NULL,
	"has_vulnerable" boolean DEFAULT false NOT NULL,
	"has_injured" boolean DEFAULT false NOT NULL,
	"water_level" varchar(20),
	"need_type" varchar(30) NOT NULL,
	"note" text,
	"image_url" varchar(1024),
	"status" varchar(30) DEFAULT 'NEW' NOT NULL,
	"assigned_agency_id" integer,
	"handled_by_user_id" integer,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
	"resolved_at" timestamp with time zone,
	CONSTRAINT "rescue_requests_lat_check" CHECK ("rescue_requests"."lat" >= -90 AND "rescue_requests"."lat" <= 90),
	CONSTRAINT "rescue_requests_lng_check" CHECK ("rescue_requests"."lng" >= -180 AND "rescue_requests"."lng" <= 180),
	CONSTRAINT "rescue_requests_people_count_check" CHECK ("rescue_requests"."people_count" > 0),
	CONSTRAINT "rescue_requests_water_level_check" CHECK ("rescue_requests"."water_level" IS NULL OR "rescue_requests"."water_level" IN ('KNEE', 'WAIST', 'CHEST', 'ROOF')),
	CONSTRAINT "rescue_requests_need_type_check" CHECK ("rescue_requests"."need_type" IN ('EVACUATE', 'MEDICAL', 'SUPPLIES', 'OTHER')),
	CONSTRAINT "rescue_requests_other_note_check" CHECK ("rescue_requests"."need_type" <> 'OTHER' OR ("rescue_requests"."note" IS NOT NULL AND length(trim("rescue_requests"."note")) > 0)),
	CONSTRAINT "rescue_requests_status_check" CHECK ("rescue_requests"."status" IN ('NEW', 'VERIFIED', 'ASSIGNED', 'SAFE', 'CANCELLED'))
);
--> statement-breakpoint
CREATE TABLE "rescue_logs" (
	"id" serial PRIMARY KEY NOT NULL,
	"rescue_request_id" integer NOT NULL,
	"updated_by_user_id" integer NOT NULL,
	"status" varchar(30) NOT NULL,
	"note" text,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "rescue_logs_status_check" CHECK ("rescue_logs"."status" IN ('NEW', 'VERIFIED', 'ASSIGNED', 'SAFE', 'CANCELLED'))
);
--> statement-breakpoint
CREATE TABLE "safety_checks" (
	"id" serial PRIMARY KEY NOT NULL,
	"event_id" integer NOT NULL,
	"user_id" integer NOT NULL,
	"status" varchar(20) NOT NULL,
	"lat" double precision,
	"lng" double precision,
	"ward_name" varchar(100),
	"rescue_request_id" integer,
	"responded_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "safety_checks_event_id_user_id_unique" UNIQUE("event_id","user_id"),
	CONSTRAINT "safety_checks_status_check" CHECK ("safety_checks"."status" IN ('SAFE', 'NEED_HELP')),
	CONSTRAINT "safety_checks_lat_check" CHECK ("safety_checks"."lat" IS NULL OR ("safety_checks"."lat" >= -90 AND "safety_checks"."lat" <= 90)),
	CONSTRAINT "safety_checks_lng_check" CHECK ("safety_checks"."lng" IS NULL OR ("safety_checks"."lng" >= -180 AND "safety_checks"."lng" <= 180))
);
--> statement-breakpoint
ALTER TABLE "emergency_types" ADD CONSTRAINT "emergency_types_category_id_categories_id_fk" FOREIGN KEY ("category_id") REFERENCES "public"."categories"("id") ON DELETE restrict ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "emergency_events" ADD CONSTRAINT "emergency_events_created_by_user_id_users_id_fk" FOREIGN KEY ("created_by_user_id") REFERENCES "public"."users"("id") ON DELETE restrict ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "report_upvotes" ADD CONSTRAINT "report_upvotes_report_id_reports_id_fk" FOREIGN KEY ("report_id") REFERENCES "public"."reports"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "report_upvotes" ADD CONSTRAINT "report_upvotes_user_id_users_id_fk" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "rescue_requests" ADD CONSTRAINT "rescue_requests_event_id_emergency_events_id_fk" FOREIGN KEY ("event_id") REFERENCES "public"."emergency_events"("id") ON DELETE restrict ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "rescue_requests" ADD CONSTRAINT "rescue_requests_citizen_id_users_id_fk" FOREIGN KEY ("citizen_id") REFERENCES "public"."users"("id") ON DELETE restrict ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "rescue_requests" ADD CONSTRAINT "rescue_requests_assigned_agency_id_agencies_id_fk" FOREIGN KEY ("assigned_agency_id") REFERENCES "public"."agencies"("id") ON DELETE set null ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "rescue_requests" ADD CONSTRAINT "rescue_requests_handled_by_user_id_users_id_fk" FOREIGN KEY ("handled_by_user_id") REFERENCES "public"."users"("id") ON DELETE set null ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "rescue_logs" ADD CONSTRAINT "rescue_logs_rescue_request_id_rescue_requests_id_fk" FOREIGN KEY ("rescue_request_id") REFERENCES "public"."rescue_requests"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "rescue_logs" ADD CONSTRAINT "rescue_logs_updated_by_user_id_users_id_fk" FOREIGN KEY ("updated_by_user_id") REFERENCES "public"."users"("id") ON DELETE restrict ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "safety_checks" ADD CONSTRAINT "safety_checks_event_id_emergency_events_id_fk" FOREIGN KEY ("event_id") REFERENCES "public"."emergency_events"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "safety_checks" ADD CONSTRAINT "safety_checks_user_id_users_id_fk" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "safety_checks" ADD CONSTRAINT "safety_checks_rescue_request_id_rescue_requests_id_fk" FOREIGN KEY ("rescue_request_id") REFERENCES "public"."rescue_requests"("id") ON DELETE set null ON UPDATE no action;--> statement-breakpoint
CREATE INDEX "emergency_events_ends_at_idx" ON "emergency_events" USING btree ("ends_at");--> statement-breakpoint
CREATE INDEX "report_upvotes_user_id_idx" ON "report_upvotes" USING btree ("user_id");--> statement-breakpoint
CREATE INDEX "rescue_requests_event_id_status_idx" ON "rescue_requests" USING btree ("event_id","status");--> statement-breakpoint
CREATE INDEX "rescue_requests_lat_lng_idx" ON "rescue_requests" USING btree ("lat","lng");--> statement-breakpoint
CREATE INDEX "rescue_requests_citizen_id_idx" ON "rescue_requests" USING btree ("citizen_id");--> statement-breakpoint
CREATE INDEX "rescue_logs_rescue_request_id_created_at_idx" ON "rescue_logs" USING btree ("rescue_request_id","created_at");--> statement-breakpoint
CREATE INDEX "safety_checks_event_id_status_idx" ON "safety_checks" USING btree ("event_id","status");--> statement-breakpoint
ALTER TABLE "reports" ADD CONSTRAINT "reports_emergency_type_id_emergency_types_id_fk" FOREIGN KEY ("emergency_type_id") REFERENCES "public"."emergency_types"("id") ON DELETE restrict ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "reports" ADD CONSTRAINT "reports_emergency_event_id_emergency_events_id_fk" FOREIGN KEY ("emergency_event_id") REFERENCES "public"."emergency_events"("id") ON DELETE set null ON UPDATE no action;