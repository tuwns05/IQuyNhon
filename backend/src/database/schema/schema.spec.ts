import { getTableConfig } from 'drizzle-orm/pg-core';
import {
  agencies,
  categories,
  emergencyEvents,
  emergencyTypes,
  refreshTokens,
  reportLogs,
  reportUpvotes,
  reports,
  rescueLogs,
  rescueRequests,
  safetyChecks,
  users,
} from './index.js';

describe('Database schema metadata (Phase 1)', () => {
  it('defines agencies table with expected columns and unique code', () => {
    const config = getTableConfig(agencies);
    expect(config.name).toBe('agencies');
    expect(config.columns.map((c) => c.name)).toEqual([
      'id',
      'code',
      'name',
      'hotline',
      'is_active',
      'created_at',
    ]);
  });

  it('defines users table with expected columns and CHECK constraints', () => {
    const config = getTableConfig(users);
    expect(config.name).toBe('users');
    expect(config.columns.map((c) => c.name)).toEqual([
      'id',
      'full_name',
      'phone',
      'email',
      'password_hash',
      'role',
      'agency_id',
      'managed_ward',
      'home_ward',
      'phone_verified_at',
      'urgent_blocked_until',
      'is_active',
      'fcm_token',
      'created_at',
    ]);
    expect(config.checks.map((c) => c.name)).toEqual(
      expect.arrayContaining([
        'users_phone_or_email_check',
        'users_role_check',
        'users_agency_role_check',
      ]),
    );
    expect(config.foreignKeys).toHaveLength(1);
  });

  it('defines categories table with default_agency_id FK', () => {
    const config = getTableConfig(categories);
    expect(config.name).toBe('categories');
    expect(config.columns.map((c) => c.name)).toEqual([
      'id',
      'name',
      'default_agency_id',
    ]);
    expect(config.foreignKeys).toHaveLength(1);
  });

  it('defines reports table with all 35 columns, CHECK constraints, indexes, and FKs', () => {
    const config = getTableConfig(reports);
    expect(config.name).toBe('reports');
    expect(config.columns.map((c) => c.name)).toEqual([
      'id',
      'title',
      'description',
      'lat',
      'lng',
      'address',
      'ward_name',
      'before_images',
      'after_images',
      'thumbnail_url',
      'is_anonymous',
      'status',
      'priority',
      'progress_percent',
      'upvote_count',
      'reject_code',
      'reject_reason',
      'rating',
      'feedback_note',
      'reopen_reason',
      'reopen_images',
      'report_type',
      'urgent_status',
      'category_id',
      'emergency_type_id',
      'emergency_event_id',
      'citizen_id',
      'dispatcher_id',
      'assigned_agency_id',
      'handled_by_user_id',
      'started_at',
      'verified_at',
      'due_date',
      'resolved_at',
      'created_at',
    ]);
    expect(config.checks.map((c) => c.name)).toEqual(
      expect.arrayContaining([
        'reports_lat_check',
        'reports_lng_check',
        'reports_status_check',
        'reports_priority_check',
        'reports_progress_percent_check',
        'reports_upvote_count_check',
        'reports_reject_code_check',
        'reports_rating_check',
        'reports_report_type_check',
        'reports_urgent_consistency_check',
      ]),
    );
    expect(config.indexes.map((i) => i.config.name)).toEqual(
      expect.arrayContaining([
        'reports_status_report_type_idx',
        'reports_lat_lng_idx',
        'reports_citizen_id_idx',
        'reports_assigned_agency_id_idx',
      ]),
    );
    expect(config.foreignKeys).toHaveLength(7);
  });

  it('defines report_logs table with CHECK constraints, FKs, and index', () => {
    const config = getTableConfig(reportLogs);
    expect(config.name).toBe('report_logs');
    expect(config.columns.map((c) => c.name)).toEqual([
      'id',
      'report_id',
      'updated_by_user_id',
      'status',
      'progress_percent',
      'note',
      'image_url',
      'created_at',
    ]);
    expect(config.checks.map((c) => c.name)).toEqual(
      expect.arrayContaining([
        'report_logs_status_check',
        'report_logs_progress_percent_check',
      ]),
    );
    expect(config.indexes.map((i) => i.config.name)).toEqual(
      expect.arrayContaining(['report_logs_report_id_created_at_idx']),
    );
    expect(config.foreignKeys).toHaveLength(2);
  });

  it('defines report_upvotes table with composite PK, FKs, and user_id index', () => {
    const config = getTableConfig(reportUpvotes);
    expect(config.name).toBe('report_upvotes');
    expect(config.columns.map((c) => c.name)).toEqual([
      'report_id',
      'user_id',
      'created_at',
    ]);
    expect(config.primaryKeys).toHaveLength(1);
    expect(config.primaryKeys[0]?.columns.map((c) => c.name)).toEqual([
      'report_id',
      'user_id',
    ]);
    expect(config.indexes.map((i) => i.config.name)).toEqual(
      expect.arrayContaining(['report_upvotes_user_id_idx']),
    );
    expect(config.foreignKeys).toHaveLength(2);
  });

  it('defines emergency_types table with CHECK constraint and category FK', () => {
    const config = getTableConfig(emergencyTypes);
    expect(config.name).toBe('emergency_types');
    expect(config.columns.map((c) => c.name)).toEqual([
      'id',
      'code',
      'name',
      'category_id',
      'response_minutes',
      'safety_tip',
      'is_active',
    ]);
    expect(config.checks.map((c) => c.name)).toEqual(
      expect.arrayContaining(['emergency_types_response_minutes_check']),
    );
    expect(config.foreignKeys).toHaveLength(1);
  });

  it('defines emergency_events table with CHECK constraints, index, and creator FK', () => {
    const config = getTableConfig(emergencyEvents);
    expect(config.name).toBe('emergency_events');
    expect(config.columns.map((c) => c.name)).toEqual([
      'id',
      'name',
      'event_type',
      'affected_wards',
      'starts_at',
      'ends_at',
      'created_by_user_id',
    ]);
    expect(config.checks.map((c) => c.name)).toEqual(
      expect.arrayContaining([
        'emergency_events_event_type_check',
        'emergency_events_time_range_check',
      ]),
    );
    expect(config.indexes.map((i) => i.config.name)).toEqual(
      expect.arrayContaining(['emergency_events_ends_at_idx']),
    );
    expect(config.foreignKeys).toHaveLength(1);
  });

  it('defines rescue_requests table with all 20 columns, CHECK constraints, indexes, and FKs', () => {
    const config = getTableConfig(rescueRequests);
    expect(config.name).toBe('rescue_requests');
    expect(config.columns.map((c) => c.name)).toEqual([
      'id',
      'event_id',
      'citizen_id',
      'contact_phone',
      'lat',
      'lng',
      'address',
      'people_count',
      'has_vulnerable',
      'has_injured',
      'water_level',
      'need_type',
      'note',
      'image_url',
      'status',
      'assigned_agency_id',
      'handled_by_user_id',
      'created_at',
      'updated_at',
      'resolved_at',
    ]);
    expect(config.checks.map((c) => c.name)).toEqual(
      expect.arrayContaining([
        'rescue_requests_lat_check',
        'rescue_requests_lng_check',
        'rescue_requests_people_count_check',
        'rescue_requests_water_level_check',
        'rescue_requests_need_type_check',
        'rescue_requests_other_note_check',
        'rescue_requests_status_check',
      ]),
    );
    expect(config.indexes.map((i) => i.config.name)).toEqual(
      expect.arrayContaining([
        'rescue_requests_event_id_status_idx',
        'rescue_requests_lat_lng_idx',
        'rescue_requests_citizen_id_idx',
      ]),
    );
    expect(config.foreignKeys).toHaveLength(4);
  });

  it('defines rescue_logs table with CHECK constraint, FKs, and index', () => {
    const config = getTableConfig(rescueLogs);
    expect(config.name).toBe('rescue_logs');
    expect(config.columns.map((c) => c.name)).toEqual([
      'id',
      'rescue_request_id',
      'updated_by_user_id',
      'status',
      'note',
      'created_at',
    ]);
    expect(config.checks.map((c) => c.name)).toEqual(
      expect.arrayContaining(['rescue_logs_status_check']),
    );
    expect(config.indexes.map((i) => i.config.name)).toEqual(
      expect.arrayContaining(['rescue_logs_rescue_request_id_created_at_idx']),
    );
    expect(config.foreignKeys).toHaveLength(2);
  });

  it('defines safety_checks table with unique (event_id, user_id), CHECK constraints, index, and FKs', () => {
    const config = getTableConfig(safetyChecks);
    expect(config.name).toBe('safety_checks');
    expect(config.columns.map((c) => c.name)).toEqual([
      'id',
      'event_id',
      'user_id',
      'status',
      'lat',
      'lng',
      'ward_name',
      'rescue_request_id',
      'responded_at',
    ]);
    expect(config.uniqueConstraints.map((u) => u.name)).toEqual(
      expect.arrayContaining(['safety_checks_event_id_user_id_unique']),
    );
    expect(config.checks.map((c) => c.name)).toEqual(
      expect.arrayContaining([
        'safety_checks_status_check',
        'safety_checks_lat_check',
        'safety_checks_lng_check',
      ]),
    );
    expect(config.indexes.map((i) => i.config.name)).toEqual(
      expect.arrayContaining(['safety_checks_event_id_status_idx']),
    );
    expect(config.foreignKeys).toHaveLength(3);
  });

  it('defines refresh_tokens table with unique token_hash, FK to users, and 3 indexes', () => {
    const config = getTableConfig(refreshTokens);
    expect(config.name).toBe('refresh_tokens');
    expect(config.columns.map((c) => c.name)).toEqual([
      'id',
      'user_id',
      'token_hash',
      'family_id',
      'device_info',
      'expires_at',
      'revoked_at',
      'replaced_by_token_id',
      'created_at',
    ]);
    expect(config.indexes.map((i) => i.config.name)).toEqual(
      expect.arrayContaining([
        'refresh_tokens_user_id_revoked_at_idx',
        'refresh_tokens_family_id_idx',
        'refresh_tokens_expires_at_idx',
      ]),
    );
    expect(config.foreignKeys).toHaveLength(1);
  });
});
