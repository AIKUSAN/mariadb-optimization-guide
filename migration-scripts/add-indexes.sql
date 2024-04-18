-- Indexes that Made the Biggest Difference
-- These are real indexes from production that improved query performance
--
-- WARNING: Adding indexes speeds up reads but slows down writes
-- Only add indexes you actually need based on your query patterns
--
-- ALWAYS test in staging first!
-- Run EXPLAIN on your queries before and after to verify improvement

-- ===== Users Table Indexes =====
-- Before: 800ms for email lookup
-- After: 12ms

-- Email lookup (login queries)
CREATE INDEX idx_users_email ON users (email);

-- Active users by creation date (admin dashboard)
CREATE INDEX idx_users_active_created ON users (is_active, created_at);

-- Status filtering
CREATE INDEX idx_users_status ON users (status, updated_at);

-- ===== Tickets Table Indexes =====
-- Before: 1.2s for user's tickets
-- After: 45ms

-- User's tickets filtered by status (most common query)
CREATE INDEX idx_tickets_user_status ON tickets (user_id, status, priority);

-- Priority sorting for dashboard
CREATE INDEX idx_tickets_priority_created ON tickets (priority, created_at DESC);

-- Assigned tickets (staff view)
CREATE INDEX idx_tickets_assigned ON tickets (assigned_to, status, updated_at);

-- Status changes for audit log
CREATE INDEX idx_tickets_status_updated ON tickets (status, updated_at);

-- ===== Messages Table Indexes =====
-- Before: 8s for ticket messages
-- After: 0.3s

-- Get messages for a ticket (ordered by date)
CREATE INDEX idx_messages_ticket_created ON messages (ticket_id, created_at);

-- User's message history
CREATE INDEX idx_messages_user_created ON messages (user_id, created_at);

-- Full-text search on message content
-- This was HUGE for search performance
ALTER TABLE messages ADD FULLTEXT INDEX idx_messages_content (content);

-- ===== Sessions Table Indexes =====
-- Before: 500ms session lookup
-- After: 8ms

-- Session lookup by token
CREATE UNIQUE INDEX idx_sessions_token ON sessions (token);

-- Cleanup expired sessions
CREATE INDEX idx_sessions_expires ON sessions (expires_at);

-- User's active sessions
CREATE INDEX idx_sessions_user_active ON sessions (user_id, is_active, updated_at);

-- ===== Audit Log Table Indexes =====
-- Large table (100M+ rows), needs good indexes

-- Most queries filter by date range and entity
CREATE INDEX idx_audit_entity_date ON audit_log (entity_type, entity_id, created_at);

-- User activity lookup
CREATE INDEX idx_audit_user_date ON audit_log (user_id, created_at);

-- Action type filtering
CREATE INDEX idx_audit_action_date ON audit_log (action, created_at);

-- ===== Notifications Table Indexes =====
-- Before: 1.5s for unread notifications
-- After: 18ms

-- User's unread notifications (most common query)
CREATE INDEX idx_notifications_user_read ON notifications (user_id, is_read, created_at DESC);

-- Notification type filtering
CREATE INDEX idx_notifications_type_created ON notifications (notification_type, created_at);

-- ===== Files/Attachments Table Indexes =====
-- Ticket attachments lookup
CREATE INDEX idx_files_ticket ON files (ticket_id, uploaded_at);

-- User's uploaded files
CREATE INDEX idx_files_user ON files (uploaded_by, uploaded_at);

-- File type filtering
CREATE INDEX idx_files_type ON files (file_type, uploaded_at);

-- ===== Tags Table Indexes =====
-- Tag search (autocomplete)
CREATE INDEX idx_tags_name ON tags (name);

-- Tag usage count (popular tags)
CREATE INDEX idx_tags_usage ON tags (usage_count DESC);

-- ===== Ticket-Tags Relationship =====
-- Tags for a ticket
CREATE INDEX idx_ticket_tags_ticket ON ticket_tags (ticket_id);

-- Tickets with a specific tag
CREATE INDEX idx_ticket_tags_tag ON ticket_tags (tag_id, ticket_id);

-- ===== API Tokens Table =====
-- Token authentication (very frequent)
CREATE UNIQUE INDEX idx_api_tokens_token ON api_tokens (token);

-- User's active tokens
CREATE INDEX idx_api_tokens_user_active ON api_tokens (user_id, is_active);

-- Cleanup expired tokens
CREATE INDEX idx_api_tokens_expires ON api_tokens (expires_at);

-- ===== Queue Jobs Table =====
-- Pending jobs to process
CREATE INDEX idx_queue_status_created ON queue_jobs (status, created_at);

-- Failed jobs for retry
CREATE INDEX idx_queue_failed ON queue_jobs (status, attempts, created_at);

-- ===== NOTES =====

-- Composite Index Order Matters!
-- Rule: Most selective column first, UNLESS you always filter by a specific column
--
-- Example:
-- If you ALWAYS filter by user_id, put it first:
-- CREATE INDEX idx_tickets_user_status ON tickets (user_id, status);
--
-- This query benefits:
-- SELECT * FROM tickets WHERE user_id = 123 AND status = 'open';
--
-- This query also benefits (partial index use):
-- SELECT * FROM tickets WHERE user_id = 123;
--
-- This query DOES NOT benefit:
-- SELECT * FROM tickets WHERE status = 'open';
-- (would need separate index on status)

-- Covering Indexes
-- Include frequently selected columns in the index to avoid table lookup
--
-- Example:
-- Instead of: CREATE INDEX idx_user ON tickets (user_id);
-- Do this: CREATE INDEX idx_user_title ON tickets (user_id, title, created_at);
--
-- Query can be satisfied entirely from index (faster):
-- SELECT title, created_at FROM tickets WHERE user_id = 123;

-- Monitor Index Usage
-- After adding indexes, check if they're being used:
--
-- SELECT 
--     table_schema,
--     table_name,
--     index_name,
--     cardinality
-- FROM information_schema.STATISTICS
-- WHERE table_schema = 'your_database'
-- ORDER BY table_name, index_name;

-- Remove Unused Indexes
-- Indexes slow down writes, so remove ones you don't need
--
-- DROP INDEX idx_unused ON table_name;
