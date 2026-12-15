-- CekDulu — skema + data awal (seeder)
-- MySQL 8.x, utf8mb4. Dihasilkan dari migrasi Laravel (backend/database/migrations) dan seeder (php artisan migrate:fresh --seed).
-- Impor: mysql -u root < docs/database/cekdulu.sql
-- Catatan: kolom identifiers.value_encrypted dan blind_index terikat pada APP_KEY dan
-- IDENTIFIER_HMAC_KEY milik pembuat. Di mesin lain, jalankan 'php artisan migrate:fresh --seed'
-- agar data demo nomor terlapor dibuat ulang dengan kunci setempat.
CREATE DATABASE IF NOT EXISTS `cekdulu` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE `cekdulu`;


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;
DROP TABLE IF EXISTS `audit_logs`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `audit_logs` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `actor_id` bigint unsigned DEFAULT NULL,
  `actor_role` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `action` varchar(60) COLLATE utf8mb4_unicode_ci NOT NULL,
  `subject_type` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `subject_id` bigint unsigned DEFAULT NULL,
  `changes` json DEFAULT NULL,
  `ip_address` varchar(45) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `user_agent` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `audit_logs_actor_id_foreign` (`actor_id`),
  KEY `audit_logs_subject_type_subject_id_index` (`subject_type`,`subject_id`),
  KEY `audit_logs_action_index` (`action`),
  KEY `audit_logs_created_at_index` (`created_at`),
  CONSTRAINT `audit_logs_actor_id_foreign` FOREIGN KEY (`actor_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `audit_logs` WRITE;
/*!40000 ALTER TABLE `audit_logs` DISABLE KEYS */;
INSERT INTO `audit_logs` VALUES (1,NULL,NULL,'lenders.imported','App\\Models\\LenderImport',1,'{\"after\": {\"rows\": 94, \"source_date\": \"2026-08-14\"}}','127.0.0.1','Symfony','2026-12-14 19:37:02');
/*!40000 ALTER TABLE `audit_logs` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `cache`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `cache` (
  `key` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `value` mediumtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `expiration` bigint NOT NULL,
  PRIMARY KEY (`key`),
  KEY `cache_expiration_index` (`expiration`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `cache` WRITE;
/*!40000 ALTER TABLE `cache` DISABLE KEYS */;
/*!40000 ALTER TABLE `cache` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `cache_locks`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `cache_locks` (
  `key` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `owner` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `expiration` bigint NOT NULL,
  PRIMARY KEY (`key`),
  KEY `cache_locks_expiration_index` (`expiration`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `cache_locks` WRITE;
/*!40000 ALTER TABLE `cache_locks` DISABLE KEYS */;
/*!40000 ALTER TABLE `cache_locks` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `device_tokens`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `device_tokens` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint unsigned NOT NULL,
  `device_id` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL,
  `fcm_token` varchar(512) COLLATE utf8mb4_unicode_ci NOT NULL,
  `last_seen_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `device_tokens_user_id_device_id_unique` (`user_id`,`device_id`),
  CONSTRAINT `device_tokens_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `device_tokens` WRITE;
/*!40000 ALTER TABLE `device_tokens` DISABLE KEYS */;
/*!40000 ALTER TABLE `device_tokens` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `disputes`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `disputes` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `uuid` char(36) COLLATE utf8mb4_unicode_ci NOT NULL,
  `user_id` bigint unsigned NOT NULL,
  `identifier_id` bigint unsigned NOT NULL,
  `reason` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `contact_note` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'pending',
  `reviewed_by` bigint unsigned DEFAULT NULL,
  `reviewed_at` timestamp NULL DEFAULT NULL,
  `review_note` varchar(500) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `evidence_purge_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `disputes_uuid_unique` (`uuid`),
  KEY `disputes_user_id_foreign` (`user_id`),
  KEY `disputes_identifier_id_foreign` (`identifier_id`),
  KEY `disputes_reviewed_by_foreign` (`reviewed_by`),
  KEY `disputes_status_index` (`status`),
  KEY `disputes_evidence_purge_at_index` (`evidence_purge_at`),
  CONSTRAINT `disputes_identifier_id_foreign` FOREIGN KEY (`identifier_id`) REFERENCES `identifiers` (`id`) ON DELETE CASCADE,
  CONSTRAINT `disputes_reviewed_by_foreign` FOREIGN KEY (`reviewed_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `disputes_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `disputes` WRITE;
/*!40000 ALTER TABLE `disputes` DISABLE KEYS */;
INSERT INTO `disputes` VALUES (1,'01a2778f-79ca-7c87-afea-b2402d42d12e',12,4,'Nomor ini milik saya dan tidak pernah dipakai untuk menipu (contoh demo).',NULL,'pending',NULL,NULL,NULL,NULL,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(2,'01a2778f-79d8-7a35-a825-49bff97b09c1',12,5,'Nomor ini milik saya dan tidak pernah dipakai untuk menipu (contoh demo).',NULL,'accepted',NULL,'2026-12-13 19:37:01',NULL,NULL,'2026-12-14 19:37:01','2026-12-14 19:37:01');
/*!40000 ALTER TABLE `disputes` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `evidences`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `evidences` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `evidenceable_type` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `evidenceable_id` bigint unsigned NOT NULL,
  `disk` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'local',
  `path` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `mime` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `size_bytes` int unsigned NOT NULL,
  `sha256` char(64) COLLATE utf8mb4_unicode_ci NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `evidences_evidenceable_type_evidenceable_id_index` (`evidenceable_type`,`evidenceable_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `evidences` WRITE;
/*!40000 ALTER TABLE `evidences` DISABLE KEYS */;
/*!40000 ALTER TABLE `evidences` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `failed_jobs`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `failed_jobs` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `uuid` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `connection` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `queue` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `payload` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `exception` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `failed_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `failed_jobs_uuid_unique` (`uuid`),
  KEY `failed_jobs_connection_queue_failed_at_index` (`connection`,`queue`,`failed_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `failed_jobs` WRITE;
/*!40000 ALTER TABLE `failed_jobs` DISABLE KEYS */;
/*!40000 ALTER TABLE `failed_jobs` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `financial_institutions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `financial_institutions` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `code` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL,
  `name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `short_name` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `type` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL,
  `account_length_min` tinyint unsigned DEFAULT NULL,
  `account_length_max` tinyint unsigned DEFAULT NULL,
  `ocr_keywords` json DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `financial_institutions_code_unique` (`code`),
  KEY `financial_institutions_type_index` (`type`)
) ENGINE=InnoDB AUTO_INCREMENT=18 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `financial_institutions` WRITE;
/*!40000 ALTER TABLE `financial_institutions` DISABLE KEYS */;
INSERT INTO `financial_institutions` VALUES (1,'014','PT Bank Central Asia Tbk','BCA','bank',10,10,'[\"bca\", \"bank central asia\"]',1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(2,'002','PT Bank Rakyat Indonesia (Persero) Tbk','BRI','bank',15,15,'[\"bri\", \"bank rakyat indonesia\", \"brimo\"]',1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(3,'008','PT Bank Mandiri (Persero) Tbk','Mandiri','bank',13,13,'[\"mandiri\", \"bank mandiri\", \"livin\"]',1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(4,'009','PT Bank Negara Indonesia (Persero) Tbk','BNI','bank',10,10,'[\"bni\", \"bank negara indonesia\"]',1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(5,'451','PT Bank Syariah Indonesia Tbk','BSI','bank',10,16,'[\"bsi\", \"bank syariah indonesia\"]',1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(6,'022','PT Bank CIMB Niaga Tbk','CIMB Niaga','bank',13,13,'[\"cimb\", \"cimb niaga\"]',1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(7,'013','PT Bank Permata Tbk','Permata','bank',10,10,'[\"permata\", \"bank permata\"]',1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(8,'011','PT Bank Danamon Indonesia Tbk','Danamon','bank',10,10,'[\"danamon\"]',1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(9,'200','PT Bank Tabungan Negara (Persero) Tbk','BTN','bank',10,16,'[\"btn\", \"bank tabungan negara\"]',1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(10,'542','PT Bank Jago Tbk','Bank Jago','bank',12,12,'[\"jago\", \"bank jago\"]',1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(11,'535','PT Bank Seabank Indonesia','SeaBank','bank',12,16,'[\"seabank\"]',1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(12,'028','PT Bank OCBC NISP Tbk','OCBC','bank',12,12,'[\"ocbc\", \"ocbc nisp\"]',1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(13,'EW_DANA','DANA','DANA','ewallet',NULL,NULL,'[\"dana\"]',1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(14,'EW_OVO','OVO','OVO','ewallet',NULL,NULL,'[\"ovo\"]',1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(15,'EW_GOPAY','GoPay','GoPay','ewallet',NULL,NULL,'[\"gopay\", \"go-pay\"]',1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(16,'EW_SHOPEE','ShopeePay','ShopeePay','ewallet',NULL,NULL,'[\"shopeepay\", \"shopee pay\"]',1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(17,'EW_LINKAJA','LinkAja','LinkAja','ewallet',NULL,NULL,'[\"linkaja\", \"link aja\"]',1,'2026-12-14 19:36:57','2026-12-14 19:36:57');
/*!40000 ALTER TABLE `financial_institutions` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `guardian_alert_recipients`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `guardian_alert_recipients` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `guardian_alert_id` bigint unsigned NOT NULL,
  `guardian_user_id` bigint unsigned NOT NULL,
  `push_status` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'pending',
  `push_attempts` tinyint unsigned NOT NULL DEFAULT '0',
  `sent_at` timestamp NULL DEFAULT NULL,
  `read_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `gar_alert_guardian_unique` (`guardian_alert_id`,`guardian_user_id`),
  KEY `gar_guardian_read_index` (`guardian_user_id`,`read_at`),
  CONSTRAINT `guardian_alert_recipients_guardian_alert_id_foreign` FOREIGN KEY (`guardian_alert_id`) REFERENCES `guardian_alerts` (`id`) ON DELETE CASCADE,
  CONSTRAINT `guardian_alert_recipients_guardian_user_id_foreign` FOREIGN KEY (`guardian_user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `guardian_alert_recipients` WRITE;
/*!40000 ALTER TABLE `guardian_alert_recipients` DISABLE KEYS */;
/*!40000 ALTER TABLE `guardian_alert_recipients` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `guardian_alerts`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `guardian_alerts` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `protected_user_id` bigint unsigned NOT NULL,
  `client_event_id` char(36) COLLATE utf8mb4_unicode_ci NOT NULL,
  `scan_type` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `level` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL,
  `modus_codes` json NOT NULL,
  `occurred_at` timestamp NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `guardian_alerts_client_event_id_unique` (`client_event_id`),
  KEY `guardian_alerts_protected_user_id_foreign` (`protected_user_id`),
  KEY `guardian_alerts_created_at_index` (`created_at`),
  CONSTRAINT `guardian_alerts_protected_user_id_foreign` FOREIGN KEY (`protected_user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `guardian_alerts` WRITE;
/*!40000 ALTER TABLE `guardian_alerts` DISABLE KEYS */;
/*!40000 ALTER TABLE `guardian_alerts` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `guardian_invites`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `guardian_invites` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `inviter_id` bigint unsigned NOT NULL,
  `code_hash` char(64) COLLATE utf8mb4_unicode_ci NOT NULL,
  `qr_token` char(36) COLLATE utf8mb4_unicode_ci NOT NULL,
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'active',
  `redeemed_by` bigint unsigned DEFAULT NULL,
  `redeemed_at` timestamp NULL DEFAULT NULL,
  `expires_at` timestamp NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `guardian_invites_qr_token_unique` (`qr_token`),
  KEY `guardian_invites_inviter_id_foreign` (`inviter_id`),
  KEY `guardian_invites_redeemed_by_foreign` (`redeemed_by`),
  KEY `guardian_invites_code_hash_index` (`code_hash`),
  KEY `guardian_invites_expires_at_index` (`expires_at`),
  CONSTRAINT `guardian_invites_inviter_id_foreign` FOREIGN KEY (`inviter_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `guardian_invites_redeemed_by_foreign` FOREIGN KEY (`redeemed_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `guardian_invites` WRITE;
/*!40000 ALTER TABLE `guardian_invites` DISABLE KEYS */;
/*!40000 ALTER TABLE `guardian_invites` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `guardian_links`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `guardian_links` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `protected_user_id` bigint unsigned NOT NULL,
  `guardian_user_id` bigint unsigned NOT NULL,
  `guardian_invite_id` bigint unsigned DEFAULT NULL,
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `approved_at` timestamp NULL DEFAULT NULL,
  `revoked_at` timestamp NULL DEFAULT NULL,
  `revoked_by` bigint unsigned DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `guardian_links_pair_unique` (`protected_user_id`,`guardian_user_id`),
  KEY `guardian_links_guardian_user_id_foreign` (`guardian_user_id`),
  KEY `guardian_links_guardian_invite_id_foreign` (`guardian_invite_id`),
  KEY `guardian_links_revoked_by_foreign` (`revoked_by`),
  KEY `guardian_links_status_index` (`status`),
  CONSTRAINT `guardian_links_guardian_invite_id_foreign` FOREIGN KEY (`guardian_invite_id`) REFERENCES `guardian_invites` (`id`) ON DELETE SET NULL,
  CONSTRAINT `guardian_links_guardian_user_id_foreign` FOREIGN KEY (`guardian_user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `guardian_links_protected_user_id_foreign` FOREIGN KEY (`protected_user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `guardian_links_revoked_by_foreign` FOREIGN KEY (`revoked_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `guardian_not_self` CHECK ((`protected_user_id` <> `guardian_user_id`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `guardian_links` WRITE;
/*!40000 ALTER TABLE `guardian_links` DISABLE KEYS */;
/*!40000 ALTER TABLE `guardian_links` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `identifiers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `identifiers` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `type` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `financial_institution_id` bigint unsigned DEFAULT NULL,
  `blind_index` char(64) COLLATE utf8mb4_unicode_ci NOT NULL,
  `value_encrypted` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `value_masked` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'none',
  `status_source` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'auto',
  `status_locked` tinyint(1) NOT NULL DEFAULT '0',
  `reporter_count` int unsigned NOT NULL DEFAULT '0',
  `report_count_total` int unsigned NOT NULL DEFAULT '0',
  `top_modus_id` bigint unsigned DEFAULT NULL,
  `last_reported_at` timestamp NULL DEFAULT NULL,
  `verified_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `identifiers_blind_index_unique` (`blind_index`),
  KEY `identifiers_financial_institution_id_foreign` (`financial_institution_id`),
  KEY `identifiers_top_modus_id_foreign` (`top_modus_id`),
  KEY `identifiers_type_index` (`type`),
  KEY `identifiers_status_index` (`status`),
  CONSTRAINT `identifiers_financial_institution_id_foreign` FOREIGN KEY (`financial_institution_id`) REFERENCES `financial_institutions` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `identifiers_top_modus_id_foreign` FOREIGN KEY (`top_modus_id`) REFERENCES `modus` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `identifiers` WRITE;
/*!40000 ALTER TABLE `identifiers` DISABLE KEYS */;
INSERT INTO `identifiers` VALUES (1,'bank_account',1,'463f58468eb45aec4ae249ad8e5a50ed41557a87e7eb8378ece15d9c0078d342','eyJpdiI6IjRsYjcvWEY2Y0lCUDAzVDUwR0UzOEE9PSIsInZhbHVlIjoiZVJsOE9XaytZZHN6REovYTNZMmZXdz09IiwibWFjIjoiYWRhNjFkNGJkOTBjZjU1MDRjZjRkZTJiMWU5Y2UzMGY3MTAxNDZmOTc2OTdmZmJmMWE1ZTU1MzRkYjE5Mjc2OCIsInRhZyI6IiJ9','999****234','verified','auto',0,7,7,11,'2026-12-10 19:37:01','2026-12-14 19:37:01','2026-12-14 19:37:00','2026-12-14 19:37:01'),(2,'bank_account',2,'1d0f2aaf00e09a84a6700d768f82b86746bd1c4cec149b55e7d9e02dc6bfeb50','eyJpdiI6InErK3cwMGxPRzlzUFJ3VnVOa1d0elE9PSIsInZhbHVlIjoidlo3WXRnLytXSXJNNGlreXk4SzdKYXdORlBUMlZ2MDNBUFUrdHlwbTdNYz0iLCJtYWMiOiI5ODI0YzAxNDFhNjFhYzVmOGVkOGI5OGE3ZGZlZjA1MzQ1ZjcyZDY3ZDI2NmVkNDc4NWFjMTliYjQ3N2Q0NDk5IiwidGFnIjoiIn0=','999****456','reported','auto',0,2,2,11,'2026-12-05 19:37:01',NULL,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(3,'phone',NULL,'f8914cd4040704eda52006e0ba563344466e4bcb11403900e998106f2cb2adee','eyJpdiI6IjNoTUhqczVZeFdacEdYSXlRWWpQNnc9PSIsInZhbHVlIjoiRXB1WXp1MEFFeDhOWnUrUEJjRTVTZz09IiwibWFjIjoiM2UwZmFmNDJkMjExNWMwZDMwNGEzNDY1OGJkODQyN2Q2MjQ3NTllZTlhM2JhMzE0YjY0MjdlODUwMmFjMGU2OSIsInRhZyI6IiJ9','0899****1111','reported','auto',0,1,1,8,'2026-12-04 19:37:01',NULL,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(4,'phone',NULL,'64161cb4e897719c828bf2ecd3130d3d59c7ad5a06a62f2b5f4bc1c544c1d6ed','eyJpdiI6Ii9SYTNwRFZadmMvVlgvWVN3SW90WGc9PSIsInZhbHVlIjoiOWFaU1Qrc2Z5L0J5elNWQy93cHVoZz09IiwibWFjIjoiY2Q0MzdjZTlmMzY0NzJkZDFlMGQ1ZjUwMDFiMmZmMjZkYjQ3ZThmNjlkMmY0N2M5OGU3YmJjNDUzNDY3NGU3ZiIsInRhZyI6IiJ9','0899****2222','under_review','auto',0,3,3,10,'2026-12-06 19:37:01',NULL,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(5,'ewallet',13,'0d7c4ae299efaf339a57fff7c492671407663e35ed9a185700265fd4198c7313','eyJpdiI6Im5TNUJWNnlQM2JyQTlDbHdCOCtiSGc9PSIsInZhbHVlIjoiWGIvZ3dLT3N4d0REa2pMczJsVnpmbmR4cHFLWmliVG56OFoySzAwSWNzQT0iLCJtYWMiOiIxZjkzMTUyMjUxZmY2N2I2MWEzODUxODg4ZmQ5NjIzNDk1Nzk0NjU5ZTJkNTI1ODVkOGU2NGJjMTFjZjMzZjM5IiwidGFnIjoiIn0=','0899****3333','cleared','auto',0,0,1,NULL,'2026-12-04 19:37:01',NULL,'2026-12-14 19:37:01','2026-12-14 19:37:01');
/*!40000 ALTER TABLE `identifiers` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `job_batches`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `job_batches` (
  `id` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `total_jobs` int NOT NULL,
  `pending_jobs` int NOT NULL,
  `failed_jobs` int NOT NULL,
  `failed_job_ids` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `options` mediumtext COLLATE utf8mb4_unicode_ci,
  `cancelled_at` int DEFAULT NULL,
  `created_at` int NOT NULL,
  `finished_at` int DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `job_batches` WRITE;
/*!40000 ALTER TABLE `job_batches` DISABLE KEYS */;
/*!40000 ALTER TABLE `job_batches` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `jobs`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `jobs` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `queue` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `payload` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `attempts` smallint unsigned NOT NULL,
  `reserved_at` int unsigned DEFAULT NULL,
  `available_at` int unsigned NOT NULL,
  `created_at` int unsigned NOT NULL,
  PRIMARY KEY (`id`),
  KEY `jobs_queue_index` (`queue`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `jobs` WRITE;
/*!40000 ALTER TABLE `jobs` DISABLE KEYS */;
/*!40000 ALTER TABLE `jobs` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `lender_imports`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `lender_imports` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `original_filename` varchar(191) COLLATE utf8mb4_unicode_ci NOT NULL,
  `source_date` date NOT NULL,
  `rows_imported` int unsigned NOT NULL,
  `imported_by` bigint unsigned DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `lender_imports_imported_by_foreign` (`imported_by`),
  CONSTRAINT `lender_imports_imported_by_foreign` FOREIGN KEY (`imported_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `lender_imports` WRITE;
/*!40000 ALTER TABLE `lender_imports` DISABLE KEYS */;
INSERT INTO `lender_imports` VALUES (1,'ojk_lpbbti_2026-08-14.csv','2026-08-14',94,NULL,'2026-12-14 19:37:01');
/*!40000 ALTER TABLE `lender_imports` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `licensed_lenders`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `licensed_lenders` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `lender_import_id` bigint unsigned DEFAULT NULL,
  `name` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `normalized_name` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `company_name` varchar(191) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `website` varchar(191) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `license_status` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `licensed_lenders_lender_import_id_foreign` (`lender_import_id`),
  KEY `licensed_lenders_normalized_name_index` (`normalized_name`),
  CONSTRAINT `licensed_lenders_lender_import_id_foreign` FOREIGN KEY (`lender_import_id`) REFERENCES `lender_imports` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=95 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `licensed_lenders` WRITE;
/*!40000 ALTER TABLE `licensed_lenders` DISABLE KEYS */;
INSERT INTO `licensed_lenders` VALUES (1,1,'Danamas','danamas','PT Pasar Dana Pinjaman','https://p2p.danamas.co.id/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(2,1,'Amartha','amartha','PT Amartha Mikro Fintek','https://amartha.com/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(3,1,'Dompet Kilat','dompetkilat','PT Indo Fin Tek','https://dompetkilat.co.id/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(4,1,'Boost','boost','PT Creative Mobile Adventure','https://www.myboost.co.id','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(5,1,'Tokomodal','tokomodal','PT Toko Modal Mitra Usaha','https://www.tokomodal.co.id/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(6,1,'Modalku','modalku','PT Mitrausaha Indonesia Grup','https://modalku.co.id/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(7,1,'KTA Kilat','ktakilat','PT Pendanaan Teknologi Nusa','https://www.pendanaan.com/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(8,1,'Kredit Pintar','kreditpintar','PT Kredit Pintar Indonesia','https://www.kreditpintar.com/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(9,1,'Finmas','finmas','PT Oriente Mas Sejahtera','www.finmas.co.id','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(10,1,'KlikA2C','klikac','PT Aman Cermat Cepat','https://klika2c.co.id','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(11,1,'Akseleran','akseleran','PT Akseleran Keuangan Inklusif Indonesia','https://www.akseleran.co.id/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(12,1,'Ammana','ammana','PT Ammana Fintek Syariah','https://ammana.id/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(13,1,'PinjamanGo','pinjamango','PT Dana Pinjaman Inklusif','https://pinjamango.co.id','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(14,1,'KoinP2P','koinpp','PT Lunaria Annua Teknologi','https://koinp2p.com/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(15,1,'Pohondana','pohondana','PT Pohon Dana Indonesia','https://pohondana.id/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(16,1,'Mekar','mekar','PT Mekar InvestamaTeknologi','https://mekar.id','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(17,1,'AdaKami','adakami','PT Pembiayaan Digital Indonesia','https://www.adakami.id/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(18,1,'Esta Kapital','estakapital','PT Esta Kapital Fintek','www.estakapital.co.id','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(19,1,'KreditPro','kreditpro','PT Tri Digi Fin','www.kreditpro.id','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(20,1,'FINTAG','fintag','PT Fintegra Homido Indonesia','https://fintag.id','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(21,1,'RupiahCepat','rupiahcepat','PT Kredit Utama Fintech Indonesia','https://www.rupiahcepat.co.id/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(22,1,'Crowdo','crowdo','PT Mediator Komunitas Indonesia','https://crowdo.co.id/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(23,1,'Indodana','indodana','PT Artha Dana Teknologi','https://www.indodanafintech.id','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(24,1,'JULO','julo','PT JULO Teknologi Finansial','https://www.julo.co.id/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(25,1,'Pinjamin','pinjamin','PT Progo Puncak Group','https://pinjamwinwin.com/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(26,1,'DanaKredi','danakredi','PT Pindar Berbagi Bersama','https://www.danakredi.com/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(27,1,'OVO Finansial','ovofinansial','PT Indonusa Bara Sejahtera','https://ovofinansial.com','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(28,1,'PinjamModal','pinjammodal','PT Finansial Integrasi Teknologi','https://pinjammodal.id/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(29,1,'Alami','alami','PT Alami Fintek Sharia','https://alamisharia.co.id/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(30,1,'AwanTunai','awantunai','PT Simplefi Teknologi Indonesia','https://awantunai.co.id/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(31,1,'BantuFazz','bantufazz','PT Dana Kini Indonesia','www.bantufazz.id','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(32,1,'Singa','singa','PT Abadi Sejahtera Finansindo','https://singa.id/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(33,1,'Danamerdeka','danamerdeka','PT Intekno Raya','https://danamerdeka.co.id','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(34,1,'Easycash','easycash','PT Indonesia Fintopia Technology','https://www.easycash.id/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(35,1,'Pinjamyuk','pinjamyuk','PT Kuaikuai Tech Indonesia','https://www.pinjamyuk.co.id/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(36,1,'Finplus','finplus','PT Rezeki Bersama Teknologi','https://finplus.co.id/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(37,1,'Uangme','uangme','PT Uangme Fintek Indonesia','https://www.uangme.id/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(38,1,'PinjamDuit','pinjamduit','PT Stanford Teknologi Indonesia','https://pinjamduit.co.id/','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(39,1,'DANA SYARIAH','danasyariah','PT Dana Syariah Indonesia','http://danasyariah.id','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(40,1,'BATUMBU','batumbu','PT Berdayakan Usaha Indonesia','www.batumbu.id','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(41,1,'Cashcepat','cashcepat','PT Artha Permata Makmur','http://cashcepat.id','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(42,1,'klikUMKM','klikumkm','PT Pinjaman Kemakmuran Rakyat','www.klikUMKM.co.id','berizin',1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(43,1,'Pinjam Gampang','pinjamgampang','PT Kredit Plus Teknologi','http://www.kreditplusteknologi.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(44,1,'cicil','cicil','PT Cicil Solusi Mitra Teknologi','https://www.cicil.co.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(45,1,'RpDana','rpdana','PT Lumbung Dana Indonesia','http://rpdana.co.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(46,1,'KrediOne','kredione','PT Inovasi Terdepan Nusantara','www.360kredi.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(47,1,'Kredinesia','kredinesia','PT Kreditku Teknologi Indonesia','www.kredinesia.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(48,1,'Pintek','pintek','PT Pinduit Teknologi Indonesia','http://pintek.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(49,1,'ModalRakyat','modalrakyat','PT Modal Rakyat Indonesia','http://modalrakyat.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(50,1,'SOLUSIKU','solusiku','PT Anugerah Digital Indonesia','www.solusi-ku.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(51,1,'Cairin','cairin','PT Idana Solusi Sejahtera','www.cairin.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(52,1,'Danaku','danaku','PT Trust Teknologi Finansial','http://danaku.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(53,1,'KLIK KAMI','klikkami','PT Harapan Fintech Indonesia','www.klikkami.co.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(54,1,'Duha SYARIAH','duhasyariah','PT Duha Madani Syariah','www.duhasyariah.com','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(55,1,'Invoila','invoila','PT Sol Mitra Fintec','http://invoila.co.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(56,1,'Sanders One Stop','sandersonestop','PT Satustop Finansial Solusi','http://sanders.co.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(57,1,'DanaBagus','danabagus','PT Dana Bagus Indonesia','www.danabagus.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(58,1,'UKU','uku','PT Teknologi Merlin Sejahtera','ukuindo.com','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(59,1,'KREDITO','kredito','PT Fintek Digital Indonesia','https://kredito.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(60,1,'AdaPundi','adapundi','PT Info Tekno Siaga','www.adapundi.com','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(61,1,'Lentera Dana Nusantara','lenteradananusantara','PT Lentera Dana Nusantara','www.lenteradana.co.id/lender/','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(62,1,'Modal Nasional','modalnasional','PT Solusi Teknologi Finansial','www.modalnasional.co.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(63,1,'Komunal','komunal','PT Komunal Finansial Indonesia','www.komunal.co.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(64,1,'Restock.ID','restockid','PT Cerita Teknologi Indonesia','www.restock.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(65,1,'Avantee','avantee','PT Grha Dana Bersama','www.avantee.co.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(66,1,'Gradana','gradana','PT Gradana Teknoruci Indonesia','gradana.co.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(67,1,'Danacita','danacita','PT Inclusive Finance Group','www.danacita.co.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(68,1,'Pijar','pijar','PT IKI Karunia Indonesia','www.pijar.com','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(69,1,'Ivoji','ivoji','PT Finansia Aira Teknologi','www.ivoji.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(70,1,'Indofund.id','indofundid','PT Bursa Akselerasi Indonesia','indofund.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(71,1,'iGrow','igrow','PT LinkAja Modalin Nusantara','igrow.asia','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(72,1,'Danai.id','danaiid','PT Adiwisista Finansial Teknologi','http://danai.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(73,1,'DUMI','dumi','PT Fidac Inovasi Teknologi','minjem.com','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(74,1,'LAHAN SIKAM','lahansikam','PT Lampung Berkah Finansial Teknologi','www.lahansikam.co.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(75,1,'qazwa.id','qazwaid','PT Qazwa Mitra Hasanah','qazwa.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(76,1,'KrediFazz','kredifazz','PT KrediFazz Digital Indonesia','www.kredifazz.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(77,1,'KreditOK','kreditok','PT Doeku Peduli Indonesia','kreditok.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(78,1,'Aktivaku','aktivaku','PT Aktivaku Investama Teknologi','aktivaku.com','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(79,1,'Danain','danain','PT Mulia Inovasi Digital','www.danain.co.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(80,1,'Indosaku','indosaku','PT Indosaku Digital Teknologi','indosaku.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(81,1,'EDUFUND','edufund','PT Fintech Bina Bangsa','www.edufund.co.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(82,1,'GandengTangan','gandengtangan','PT Kreasi Anak Indonesia','www.gandengtangan.co.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(83,1,'PAPITUPI SYARIAH','papitupisyariah','PT Piranti Alphabet Perkasa','www.papitupisyariah.com','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(84,1,'BantuSaku','bantusaku','PT Smartec Teknologi Indonesia','bantusaku.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(85,1,'danabijak','danabijak','PT Digital Micro Indonesia','danabijak.com','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(86,1,'AdaModal','adamodal','PT Solid Fintek Indonesia','www.adamodal.co.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(87,1,'SamaKita','samakita','PT Sejahtera Sama Kita','samakita.co.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(88,1,'KawanCicil','kawancicil','PT Kawan Cicil Teknologi Utama','kawancicil.co.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(89,1,'KlikCair','klikcair','PT Klikcair Magga Jaya','klikcair.com','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(90,1,'ETHIS','ethis','PT Ethis Fintek Indonesia','ethis.co.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(91,1,'SAMIR','samir','PT Sahabat Mikro Fintek','www.samir.co.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(92,1,'UATAS','uatas','PT Plus Ultra Abadi','www.uatas.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(93,1,'Asetku','asetku','PT Pintar Inovasi Digital','www.asetku.co.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02'),(94,1,'Findaya','findaya','PT Mapan Global Reksa','https://www.findaya.co.id','berizin',1,'2026-12-14 19:37:02','2026-12-14 19:37:02');
/*!40000 ALTER TABLE `licensed_lenders` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `migrations`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `migrations` (
  `id` int unsigned NOT NULL AUTO_INCREMENT,
  `migration` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `batch` int NOT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=17 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `migrations` WRITE;
/*!40000 ALTER TABLE `migrations` DISABLE KEYS */;
INSERT INTO `migrations` VALUES (1,'0001_01_01_000000_create_users_table',1),(2,'0001_01_01_000001_create_cache_table',1),(3,'0001_01_01_000002_create_jobs_table',1),(4,'2026_12_02_055610_create_personal_access_tokens_table',1),(5,'2026_12_02_065801_create_financial_institutions_table',1),(6,'2026_12_02_065803_create_modus_table',1),(7,'2026_12_02_065805_create_identifiers_table',1),(8,'2026_12_03_000001_add_cekdulu_columns_to_users_table',1),(9,'2026_12_03_000002_create_reports_table',1),(10,'2026_12_03_000003_create_disputes_table',1),(11,'2026_12_03_000004_create_evidences_table',1),(12,'2026_12_04_000001_create_rules_tables',1),(13,'2026_12_04_000002_create_lender_tables',1),(14,'2026_12_04_000003_create_audit_logs_table',1),(15,'2026_12_05_000001_create_guardian_tables',1),(16,'2026_12_06_000001_create_telemetry_tables',1);
/*!40000 ALTER TABLE `migrations` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `modus`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `modus` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `code` varchar(40) COLLATE utf8mb4_unicode_ci NOT NULL,
  `title` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL,
  `summary` varchar(300) COLLATE utf8mb4_unicode_ci NOT NULL,
  `characteristics` text COLLATE utf8mb4_unicode_ci,
  `prevention` text COLLATE utf8mb4_unicode_ci,
  `if_victim` text COLLATE utf8mb4_unicode_ci,
  `example_message` text COLLATE utf8mb4_unicode_ci,
  `icon` varchar(40) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `sort_order` smallint NOT NULL DEFAULT '0',
  `is_published` tinyint(1) NOT NULL DEFAULT '1',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `modus_code_unique` (`code`)
) ENGINE=InnoDB AUTO_INCREMENT=12 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `modus` WRITE;
/*!40000 ALTER TABLE `modus` DISABLE KEYS */;
INSERT INTO `modus` VALUES (1,'MOD_APK_UNDANGAN','APK berkedok undangan pernikahan','File aplikasi dikirim lewat WhatsApp seolah undangan atau foto, lalu mencuri SMS dan kode OTP.','Dikirim lewat WhatsApp dari nomor tak dikenal.\nNama file seperti \"Undangan Pernikahan.apk\" atau \"Foto Kondangan.apk\".\nMeminta Anda membuka atau menginstal file.','Undangan asli berupa gambar, PDF, atau link, bukan file .apk.\nJangan instal aplikasi di luar Play Store.\nTanyakan langsung ke pengirim lewat telepon.','Matikan internet, hapus aplikasinya, lalu hubungi bank lewat nomor resmi untuk memblokir m-banking.\nGanti PIN dan kata sandi dari HP lain.','Assalamualaikum, mohon kehadirannya di acara pernikahan kami. Undangan_Pernikahan.apk',NULL,0,1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(2,'MOD_APK_KURIR','APK berkedok resi atau paket kurir','File aplikasi dikirim seolah bukti resi pengiriman, lalu mencuri SMS dan kode OTP.','Mengaku kurir dan menyebut paket Anda tertahan.\nMengirim file \"Resi\" atau \"Cek Paket\" berakhiran .apk.','Lacak paket hanya di aplikasi atau situs resmi kurir.\nResi asli berupa nomor, bukan file aplikasi.','Matikan internet, hapus aplikasinya, hubungi bank lewat nomor resmi, ganti PIN dan kata sandi.','Paket Anda tertahan karena alamat kurang jelas. Silakan cek foto resi: Resi_JNT.apk',NULL,1,1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(3,'MOD_APK_TAGIHAN','APK berkedok surat tilang atau tagihan','File aplikasi dikirim seolah surat tilang, tagihan, pajak, atau BPJS agar Anda panik dan membukanya.','Mengaku polisi, kantor pajak, PLN, atau BPJS.\nMengirim \"surat tilang\" atau \"tagihan\" berakhiran .apk dan membuat Anda panik.','Surat tilang elektronik dikirim lewat situs resmi, bukan file aplikasi di WhatsApp.\nCek tagihan langsung di aplikasi atau situs resmi instansi.','Matikan internet, hapus aplikasinya, hubungi bank lewat nomor resmi, ganti PIN dan kata sandi.','Anda terkena tilang elektronik. Lihat bukti pelanggaran: Surat_Tilang.apk',NULL,2,1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(4,'MOD_APK_BANK_PALSU','Aplikasi bank atau instansi palsu','Aplikasi meniru bank atau instansi resmi untuk mencuri data login dan mengambil alih akun.','Aplikasi memakai nama dan logo bank, tetapi didapat dari link atau file kiriman.\nMeminta izin aksesibilitas atau tampil di atas aplikasi lain.','Pasang aplikasi bank hanya dari Play Store, cek nama pengembangnya.\nBank tidak pernah mengirim aplikasi lewat WhatsApp.','Hapus aplikasinya, hubungi bank lewat nomor resmi, blokir m-banking, dan ganti PIN.','Pembaruan BCA Mobile versi terbaru wajib diinstal hari ini. Unduh: bca-update.apk',NULL,3,1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(5,'MOD_PHISHING_BANK','Situs login bank atau e-wallet palsu','Link menuju halaman yang meniru bank atau e-wallet untuk mencuri data login.','Link menuju halaman login yang mirip situs bank atau e-wallet.\nAlamat situsnya berbeda tipis dari yang resmi, atau baru dibuat.','Ketik sendiri alamat situs resmi atau pakai aplikasinya.\nPerhatikan ejaan alamat sebelum mengisi data.','Segera ganti kata sandi dan PIN, lalu hubungi bank lewat nomor resmi.','Akun Anda akan diblokir. Verifikasi data di klikbcca-verifikasi.xyz/login',NULL,4,1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(6,'MOD_TARIF_BANK','Perubahan tarif transfer bank','Pesan mengaku dari bank dan meminta Anda memilih tarif baru lewat link palsu.','Mengaku dari bank dan menyebut tarif transfer berubah.\nMeminta Anda memilih tarif lama atau baru lewat link.','Bank mengumumkan perubahan tarif di aplikasi dan situs resmi, bukan lewat chat pribadi.','Jangan isi apa pun di link itu. Jika sudah mengisi, ganti PIN dan hubungi bank.','Mulai besok tarif transfer menjadi Rp150.000/bulan. Pilih tarif lama di link berikut.',NULL,5,1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(7,'MOD_HADIAH','Undian atau hadiah palsu','Pesan menyatakan Anda menang hadiah yang tidak pernah Anda ikuti.','Menyatakan Anda menang undian yang tidak pernah Anda ikuti.\nMeminta biaya pajak atau administrasi lebih dulu.','Undian resmi tidak meminta biaya di depan.\nCek pengumuman di akun resmi penyelenggara.','Jangan transfer apa pun. Simpan bukti dan laporkan nomornya.','Selamat! Nomor Anda memenangkan mobil. Transfer biaya pajak Rp2.500.000 untuk klaim.',NULL,6,1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(8,'MOD_OTP','Permintaan kode OTP','Seseorang meminta kode OTP Anda. Bank dan aplikasi resmi tidak pernah memintanya.','Meminta kode OTP atau kode verifikasi yang masuk ke HP Anda.\nMengaku petugas bank, kurir, atau teman.','Kode OTP hanya untuk Anda. Tidak ada petugas resmi yang memintanya.','Segera hubungi penyedia layanan untuk memblokir akun, lalu ganti kata sandi.','Maaf kode OTP saya terkirim ke nomor Anda, tolong kirimkan kodenya ya.',NULL,7,1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(9,'MOD_PINJOL_ILEGAL','Pinjaman online ilegal','Tawaran pinjaman cepat cair dari pihak yang tidak terdaftar di OJK.','Menawarkan pinjaman cepat cair tanpa syarat.\nMeminta akses kontak dan galeri, atau biaya di depan.\nNamanya tidak ada di daftar OJK.','Cek nama penyelenggara di daftar resmi OJK sebelum meminjam.\nJangan beri akses kontak dan galeri.','Jangan bayar biaya apa pun. Laporkan ke OJK (157) dan simpan bukti ancaman bila ada.','Pinjaman Rp10 juta cair 5 menit tanpa jaminan! Download aplikasi DanaKilat sekarang.',NULL,8,1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(10,'MOD_KERJA_TUGAS','Lowongan kerja atau tugas palsu','Tawaran dibayar untuk like atau tugas harian, lalu diminta setor uang.','Menawarkan gaji dari like, subscribe, atau ulasan.\nAwalnya dibayar kecil, lalu diminta setor uang untuk \"tugas premium\".','Pekerjaan asli tidak meminta Anda menyetor uang.','Berhenti menyetor, simpan bukti, dan laporkan rekening tujuannya.','Kerja paruh waktu dari HP: like dan subscribe dibayar Rp50.000 per tugas.',NULL,9,1,'2026-12-14 19:36:57','2026-12-14 19:36:57'),(11,'MOD_JUAL_BELI','Penipuan jual-beli online','Penjual meminta transfer di luar platform lalu barang tidak pernah dikirim.','Harga jauh di bawah pasaran.\nMeminta transfer di luar marketplace atau DP dulu.','Bayar lewat fitur pembayaran marketplace atau rekening bersama.\nCek nomor rekening penjual sebelum transfer.','Hubungi bank Anda untuk memblokir rekening tujuan dan laporkan ke CekRekening.id.','HP masih segel, harga miring. DP dulu 50% ke rek BCA a.n. Toko Murah ya kak.',NULL,10,1,'2026-12-14 19:36:57','2026-12-14 19:36:57');
/*!40000 ALTER TABLE `modus` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `password_reset_tokens`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `password_reset_tokens` (
  `email` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `token` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `password_reset_tokens` WRITE;
/*!40000 ALTER TABLE `password_reset_tokens` DISABLE KEYS */;
/*!40000 ALTER TABLE `password_reset_tokens` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `personal_access_tokens`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `personal_access_tokens` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `tokenable_type` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `tokenable_id` bigint unsigned NOT NULL,
  `name` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `token` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL,
  `abilities` text COLLATE utf8mb4_unicode_ci,
  `last_used_at` timestamp NULL DEFAULT NULL,
  `expires_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `personal_access_tokens_token_unique` (`token`),
  KEY `personal_access_tokens_tokenable_type_tokenable_id_index` (`tokenable_type`,`tokenable_id`),
  KEY `personal_access_tokens_expires_at_index` (`expires_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `personal_access_tokens` WRITE;
/*!40000 ALTER TABLE `personal_access_tokens` DISABLE KEYS */;
/*!40000 ALTER TABLE `personal_access_tokens` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `reports`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `reports` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `uuid` char(36) COLLATE utf8mb4_unicode_ci NOT NULL,
  `user_id` bigint unsigned NOT NULL,
  `identifier_id` bigint unsigned NOT NULL,
  `modus_id` bigint unsigned DEFAULT NULL,
  `chronology` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `incident_date` date DEFAULT NULL,
  `evidence_consent` tinyint(1) NOT NULL DEFAULT '0',
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'pending',
  `reviewed_by` bigint unsigned DEFAULT NULL,
  `reviewed_at` timestamp NULL DEFAULT NULL,
  `review_note` varchar(500) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `evidence_purge_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `reports_user_id_identifier_id_unique` (`user_id`,`identifier_id`),
  UNIQUE KEY `reports_uuid_unique` (`uuid`),
  KEY `reports_modus_id_foreign` (`modus_id`),
  KEY `reports_reviewed_by_foreign` (`reviewed_by`),
  KEY `reports_identifier_id_status_created_at_index` (`identifier_id`,`status`,`created_at`),
  KEY `reports_user_id_created_at_index` (`user_id`,`created_at`),
  KEY `reports_status_index` (`status`),
  KEY `reports_evidence_purge_at_index` (`evidence_purge_at`),
  CONSTRAINT `reports_identifier_id_foreign` FOREIGN KEY (`identifier_id`) REFERENCES `identifiers` (`id`) ON DELETE CASCADE,
  CONSTRAINT `reports_modus_id_foreign` FOREIGN KEY (`modus_id`) REFERENCES `modus` (`id`) ON DELETE SET NULL,
  CONSTRAINT `reports_reviewed_by_foreign` FOREIGN KEY (`reviewed_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `reports_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=15 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `reports` WRITE;
/*!40000 ALTER TABLE `reports` DISABLE KEYS */;
INSERT INTO `reports` VALUES (1,'01a2778f-793a-76a3-b5af-a69204c04b8d',5,1,11,'Laporan contoh untuk demo CekDulu (fiktif).',NULL,0,'pending',NULL,NULL,NULL,NULL,'2026-12-04 19:37:00','2026-12-14 19:37:01'),(2,'01a2778f-796f-7cf9-b65c-78630bab0641',6,1,11,'Laporan contoh untuk demo CekDulu (fiktif).',NULL,0,'pending',NULL,NULL,NULL,NULL,'2026-12-05 19:37:01','2026-12-14 19:37:01'),(3,'01a2778f-7974-7174-8735-2475bee10fcf',7,1,11,'Laporan contoh untuk demo CekDulu (fiktif).',NULL,0,'pending',NULL,NULL,NULL,NULL,'2026-12-06 19:37:01','2026-12-14 19:37:01'),(4,'01a2778f-7977-78cc-b9df-4cadc1c27e33',8,1,11,'Laporan contoh untuk demo CekDulu (fiktif).',NULL,0,'pending',NULL,NULL,NULL,NULL,'2026-12-07 19:37:01','2026-12-14 19:37:01'),(5,'01a2778f-797b-768b-b746-b7c6a535d532',9,1,11,'Laporan contoh untuk demo CekDulu (fiktif).',NULL,0,'pending',NULL,NULL,NULL,NULL,'2026-12-08 19:37:01','2026-12-14 19:37:01'),(6,'01a2778f-7983-7f58-b000-177fff84f122',10,1,11,'Laporan contoh untuk demo CekDulu (fiktif).',NULL,0,'pending',NULL,NULL,NULL,NULL,'2026-12-09 19:37:01','2026-12-14 19:37:01'),(7,'01a2778f-7988-7bf7-a6bc-a117171b0d43',11,1,11,'Laporan contoh untuk demo CekDulu (fiktif).',NULL,0,'pending',NULL,NULL,NULL,NULL,'2026-12-10 19:37:01','2026-12-14 19:37:01'),(8,'01a2778f-799d-7f74-bbc3-09a652eee2c7',5,2,11,'Laporan contoh untuk demo CekDulu (fiktif).',NULL,0,'pending',NULL,NULL,NULL,NULL,'2026-12-04 19:37:01','2026-12-14 19:37:01'),(9,'01a2778f-79a3-730a-97f5-56aabe46cf59',6,2,11,'Laporan contoh untuk demo CekDulu (fiktif).',NULL,0,'pending',NULL,NULL,NULL,NULL,'2026-12-05 19:37:01','2026-12-14 19:37:01'),(10,'01a2778f-79b1-7e35-82b0-f0afeec7eeac',5,3,8,'Laporan contoh untuk demo CekDulu (fiktif).',NULL,0,'pending',NULL,NULL,NULL,NULL,'2026-12-04 19:37:01','2026-12-14 19:37:01'),(11,'01a2778f-79c0-740c-9359-73ef179eb928',5,4,10,'Laporan contoh untuk demo CekDulu (fiktif).',NULL,0,'pending',NULL,NULL,NULL,NULL,'2026-12-04 19:37:01','2026-12-14 19:37:01'),(12,'01a2778f-79c4-79db-b354-283ccd9318b0',6,4,10,'Laporan contoh untuk demo CekDulu (fiktif).',NULL,0,'pending',NULL,NULL,NULL,NULL,'2026-12-05 19:37:01','2026-12-14 19:37:01'),(13,'01a2778f-79c8-72e9-9145-28e5a452dad8',7,4,10,'Laporan contoh untuk demo CekDulu (fiktif).',NULL,0,'pending',NULL,NULL,NULL,NULL,'2026-12-06 19:37:01','2026-12-14 19:37:01'),(14,'01a2778f-79d5-7ab4-82f5-2544903f660f',5,5,7,'Laporan contoh untuk demo CekDulu (fiktif).',NULL,0,'archived',NULL,NULL,NULL,NULL,'2026-12-04 19:37:01','2026-12-14 19:37:01');
/*!40000 ALTER TABLE `reports` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `risk_signals`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `risk_signals` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `code` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `category` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `title` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL,
  `explanation` varchar(500) COLLATE utf8mb4_unicode_ci NOT NULL,
  `technical_note` varchar(500) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `weight` decimal(4,3) NOT NULL,
  `is_override` tinyint(1) NOT NULL DEFAULT '0',
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  `condition` json DEFAULT NULL,
  `sort_order` smallint NOT NULL DEFAULT '0',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `risk_signals_code_unique` (`code`),
  KEY `risk_signals_category_index` (`category`)
) ENGINE=InnoDB AUTO_INCREMENT=66 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `risk_signals` WRITE;
/*!40000 ALTER TABLE `risk_signals` DISABLE KEYS */;
INSERT INTO `risk_signals` VALUES (1,'APK_SMS_RECEIVE','apk','Bisa membaca SMS masuk','Aplikasi ini bisa menangkap SMS masuk, termasuk kode OTP bank Anda.','Meminta izin android.permission.RECEIVE_SMS',0.300,0,1,NULL,0,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(2,'APK_SMS_READ','apk','Bisa membaca semua SMS','Aplikasi ini bisa membaca semua SMS Anda, termasuk kode OTP.','Meminta izin android.permission.READ_SMS',0.300,0,1,NULL,1,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(3,'APK_SMS_SEND','apk','Bisa mengirim SMS diam-diam','Aplikasi ini bisa mengirim SMS tanpa sepengetahuan Anda.','Meminta izin android.permission.SEND_SMS',0.200,0,1,NULL,2,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(4,'APK_ACCESSIBILITY','apk','Bisa mengendalikan layar','Aplikasi ini bisa melihat dan mengendalikan layar HP Anda.','Memiliki service dengan izin android.permission.BIND_ACCESSIBILITY_SERVICE',0.500,0,1,NULL,3,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(5,'APK_NOTIF_LISTENER','apk','Bisa membaca semua notifikasi','Aplikasi ini bisa membaca semua notifikasi, termasuk kode OTP.','Memiliki service dengan izin android.permission.BIND_NOTIFICATION_LISTENER_SERVICE',0.450,0,1,NULL,4,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(6,'APK_DEVICE_ADMIN','apk','Bisa mengunci HP dan sulit dihapus','Aplikasi ini meminta akses admin perangkat, sehingga bisa mengunci HP dan sulit dihapus.','Memiliki receiver dengan izin android.permission.BIND_DEVICE_ADMIN',0.500,0,1,NULL,5,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(7,'APK_OVERLAY','apk','Bisa menampilkan layar palsu','Aplikasi ini bisa menampilkan layar palsu di atas aplikasi lain, misalnya layar login bank.','Meminta izin android.permission.SYSTEM_ALERT_WINDOW',0.300,0,1,NULL,6,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(8,'APK_INSTALL_OTHERS','apk','Bisa memasang aplikasi lain','Aplikasi ini bisa memasang aplikasi lain ke HP Anda.','Meminta izin android.permission.REQUEST_INSTALL_PACKAGES',0.300,0,1,NULL,7,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(9,'APK_CONTACTS','apk','Bisa membaca daftar kontak','Aplikasi ini bisa membaca daftar kontak Anda.','Meminta izin android.permission.READ_CONTACTS',0.150,0,1,NULL,8,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(10,'APK_PHONE_STATE','apk','Bisa membaca info telepon','Aplikasi ini bisa membaca info telepon dan riwayat panggilan Anda.','Meminta izin android.permission.READ_PHONE_STATE atau READ_CALL_LOG',0.150,0,1,NULL,9,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(11,'APK_BOOT','apk','Berjalan otomatis saat HP menyala','Aplikasi ini langsung berjalan setiap kali HP dinyalakan.','Meminta izin android.permission.RECEIVE_BOOT_COMPLETED',0.100,0,1,NULL,10,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(12,'APK_DECEPTIVE_NAME','apk','Nama file meniru dokumen','Nama file dibuat mirip dokumen agar Anda mau membukanya. Dokumen asli tidak berbentuk file aplikasi (APK).','Nama file mengandung kata umpan atau ekstensi ganda',0.400,0,1,NULL,11,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(13,'APK_RANDOM_PACKAGE','apk','Identitas aplikasi tidak jelas','Nama paket aplikasi ini berupa huruf acak, tidak seperti aplikasi resmi.','Nama paket terdiri dari segmen tanpa huruf vokal',0.200,0,1,NULL,12,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(14,'APK_LOW_TARGET_SDK','apk','Dibuat untuk Android lama','Aplikasi ini dibuat untuk Android versi lama agar izinnya diberikan otomatis tanpa bertanya.','targetSdkVersion di bawah 23',0.200,0,1,NULL,13,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(15,'APK_BRAND_MISMATCH','apk','Mengaku aplikasi resmi, tetapi bukan','Aplikasi ini memakai nama merek resmi, tetapi bukan aplikasi asli dari merek tersebut.','Label memuat kata merek, nama paket tidak ada di daftar paket resmi',0.550,0,1,NULL,14,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(16,'APK_UNPARSEABLE','apk','File tidak bisa dibaca','File ini tidak bisa dibaca. File rusak atau sengaja disamarkan, jadi jangan diinstal.','PackageManager.getPackageArchiveInfo gagal mengurai berkas',0.500,0,1,NULL,15,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(17,'APK_VT_FLAGGED','apk','Ditandai beberapa antivirus','Beberapa antivirus menandai file ini.','VirusTotal: 1–2 mesin mendeteksi',0.500,0,1,NULL,16,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(18,'APK_VT_MALICIOUS','apk','Dideteksi berbahaya oleh banyak antivirus','Banyak antivirus mendeteksi file ini sebagai berbahaya.','VirusTotal: 3 mesin atau lebih mendeteksi',1.000,1,1,NULL,17,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(19,'LINK_SAFEBROWSING','link','Ditandai berbahaya oleh Google','Google menandai situs ini sebagai berbahaya atau penipuan.','Cocok di Google Safe Browsing',1.000,1,1,NULL,18,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(20,'LINK_TYPOSQUAT','link','Alamat meniru situs resmi','Alamat situs ini sangat mirip situs resmi, hanya beda satu-dua huruf.','Jarak edit ≤ 2 dari domain resmi',0.650,0,1,NULL,19,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(21,'LINK_BRAND_IMPERSONATION','link','Memakai nama merek, tetapi bukan situs resmi','Link ini memakai nama bank atau perusahaan, tetapi bukan situs resminya.','Kata merek ada di domain yang bukan milik merek',0.600,0,1,NULL,20,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(22,'LINK_APK_DOWNLOAD','link','Link ini mengunduh aplikasi','Membuka link ini akan mengunduh file aplikasi (APK).','Tujuan akhir berupa berkas .apk',0.550,0,1,NULL,21,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(23,'LINK_HOMOGRAPH','link','Huruf di alamat disamarkan','Alamat situs memakai huruf yang mirip huruf biasa untuk mengelabui.','Domain punycode (xn--)',0.500,0,1,NULL,22,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(24,'LINK_DOMAIN_VERY_NEW','link','Situs baru dibuat','Situs ini baru dibuat beberapa hari lalu. Situs penipuan biasanya berumur pendek.','Umur domain < 30 hari (RDAP)',0.450,0,1,NULL,23,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(25,'LINK_DOMAIN_NEW','link','Situs relatif baru','Situs ini baru dibuat beberapa bulan lalu.','Umur domain 30–180 hari (RDAP)',0.200,0,1,NULL,24,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(26,'LINK_IP_HOST','link','Situs tanpa nama domain','Link ini memakai angka alamat IP, bukan nama situs biasa.','Host berupa alamat IP',0.400,0,1,NULL,25,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(27,'LINK_FREE_HOSTING_BRAND','link','Halaman gratisan memakai nama merek','Halaman ini dibuat di layanan gratis, tetapi memakai nama merek resmi.','Hosting gratis + kata merek',0.350,0,1,NULL,26,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(28,'LINK_RISKY_TLD','link','Akhiran alamat sering dipakai penipu','Akhiran alamat situs ini sering dipakai situs penipuan.','TLD masuk daftar berisiko',0.200,0,1,NULL,27,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(29,'LINK_SHORTENER','link','Tujuan link disembunyikan','Link ini memakai pemendek link sehingga tujuan aslinya tersembunyi.','Layanan pemendek tautan',0.150,0,1,NULL,28,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(30,'LINK_LONG_REDIRECT','link','Link berpindah-pindah','Link ini berpindah ke beberapa alamat sebelum sampai tujuan.','Lebih dari 3 redirect',0.150,0,1,NULL,29,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(31,'LINK_NO_HTTPS','link','Koneksi tidak aman','Situs tujuan tidak memakai koneksi aman (HTTPS).','Tujuan akhir http://',0.150,0,1,NULL,30,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(32,'LINK_CREDENTIAL_PATH','link','Halaman tampak meminta data login','Alamat halaman berisi kata seperti \"login\" atau \"verifikasi\".','Path berisi kata login/verifikasi/klaim',0.150,0,1,NULL,31,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(33,'LINK_UNREACHABLE','link','Situs tidak bisa diperiksa','Situs ini tidak bisa dibuka saat diperiksa.','Gagal terhubung ke host',0.100,0,1,NULL,32,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(34,'LINK_LOAN_UNLICENSED','link','Situs pinjaman yang tidak terdaftar di OJK','Nama situs ini terdengar seperti layanan pinjaman, tetapi bukan situs penyelenggara pinjaman berizin OJK.','Kata pinjaman di nama domain, bukan situs di daftar OJK atau merek resmi',0.250,0,1,NULL,33,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(35,'INFO_OFFICIAL_DOMAIN','link','Domain resmi','Alamat ini terdaftar sebagai domain resmi. Tetap waspada, situs resmi pun bisa disalahgunakan.','Domain ada di daftar domain resmi merek',0.000,0,1,NULL,34,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(36,'TXT_OTP_REQUEST','text','Meminta kode OTP','Pesan ini meminta kode OTP. Bank dan aplikasi resmi tidak pernah memintanya.','Pola permintaan OTP',0.600,0,1,NULL,35,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(37,'TXT_BANK_FEE_CHANGE','text','Modus perubahan tarif bank','Pesan ini membahas perubahan tarif transfer bank, modus yang sering dipakai penipu.','Pola perubahan tarif',0.450,0,1,NULL,36,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(38,'TXT_JOB_TASK','text','Modus lowongan kerja atau tugas','Pesan ini menawarkan bayaran untuk tugas ringan seperti like atau subscribe.','Pola kerja/tugas berbayar',0.400,0,1,NULL,37,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(39,'TXT_PRIZE','text','Menjanjikan hadiah','Pesan ini menjanjikan hadiah yang tidak pernah Anda ikuti.','Pola hadiah/undian',0.300,0,1,NULL,38,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(40,'TXT_FILE_LURE','text','Membujuk membuka file','Pesan ini membujuk Anda membuka undangan, resi, atau foto.','Pola bujukan membuka berkas',0.350,0,1,NULL,39,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(41,'TXT_URGENCY','text','Membuat Anda terburu-buru','Pesan ini mendesak Anda agar cepat bertindak tanpa berpikir.','Pola urgensi',0.150,0,1,NULL,40,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(42,'TXT_IMPERSONATION','text','Mengaku pihak resmi','Pengirim mengaku dari bank, kurir, atau instansi.','Pola mengaku petugas resmi',0.150,0,1,NULL,41,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(43,'TXT_TRANSFER_REQUEST','text','Meminta transfer uang','Pesan ini meminta Anda mentransfer uang.','Pola permintaan transfer',0.150,0,1,NULL,42,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(44,'TXT_NEW_NUMBER','text','Mengaku keluarga dengan nomor baru','Pengirim mengaku keluarga atau teman yang baru ganti nomor. Pastikan dengan menelepon nomor lamanya.','Pola \'ini nomor baru aku\'',0.350,0,1,NULL,43,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(45,'ID_VERIFIED_REPORTED','identifier','Sudah dilaporkan banyak orang','Nomor ini sudah dilaporkan banyak orang dan terverifikasi di CekDulu.','Status terverifikasi (≥ 3 pelapor dalam 90 hari)',1.000,1,1,NULL,44,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(46,'ID_REPORTED_2','identifier','Pernah dilaporkan 2 orang','Nomor ini pernah dilaporkan oleh 2 orang di CekDulu.','2 pelapor unik, belum terverifikasi',0.400,0,1,NULL,45,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(47,'ID_REPORTED_1','identifier','Pernah dilaporkan 1 orang','Nomor ini pernah dilaporkan oleh 1 orang di CekDulu.','1 pelapor, belum terverifikasi',0.250,0,1,NULL,46,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(48,'ID_UNDER_REVIEW','identifier','Laporan sedang ditinjau ulang','Pemilik nomor mengajukan sanggahan dan sedang ditinjau.','Ada sanggahan aktif',0.100,0,1,NULL,47,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(49,'PHONE_FOREIGN','identifier','Nomor luar negeri','Nomor ini berasal dari luar negeri.','Kode negara selain +62',0.200,0,1,NULL,48,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(50,'TXT_UNLICENSED_LENDER','text','Pinjol tidak terdaftar di OJK','Nama pinjaman ini tidak ditemukan di daftar penyelenggara berizin OJK.','Konteks pinjaman + nama tidak ada di daftar OJK',0.550,0,1,NULL,49,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(51,'TXT_LENDER_LOOKALIKE','text','Meniru nama pinjol resmi','Nama ini mirip pinjol berizin, tetapi tidak sama. Bisa jadi peniru.','Kemiripan nama ≥ 75% tetapi tidak identik',0.500,0,1,NULL,50,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(52,'INFO_LICENSED_LENDER','text','Terdaftar di OJK','Nama ini ada di daftar penyelenggara pinjaman berizin OJK. Tetap baca syaratnya dengan teliti.','Cocok dengan daftar pinjol berizin',0.000,0,1,NULL,51,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(53,'COMBO_OTP_STEALER','combo','Pola pencuri kode OTP','Aplikasi ini bisa membaca SMS sekaligus melihat layar atau notifikasi. Pola ini dipakai untuk mencuri kode OTP bank.',NULL,0.850,0,1,'{\"all_of\": [[\"APK_SMS_RECEIVE\", \"APK_SMS_READ\"], [\"APK_ACCESSIBILITY\", \"APK_NOTIF_LISTENER\"]]}',52,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(54,'COMBO_LURE_APK','combo','File umpan yang mencuri SMS','Nama file meniru dokumen, padahal isinya aplikasi yang bisa membaca SMS Anda.',NULL,0.800,0,1,'{\"all_of\": [[\"APK_DECEPTIVE_NAME\"], [\"APK_SMS_RECEIVE\", \"APK_SMS_READ\", \"APK_SMS_SEND\"]]}',53,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(55,'COMBO_FAKE_BRAND_APP','combo','Pola aplikasi bank palsu','Aplikasi ini meniru merek resmi dan bisa mengendalikan atau menutupi layar Anda.',NULL,0.800,0,1,'{\"all_of\": [[\"APK_BRAND_MISMATCH\"], [\"APK_ACCESSIBILITY\", \"APK_OVERLAY\"]]}',54,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(56,'COMBO_FRESH_PHISH','combo','Pola situs bank palsu','Link ini meniru merek resmi dan situsnya baru dibuat. Pola ini khas phishing.',NULL,0.850,0,1,'{\"all_of\": [[\"LINK_BRAND_IMPERSONATION\", \"LINK_TYPOSQUAT\"], [\"LINK_DOMAIN_VERY_NEW\", \"LINK_DOMAIN_NEW\"]]}',55,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(57,'COMBO_LINK_TO_APK','combo','Link penyebar aplikasi','Pesan membujuk Anda membuka sesuatu, dan link-nya mengunduh aplikasi.',NULL,0.800,0,1,'{\"all_of\": [[\"LINK_APK_DOWNLOAD\"], [\"TXT_FILE_LURE\", \"TXT_IMPERSONATION\"]]}',56,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(58,'COMBO_OTP_SOCIAL','combo','Rekayasa sosial meminta OTP','Pesan meminta kode OTP sambil mendesak atau mengaku petugas resmi.',NULL,0.800,0,1,'{\"all_of\": [[\"TXT_OTP_REQUEST\"], [\"TXT_URGENCY\", \"TXT_IMPERSONATION\"]]}',57,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(59,'COMBO_PAY_REPORTED','combo','Meminta transfer ke nomor yang pernah dilaporkan','Pesan meminta transfer, dan nomor tujuannya pernah dilaporkan orang lain.',NULL,0.700,0,1,'{\"all_of\": [[\"TXT_TRANSFER_REQUEST\"], [\"ID_REPORTED_1\", \"ID_REPORTED_2\", \"ID_VERIFIED_REPORTED\"]]}',58,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(60,'COMBO_FEE_CHANGE','combo','Pola penipuan tarif bank','Pesan mengabarkan perubahan tarif bank sambil mendesak Anda. Bank tidak meminta persetujuan tarif lewat chat atau link.',NULL,0.800,0,1,'{\"all_of\": [[\"TXT_BANK_FEE_CHANGE\"], [\"TXT_URGENCY\", \"TXT_IMPERSONATION\", \"LINK_RISKY_TLD\", \"LINK_SHORTENER\", \"LINK_BRAND_IMPERSONATION\"]]}',59,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(61,'COMBO_PRIZE_FEE','combo','Hadiah yang meminta biaya','Pesan mengabarkan hadiah lalu meminta transfer atau mendesak Anda menghubungi \'admin\'. Hadiah asli tidak meminta biaya.',NULL,0.800,0,1,'{\"all_of\": [[\"TXT_PRIZE\"], [\"TXT_TRANSFER_REQUEST\", \"TXT_URGENCY\", \"TXT_IMPERSONATION\"]]}',60,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(62,'COMBO_NEW_NUMBER_MONEY','combo','Mengaku keluarga lalu minta uang','Pengirim mengaku keluarga dengan nomor baru lalu meminta uang. Telepon nomor lamanya sebelum mengirim apa pun.',NULL,0.750,0,1,'{\"all_of\": [[\"TXT_NEW_NUMBER\"], [\"TXT_TRANSFER_REQUEST\"]]}',61,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(63,'COMBO_IP_LOGIN','combo','Halaman masuk di alamat IP','Link ini membuka halaman masuk (login) di alamat angka, bukan situs resmi. Pola ini khas phishing.',NULL,0.800,0,1,'{\"all_of\": [[\"LINK_IP_HOST\"], [\"LINK_CREDENTIAL_PATH\"]]}',62,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(64,'COMBO_APK_FROM_NEW_SITE','combo','Aplikasi dari situs baru','Link ini mengunduh aplikasi dari situs yang baru dibuat atau berdomain murah. Pasang aplikasi hanya dari Play Store.',NULL,0.800,0,1,'{\"all_of\": [[\"LINK_APK_DOWNLOAD\"], [\"LINK_DOMAIN_VERY_NEW\", \"LINK_DOMAIN_NEW\", \"LINK_RISKY_TLD\"]]}',63,'2026-12-14 19:37:01','2026-12-14 19:37:01'),(65,'COMBO_LOAN_NEW_SITE','combo','Situs pinjol ilegal','Situs pinjaman ini tidak terdaftar di OJK dan baru dibuat atau berdomain murah. Pinjol ilegal sering menyalahgunakan data dan menagih dengan ancaman. Pinjam hanya dari penyelenggara berizin OJK.',NULL,0.600,0,1,'{\"all_of\": [[\"LINK_LOAN_UNLICENSED\"], [\"LINK_DOMAIN_VERY_NEW\", \"LINK_RISKY_TLD\"]]}',64,'2026-12-14 19:37:01','2026-12-14 19:37:01');
/*!40000 ALTER TABLE `risk_signals` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `rules_versions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `rules_versions` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `version` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `checksum` char(64) COLLATE utf8mb4_unicode_ci NOT NULL,
  `pack_json` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `triggered_by` bigint unsigned DEFAULT NULL,
  `change_summary` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `rules_versions_version_unique` (`version`),
  KEY `rules_versions_triggered_by_foreign` (`triggered_by`),
  KEY `rules_versions_created_at_index` (`created_at`),
  CONSTRAINT `rules_versions_triggered_by_foreign` FOREIGN KEY (`triggered_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `rules_versions` WRITE;
/*!40000 ALTER TABLE `rules_versions` DISABLE KEYS */;
INSERT INTO `rules_versions` VALUES (1,'2026.12.15-1','c848de514b3acf4e88867b9ab3ea65968913e7ab4da2786aa5a674ec527429ca','{\"version\":\"2026.12.15-1\",\"checksum\":\"c848de514b3acf4e88867b9ab3ea65968913e7ab4da2786aa5a674ec527429ca\",\"thresholds\":{\"caution\":30,\"danger\":70,\"override_min\":85},\"signals\":[{\"code\":\"APK_SMS_RECEIVE\",\"category\":\"apk\",\"weight\":0.3,\"override\":false,\"title\":\"Bisa membaca SMS masuk\",\"explanation\":\"Aplikasi ini bisa menangkap SMS masuk, termasuk kode OTP bank Anda.\",\"technical_note\":\"Meminta izin android.permission.RECEIVE_SMS\",\"modus\":[\"MOD_APK_UNDANGAN\",\"MOD_APK_KURIR\",\"MOD_APK_TAGIHAN\"]},{\"code\":\"APK_SMS_READ\",\"category\":\"apk\",\"weight\":0.3,\"override\":false,\"title\":\"Bisa membaca semua SMS\",\"explanation\":\"Aplikasi ini bisa membaca semua SMS Anda, termasuk kode OTP.\",\"technical_note\":\"Meminta izin android.permission.READ_SMS\",\"modus\":[\"MOD_APK_UNDANGAN\",\"MOD_APK_KURIR\",\"MOD_APK_TAGIHAN\"]},{\"code\":\"APK_SMS_SEND\",\"category\":\"apk\",\"weight\":0.2,\"override\":false,\"title\":\"Bisa mengirim SMS diam-diam\",\"explanation\":\"Aplikasi ini bisa mengirim SMS tanpa sepengetahuan Anda.\",\"technical_note\":\"Meminta izin android.permission.SEND_SMS\",\"modus\":[\"MOD_APK_UNDANGAN\",\"MOD_APK_KURIR\",\"MOD_APK_TAGIHAN\"]},{\"code\":\"APK_ACCESSIBILITY\",\"category\":\"apk\",\"weight\":0.5,\"override\":false,\"title\":\"Bisa mengendalikan layar\",\"explanation\":\"Aplikasi ini bisa melihat dan mengendalikan layar HP Anda.\",\"technical_note\":\"Memiliki service dengan izin android.permission.BIND_ACCESSIBILITY_SERVICE\",\"modus\":[\"MOD_APK_UNDANGAN\",\"MOD_APK_BANK_PALSU\"]},{\"code\":\"APK_NOTIF_LISTENER\",\"category\":\"apk\",\"weight\":0.45,\"override\":false,\"title\":\"Bisa membaca semua notifikasi\",\"explanation\":\"Aplikasi ini bisa membaca semua notifikasi, termasuk kode OTP.\",\"technical_note\":\"Memiliki service dengan izin android.permission.BIND_NOTIFICATION_LISTENER_SERVICE\",\"modus\":[\"MOD_APK_UNDANGAN\",\"MOD_APK_KURIR\"]},{\"code\":\"APK_DEVICE_ADMIN\",\"category\":\"apk\",\"weight\":0.5,\"override\":false,\"title\":\"Bisa mengunci HP dan sulit dihapus\",\"explanation\":\"Aplikasi ini meminta akses admin perangkat, sehingga bisa mengunci HP dan sulit dihapus.\",\"technical_note\":\"Memiliki receiver dengan izin android.permission.BIND_DEVICE_ADMIN\",\"modus\":[\"MOD_APK_BANK_PALSU\"]},{\"code\":\"APK_OVERLAY\",\"category\":\"apk\",\"weight\":0.3,\"override\":false,\"title\":\"Bisa menampilkan layar palsu\",\"explanation\":\"Aplikasi ini bisa menampilkan layar palsu di atas aplikasi lain, misalnya layar login bank.\",\"technical_note\":\"Meminta izin android.permission.SYSTEM_ALERT_WINDOW\",\"modus\":[\"MOD_APK_BANK_PALSU\"]},{\"code\":\"APK_INSTALL_OTHERS\",\"category\":\"apk\",\"weight\":0.3,\"override\":false,\"title\":\"Bisa memasang aplikasi lain\",\"explanation\":\"Aplikasi ini bisa memasang aplikasi lain ke HP Anda.\",\"technical_note\":\"Meminta izin android.permission.REQUEST_INSTALL_PACKAGES\",\"modus\":[\"MOD_APK_UNDANGAN\",\"MOD_APK_KURIR\"]},{\"code\":\"APK_CONTACTS\",\"category\":\"apk\",\"weight\":0.15,\"override\":false,\"title\":\"Bisa membaca daftar kontak\",\"explanation\":\"Aplikasi ini bisa membaca daftar kontak Anda.\",\"technical_note\":\"Meminta izin android.permission.READ_CONTACTS\",\"modus\":[\"MOD_APK_UNDANGAN\"]},{\"code\":\"APK_PHONE_STATE\",\"category\":\"apk\",\"weight\":0.15,\"override\":false,\"title\":\"Bisa membaca info telepon\",\"explanation\":\"Aplikasi ini bisa membaca info telepon dan riwayat panggilan Anda.\",\"technical_note\":\"Meminta izin android.permission.READ_PHONE_STATE atau READ_CALL_LOG\",\"modus\":[]},{\"code\":\"APK_BOOT\",\"category\":\"apk\",\"weight\":0.1,\"override\":false,\"title\":\"Berjalan otomatis saat HP menyala\",\"explanation\":\"Aplikasi ini langsung berjalan setiap kali HP dinyalakan.\",\"technical_note\":\"Meminta izin android.permission.RECEIVE_BOOT_COMPLETED\",\"modus\":[]},{\"code\":\"APK_DECEPTIVE_NAME\",\"category\":\"apk\",\"weight\":0.4,\"override\":false,\"title\":\"Nama file meniru dokumen\",\"explanation\":\"Nama file dibuat mirip dokumen agar Anda mau membukanya. Dokumen asli tidak berbentuk file aplikasi (APK).\",\"technical_note\":\"Nama file mengandung kata umpan atau ekstensi ganda\",\"modus\":[\"MOD_APK_UNDANGAN\",\"MOD_APK_KURIR\",\"MOD_APK_TAGIHAN\"]},{\"code\":\"APK_RANDOM_PACKAGE\",\"category\":\"apk\",\"weight\":0.2,\"override\":false,\"title\":\"Identitas aplikasi tidak jelas\",\"explanation\":\"Nama paket aplikasi ini berupa huruf acak, tidak seperti aplikasi resmi.\",\"technical_note\":\"Nama paket terdiri dari segmen tanpa huruf vokal\",\"modus\":[]},{\"code\":\"APK_LOW_TARGET_SDK\",\"category\":\"apk\",\"weight\":0.2,\"override\":false,\"title\":\"Dibuat untuk Android lama\",\"explanation\":\"Aplikasi ini dibuat untuk Android versi lama agar izinnya diberikan otomatis tanpa bertanya.\",\"technical_note\":\"targetSdkVersion di bawah 23\",\"modus\":[]},{\"code\":\"APK_BRAND_MISMATCH\",\"category\":\"apk\",\"weight\":0.55,\"override\":false,\"title\":\"Mengaku aplikasi resmi, tetapi bukan\",\"explanation\":\"Aplikasi ini memakai nama merek resmi, tetapi bukan aplikasi asli dari merek tersebut.\",\"technical_note\":\"Label memuat kata merek, nama paket tidak ada di daftar paket resmi\",\"modus\":[\"MOD_APK_BANK_PALSU\"]},{\"code\":\"APK_UNPARSEABLE\",\"category\":\"apk\",\"weight\":0.5,\"override\":false,\"title\":\"File tidak bisa dibaca\",\"explanation\":\"File ini tidak bisa dibaca. File rusak atau sengaja disamarkan, jadi jangan diinstal.\",\"technical_note\":\"PackageManager.getPackageArchiveInfo gagal mengurai berkas\",\"modus\":[]},{\"code\":\"APK_VT_FLAGGED\",\"category\":\"apk\",\"weight\":0.5,\"override\":false,\"title\":\"Ditandai beberapa antivirus\",\"explanation\":\"Beberapa antivirus menandai file ini.\",\"technical_note\":\"VirusTotal: 1–2 mesin mendeteksi\",\"modus\":[]},{\"code\":\"APK_VT_MALICIOUS\",\"category\":\"apk\",\"weight\":1,\"override\":true,\"title\":\"Dideteksi berbahaya oleh banyak antivirus\",\"explanation\":\"Banyak antivirus mendeteksi file ini sebagai berbahaya.\",\"technical_note\":\"VirusTotal: 3 mesin atau lebih mendeteksi\",\"modus\":[]},{\"code\":\"LINK_SAFEBROWSING\",\"category\":\"link\",\"weight\":1,\"override\":true,\"title\":\"Ditandai berbahaya oleh Google\",\"explanation\":\"Google menandai situs ini sebagai berbahaya atau penipuan.\",\"technical_note\":\"Cocok di Google Safe Browsing\",\"modus\":[\"MOD_PHISHING_BANK\"]},{\"code\":\"LINK_TYPOSQUAT\",\"category\":\"link\",\"weight\":0.65,\"override\":false,\"title\":\"Alamat meniru situs resmi\",\"explanation\":\"Alamat situs ini sangat mirip situs resmi, hanya beda satu-dua huruf.\",\"technical_note\":\"Jarak edit ≤ 2 dari domain resmi\",\"modus\":[\"MOD_PHISHING_BANK\"]},{\"code\":\"LINK_BRAND_IMPERSONATION\",\"category\":\"link\",\"weight\":0.6,\"override\":false,\"title\":\"Memakai nama merek, tetapi bukan situs resmi\",\"explanation\":\"Link ini memakai nama bank atau perusahaan, tetapi bukan situs resminya.\",\"technical_note\":\"Kata merek ada di domain yang bukan milik merek\",\"modus\":[\"MOD_PHISHING_BANK\"]},{\"code\":\"LINK_APK_DOWNLOAD\",\"category\":\"link\",\"weight\":0.55,\"override\":false,\"title\":\"Link ini mengunduh aplikasi\",\"explanation\":\"Membuka link ini akan mengunduh file aplikasi (APK).\",\"technical_note\":\"Tujuan akhir berupa berkas .apk\",\"modus\":[\"MOD_APK_UNDANGAN\",\"MOD_APK_KURIR\",\"MOD_APK_BANK_PALSU\"]},{\"code\":\"LINK_HOMOGRAPH\",\"category\":\"link\",\"weight\":0.5,\"override\":false,\"title\":\"Huruf di alamat disamarkan\",\"explanation\":\"Alamat situs memakai huruf yang mirip huruf biasa untuk mengelabui.\",\"technical_note\":\"Domain punycode (xn--)\",\"modus\":[\"MOD_PHISHING_BANK\"]},{\"code\":\"LINK_DOMAIN_VERY_NEW\",\"category\":\"link\",\"weight\":0.45,\"override\":false,\"title\":\"Situs baru dibuat\",\"explanation\":\"Situs ini baru dibuat beberapa hari lalu. Situs penipuan biasanya berumur pendek.\",\"technical_note\":\"Umur domain < 30 hari (RDAP)\",\"modus\":[\"MOD_PHISHING_BANK\"]},{\"code\":\"LINK_DOMAIN_NEW\",\"category\":\"link\",\"weight\":0.2,\"override\":false,\"title\":\"Situs relatif baru\",\"explanation\":\"Situs ini baru dibuat beberapa bulan lalu.\",\"technical_note\":\"Umur domain 30–180 hari (RDAP)\",\"modus\":[\"MOD_PHISHING_BANK\"]},{\"code\":\"LINK_IP_HOST\",\"category\":\"link\",\"weight\":0.4,\"override\":false,\"title\":\"Situs tanpa nama domain\",\"explanation\":\"Link ini memakai angka alamat IP, bukan nama situs biasa.\",\"technical_note\":\"Host berupa alamat IP\",\"modus\":[\"MOD_PHISHING_BANK\"]},{\"code\":\"LINK_FREE_HOSTING_BRAND\",\"category\":\"link\",\"weight\":0.35,\"override\":false,\"title\":\"Halaman gratisan memakai nama merek\",\"explanation\":\"Halaman ini dibuat di layanan gratis, tetapi memakai nama merek resmi.\",\"technical_note\":\"Hosting gratis + kata merek\",\"modus\":[\"MOD_PHISHING_BANK\"]},{\"code\":\"LINK_RISKY_TLD\",\"category\":\"link\",\"weight\":0.2,\"override\":false,\"title\":\"Akhiran alamat sering dipakai penipu\",\"explanation\":\"Akhiran alamat situs ini sering dipakai situs penipuan.\",\"technical_note\":\"TLD masuk daftar berisiko\",\"modus\":[\"MOD_PHISHING_BANK\"]},{\"code\":\"LINK_SHORTENER\",\"category\":\"link\",\"weight\":0.15,\"override\":false,\"title\":\"Tujuan link disembunyikan\",\"explanation\":\"Link ini memakai pemendek link sehingga tujuan aslinya tersembunyi.\",\"technical_note\":\"Layanan pemendek tautan\",\"modus\":[]},{\"code\":\"LINK_LONG_REDIRECT\",\"category\":\"link\",\"weight\":0.15,\"override\":false,\"title\":\"Link berpindah-pindah\",\"explanation\":\"Link ini berpindah ke beberapa alamat sebelum sampai tujuan.\",\"technical_note\":\"Lebih dari 3 redirect\",\"modus\":[]},{\"code\":\"LINK_NO_HTTPS\",\"category\":\"link\",\"weight\":0.15,\"override\":false,\"title\":\"Koneksi tidak aman\",\"explanation\":\"Situs tujuan tidak memakai koneksi aman (HTTPS).\",\"technical_note\":\"Tujuan akhir http://\",\"modus\":[]},{\"code\":\"LINK_CREDENTIAL_PATH\",\"category\":\"link\",\"weight\":0.15,\"override\":false,\"title\":\"Halaman tampak meminta data login\",\"explanation\":\"Alamat halaman berisi kata seperti \\\"login\\\" atau \\\"verifikasi\\\".\",\"technical_note\":\"Path berisi kata login/verifikasi/klaim\",\"modus\":[\"MOD_PHISHING_BANK\"]},{\"code\":\"LINK_UNREACHABLE\",\"category\":\"link\",\"weight\":0.1,\"override\":false,\"title\":\"Situs tidak bisa diperiksa\",\"explanation\":\"Situs ini tidak bisa dibuka saat diperiksa.\",\"technical_note\":\"Gagal terhubung ke host\",\"modus\":[]},{\"code\":\"LINK_LOAN_UNLICENSED\",\"category\":\"link\",\"weight\":0.25,\"override\":false,\"title\":\"Situs pinjaman yang tidak terdaftar di OJK\",\"explanation\":\"Nama situs ini terdengar seperti layanan pinjaman, tetapi bukan situs penyelenggara pinjaman berizin OJK.\",\"technical_note\":\"Kata pinjaman di nama domain, bukan situs di daftar OJK atau merek resmi\",\"modus\":[\"MOD_PINJOL_ILEGAL\"]},{\"code\":\"INFO_OFFICIAL_DOMAIN\",\"category\":\"link\",\"weight\":0,\"override\":false,\"title\":\"Domain resmi\",\"explanation\":\"Alamat ini terdaftar sebagai domain resmi. Tetap waspada, situs resmi pun bisa disalahgunakan.\",\"technical_note\":\"Domain ada di daftar domain resmi merek\",\"modus\":[]},{\"code\":\"TXT_OTP_REQUEST\",\"category\":\"text\",\"weight\":0.6,\"override\":false,\"title\":\"Meminta kode OTP\",\"explanation\":\"Pesan ini meminta kode OTP. Bank dan aplikasi resmi tidak pernah memintanya.\",\"technical_note\":\"Pola permintaan OTP\",\"modus\":[\"MOD_OTP\"]},{\"code\":\"TXT_BANK_FEE_CHANGE\",\"category\":\"text\",\"weight\":0.45,\"override\":false,\"title\":\"Modus perubahan tarif bank\",\"explanation\":\"Pesan ini membahas perubahan tarif transfer bank, modus yang sering dipakai penipu.\",\"technical_note\":\"Pola perubahan tarif\",\"modus\":[\"MOD_TARIF_BANK\"]},{\"code\":\"TXT_JOB_TASK\",\"category\":\"text\",\"weight\":0.4,\"override\":false,\"title\":\"Modus lowongan kerja atau tugas\",\"explanation\":\"Pesan ini menawarkan bayaran untuk tugas ringan seperti like atau subscribe.\",\"technical_note\":\"Pola kerja/tugas berbayar\",\"modus\":[\"MOD_KERJA_TUGAS\"]},{\"code\":\"TXT_PRIZE\",\"category\":\"text\",\"weight\":0.3,\"override\":false,\"title\":\"Menjanjikan hadiah\",\"explanation\":\"Pesan ini menjanjikan hadiah yang tidak pernah Anda ikuti.\",\"technical_note\":\"Pola hadiah/undian\",\"modus\":[\"MOD_HADIAH\"]},{\"code\":\"TXT_FILE_LURE\",\"category\":\"text\",\"weight\":0.35,\"override\":false,\"title\":\"Membujuk membuka file\",\"explanation\":\"Pesan ini membujuk Anda membuka undangan, resi, atau foto.\",\"technical_note\":\"Pola bujukan membuka berkas\",\"modus\":[\"MOD_APK_UNDANGAN\",\"MOD_APK_KURIR\"]},{\"code\":\"TXT_URGENCY\",\"category\":\"text\",\"weight\":0.15,\"override\":false,\"title\":\"Membuat Anda terburu-buru\",\"explanation\":\"Pesan ini mendesak Anda agar cepat bertindak tanpa berpikir.\",\"technical_note\":\"Pola urgensi\",\"modus\":[]},{\"code\":\"TXT_IMPERSONATION\",\"category\":\"text\",\"weight\":0.15,\"override\":false,\"title\":\"Mengaku pihak resmi\",\"explanation\":\"Pengirim mengaku dari bank, kurir, atau instansi.\",\"technical_note\":\"Pola mengaku petugas resmi\",\"modus\":[\"MOD_PHISHING_BANK\"]},{\"code\":\"TXT_TRANSFER_REQUEST\",\"category\":\"text\",\"weight\":0.15,\"override\":false,\"title\":\"Meminta transfer uang\",\"explanation\":\"Pesan ini meminta Anda mentransfer uang.\",\"technical_note\":\"Pola permintaan transfer\",\"modus\":[\"MOD_JUAL_BELI\"]},{\"code\":\"TXT_NEW_NUMBER\",\"category\":\"text\",\"weight\":0.35,\"override\":false,\"title\":\"Mengaku keluarga dengan nomor baru\",\"explanation\":\"Pengirim mengaku keluarga atau teman yang baru ganti nomor. Pastikan dengan menelepon nomor lamanya.\",\"technical_note\":\"Pola \'ini nomor baru aku\'\",\"modus\":[]},{\"code\":\"ID_VERIFIED_REPORTED\",\"category\":\"identifier\",\"weight\":1,\"override\":true,\"title\":\"Sudah dilaporkan banyak orang\",\"explanation\":\"Nomor ini sudah dilaporkan banyak orang dan terverifikasi di CekDulu.\",\"technical_note\":\"Status terverifikasi (≥ 3 pelapor dalam 90 hari)\",\"modus\":[\"MOD_JUAL_BELI\"]},{\"code\":\"ID_REPORTED_2\",\"category\":\"identifier\",\"weight\":0.4,\"override\":false,\"title\":\"Pernah dilaporkan 2 orang\",\"explanation\":\"Nomor ini pernah dilaporkan oleh 2 orang di CekDulu.\",\"technical_note\":\"2 pelapor unik, belum terverifikasi\",\"modus\":[\"MOD_JUAL_BELI\"]},{\"code\":\"ID_REPORTED_1\",\"category\":\"identifier\",\"weight\":0.25,\"override\":false,\"title\":\"Pernah dilaporkan 1 orang\",\"explanation\":\"Nomor ini pernah dilaporkan oleh 1 orang di CekDulu.\",\"technical_note\":\"1 pelapor, belum terverifikasi\",\"modus\":[\"MOD_JUAL_BELI\"]},{\"code\":\"ID_UNDER_REVIEW\",\"category\":\"identifier\",\"weight\":0.1,\"override\":false,\"title\":\"Laporan sedang ditinjau ulang\",\"explanation\":\"Pemilik nomor mengajukan sanggahan dan sedang ditinjau.\",\"technical_note\":\"Ada sanggahan aktif\",\"modus\":[]},{\"code\":\"PHONE_FOREIGN\",\"category\":\"identifier\",\"weight\":0.2,\"override\":false,\"title\":\"Nomor luar negeri\",\"explanation\":\"Nomor ini berasal dari luar negeri.\",\"technical_note\":\"Kode negara selain +62\",\"modus\":[\"MOD_KERJA_TUGAS\"]},{\"code\":\"TXT_UNLICENSED_LENDER\",\"category\":\"text\",\"weight\":0.55,\"override\":false,\"title\":\"Pinjol tidak terdaftar di OJK\",\"explanation\":\"Nama pinjaman ini tidak ditemukan di daftar penyelenggara berizin OJK.\",\"technical_note\":\"Konteks pinjaman + nama tidak ada di daftar OJK\",\"modus\":[\"MOD_PINJOL_ILEGAL\"]},{\"code\":\"TXT_LENDER_LOOKALIKE\",\"category\":\"text\",\"weight\":0.5,\"override\":false,\"title\":\"Meniru nama pinjol resmi\",\"explanation\":\"Nama ini mirip pinjol berizin, tetapi tidak sama. Bisa jadi peniru.\",\"technical_note\":\"Kemiripan nama ≥ 75% tetapi tidak identik\",\"modus\":[\"MOD_PINJOL_ILEGAL\"]},{\"code\":\"INFO_LICENSED_LENDER\",\"category\":\"text\",\"weight\":0,\"override\":false,\"title\":\"Terdaftar di OJK\",\"explanation\":\"Nama ini ada di daftar penyelenggara pinjaman berizin OJK. Tetap baca syaratnya dengan teliti.\",\"technical_note\":\"Cocok dengan daftar pinjol berizin\",\"modus\":[]}],\"combos\":[{\"code\":\"COMBO_OTP_STEALER\",\"weight\":0.85,\"title\":\"Pola pencuri kode OTP\",\"explanation\":\"Aplikasi ini bisa membaca SMS sekaligus melihat layar atau notifikasi. Pola ini dipakai untuk mencuri kode OTP bank.\",\"all_of\":[[\"APK_SMS_RECEIVE\",\"APK_SMS_READ\"],[\"APK_ACCESSIBILITY\",\"APK_NOTIF_LISTENER\"]],\"modus\":[\"MOD_APK_UNDANGAN\",\"MOD_APK_KURIR\"]},{\"code\":\"COMBO_LURE_APK\",\"weight\":0.8,\"title\":\"File umpan yang mencuri SMS\",\"explanation\":\"Nama file meniru dokumen, padahal isinya aplikasi yang bisa membaca SMS Anda.\",\"all_of\":[[\"APK_DECEPTIVE_NAME\"],[\"APK_SMS_RECEIVE\",\"APK_SMS_READ\",\"APK_SMS_SEND\"]],\"modus\":[\"MOD_APK_UNDANGAN\",\"MOD_APK_KURIR\",\"MOD_APK_TAGIHAN\"]},{\"code\":\"COMBO_FAKE_BRAND_APP\",\"weight\":0.8,\"title\":\"Pola aplikasi bank palsu\",\"explanation\":\"Aplikasi ini meniru merek resmi dan bisa mengendalikan atau menutupi layar Anda.\",\"all_of\":[[\"APK_BRAND_MISMATCH\"],[\"APK_ACCESSIBILITY\",\"APK_OVERLAY\"]],\"modus\":[\"MOD_APK_BANK_PALSU\"]},{\"code\":\"COMBO_FRESH_PHISH\",\"weight\":0.85,\"title\":\"Pola situs bank palsu\",\"explanation\":\"Link ini meniru merek resmi dan situsnya baru dibuat. Pola ini khas phishing.\",\"all_of\":[[\"LINK_BRAND_IMPERSONATION\",\"LINK_TYPOSQUAT\"],[\"LINK_DOMAIN_VERY_NEW\",\"LINK_DOMAIN_NEW\"]],\"modus\":[\"MOD_PHISHING_BANK\"]},{\"code\":\"COMBO_LINK_TO_APK\",\"weight\":0.8,\"title\":\"Link penyebar aplikasi\",\"explanation\":\"Pesan membujuk Anda membuka sesuatu, dan link-nya mengunduh aplikasi.\",\"all_of\":[[\"LINK_APK_DOWNLOAD\"],[\"TXT_FILE_LURE\",\"TXT_IMPERSONATION\"]],\"modus\":[\"MOD_APK_UNDANGAN\",\"MOD_APK_KURIR\"]},{\"code\":\"COMBO_OTP_SOCIAL\",\"weight\":0.8,\"title\":\"Rekayasa sosial meminta OTP\",\"explanation\":\"Pesan meminta kode OTP sambil mendesak atau mengaku petugas resmi.\",\"all_of\":[[\"TXT_OTP_REQUEST\"],[\"TXT_URGENCY\",\"TXT_IMPERSONATION\"]],\"modus\":[\"MOD_OTP\"]},{\"code\":\"COMBO_PAY_REPORTED\",\"weight\":0.7,\"title\":\"Meminta transfer ke nomor yang pernah dilaporkan\",\"explanation\":\"Pesan meminta transfer, dan nomor tujuannya pernah dilaporkan orang lain.\",\"all_of\":[[\"TXT_TRANSFER_REQUEST\"],[\"ID_REPORTED_1\",\"ID_REPORTED_2\",\"ID_VERIFIED_REPORTED\"]],\"modus\":[\"MOD_JUAL_BELI\"]},{\"code\":\"COMBO_FEE_CHANGE\",\"weight\":0.8,\"title\":\"Pola penipuan tarif bank\",\"explanation\":\"Pesan mengabarkan perubahan tarif bank sambil mendesak Anda. Bank tidak meminta persetujuan tarif lewat chat atau link.\",\"all_of\":[[\"TXT_BANK_FEE_CHANGE\"],[\"TXT_URGENCY\",\"TXT_IMPERSONATION\",\"LINK_RISKY_TLD\",\"LINK_SHORTENER\",\"LINK_BRAND_IMPERSONATION\"]],\"modus\":[\"MOD_TARIF_BANK\"]},{\"code\":\"COMBO_PRIZE_FEE\",\"weight\":0.8,\"title\":\"Hadiah yang meminta biaya\",\"explanation\":\"Pesan mengabarkan hadiah lalu meminta transfer atau mendesak Anda menghubungi \'admin\'. Hadiah asli tidak meminta biaya.\",\"all_of\":[[\"TXT_PRIZE\"],[\"TXT_TRANSFER_REQUEST\",\"TXT_URGENCY\",\"TXT_IMPERSONATION\"]],\"modus\":[\"MOD_HADIAH\"]},{\"code\":\"COMBO_NEW_NUMBER_MONEY\",\"weight\":0.75,\"title\":\"Mengaku keluarga lalu minta uang\",\"explanation\":\"Pengirim mengaku keluarga dengan nomor baru lalu meminta uang. Telepon nomor lamanya sebelum mengirim apa pun.\",\"all_of\":[[\"TXT_NEW_NUMBER\"],[\"TXT_TRANSFER_REQUEST\"]],\"modus\":[]},{\"code\":\"COMBO_IP_LOGIN\",\"weight\":0.8,\"title\":\"Halaman masuk di alamat IP\",\"explanation\":\"Link ini membuka halaman masuk (login) di alamat angka, bukan situs resmi. Pola ini khas phishing.\",\"all_of\":[[\"LINK_IP_HOST\"],[\"LINK_CREDENTIAL_PATH\"]],\"modus\":[\"MOD_PHISHING_BANK\"]},{\"code\":\"COMBO_APK_FROM_NEW_SITE\",\"weight\":0.8,\"title\":\"Aplikasi dari situs baru\",\"explanation\":\"Link ini mengunduh aplikasi dari situs yang baru dibuat atau berdomain murah. Pasang aplikasi hanya dari Play Store.\",\"all_of\":[[\"LINK_APK_DOWNLOAD\"],[\"LINK_DOMAIN_VERY_NEW\",\"LINK_DOMAIN_NEW\",\"LINK_RISKY_TLD\"]],\"modus\":[\"MOD_APK_UNDANGAN\",\"MOD_APK_KURIR\"]},{\"code\":\"COMBO_LOAN_NEW_SITE\",\"weight\":0.6,\"title\":\"Situs pinjol ilegal\",\"explanation\":\"Situs pinjaman ini tidak terdaftar di OJK dan baru dibuat atau berdomain murah. Pinjol ilegal sering menyalahgunakan data dan menagih dengan ancaman. Pinjam hanya dari penyelenggara berizin OJK.\",\"all_of\":[[\"LINK_LOAN_UNLICENSED\"],[\"LINK_DOMAIN_VERY_NEW\",\"LINK_RISKY_TLD\"]],\"modus\":[\"MOD_PINJOL_ILEGAL\"]}],\"keyword_lists\":{\"lure_keywords\":[\"undangan\",\"resi\",\"paket\",\"tilang\",\"surat\",\"tagihan\",\"foto\",\"dokumen\",\"bpjs\",\"pajak\"],\"risky_tlds\":[\"xyz\",\"top\",\"icu\",\"click\",\"buzz\",\"rest\",\"cfd\",\"sbs\",\"lol\",\"monster\",\"cyou\",\"info\"],\"url_shorteners\":[\"bit.ly\",\"s.id\",\"tinyurl.com\",\"t.co\",\"cutt.ly\",\"is.gd\",\"shorturl.at\",\"rb.gy\",\"ow.ly\",\"t.ly\",\"lnk.bio\"],\"free_hosting_domains\":[\"blogspot.com\",\"weebly.com\",\"wixsite.com\",\"000webhostapp.com\",\"github.io\",\"netlify.app\",\"vercel.app\",\"pages.dev\",\"web.app\",\"firebaseapp.com\",\"glitch.me\",\"framer.website\"],\"loan_domain_keywords\":[\"pinjol\",\"pinjam\",\"kredit\",\"dana\",\"cair\",\"tunai\"],\"credential_path_keywords\":[\"login\",\"signin\",\"verifikasi\",\"verify\",\"update-data\",\"klaim\",\"claim\",\"otp\",\"aktivasi\"],\"lending_context_keywords\":[\"pinjaman\",\"pinjol\",\"dana cair\",\"cair cepat\",\"limit kredit\",\"limit pinjaman\",\"tenor\",\"bunga rendah\",\"tanpa jaminan\",\"pinjam uang\",\"kredit tunai\",\"pencairan\"],\"account_context_keywords\":[\"rek\",\"rekening\",\"norek\",\"no. rek\",\"a.n\",\"a/n\",\"atas nama\",\"transfer ke\",\"tf ke\",\"va\",\"virtual account\"]},\"lure_modus\":{\"undangan\":\"MOD_APK_UNDANGAN\",\"foto\":\"MOD_APK_UNDANGAN\",\"resi\":\"MOD_APK_KURIR\",\"paket\":\"MOD_APK_KURIR\",\"tilang\":\"MOD_APK_TAGIHAN\",\"surat\":\"MOD_APK_TAGIHAN\",\"tagihan\":\"MOD_APK_TAGIHAN\",\"dokumen\":\"MOD_APK_TAGIHAN\",\"bpjs\":\"MOD_APK_TAGIHAN\",\"pajak\":\"MOD_APK_TAGIHAN\"},\"brands\":[{\"name\":\"BCA\",\"category\":\"bank\",\"keywords\":[\"bca\",\"klikbca\"],\"official_domains\":[\"bca.co.id\",\"klikbca.com\"],\"official_packages\":[\"com.bca\"]},{\"name\":\"BRI\",\"category\":\"bank\",\"keywords\":[\"bri\",\"brimo\"],\"official_domains\":[\"bri.co.id\"],\"official_packages\":[\"id.co.bri.brimo\"]},{\"name\":\"Bank Mandiri\",\"category\":\"bank\",\"keywords\":[\"mandiri\",\"livin\"],\"official_domains\":[\"bankmandiri.co.id\"],\"official_packages\":[\"id.bmri.livin\"]},{\"name\":\"BNI\",\"category\":\"bank\",\"keywords\":[\"bni\",\"wondr\"],\"official_domains\":[\"bni.co.id\"],\"official_packages\":[\"src.com.bni\",\"id.bni.wondr\"]},{\"name\":\"DANA\",\"category\":\"ewallet\",\"keywords\":[\"dana\"],\"official_domains\":[\"dana.id\"],\"official_packages\":[\"id.dana\"]},{\"name\":\"OVO\",\"category\":\"ewallet\",\"keywords\":[\"ovo\"],\"official_domains\":[\"ovo.id\"],\"official_packages\":[\"ovo.id\"]},{\"name\":\"Gojek\",\"category\":\"ewallet\",\"keywords\":[\"gojek\",\"gopay\"],\"official_domains\":[\"gojek.com\",\"gopay.co.id\"],\"official_packages\":[\"com.gojek.app\",\"com.gojek.gopay\"]},{\"name\":\"Shopee\",\"category\":\"marketplace\",\"keywords\":[\"shopee\"],\"official_domains\":[\"shopee.co.id\"],\"official_packages\":[\"com.shopee.id\"]},{\"name\":\"Tokopedia\",\"category\":\"marketplace\",\"keywords\":[\"tokopedia\"],\"official_domains\":[\"tokopedia.com\"],\"official_packages\":[\"com.tokopedia.tkpd\"]}],\"modus\":[{\"code\":\"MOD_APK_UNDANGAN\",\"title\":\"APK berkedok undangan pernikahan\",\"summary\":\"File aplikasi dikirim lewat WhatsApp seolah undangan atau foto, lalu mencuri SMS dan kode OTP.\",\"characteristics\":\"Dikirim lewat WhatsApp dari nomor tak dikenal.\\nNama file seperti \\\"Undangan Pernikahan.apk\\\" atau \\\"Foto Kondangan.apk\\\".\\nMeminta Anda membuka atau menginstal file.\",\"prevention\":\"Undangan asli berupa gambar, PDF, atau link, bukan file .apk.\\nJangan instal aplikasi di luar Play Store.\\nTanyakan langsung ke pengirim lewat telepon.\",\"if_victim\":\"Matikan internet, hapus aplikasinya, lalu hubungi bank lewat nomor resmi untuk memblokir m-banking.\\nGanti PIN dan kata sandi dari HP lain.\",\"example_message\":\"Assalamualaikum, mohon kehadirannya di acara pernikahan kami. Undangan_Pernikahan.apk\"},{\"code\":\"MOD_APK_KURIR\",\"title\":\"APK berkedok resi atau paket kurir\",\"summary\":\"File aplikasi dikirim seolah bukti resi pengiriman, lalu mencuri SMS dan kode OTP.\",\"characteristics\":\"Mengaku kurir dan menyebut paket Anda tertahan.\\nMengirim file \\\"Resi\\\" atau \\\"Cek Paket\\\" berakhiran .apk.\",\"prevention\":\"Lacak paket hanya di aplikasi atau situs resmi kurir.\\nResi asli berupa nomor, bukan file aplikasi.\",\"if_victim\":\"Matikan internet, hapus aplikasinya, hubungi bank lewat nomor resmi, ganti PIN dan kata sandi.\",\"example_message\":\"Paket Anda tertahan karena alamat kurang jelas. Silakan cek foto resi: Resi_JNT.apk\"},{\"code\":\"MOD_APK_TAGIHAN\",\"title\":\"APK berkedok surat tilang atau tagihan\",\"summary\":\"File aplikasi dikirim seolah surat tilang, tagihan, pajak, atau BPJS agar Anda panik dan membukanya.\",\"characteristics\":\"Mengaku polisi, kantor pajak, PLN, atau BPJS.\\nMengirim \\\"surat tilang\\\" atau \\\"tagihan\\\" berakhiran .apk dan membuat Anda panik.\",\"prevention\":\"Surat tilang elektronik dikirim lewat situs resmi, bukan file aplikasi di WhatsApp.\\nCek tagihan langsung di aplikasi atau situs resmi instansi.\",\"if_victim\":\"Matikan internet, hapus aplikasinya, hubungi bank lewat nomor resmi, ganti PIN dan kata sandi.\",\"example_message\":\"Anda terkena tilang elektronik. Lihat bukti pelanggaran: Surat_Tilang.apk\"},{\"code\":\"MOD_APK_BANK_PALSU\",\"title\":\"Aplikasi bank atau instansi palsu\",\"summary\":\"Aplikasi meniru bank atau instansi resmi untuk mencuri data login dan mengambil alih akun.\",\"characteristics\":\"Aplikasi memakai nama dan logo bank, tetapi didapat dari link atau file kiriman.\\nMeminta izin aksesibilitas atau tampil di atas aplikasi lain.\",\"prevention\":\"Pasang aplikasi bank hanya dari Play Store, cek nama pengembangnya.\\nBank tidak pernah mengirim aplikasi lewat WhatsApp.\",\"if_victim\":\"Hapus aplikasinya, hubungi bank lewat nomor resmi, blokir m-banking, dan ganti PIN.\",\"example_message\":\"Pembaruan BCA Mobile versi terbaru wajib diinstal hari ini. Unduh: bca-update.apk\"},{\"code\":\"MOD_PHISHING_BANK\",\"title\":\"Situs login bank atau e-wallet palsu\",\"summary\":\"Link menuju halaman yang meniru bank atau e-wallet untuk mencuri data login.\",\"characteristics\":\"Link menuju halaman login yang mirip situs bank atau e-wallet.\\nAlamat situsnya berbeda tipis dari yang resmi, atau baru dibuat.\",\"prevention\":\"Ketik sendiri alamat situs resmi atau pakai aplikasinya.\\nPerhatikan ejaan alamat sebelum mengisi data.\",\"if_victim\":\"Segera ganti kata sandi dan PIN, lalu hubungi bank lewat nomor resmi.\",\"example_message\":\"Akun Anda akan diblokir. Verifikasi data di klikbcca-verifikasi.xyz/login\"},{\"code\":\"MOD_TARIF_BANK\",\"title\":\"Perubahan tarif transfer bank\",\"summary\":\"Pesan mengaku dari bank dan meminta Anda memilih tarif baru lewat link palsu.\",\"characteristics\":\"Mengaku dari bank dan menyebut tarif transfer berubah.\\nMeminta Anda memilih tarif lama atau baru lewat link.\",\"prevention\":\"Bank mengumumkan perubahan tarif di aplikasi dan situs resmi, bukan lewat chat pribadi.\",\"if_victim\":\"Jangan isi apa pun di link itu. Jika sudah mengisi, ganti PIN dan hubungi bank.\",\"example_message\":\"Mulai besok tarif transfer menjadi Rp150.000/bulan. Pilih tarif lama di link berikut.\"},{\"code\":\"MOD_HADIAH\",\"title\":\"Undian atau hadiah palsu\",\"summary\":\"Pesan menyatakan Anda menang hadiah yang tidak pernah Anda ikuti.\",\"characteristics\":\"Menyatakan Anda menang undian yang tidak pernah Anda ikuti.\\nMeminta biaya pajak atau administrasi lebih dulu.\",\"prevention\":\"Undian resmi tidak meminta biaya di depan.\\nCek pengumuman di akun resmi penyelenggara.\",\"if_victim\":\"Jangan transfer apa pun. Simpan bukti dan laporkan nomornya.\",\"example_message\":\"Selamat! Nomor Anda memenangkan mobil. Transfer biaya pajak Rp2.500.000 untuk klaim.\"},{\"code\":\"MOD_OTP\",\"title\":\"Permintaan kode OTP\",\"summary\":\"Seseorang meminta kode OTP Anda. Bank dan aplikasi resmi tidak pernah memintanya.\",\"characteristics\":\"Meminta kode OTP atau kode verifikasi yang masuk ke HP Anda.\\nMengaku petugas bank, kurir, atau teman.\",\"prevention\":\"Kode OTP hanya untuk Anda. Tidak ada petugas resmi yang memintanya.\",\"if_victim\":\"Segera hubungi penyedia layanan untuk memblokir akun, lalu ganti kata sandi.\",\"example_message\":\"Maaf kode OTP saya terkirim ke nomor Anda, tolong kirimkan kodenya ya.\"},{\"code\":\"MOD_PINJOL_ILEGAL\",\"title\":\"Pinjaman online ilegal\",\"summary\":\"Tawaran pinjaman cepat cair dari pihak yang tidak terdaftar di OJK.\",\"characteristics\":\"Menawarkan pinjaman cepat cair tanpa syarat.\\nMeminta akses kontak dan galeri, atau biaya di depan.\\nNamanya tidak ada di daftar OJK.\",\"prevention\":\"Cek nama penyelenggara di daftar resmi OJK sebelum meminjam.\\nJangan beri akses kontak dan galeri.\",\"if_victim\":\"Jangan bayar biaya apa pun. Laporkan ke OJK (157) dan simpan bukti ancaman bila ada.\",\"example_message\":\"Pinjaman Rp10 juta cair 5 menit tanpa jaminan! Download aplikasi DanaKilat sekarang.\"},{\"code\":\"MOD_KERJA_TUGAS\",\"title\":\"Lowongan kerja atau tugas palsu\",\"summary\":\"Tawaran dibayar untuk like atau tugas harian, lalu diminta setor uang.\",\"characteristics\":\"Menawarkan gaji dari like, subscribe, atau ulasan.\\nAwalnya dibayar kecil, lalu diminta setor uang untuk \\\"tugas premium\\\".\",\"prevention\":\"Pekerjaan asli tidak meminta Anda menyetor uang.\",\"if_victim\":\"Berhenti menyetor, simpan bukti, dan laporkan rekening tujuannya.\",\"example_message\":\"Kerja paruh waktu dari HP: like dan subscribe dibayar Rp50.000 per tugas.\"},{\"code\":\"MOD_JUAL_BELI\",\"title\":\"Penipuan jual-beli online\",\"summary\":\"Penjual meminta transfer di luar platform lalu barang tidak pernah dikirim.\",\"characteristics\":\"Harga jauh di bawah pasaran.\\nMeminta transfer di luar marketplace atau DP dulu.\",\"prevention\":\"Bayar lewat fitur pembayaran marketplace atau rekening bersama.\\nCek nomor rekening penjual sebelum transfer.\",\"if_victim\":\"Hubungi bank Anda untuk memblokir rekening tujuan dan laporkan ke CekRekening.id.\",\"example_message\":\"HP masih segel, harga miring. DP dulu 50% ke rek BCA a.n. Toko Murah ya kak.\"}],\"text_patterns\":[{\"signal\":\"TXT_OTP_REQUEST\",\"patterns\":[\"(kirim|sebut|bagi|kasih|beri|info|fotokan|screenshot)(kan|in)?\\\\s+(\\\\w+\\\\s+){0,3}(kode\\\\s+)?(otp|verifikasi|aktivasi)\\\\b\",\"\\\\b(otp|kode verifikasi)\\\\s+yang\\\\s+(masuk|kami kirim|diterima)\",\"(kode\\\\s+)?(otp|verifikasi)\\\\s+(yang\\\\s+)?masuk\\\\s+ke\\\\s+(hp|nomor|sms)\",\"(kirim|kasih|beri|sebut|fotokan)(kan|in)?\\\\s+kode(nya)?\\\\b(?!\\\\s+pos)\"]},{\"signal\":\"TXT_BANK_FEE_CHANGE\",\"patterns\":[\"tarif\\\\s+(transfer|transaksi)\\\\s+(baru|berubah|naik)\",\"(perubahan|penyesuaian)\\\\s+tarif\",\"tarif\\\\s+(lama|baru)\\\\s+(atau|/)\"]},{\"signal\":\"TXT_JOB_TASK\",\"patterns\":[\"\\\\b(like|subscribe|follow)\\\\s+(dan|&|\\\\+)\\\\s+(like|subscribe|follow)\",\"tugas\\\\s+harian\",\"komisi\\\\s+(per|setiap)\\\\s+tugas\",\"dibayar\\\\s+(per|setiap)\\\\s+(tugas|like|video)\",\"kerja\\\\s+(paruh\\\\s+waktu|part\\\\s*-?\\\\s*time)\"]},{\"signal\":\"TXT_PRIZE\",\"patterns\":[\"selamat[\\\\s,!]+(anda|nomor\\\\s+anda|kamu)\\\\s+(terpilih|mendapat|memenangkan|menang)\",\"pemenang\\\\s+(undian|hadiah|program|giveaway)\",\"(memenangkan|mendapatkan)\\\\s+hadiah\"]},{\"signal\":\"TXT_FILE_LURE\",\"patterns\":[\"(buka|cek|lihat|klik|download|unduh)\\\\s+(file\\\\s+)?(undangan|resi|foto|surat|tagihan|dokumen|paket)\"]},{\"signal\":\"TXT_URGENCY\",\"patterns\":[\"\\\\bsegera\\\\b\",\"1\\\\s*x\\\\s*24\\\\s*jam\",\"akan\\\\s+(di)?(blokir|nonaktifkan|tutup|hangus)\",\"batas\\\\s+waktu\",\"hari\\\\s+ini\\\\s+juga\",\"(cuma|hanya)\\\\s+hari\\\\s+ini\",\"paling\\\\s+lambat\"]},{\"signal\":\"TXT_IMPERSONATION\",\"patterns\":[\"(kami|saya)\\\\s+(dari|petugas|admin|cs|customer\\\\s+service)\\\\s+(bank|bca|bri|mandiri|bni|jne|j&t|jnt|pos\\\\s+indonesia|polri|polisi|kantor\\\\s+pajak|bpjs|ojk|shopee|tokopedia)\",\"\\\\b(cs|customer\\\\s+service|admin)\\\\s+resmi\\\\b\"]},{\"signal\":\"TXT_TRANSFER_REQUEST\",\"patterns\":[\"transfer\\\\s+(ke|dulu|sekarang)\",\"\\\\b(dp|uang\\\\s+muka)\\\\s+dulu\",\"kirim(kan)?\\\\s+(uang|dana)\",\"ke\\\\s+rekening\\\\s+(berikut|ini|a\\\\.?\\\\s?n\\\\.?)\"]},{\"signal\":\"TXT_NEW_NUMBER\",\"patterns\":[\"\\\\bini\\\\s+(nomor|no\\\\.?|nomer)\\\\s+(baru|wa\\\\s+baru)\\\\s+(aku|saya|ku|mama|papa|ibu|bapak)\",\"\\\\b(hp|nomor)\\\\s+(lama|yang\\\\s+lama)\\\\s+(aku|saya)?\\\\s*(rusak|hilang|mati)\"]}],\"institutions\":[{\"code\":\"014\",\"name\":\"PT Bank Central Asia Tbk\",\"short_name\":\"BCA\",\"type\":\"bank\",\"account_length\":{\"min\":10,\"max\":10},\"ocr_keywords\":[\"bca\",\"bank central asia\"]},{\"code\":\"002\",\"name\":\"PT Bank Rakyat Indonesia (Persero) Tbk\",\"short_name\":\"BRI\",\"type\":\"bank\",\"account_length\":{\"min\":15,\"max\":15},\"ocr_keywords\":[\"bri\",\"bank rakyat indonesia\",\"brimo\"]},{\"code\":\"008\",\"name\":\"PT Bank Mandiri (Persero) Tbk\",\"short_name\":\"Mandiri\",\"type\":\"bank\",\"account_length\":{\"min\":13,\"max\":13},\"ocr_keywords\":[\"mandiri\",\"bank mandiri\",\"livin\"]},{\"code\":\"009\",\"name\":\"PT Bank Negara Indonesia (Persero) Tbk\",\"short_name\":\"BNI\",\"type\":\"bank\",\"account_length\":{\"min\":10,\"max\":10},\"ocr_keywords\":[\"bni\",\"bank negara indonesia\"]},{\"code\":\"451\",\"name\":\"PT Bank Syariah Indonesia Tbk\",\"short_name\":\"BSI\",\"type\":\"bank\",\"account_length\":{\"min\":10,\"max\":16},\"ocr_keywords\":[\"bsi\",\"bank syariah indonesia\"]},{\"code\":\"022\",\"name\":\"PT Bank CIMB Niaga Tbk\",\"short_name\":\"CIMB Niaga\",\"type\":\"bank\",\"account_length\":{\"min\":13,\"max\":13},\"ocr_keywords\":[\"cimb\",\"cimb niaga\"]},{\"code\":\"013\",\"name\":\"PT Bank Permata Tbk\",\"short_name\":\"Permata\",\"type\":\"bank\",\"account_length\":{\"min\":10,\"max\":10},\"ocr_keywords\":[\"permata\",\"bank permata\"]},{\"code\":\"011\",\"name\":\"PT Bank Danamon Indonesia Tbk\",\"short_name\":\"Danamon\",\"type\":\"bank\",\"account_length\":{\"min\":10,\"max\":10},\"ocr_keywords\":[\"danamon\"]},{\"code\":\"200\",\"name\":\"PT Bank Tabungan Negara (Persero) Tbk\",\"short_name\":\"BTN\",\"type\":\"bank\",\"account_length\":{\"min\":10,\"max\":16},\"ocr_keywords\":[\"btn\",\"bank tabungan negara\"]},{\"code\":\"542\",\"name\":\"PT Bank Jago Tbk\",\"short_name\":\"Bank Jago\",\"type\":\"bank\",\"account_length\":{\"min\":12,\"max\":12},\"ocr_keywords\":[\"jago\",\"bank jago\"]},{\"code\":\"535\",\"name\":\"PT Bank Seabank Indonesia\",\"short_name\":\"SeaBank\",\"type\":\"bank\",\"account_length\":{\"min\":12,\"max\":16},\"ocr_keywords\":[\"seabank\"]},{\"code\":\"028\",\"name\":\"PT Bank OCBC NISP Tbk\",\"short_name\":\"OCBC\",\"type\":\"bank\",\"account_length\":{\"min\":12,\"max\":12},\"ocr_keywords\":[\"ocbc\",\"ocbc nisp\"]},{\"code\":\"EW_DANA\",\"name\":\"DANA\",\"short_name\":\"DANA\",\"type\":\"ewallet\",\"account_length\":null,\"ocr_keywords\":[\"dana\"]},{\"code\":\"EW_OVO\",\"name\":\"OVO\",\"short_name\":\"OVO\",\"type\":\"ewallet\",\"account_length\":null,\"ocr_keywords\":[\"ovo\"]},{\"code\":\"EW_GOPAY\",\"name\":\"GoPay\",\"short_name\":\"GoPay\",\"type\":\"ewallet\",\"account_length\":null,\"ocr_keywords\":[\"gopay\",\"go-pay\"]},{\"code\":\"EW_SHOPEE\",\"name\":\"ShopeePay\",\"short_name\":\"ShopeePay\",\"type\":\"ewallet\",\"account_length\":null,\"ocr_keywords\":[\"shopeepay\",\"shopee pay\"]},{\"code\":\"EW_LINKAJA\",\"name\":\"LinkAja\",\"short_name\":\"LinkAja\",\"type\":\"ewallet\",\"account_length\":null,\"ocr_keywords\":[\"linkaja\",\"link aja\"]}],\"lenders\":{\"source_date\":\"2026-08-14\",\"sample\":false,\"source\":\"OJK, Direktori LPBBTI Agustus 2026 (Perusahaan Fintech Lending Berizin per 14 Agustus 2026)\",\"source_url\":\"https://www.ojk.go.id/id/kanal/iknb/data-dan-statistik/direktori/fintech/Pages/Direktori-LPBBTI-Agustus-2026.aspx\",\"items\":[{\"name\":\"Danamas\",\"company_name\":\"PT Pasar Dana Pinjaman\",\"status\":\"berizin\",\"website\":\"https://p2p.danamas.co.id/\"},{\"name\":\"Amartha\",\"company_name\":\"PT Amartha Mikro Fintek\",\"status\":\"berizin\",\"website\":\"https://amartha.com/\"},{\"name\":\"Dompet Kilat\",\"company_name\":\"PT Indo Fin Tek\",\"status\":\"berizin\",\"website\":\"https://dompetkilat.co.id/\"},{\"name\":\"Boost\",\"company_name\":\"PT Creative Mobile Adventure\",\"status\":\"berizin\",\"website\":\"https://www.myboost.co.id\"},{\"name\":\"Tokomodal\",\"company_name\":\"PT Toko Modal Mitra Usaha\",\"status\":\"berizin\",\"website\":\"https://www.tokomodal.co.id/\"},{\"name\":\"Modalku\",\"company_name\":\"PT Mitrausaha Indonesia Grup\",\"status\":\"berizin\",\"website\":\"https://modalku.co.id/\"},{\"name\":\"KTA Kilat\",\"company_name\":\"PT Pendanaan Teknologi Nusa\",\"status\":\"berizin\",\"website\":\"https://www.pendanaan.com/\"},{\"name\":\"Kredit Pintar\",\"company_name\":\"PT Kredit Pintar Indonesia\",\"status\":\"berizin\",\"website\":\"https://www.kreditpintar.com/\"},{\"name\":\"Finmas\",\"company_name\":\"PT Oriente Mas Sejahtera\",\"status\":\"berizin\",\"website\":\"www.finmas.co.id\"},{\"name\":\"KlikA2C\",\"company_name\":\"PT Aman Cermat Cepat\",\"status\":\"berizin\",\"website\":\"https://klika2c.co.id\"},{\"name\":\"Akseleran\",\"company_name\":\"PT Akseleran Keuangan Inklusif Indonesia\",\"status\":\"berizin\",\"website\":\"https://www.akseleran.co.id/\"},{\"name\":\"Ammana\",\"company_name\":\"PT Ammana Fintek Syariah\",\"status\":\"berizin\",\"website\":\"https://ammana.id/\"},{\"name\":\"PinjamanGo\",\"company_name\":\"PT Dana Pinjaman Inklusif\",\"status\":\"berizin\",\"website\":\"https://pinjamango.co.id\"},{\"name\":\"KoinP2P\",\"company_name\":\"PT Lunaria Annua Teknologi\",\"status\":\"berizin\",\"website\":\"https://koinp2p.com/\"},{\"name\":\"Pohondana\",\"company_name\":\"PT Pohon Dana Indonesia\",\"status\":\"berizin\",\"website\":\"https://pohondana.id/\"},{\"name\":\"Mekar\",\"company_name\":\"PT Mekar InvestamaTeknologi\",\"status\":\"berizin\",\"website\":\"https://mekar.id\"},{\"name\":\"AdaKami\",\"company_name\":\"PT Pembiayaan Digital Indonesia\",\"status\":\"berizin\",\"website\":\"https://www.adakami.id/\"},{\"name\":\"Esta Kapital\",\"company_name\":\"PT Esta Kapital Fintek\",\"status\":\"berizin\",\"website\":\"www.estakapital.co.id\"},{\"name\":\"KreditPro\",\"company_name\":\"PT Tri Digi Fin\",\"status\":\"berizin\",\"website\":\"www.kreditpro.id\"},{\"name\":\"FINTAG\",\"company_name\":\"PT Fintegra Homido Indonesia\",\"status\":\"berizin\",\"website\":\"https://fintag.id\"},{\"name\":\"RupiahCepat\",\"company_name\":\"PT Kredit Utama Fintech Indonesia\",\"status\":\"berizin\",\"website\":\"https://www.rupiahcepat.co.id/\"},{\"name\":\"Crowdo\",\"company_name\":\"PT Mediator Komunitas Indonesia\",\"status\":\"berizin\",\"website\":\"https://crowdo.co.id/\"},{\"name\":\"Indodana\",\"company_name\":\"PT Artha Dana Teknologi\",\"status\":\"berizin\",\"website\":\"https://www.indodanafintech.id\"},{\"name\":\"JULO\",\"company_name\":\"PT JULO Teknologi Finansial\",\"status\":\"berizin\",\"website\":\"https://www.julo.co.id/\"},{\"name\":\"Pinjamin\",\"company_name\":\"PT Progo Puncak Group\",\"status\":\"berizin\",\"website\":\"https://pinjamwinwin.com/\"},{\"name\":\"DanaKredi\",\"company_name\":\"PT Pindar Berbagi Bersama\",\"status\":\"berizin\",\"website\":\"https://www.danakredi.com/\"},{\"name\":\"OVO Finansial\",\"company_name\":\"PT Indonusa Bara Sejahtera\",\"status\":\"berizin\",\"website\":\"https://ovofinansial.com\"},{\"name\":\"PinjamModal\",\"company_name\":\"PT Finansial Integrasi Teknologi\",\"status\":\"berizin\",\"website\":\"https://pinjammodal.id/\"},{\"name\":\"Alami\",\"company_name\":\"PT Alami Fintek Sharia\",\"status\":\"berizin\",\"website\":\"https://alamisharia.co.id/\"},{\"name\":\"AwanTunai\",\"company_name\":\"PT Simplefi Teknologi Indonesia\",\"status\":\"berizin\",\"website\":\"https://awantunai.co.id/\"},{\"name\":\"BantuFazz\",\"company_name\":\"PT Dana Kini Indonesia\",\"status\":\"berizin\",\"website\":\"www.bantufazz.id\"},{\"name\":\"Singa\",\"company_name\":\"PT Abadi Sejahtera Finansindo\",\"status\":\"berizin\",\"website\":\"https://singa.id/\"},{\"name\":\"Danamerdeka\",\"company_name\":\"PT Intekno Raya\",\"status\":\"berizin\",\"website\":\"https://danamerdeka.co.id\"},{\"name\":\"Easycash\",\"company_name\":\"PT Indonesia Fintopia Technology\",\"status\":\"berizin\",\"website\":\"https://www.easycash.id/\"},{\"name\":\"Pinjamyuk\",\"company_name\":\"PT Kuaikuai Tech Indonesia\",\"status\":\"berizin\",\"website\":\"https://www.pinjamyuk.co.id/\"},{\"name\":\"Finplus\",\"company_name\":\"PT Rezeki Bersama Teknologi\",\"status\":\"berizin\",\"website\":\"https://finplus.co.id/\"},{\"name\":\"Uangme\",\"company_name\":\"PT Uangme Fintek Indonesia\",\"status\":\"berizin\",\"website\":\"https://www.uangme.id/\"},{\"name\":\"PinjamDuit\",\"company_name\":\"PT Stanford Teknologi Indonesia\",\"status\":\"berizin\",\"website\":\"https://pinjamduit.co.id/\"},{\"name\":\"DANA SYARIAH\",\"company_name\":\"PT Dana Syariah Indonesia\",\"status\":\"berizin\",\"website\":\"http://danasyariah.id\"},{\"name\":\"BATUMBU\",\"company_name\":\"PT Berdayakan Usaha Indonesia\",\"status\":\"berizin\",\"website\":\"www.batumbu.id\"},{\"name\":\"Cashcepat\",\"company_name\":\"PT Artha Permata Makmur\",\"status\":\"berizin\",\"website\":\"http://cashcepat.id\"},{\"name\":\"klikUMKM\",\"company_name\":\"PT Pinjaman Kemakmuran Rakyat\",\"status\":\"berizin\",\"website\":\"www.klikUMKM.co.id\"},{\"name\":\"Pinjam Gampang\",\"company_name\":\"PT Kredit Plus Teknologi\",\"status\":\"berizin\",\"website\":\"http://www.kreditplusteknologi.id\"},{\"name\":\"cicil\",\"company_name\":\"PT Cicil Solusi Mitra Teknologi\",\"status\":\"berizin\",\"website\":\"https://www.cicil.co.id\"},{\"name\":\"RpDana\",\"company_name\":\"PT Lumbung Dana Indonesia\",\"status\":\"berizin\",\"website\":\"http://rpdana.co.id\"},{\"name\":\"KrediOne\",\"company_name\":\"PT Inovasi Terdepan Nusantara\",\"status\":\"berizin\",\"website\":\"www.360kredi.id\"},{\"name\":\"Kredinesia\",\"company_name\":\"PT Kreditku Teknologi Indonesia\",\"status\":\"berizin\",\"website\":\"www.kredinesia.id\"},{\"name\":\"Pintek\",\"company_name\":\"PT Pinduit Teknologi Indonesia\",\"status\":\"berizin\",\"website\":\"http://pintek.id\"},{\"name\":\"ModalRakyat\",\"company_name\":\"PT Modal Rakyat Indonesia\",\"status\":\"berizin\",\"website\":\"http://modalrakyat.id\"},{\"name\":\"SOLUSIKU\",\"company_name\":\"PT Anugerah Digital Indonesia\",\"status\":\"berizin\",\"website\":\"www.solusi-ku.id\"},{\"name\":\"Cairin\",\"company_name\":\"PT Idana Solusi Sejahtera\",\"status\":\"berizin\",\"website\":\"www.cairin.id\"},{\"name\":\"Danaku\",\"company_name\":\"PT Trust Teknologi Finansial\",\"status\":\"berizin\",\"website\":\"http://danaku.id\"},{\"name\":\"KLIK KAMI\",\"company_name\":\"PT Harapan Fintech Indonesia\",\"status\":\"berizin\",\"website\":\"www.klikkami.co.id\"},{\"name\":\"Duha SYARIAH\",\"company_name\":\"PT Duha Madani Syariah\",\"status\":\"berizin\",\"website\":\"www.duhasyariah.com\"},{\"name\":\"Invoila\",\"company_name\":\"PT Sol Mitra Fintec\",\"status\":\"berizin\",\"website\":\"http://invoila.co.id\"},{\"name\":\"Sanders One Stop\",\"company_name\":\"PT Satustop Finansial Solusi\",\"status\":\"berizin\",\"website\":\"http://sanders.co.id\"},{\"name\":\"DanaBagus\",\"company_name\":\"PT Dana Bagus Indonesia\",\"status\":\"berizin\",\"website\":\"www.danabagus.id\"},{\"name\":\"UKU\",\"company_name\":\"PT Teknologi Merlin Sejahtera\",\"status\":\"berizin\",\"website\":\"ukuindo.com\"},{\"name\":\"KREDITO\",\"company_name\":\"PT Fintek Digital Indonesia\",\"status\":\"berizin\",\"website\":\"https://kredito.id\"},{\"name\":\"AdaPundi\",\"company_name\":\"PT Info Tekno Siaga\",\"status\":\"berizin\",\"website\":\"www.adapundi.com\"},{\"name\":\"Lentera Dana Nusantara\",\"company_name\":\"PT Lentera Dana Nusantara\",\"status\":\"berizin\",\"website\":\"www.lenteradana.co.id/lender/\"},{\"name\":\"Modal Nasional\",\"company_name\":\"PT Solusi Teknologi Finansial\",\"status\":\"berizin\",\"website\":\"www.modalnasional.co.id\"},{\"name\":\"Komunal\",\"company_name\":\"PT Komunal Finansial Indonesia\",\"status\":\"berizin\",\"website\":\"www.komunal.co.id\"},{\"name\":\"Restock.ID\",\"company_name\":\"PT Cerita Teknologi Indonesia\",\"status\":\"berizin\",\"website\":\"www.restock.id\"},{\"name\":\"Avantee\",\"company_name\":\"PT Grha Dana Bersama\",\"status\":\"berizin\",\"website\":\"www.avantee.co.id\"},{\"name\":\"Gradana\",\"company_name\":\"PT Gradana Teknoruci Indonesia\",\"status\":\"berizin\",\"website\":\"gradana.co.id\"},{\"name\":\"Danacita\",\"company_name\":\"PT Inclusive Finance Group\",\"status\":\"berizin\",\"website\":\"www.danacita.co.id\"},{\"name\":\"Pijar\",\"company_name\":\"PT IKI Karunia Indonesia\",\"status\":\"berizin\",\"website\":\"www.pijar.com\"},{\"name\":\"Ivoji\",\"company_name\":\"PT Finansia Aira Teknologi\",\"status\":\"berizin\",\"website\":\"www.ivoji.id\"},{\"name\":\"Indofund.id\",\"company_name\":\"PT Bursa Akselerasi Indonesia\",\"status\":\"berizin\",\"website\":\"indofund.id\"},{\"name\":\"iGrow\",\"company_name\":\"PT LinkAja Modalin Nusantara\",\"status\":\"berizin\",\"website\":\"igrow.asia\"},{\"name\":\"Danai.id\",\"company_name\":\"PT Adiwisista Finansial Teknologi\",\"status\":\"berizin\",\"website\":\"http://danai.id\"},{\"name\":\"DUMI\",\"company_name\":\"PT Fidac Inovasi Teknologi\",\"status\":\"berizin\",\"website\":\"minjem.com\"},{\"name\":\"LAHAN SIKAM\",\"company_name\":\"PT Lampung Berkah Finansial Teknologi\",\"status\":\"berizin\",\"website\":\"www.lahansikam.co.id\"},{\"name\":\"qazwa.id\",\"company_name\":\"PT Qazwa Mitra Hasanah\",\"status\":\"berizin\",\"website\":\"qazwa.id\"},{\"name\":\"KrediFazz\",\"company_name\":\"PT KrediFazz Digital Indonesia\",\"status\":\"berizin\",\"website\":\"www.kredifazz.id\"},{\"name\":\"KreditOK\",\"company_name\":\"PT Doeku Peduli Indonesia\",\"status\":\"berizin\",\"website\":\"kreditok.id\"},{\"name\":\"Aktivaku\",\"company_name\":\"PT Aktivaku Investama Teknologi\",\"status\":\"berizin\",\"website\":\"aktivaku.com\"},{\"name\":\"Danain\",\"company_name\":\"PT Mulia Inovasi Digital\",\"status\":\"berizin\",\"website\":\"www.danain.co.id\"},{\"name\":\"Indosaku\",\"company_name\":\"PT Indosaku Digital Teknologi\",\"status\":\"berizin\",\"website\":\"indosaku.id\"},{\"name\":\"EDUFUND\",\"company_name\":\"PT Fintech Bina Bangsa\",\"status\":\"berizin\",\"website\":\"www.edufund.co.id\"},{\"name\":\"GandengTangan\",\"company_name\":\"PT Kreasi Anak Indonesia\",\"status\":\"berizin\",\"website\":\"www.gandengtangan.co.id\"},{\"name\":\"PAPITUPI SYARIAH\",\"company_name\":\"PT Piranti Alphabet Perkasa\",\"status\":\"berizin\",\"website\":\"www.papitupisyariah.com\"},{\"name\":\"BantuSaku\",\"company_name\":\"PT Smartec Teknologi Indonesia\",\"status\":\"berizin\",\"website\":\"bantusaku.id\"},{\"name\":\"danabijak\",\"company_name\":\"PT Digital Micro Indonesia\",\"status\":\"berizin\",\"website\":\"danabijak.com\"},{\"name\":\"AdaModal\",\"company_name\":\"PT Solid Fintek Indonesia\",\"status\":\"berizin\",\"website\":\"www.adamodal.co.id\"},{\"name\":\"SamaKita\",\"company_name\":\"PT Sejahtera Sama Kita\",\"status\":\"berizin\",\"website\":\"samakita.co.id\"},{\"name\":\"KawanCicil\",\"company_name\":\"PT Kawan Cicil Teknologi Utama\",\"status\":\"berizin\",\"website\":\"kawancicil.co.id\"},{\"name\":\"KlikCair\",\"company_name\":\"PT Klikcair Magga Jaya\",\"status\":\"berizin\",\"website\":\"klikcair.com\"},{\"name\":\"ETHIS\",\"company_name\":\"PT Ethis Fintek Indonesia\",\"status\":\"berizin\",\"website\":\"ethis.co.id\"},{\"name\":\"SAMIR\",\"company_name\":\"PT Sahabat Mikro Fintek\",\"status\":\"berizin\",\"website\":\"www.samir.co.id\"},{\"name\":\"UATAS\",\"company_name\":\"PT Plus Ultra Abadi\",\"status\":\"berizin\",\"website\":\"www.uatas.id\"},{\"name\":\"Asetku\",\"company_name\":\"PT Pintar Inovasi Digital\",\"status\":\"berizin\",\"website\":\"www.asetku.co.id\"},{\"name\":\"Findaya\",\"company_name\":\"PT Mapan Global Reksa\",\"status\":\"berizin\",\"website\":\"https://www.findaya.co.id\"}]},\"report_channels\":[{\"key\":\"cekrekening\",\"name\":\"CekRekening.id (Komdigi)\",\"url\":\"https://cekrekening.id\",\"applies_to\":[\"bank_account\",\"ewallet\"]},{\"key\":\"aduannomor\",\"name\":\"AduanNomor.id (Komdigi)\",\"url\":\"https://aduannomor.id\",\"applies_to\":[\"phone\"]},{\"key\":\"kredibel\",\"name\":\"Kredibel\",\"url\":\"https://www.kredibel.com\",\"applies_to\":[\"bank_account\",\"phone\"]}],\"institutions_note\":\"Panjang rekening diperiksa 2 Des 2026 dari beberapa sumber publik; BSI, BTN, dan SeaBank memakai rentang karena sumber berbeda. Verifikasi ulang saat seeding (ERD 4.2).\"}',NULL,'Impor pinjol berizin: 94 baris (data 2026-08-14)','2026-12-14 19:37:02');
/*!40000 ALTER TABLE `rules_versions` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `sessions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `sessions` (
  `id` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `user_id` bigint unsigned DEFAULT NULL,
  `ip_address` varchar(45) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `user_agent` text COLLATE utf8mb4_unicode_ci,
  `payload` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `last_activity` int NOT NULL,
  PRIMARY KEY (`id`),
  KEY `sessions_user_id_index` (`user_id`),
  KEY `sessions_last_activity_index` (`last_activity`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `sessions` WRITE;
/*!40000 ALTER TABLE `sessions` DISABLE KEYS */;
/*!40000 ALTER TABLE `sessions` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `signal_modus`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `signal_modus` (
  `risk_signal_id` bigint unsigned NOT NULL,
  `modus_id` bigint unsigned NOT NULL,
  PRIMARY KEY (`risk_signal_id`,`modus_id`),
  KEY `signal_modus_modus_id_foreign` (`modus_id`),
  CONSTRAINT `signal_modus_modus_id_foreign` FOREIGN KEY (`modus_id`) REFERENCES `modus` (`id`) ON DELETE CASCADE,
  CONSTRAINT `signal_modus_risk_signal_id_foreign` FOREIGN KEY (`risk_signal_id`) REFERENCES `risk_signals` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `signal_modus` WRITE;
/*!40000 ALTER TABLE `signal_modus` DISABLE KEYS */;
INSERT INTO `signal_modus` VALUES (1,1),(2,1),(3,1),(4,1),(5,1),(8,1),(9,1),(12,1),(22,1),(40,1),(53,1),(54,1),(57,1),(64,1),(1,2),(2,2),(3,2),(5,2),(8,2),(12,2),(22,2),(40,2),(53,2),(54,2),(57,2),(64,2),(1,3),(2,3),(3,3),(12,3),(54,3),(4,4),(6,4),(7,4),(15,4),(22,4),(55,4),(19,5),(20,5),(21,5),(23,5),(24,5),(25,5),(26,5),(27,5),(28,5),(32,5),(42,5),(56,5),(63,5),(37,6),(60,6),(39,7),(61,7),(36,8),(58,8),(34,9),(50,9),(51,9),(65,9),(38,10),(49,10),(43,11),(45,11),(46,11),(47,11),(59,11);
/*!40000 ALTER TABLE `signal_modus` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `telemetry_daily`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `telemetry_daily` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `day` date NOT NULL,
  `scan_type` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `level` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL,
  `confidence` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL,
  `offline` tinyint(1) NOT NULL,
  `count` int unsigned NOT NULL DEFAULT '0',
  PRIMARY KEY (`id`),
  UNIQUE KEY `telemetry_daily_key` (`day`,`scan_type`,`level`,`confidence`,`offline`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `telemetry_daily` WRITE;
/*!40000 ALTER TABLE `telemetry_daily` DISABLE KEYS */;
/*!40000 ALTER TABLE `telemetry_daily` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `telemetry_modus_daily`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `telemetry_modus_daily` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `day` date NOT NULL,
  `modus_code` varchar(40) COLLATE utf8mb4_unicode_ci NOT NULL,
  `count` int unsigned NOT NULL DEFAULT '0',
  PRIMARY KEY (`id`),
  UNIQUE KEY `telemetry_modus_daily_day_modus_code_unique` (`day`,`modus_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `telemetry_modus_daily` WRITE;
/*!40000 ALTER TABLE `telemetry_modus_daily` DISABLE KEYS */;
/*!40000 ALTER TABLE `telemetry_modus_daily` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `users`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `users` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `email` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `email_verified_at` timestamp NULL DEFAULT NULL,
  `password` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `role` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'user',
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  `contact_phone_encrypted` text COLLATE utf8mb4_unicode_ci,
  `guardian_alert_threshold` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'danger',
  `guardian_paused_until` timestamp NULL DEFAULT NULL,
  `last_login_at` timestamp NULL DEFAULT NULL,
  `remember_token` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `users_email_unique` (`email`),
  KEY `users_role_index` (`role`)
) ENGINE=InnoDB AUTO_INCREMENT=13 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `users` WRITE;
/*!40000 ALTER TABLE `users` DISABLE KEYS */;
INSERT INTO `users` VALUES (1,'Admin CekDulu','admin@cekdulu.test',NULL,'$2y$12$Qny4np15O5lY/PF7H8XuO.1RXFlZ1sjynylqqlNU.jFhLVDH.e2wK','admin',1,NULL,'danger',NULL,NULL,NULL,'2026-12-11 19:36:57','2026-12-14 19:36:57'),(2,'Moderator CekDulu','moderator@cekdulu.test',NULL,'$2y$12$BwsH6Gqn.dmLa9.7uv2ZoOQ8VIO9BUK3NbvQ5f05MzIUkIkkfng3K','moderator',1,NULL,'danger',NULL,NULL,NULL,'2026-12-11 19:36:57','2026-12-14 19:36:57'),(3,'Nadia (demo)','demo@cekdulu.test',NULL,'$2y$12$EZNGMqI.7qRwZNMgqRJtn.VuM.Eq6O6COw5XsoILLKl3njSmdR4ga','user',1,NULL,'danger',NULL,NULL,NULL,'2026-12-11 19:36:57','2026-12-14 19:36:58'),(4,'Sri Wahyuni (demo)','sri@cekdulu.test',NULL,'$2y$12$jO/JqA5uYiNTzAf5zhhBd.8pLsxzYbatBnWosNC3bfl4p28H443ci','user',1,'eyJpdiI6InR2eFhjTHBjSGVtemtIeml3YXJqZ3c9PSIsInZhbHVlIjoiUjkrQ0dUNjZJNUZ4ZnA1dkhjczJzdz09IiwibWFjIjoiYmY4NGVkMWUyMWY0NGQxM2Y4NjZiOWUzNGYwMGI2YWE2NDI5ZDliYWNhYjI3MmE2ZWRiNWM0MDk4MDkxZGY3ZSIsInRhZyI6IiJ9','danger',NULL,NULL,NULL,'2026-12-11 19:36:58','2026-12-14 19:36:58'),(5,'Pelapor Demo 1','pelapor1@cekdulu.test',NULL,'$2y$12$HZIR4KhX9/d08qgBbVwSJOUtnUNt7UFrBaS/c6y0fYroEClZMuna.','user',1,NULL,'danger',NULL,NULL,NULL,'2026-12-14 19:36:58','2026-12-14 19:36:58'),(6,'Pelapor Demo 2','pelapor2@cekdulu.test',NULL,'$2y$12$zr0sQ4ow9kroJPV7V0VG2.IPlI7ng7Cs9E9FsvcsNfKVD8Hoy85Cm','user',1,NULL,'danger',NULL,NULL,NULL,'2026-12-14 19:36:58','2026-12-14 19:36:58'),(7,'Pelapor Demo 3','pelapor3@cekdulu.test',NULL,'$2y$12$yiNdeI3OETEDjF1SVsee5OlXGNMxhLhGiZ9wADCHIVTvgmiN9U3sO','user',1,NULL,'danger',NULL,NULL,NULL,'2026-12-14 19:36:58','2026-12-14 19:36:58'),(8,'Pelapor Demo 4','pelapor4@cekdulu.test',NULL,'$2y$12$YyiY.3Yp0VsuwxLPHd9Z3edpU2Pew8Ag2C58p9TNnyduD26YfbjFS','user',1,NULL,'danger',NULL,NULL,NULL,'2026-12-14 19:36:59','2026-12-14 19:36:59'),(9,'Pelapor Demo 5','pelapor5@cekdulu.test',NULL,'$2y$12$0RAzIm9lrLtiTuvQur0rFuM4pnntsTaOKVzRxv7Cs1g6uE58z1A8.','user',1,NULL,'danger',NULL,NULL,NULL,'2026-12-14 19:36:59','2026-12-14 19:36:59'),(10,'Pelapor Demo 6','pelapor6@cekdulu.test',NULL,'$2y$12$wSS5J4B7Co1rV39AlSb6N.VrDXckU2VrAV1pqW4Vo6PRRehfJdGxm','user',1,NULL,'danger',NULL,NULL,NULL,'2026-12-14 19:36:59','2026-12-14 19:36:59'),(11,'Pelapor Demo 7','pelapor7@cekdulu.test',NULL,'$2y$12$nugJZKLpJB4VEU4H.nJvmepy0fN/TY8WnpxFsjKlCsyCz/znZH1Iu','user',1,NULL,'danger',NULL,NULL,NULL,'2026-12-14 19:36:59','2026-12-14 19:36:59'),(12,'Pemilik Nomor (demo)','pemilik@cekdulu.test',NULL,'$2y$12$rjg1vPBv3spwW.aNBrgzkOOnmc7q1ewFU.GkXPBaHarltST1qcCUq','user',1,NULL,'danger',NULL,NULL,NULL,'2026-12-14 19:37:00','2026-12-14 19:37:00');
/*!40000 ALTER TABLE `users` ENABLE KEYS */;
UNLOCK TABLES;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

