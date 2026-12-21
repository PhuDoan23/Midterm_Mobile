-- ============================================================================
-- HỆ THỐNG THI TRẮC NGHIỆM TOEIC READING — MICROSOFT SQL SERVER (T-SQL) DDL
-- Tương thích: SQL Server 2019 / 2022 / Azure SQL Database / Azure SQL Edge
-- MSSV Tag Prefix mặc định: 2386400700
-- ============================================================================

IF DB_ID(N'ToeicReadingExamDB') IS NULL
BEGIN
    CREATE DATABASE ToeicReadingExamDB;
END
GO

USE ToeicReadingExamDB;
GO

-- 1. Bảng Người dùng (Giảng viên & Sinh viên)
CREATE TABLE dbo.[user] (
    id              UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_user_id DEFAULT NEWID() PRIMARY KEY,
    email           NVARCHAR(255)    NOT NULL UNIQUE,
    hashed_password NVARCHAR(255)    NOT NULL,
    full_name       NVARCHAR(255)    NULL,
    is_active       BIT              NOT NULL CONSTRAINT DF_user_active DEFAULT 1,
    is_superuser    BIT              NOT NULL CONSTRAINT DF_user_superuser DEFAULT 0, -- 1: Giảng viên/Admin, 0: Sinh viên
    created_at      DATETIMEOFFSET   NOT NULL CONSTRAINT DF_user_created DEFAULT SYSUTCDATETIME()
);
GO

-- 2. Bảng Đề thi (Exam)
CREATE TABLE dbo.exam (
    id                UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_exam_id DEFAULT NEWID() PRIMARY KEY,
    title             NVARCHAR(255)    NOT NULL,
    description       NVARCHAR(MAX)    NULL,
    duration_minutes  INT              NOT NULL CONSTRAINT DF_exam_duration DEFAULT 75
                      CONSTRAINT CK_exam_duration CHECK (duration_minutes > 0),
    tag_prefix        NVARCHAR(50)     NOT NULL CONSTRAINT DF_exam_tag DEFAULT N'2386400700',
    shuffle_questions BIT              NOT NULL CONSTRAINT DF_exam_shuffle_q DEFAULT 0,
    shuffle_answers   BIT              NOT NULL CONSTRAINT DF_exam_shuffle_a DEFAULT 0,
    is_published      BIT              NOT NULL CONSTRAINT DF_exam_published DEFAULT 0,
    published_at      DATETIMEOFFSET   NULL,
    source_filename   NVARCHAR(255)    NULL,
    created_by_id     UNIQUEIDENTIFIER NULL,
    created_at        DATETIMEOFFSET   NOT NULL CONSTRAINT DF_exam_created DEFAULT SYSUTCDATETIME(),
    updated_at        DATETIMEOFFSET   NOT NULL CONSTRAINT DF_exam_updated DEFAULT SYSUTCDATETIME(),
    CONSTRAINT FK_exam_user FOREIGN KEY (created_by_id) REFERENCES dbo.[user](id) ON DELETE SET NULL
);
CREATE INDEX IX_exam_is_published ON dbo.exam(is_published);
GO

-- 3. Bảng Nhóm câu hỏi / Đoạn văn (Level 2: Part 6 & Part 7)
CREATE TABLE dbo.questiongroup (
    id                UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_qgroup_id DEFAULT NEWID() PRIMARY KEY,
    exam_id           UNIQUEIDENTIFIER NOT NULL,
    part              INT              NOT NULL CONSTRAINT CK_qgroup_part CHECK (part IN (6, 7)),
    group_code        NVARCHAR(50)     NOT NULL, -- VD: '131-134', '196-200'
    title             NVARCHAR(500)    NOT NULL, -- VD: 'Questions 131-134 refer to the following memo.'
    passage_content   NVARCHAR(MAX)    NOT NULL, -- Hỗ trợ đơn/kép/ba đoạn văn
    passage_image_url NVARCHAR(500)    NULL,
    order_index       INT              NOT NULL CONSTRAINT DF_qgroup_order DEFAULT 0,
    shuffle_questions BIT              NOT NULL CONSTRAINT DF_qgroup_shuffle DEFAULT 0,
    CONSTRAINT FK_qgroup_exam FOREIGN KEY (exam_id) REFERENCES dbo.exam(id) ON DELETE CASCADE
);
CREATE INDEX IX_questiongroup_exam_id ON dbo.questiongroup(exam_id);
GO

-- 4. Bảng Câu hỏi (Level 1: Part 5 có group_id = NULL; Level 2: Part 6/7 tham chiếu group_id)
CREATE TABLE dbo.question (
    id               UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_question_id DEFAULT NEWID() PRIMARY KEY,
    exam_id          UNIQUEIDENTIFIER NOT NULL,
    group_id         UNIQUEIDENTIFIER NULL,
    part             INT              NOT NULL CONSTRAINT CK_question_part CHECK (part IN (5, 6, 7)),
    question_number  INT              NOT NULL,
    content          NVARCHAR(MAX)    NOT NULL,
    option_a         NVARCHAR(MAX)    NOT NULL,
    option_b         NVARCHAR(MAX)    NOT NULL,
    option_c         NVARCHAR(MAX)    NOT NULL,
    option_d         NVARCHAR(MAX)    NOT NULL,
    correct_option   CHAR(1)          NOT NULL CONSTRAINT CK_question_correct CHECK (correct_option IN ('A', 'B', 'C', 'D')),
    hint             NVARCHAR(MAX)    NULL,
    shuffle_question BIT              NOT NULL CONSTRAINT DF_question_shuf_q DEFAULT 1,
    shuffle_answers  BIT              NOT NULL CONSTRAINT DF_question_shuf_a DEFAULT 1,
    order_index      INT              NOT NULL CONSTRAINT DF_question_order DEFAULT 0,
    CONSTRAINT FK_question_exam FOREIGN KEY (exam_id) REFERENCES dbo.exam(id) ON DELETE CASCADE,
    CONSTRAINT FK_question_group FOREIGN KEY (group_id) REFERENCES dbo.questiongroup(id) ON DELETE NO ACTION,
    CONSTRAINT UQ_question_exam_number UNIQUE (exam_id, question_number)
);
CREATE INDEX IX_question_exam_id ON dbo.question(exam_id);
CREATE INDEX IX_question_group_id ON dbo.question(group_id);
GO

-- 5. Bảng Lượt làm bài (ExamAttempt)
CREATE TABLE dbo.examattempt (
    id                  UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_attempt_id DEFAULT NEWID() PRIMARY KEY,
    exam_id             UNIQUEIDENTIFIER NOT NULL,
    user_id             UNIQUEIDENTIFIER NOT NULL,
    status              NVARCHAR(20)     NOT NULL CONSTRAINT DF_attempt_status DEFAULT N'in_progress'
                        CONSTRAINT CK_attempt_status CHECK (status IN (N'in_progress', N'submitted', N'expired')),
    started_at          DATETIMEOFFSET   NOT NULL CONSTRAINT DF_attempt_started DEFAULT SYSUTCDATETIME(),
    expires_at          DATETIMEOFFSET   NOT NULL,
    submitted_at        DATETIMEOFFSET   NULL,
    total_questions     INT              NOT NULL CONSTRAINT DF_attempt_total DEFAULT 0,
    correct_count       INT              NOT NULL CONSTRAINT DF_attempt_correct DEFAULT 0,
    wrong_count         INT              NOT NULL CONSTRAINT DF_attempt_wrong DEFAULT 0,
    skipped_count       INT              NOT NULL CONSTRAINT DF_attempt_skipped DEFAULT 0,
    score               FLOAT            NOT NULL CONSTRAINT DF_attempt_score DEFAULT 0,
    toeic_score         INT              NOT NULL CONSTRAINT DF_attempt_toeic DEFAULT 5,
    question_order_json NVARCHAR(MAX)    NULL,
    option_order_json   NVARCHAR(MAX)    NULL,
    CONSTRAINT FK_attempt_exam FOREIGN KEY (exam_id) REFERENCES dbo.exam(id) ON DELETE CASCADE,
    CONSTRAINT FK_attempt_user FOREIGN KEY (user_id) REFERENCES dbo.[user](id) ON DELETE CASCADE
);
CREATE INDEX IX_examattempt_exam_id ON dbo.examattempt(exam_id);
CREATE INDEX IX_examattempt_user_id ON dbo.examattempt(user_id);
GO

-- 6. Bảng Chi tiết câu trả lời (AttemptAnswer — lưu tạm & chấm điểm tự động)
CREATE TABLE dbo.attemptanswer (
    id              UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_ans_id DEFAULT NEWID() PRIMARY KEY,
    attempt_id      UNIQUEIDENTIFIER NOT NULL,
    question_id     UNIQUEIDENTIFIER NOT NULL,
    selected_option CHAR(1)          NULL CONSTRAINT CK_ans_option CHECK (selected_option IS NULL OR selected_option IN ('A', 'B', 'C', 'D')),
    is_correct      BIT              NULL,
    updated_at      DATETIMEOFFSET   NOT NULL CONSTRAINT DF_ans_updated DEFAULT SYSUTCDATETIME(),
    CONSTRAINT FK_ans_attempt FOREIGN KEY (attempt_id) REFERENCES dbo.examattempt(id) ON DELETE CASCADE,
    CONSTRAINT FK_ans_question FOREIGN KEY (question_id) REFERENCES dbo.question(id) ON DELETE NO ACTION,
    CONSTRAINT UQ_attemptanswer_attempt_question UNIQUE (attempt_id, question_id)
);
CREATE INDEX IX_attemptanswer_attempt_id ON dbo.attemptanswer(attempt_id);
CREATE INDEX IX_attemptanswer_question_id ON dbo.attemptanswer(question_id);
GO

-- ============================================================================
-- VIEW THỐNG KÊ DÀNH CHO GIẢNG VIÊN
-- ============================================================================
CREATE OR ALTER VIEW dbo.vw_exam_analytics AS
SELECT
    e.id AS exam_id,
    e.title,
    e.is_published,
    COUNT(a.id) AS total_attempts,
    AVG(CASE WHEN a.status IN (N'submitted', N'expired') THEN a.score END) AS avg_score,
    AVG(CASE WHEN a.status IN (N'submitted', N'expired') THEN CAST(a.toeic_score AS FLOAT) END) AS avg_toeic_score
FROM dbo.exam e
LEFT JOIN dbo.examattempt a ON a.exam_id = e.id
GROUP BY e.id, e.title, e.is_published;
GO

CREATE OR ALTER VIEW dbo.vw_top_wrong_questions AS
SELECT TOP 10
    q.exam_id,
    q.question_number,
    q.part,
    q.content,
    SUM(CASE WHEN aa.is_correct = 0 THEN 1 ELSE 0 END) AS wrong_count,
    COUNT(aa.id) AS answered_count
FROM dbo.question q
INNER JOIN dbo.attemptanswer aa ON aa.question_id = q.id
INNER JOIN dbo.examattempt a ON a.id = aa.attempt_id AND a.status IN (N'submitted', N'expired')
GROUP BY q.exam_id, q.question_number, q.part, q.content
ORDER BY wrong_count DESC;
GO
