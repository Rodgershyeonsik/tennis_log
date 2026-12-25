/// 스키마 2의 전체 구조. 옛 DB에서 그대로 뽑아 고정한 것이라 고치지 않는다.
///
/// 스키마 1도 구조가 같다. 1 → 2는 데이터만 바꿨다.
const schemaV2 = '''
CREATE TABLE "places" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL UNIQUE, "surface" TEXT NOT NULL, "is_indoor" INTEGER NOT NULL CHECK ("is_indoor" IN (0, 1)), "created_at" TEXT NOT NULL, "last_used_at" TEXT NOT NULL);
CREATE TABLE "cues" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "text" TEXT NOT NULL UNIQUE, "created_at" TEXT NOT NULL, "last_used_at" TEXT NOT NULL);
CREATE TABLE "sessions" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "session_type" TEXT NOT NULL DEFAULT 'game', "date" TEXT NOT NULL, "start_minutes" INTEGER NULL CHECK("start_minutes" BETWEEN 360 AND 1440), "end_minutes" INTEGER NULL CHECK("end_minutes" BETWEEN 360 AND 1440), "place_id" INTEGER NULL REFERENCES places (id), "surface_snapshot" TEXT NULL, "is_indoor_snapshot" INTEGER NULL CHECK ("is_indoor_snapshot" IN (0, 1)), "place_name_snapshot" TEXT NULL, "condition_score" INTEGER NULL CHECK("condition_score" BETWEEN 1 AND 3), "last_meal_bucket" TEXT NULL, "cue_id" INTEGER NULL REFERENCES cues (id), "cue_applied" TEXT NULL, "status" TEXT NOT NULL DEFAULT 'draft', "tag_reviewed" INTEGER NOT NULL DEFAULT 0 CHECK ("tag_reviewed" IN (0, 1)), "created_at" TEXT NOT NULL, "updated_at" TEXT NOT NULL);
CREATE TABLE "games" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "session_id" INTEGER NOT NULL REFERENCES sessions (id) ON DELETE CASCADE, "format" TEXT NOT NULL, "my_score" INTEGER NULL, "opponent_score" INTEGER NULL, "order_index" INTEGER NOT NULL);
CREATE TABLE "memos" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "session_id" INTEGER NOT NULL REFERENCES sessions (id) ON DELETE CASCADE, "content" TEXT NOT NULL, "order_index" INTEGER NOT NULL, "evaluation" TEXT NULL, "evaluation_status" TEXT NULL, "last_tagged_content" TEXT NULL, "created_at" TEXT NOT NULL, "updated_at" TEXT NOT NULL);
CREATE TABLE "tags" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL UNIQUE, "category" TEXT NOT NULL, "parent_tag_id" INTEGER NULL REFERENCES tags (id), "is_archived" INTEGER NOT NULL DEFAULT 0 CHECK ("is_archived" IN (0, 1)), "created_at" TEXT NOT NULL);
CREATE TABLE "tag_aliases" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "tag_id" INTEGER NOT NULL REFERENCES tags (id) ON DELETE CASCADE, "alias" TEXT NOT NULL, "confidence" TEXT NOT NULL, UNIQUE ("tag_id", "alias"));
CREATE TABLE "tag_exclusions" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "tag_id" INTEGER NOT NULL REFERENCES tags (id) ON DELETE CASCADE, "word" TEXT NOT NULL, UNIQUE ("tag_id", "word"));
CREATE TABLE "memo_tags" ("memo_id" INTEGER NOT NULL REFERENCES memos (id) ON DELETE CASCADE, "tag_id" INTEGER NOT NULL REFERENCES tags (id) ON DELETE CASCADE, "source" TEXT NOT NULL, "status" TEXT NOT NULL, PRIMARY KEY ("memo_id", "tag_id"));
CREATE INDEX places_last_used_at ON places (last_used_at);
CREATE INDEX cues_last_used_at ON cues (last_used_at);
CREATE INDEX sessions_date ON sessions (date);
CREATE INDEX sessions_status ON sessions (status);
CREATE INDEX sessions_place_id ON sessions (place_id);
CREATE INDEX sessions_cue_id ON sessions (cue_id);
CREATE INDEX games_session_id ON games (session_id);
CREATE INDEX memos_session_id ON memos (session_id);
CREATE INDEX tags_category ON tags (category);
CREATE INDEX tags_parent_tag_id ON tags (parent_tag_id);
CREATE INDEX tag_aliases_tag_id ON tag_aliases (tag_id);
CREATE INDEX tag_exclusions_tag_id ON tag_exclusions (tag_id);
CREATE INDEX memo_tags_tag_id ON memo_tags (tag_id);
''';
