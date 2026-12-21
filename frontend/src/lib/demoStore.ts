import rawData from "@/data/toeicTest10.json"
import type {
  AttemptHistoryItem,
  AttemptResultDetail,
  AttemptSession,
  ExamAnalytics,
  ExamDetailAdmin,
  ExamSummary,
  ImportExamResult,
  QuestionAdmin,
  QuestionGroup,
  SaveAnswerResponse,
  StudentOption,
  StudentQuestion,
  SubmitAttemptResponse,
} from "@/lib/toeicApi"

export const IS_DEMO_MODE = import.meta.env.VITE_DEMO_MODE === "true"

export interface DemoUser {
  id: string
  email: string
  full_name: string | null
  is_active: boolean
  is_superuser: boolean
  created_at: string
}

export const DEMO_LECTURER: DemoUser = {
  id: "demo-lecturer-001",
  email: "admin@hutech.edu.vn",
  full_name: "Giảng viên (Demo)",
  is_active: true,
  is_superuser: true,
  created_at: "2026-12-20T08:00:00Z",
}

export const DEMO_STUDENT: DemoUser = {
  id: "demo-student-001",
  email: "student@hutech.edu.vn",
  full_name: "Nguyễn Văn Sinh Viên",
  is_active: true,
  is_superuser: false,
  created_at: "2026-12-20T08:00:00Z",
}

const STORE_KEY = "toeic_studio_demo_v1"
const USER_KEY = "toeic_demo_user"

interface RawQuestion {
  number: number
  text: string
  options: { A: string; B: string; C: string; D: string }
  answer: "A" | "B" | "C" | "D"
  hint: string
  shuffle_q: boolean
  shuffle_a: boolean
}

interface RawGroup {
  group_code: string
  part: number
  title: string
  passage: string
  shuffle_q: boolean
  questions: RawQuestion[]
}

interface StoredAttempt {
  id: string
  exam_id: string
  user_id: string
  student_email: string
  student_name: string | null
  status: "in_progress" | "submitted" | "expired"
  started_at: string
  expires_at: string
  submitted_at: string | null
  total_questions: number
  correct_count: number
  wrong_count: number
  skipped_count: number
  score: number
  toeic_score: number
  question_order: string[]
  option_order: Record<string, Array<"A" | "B" | "C" | "D">>
  answers: Record<string, "A" | "B" | "C" | "D" | null>
}

interface DemoDb {
  exams: ExamDetailAdmin[]
  attempts: StoredAttempt[]
}

function estimateToeicScore(correct: number, total: number): number {
  if (total <= 0) return 5
  const raw = 5 + (Math.max(0, Math.min(total, correct)) / total) * 490
  return Math.max(5, Math.min(495, Math.round(raw / 5) * 5))
}

function shuffle<T>(arr: T[]): T[] {
  const copy = [...arr]
  for (let i = copy.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1))
    ;[copy[i], copy[j]] = [copy[j], copy[i]]
  }
  return copy
}

function seedInitialDb(): DemoDb {
  const examId = "exam-test-10"
  const now = "2026-12-21T01:00:00Z"
  const groups: QuestionGroup[] = []
  const questions: QuestionAdmin[] = []
  let orderIdx = 0

  for (const q of rawData.part5 as RawQuestion[]) {
    questions.push({
      id: `q-${q.number}`,
      exam_id: examId,
      group_id: null,
      part: 5,
      question_number: q.number,
      content: q.text,
      option_a: q.options.A,
      option_b: q.options.B,
      option_c: q.options.C,
      option_d: q.options.D,
      correct_option: q.answer,
      hint: q.hint,
      shuffle_question: q.shuffle_q,
      shuffle_answers: q.shuffle_a,
      order_index: orderIdx++,
    })
  }

  ;(rawData.groups as RawGroup[]).forEach((g, gIdx) => {
    const gid = `grp-${g.group_code}`
    groups.push({
      id: gid,
      exam_id: examId,
      part: g.part,
      group_code: g.group_code,
      title: g.title,
      passage_content: g.passage,
      passage_image_url: null,
      order_index: gIdx,
      shuffle_questions: g.shuffle_q,
    })
    for (const q of g.questions) {
      questions.push({
        id: `q-${q.number}`,
        exam_id: examId,
        group_id: gid,
        part: g.part,
        question_number: q.number,
        content: q.text,
        option_a: q.options.A,
        option_b: q.options.B,
        option_c: q.options.C,
        option_d: q.options.D,
        correct_option: q.answer,
        hint: q.hint,
        shuffle_question: q.shuffle_q,
        shuffle_answers: q.shuffle_a,
        order_index: orderIdx++,
      })
    }
  })

  const part5Count = questions.filter((q) => q.part === 5).length
  const part6Count = questions.filter((q) => q.part === 6).length
  const part7Count = questions.filter((q) => q.part === 7).length

  const exam: ExamDetailAdmin = {
    id: examId,
    title: rawData.meta.title,
    description: rawData.meta.description,
    duration_minutes: rawData.meta.duration_minutes,
    tag_prefix: "2386400700",
    shuffle_questions: rawData.meta.shuffle_questions,
    shuffle_answers: rawData.meta.shuffle_answers,
    is_published: true,
    published_at: now,
    source_filename: "TOEIC_Reading_Test10_2386400700.docx",
    question_count: questions.length,
    group_count: groups.length,
    part5_count: part5Count,
    part6_count: part6Count,
    part7_count: part7Count,
    attempt_count: 3,
    created_at: now,
    updated_at: now,
    groups,
    questions,
  }

  // Create 3 realistic historical completed attempts for rich analytics demo
  const sampleStudents = [
    {
      id: "s-01",
      email: "tranminh@hutech.edu.vn",
      name: "Trần Minh Khoa",
      accuracy: 0.78,
      skipIdx: [195, 198],
      wrongSet: [103, 107, 111, 119, 121, 125, 128, 130, 132, 136, 140, 145, 158, 163, 167, 174, 184, 190, 193, 199],
      date: "2026-12-20T14:25:00Z",
    },
    {
      id: "s-02",
      email: "lelananh@hutech.edu.vn",
      name: "Lê Lan Anh",
      accuracy: 0.86,
      skipIdx: [200],
      wrongSet: [119, 125, 128, 130, 136, 145, 163, 167, 184, 190, 193, 195, 199],
      date: "2026-12-20T16:40:00Z",
    },
    {
      id: "s-03",
      email: "phamgiabao@hutech.edu.vn",
      name: "Phạm Gia Bảo",
      accuracy: 0.65,
      skipIdx: [196, 197, 198, 199, 200],
      wrongSet: [
        104, 106, 107, 110, 111, 114, 118, 119, 121, 124, 125, 128, 129, 130,
        132, 136, 138, 140, 142, 144, 145, 154, 158, 160, 163, 167, 170, 174, 184, 190,
      ],
      date: "2026-12-20T19:15:00Z",
    },
  ]

  const attempts: StoredAttempt[] = sampleStudents.map((s) => {
    const answers: Record<string, "A" | "B" | "C" | "D" | null> = {}
    let correct = 0
    let wrong = 0
    let skipped = 0
    for (const q of questions) {
      if (s.skipIdx.includes(q.question_number)) {
        answers[q.id] = null
        skipped++
      } else if (s.wrongSet.includes(q.question_number)) {
        const opts: Array<"A" | "B" | "C" | "D"> = ["A", "B", "C", "D"]
        answers[q.id] = opts.find((o) => o !== q.correct_option) ?? "A"
        wrong++
      } else {
        answers[q.id] = q.correct_option
        correct++
      }
    }
    return {
      id: `attempt-seed-${s.id}`,
      exam_id: examId,
      user_id: s.id,
      student_email: s.email,
      student_name: s.name,
      status: "submitted",
      started_at: s.date,
      expires_at: s.date,
      submitted_at: s.date,
      total_questions: questions.length,
      correct_count: correct,
      wrong_count: wrong,
      skipped_count: skipped,
      score: Math.round((correct / questions.length) * 10000) / 100,
      toeic_score: estimateToeicScore(correct, questions.length),
      question_order: questions.map((q) => q.id),
      option_order: Object.fromEntries(
        questions.map((q) => [q.id, ["A", "B", "C", "D"]]),
      ),
      answers,
    }
  })

  return { exams: [exam], attempts }
}

function loadDb(): DemoDb {
  try {
    const raw = localStorage.getItem(STORE_KEY)
    if (raw) {
      const parsed = JSON.parse(raw) as DemoDb
      if (Array.isArray(parsed.exams) && parsed.exams.length > 0) {
        return parsed
      }
    }
  } catch {
    // ignore corrupt localStorage
  }
  const seeded = seedInitialDb()
  saveDb(seeded)
  return seeded
}

function saveDb(db: DemoDb): void {
  try {
    localStorage.setItem(STORE_KEY, JSON.stringify(db))
  } catch {
    // ignore quota errors
  }
}

export function getDemoUser(): DemoUser | null {
  try {
    const raw = localStorage.getItem(USER_KEY)
    if (raw) return JSON.parse(raw) as DemoUser
  } catch {
    // ignore
  }
  return null
}

export function setDemoUser(user: DemoUser): void {
  localStorage.setItem("access_token", `demo-token-${user.id}`)
  localStorage.setItem(USER_KEY, JSON.stringify(user))
}

export function clearDemoUser(): void {
  localStorage.removeItem("access_token")
  localStorage.removeItem(USER_KEY)
}

function toSummary(db: DemoDb, e: ExamDetailAdmin): ExamSummary {
  const attemptCount = db.attempts.filter((a) => a.exam_id === e.id).length
  const { groups: _g, questions: _q, ...rest } = e
  return {
    ...rest,
    question_count: e.questions.length,
    group_count: e.groups.length,
    part5_count: e.questions.filter((q) => q.part === 5).length,
    part6_count: e.questions.filter((q) => q.part === 6).length,
    part7_count: e.questions.filter((q) => q.part === 7).length,
    attempt_count: attemptCount,
  }
}

function gradeStoredAttempt(db: DemoDb, attempt: StoredAttempt, status: "submitted" | "expired"): void {
  const exam = db.exams.find((e) => e.id === attempt.exam_id)
  if (!exam) return
  let correct = 0
  let wrong = 0
  let skipped = 0
  for (const q of exam.questions) {
    const sel = attempt.answers[q.id] ?? null
    if (!sel) skipped++
    else if (sel === q.correct_option) correct++
    else wrong++
  }
  const total = exam.questions.length
  attempt.status = status
  attempt.submitted_at = new Date().toISOString()
  attempt.total_questions = total
  attempt.correct_count = correct
  attempt.wrong_count = wrong
  attempt.skipped_count = skipped
  attempt.score = total > 0 ? Math.round((correct / total) * 10000) / 100 : 0
  attempt.toeic_score = estimateToeicScore(correct, total)
}

function toSession(exam: ExamDetailAdmin, attempt: StoredAttempt): AttemptSession {
  const qMap = new Map(exam.questions.map((q) => [q.id, q]))
  const labels: Array<"A" | "B" | "C" | "D"> = ["A", "B", "C", "D"]
  const questions: StudentQuestion[] = []
  attempt.question_order.forEach((qid, idx) => {
    const q = qMap.get(qid)
    if (!q) return
    const order = attempt.option_order[qid] ?? ["A", "B", "C", "D"]
    const rawOpts = {
      A: q.option_a,
      B: q.option_b,
      C: q.option_c,
      D: q.option_d,
    }
    const options: StudentOption[] = order.map((key, oIdx) => ({
      key,
      label: labels[oIdx],
      text: rawOpts[key],
    }))
    questions.push({
      id: q.id,
      group_id: q.group_id,
      part: q.part,
      question_number: q.question_number,
      display_index: idx + 1,
      content: q.content,
      options,
      selected_option: attempt.answers[q.id] ?? null,
    })
  })
  const remaining =
    attempt.status === "in_progress"
      ? Math.max(0, Math.floor((new Date(attempt.expires_at).getTime() - Date.now()) / 1000))
      : 0
  return {
    id: attempt.id,
    exam_id: exam.id,
    exam_title: exam.title,
    duration_minutes: exam.duration_minutes,
    status: attempt.status,
    started_at: attempt.started_at,
    expires_at: attempt.expires_at,
    remaining_seconds: remaining,
    submitted_at: attempt.submitted_at,
    total_questions: questions.length,
    groups: exam.groups,
    questions,
  }
}

export const demoApi = {
  listPublishedExams: async () => {
    const db = loadDb()
    const list = db.exams.filter((e) => e.is_published).map((e) => toSummary(db, e))
    return { data: list, count: list.length }
  },
  listMyAttempts: async () => {
    const db = loadDb()
    const user = getDemoUser() ?? DEMO_STUDENT
    const list: AttemptHistoryItem[] = db.attempts
      .filter((a) => a.user_id === user.id || user.is_superuser)
      .sort((a, b) => b.started_at.localeCompare(a.started_at))
      .map((a) => {
        const exam = db.exams.find((e) => e.id === a.exam_id)
        return {
          id: a.id,
          exam_id: a.exam_id,
          exam_title: exam?.title ?? "Đề thi đã xóa",
          status: a.status,
          started_at: a.started_at,
          submitted_at: a.submitted_at,
          total_questions: a.total_questions,
          correct_count: a.correct_count,
          wrong_count: a.wrong_count,
          skipped_count: a.skipped_count,
          score: a.score,
          toeic_score: a.toeic_score,
        }
      })
    return { data: list, count: list.length }
  },
  startExam: async (examId: string) => {
    const db = loadDb()
    const exam = db.exams.find((e) => e.id === examId)
    if (!exam) throw new Error("Không tìm thấy đề thi.")
    const user = getDemoUser() ?? DEMO_STUDENT
    const existing = db.attempts.find(
      (a) =>
        a.exam_id === examId &&
        a.user_id === user.id &&
        a.status === "in_progress" &&
        new Date(a.expires_at).getTime() > Date.now(),
    )
    if (existing) return toSession(exam, existing)

    // Shuffle respecting exam/group/question flags
    let p5 = exam.questions.filter((q) => q.part === 5).sort((a, b) => a.order_index - b.order_index)
    if (exam.shuffle_questions) {
      const movable = shuffle(p5.filter((q) => q.shuffle_question))
      let mIdx = 0
      p5 = p5.map((q) => (q.shuffle_question ? movable[mIdx++] : q))
    }
    const ordered: QuestionAdmin[] = [...p5]
    for (const part of [6, 7]) {
      let pgs = exam.groups.filter((g) => g.part === part).sort((a, b) => a.order_index - b.order_index)
      if (exam.shuffle_questions && part === 7) pgs = shuffle(pgs)
      for (const g of pgs) {
        const gqs = exam.questions.filter((q) => q.group_id === g.id).sort((a, b) => a.order_index - b.order_index)
        ordered.push(...(g.shuffle_questions ? shuffle(gqs) : gqs))
      }
    }
    const optionOrder: Record<string, Array<"A" | "B" | "C" | "D">> = {}
    for (const q of exam.questions) {
      optionOrder[q.id] =
        exam.shuffle_answers && q.shuffle_answers
          ? shuffle(["A", "B", "C", "D"] as const)
          : ["A", "B", "C", "D"]
    }
    const now = Date.now()
    const attempt: StoredAttempt = {
      id: `attempt-${now}`,
      exam_id: exam.id,
      user_id: user.id,
      student_email: user.email,
      student_name: user.full_name,
      status: "in_progress",
      started_at: new Date(now).toISOString(),
      expires_at: new Date(now + exam.duration_minutes * 60_000).toISOString(),
      submitted_at: null,
      total_questions: ordered.length,
      correct_count: 0,
      wrong_count: 0,
      skipped_count: ordered.length,
      score: 0,
      toeic_score: 5,
      question_order: ordered.map((q) => q.id),
      option_order: optionOrder,
      answers: {},
    }
    db.attempts.unshift(attempt)
    saveDb(db)
    return toSession(exam, attempt)
  },
  getAttemptSession: async (attemptId: string) => {
    const db = loadDb()
    const attempt = db.attempts.find((a) => a.id === attemptId)
    if (!attempt) throw new Error("Không tìm thấy lượt làm bài.")
    const exam = db.exams.find((e) => e.id === attempt.exam_id)
    if (!exam) throw new Error("Không tìm thấy đề thi.")
    if (attempt.status === "in_progress" && Date.now() >= new Date(attempt.expires_at).getTime()) {
      gradeStoredAttempt(db, attempt, "expired")
      saveDb(db)
    }
    return toSession(exam, attempt)
  },
  saveAnswer: async (
    attemptId: string,
    questionId: string,
    selectedOption: "A" | "B" | "C" | "D" | null,
  ): Promise<SaveAnswerResponse> => {
    const db = loadDb()
    const attempt = db.attempts.find((a) => a.id === attemptId)
    if (!attempt || attempt.status !== "in_progress") {
      throw { response: { data: { detail: "Bài thi đã kết thúc." } } }
    }
    attempt.answers[questionId] = selectedOption
    saveDb(db)
    const answered = Object.values(attempt.answers).filter(Boolean).length
    return {
      question_id: questionId,
      selected_option: selectedOption,
      answered_count: answered,
      unanswered_count: Math.max(0, attempt.total_questions - answered),
      saved_at: new Date().toISOString(),
    }
  },
  submitAttempt: async (attemptId: string): Promise<SubmitAttemptResponse> => {
    const db = loadDb()
    const attempt = db.attempts.find((a) => a.id === attemptId)
    if (!attempt) throw new Error("Không tìm thấy lượt làm bài.")
    const exam = db.exams.find((e) => e.id === attempt.exam_id)
    if (attempt.status === "in_progress") {
      gradeStoredAttempt(
        db,
        attempt,
        Date.now() >= new Date(attempt.expires_at).getTime() ? "expired" : "submitted",
      )
      saveDb(db)
    }
    return {
      id: attempt.id,
      exam_id: attempt.exam_id,
      exam_title: exam?.title ?? "",
      status: attempt.status,
      started_at: attempt.started_at,
      submitted_at: attempt.submitted_at ?? new Date().toISOString(),
      total_questions: attempt.total_questions,
      correct_count: attempt.correct_count,
      wrong_count: attempt.wrong_count,
      skipped_count: attempt.skipped_count,
      score: attempt.score,
      toeic_score: attempt.toeic_score,
    }
  },
  getAttemptResult: async (attemptId: string): Promise<AttemptResultDetail> => {
    const db = loadDb()
    const attempt = db.attempts.find((a) => a.id === attemptId)
    if (!attempt) throw new Error("Không tìm thấy lượt làm bài.")
    const exam = db.exams.find((e) => e.id === attempt.exam_id)
    if (!exam) throw new Error("Không tìm thấy đề thi.")
    if (attempt.status === "in_progress") {
      gradeStoredAttempt(db, attempt, "submitted")
      saveDb(db)
    }
    const qMap = new Map(exam.questions.map((q) => [q.id, q]))
    const partStats: Record<string, { correct: number; wrong: number; skipped: number; total: number }> = {
      "Part 5": { correct: 0, wrong: 0, skipped: 0, total: 0 },
      "Part 6": { correct: 0, wrong: 0, skipped: 0, total: 0 },
      "Part 7": { correct: 0, wrong: 0, skipped: 0, total: 0 },
    }
    const questions = attempt.question_order
      .map((qid, idx) => {
        const q = qMap.get(qid)
        if (!q) return null
        const sel = attempt.answers[qid] ?? null
        const isCorr = sel === null ? null : sel === q.correct_option
        const pk = `Part ${q.part}`
        partStats[pk].total++
        if (sel === null) partStats[pk].skipped++
        else if (isCorr) partStats[pk].correct++
        else partStats[pk].wrong++
        return {
          id: q.id,
          group_id: q.group_id,
          part: q.part,
          question_number: q.question_number,
          display_index: idx + 1,
          content: q.content,
          option_a: q.option_a,
          option_b: q.option_b,
          option_c: q.option_c,
          option_d: q.option_d,
          correct_option: q.correct_option,
          selected_option: sel,
          is_correct: isCorr,
          hint: q.hint,
        }
      })
      .filter((x): x is NonNullable<typeof x> => x !== null)

    return {
      id: attempt.id,
      exam_id: attempt.exam_id,
      exam_title: exam.title,
      status: attempt.status,
      started_at: attempt.started_at,
      submitted_at: attempt.submitted_at ?? new Date().toISOString(),
      total_questions: attempt.total_questions,
      correct_count: attempt.correct_count,
      wrong_count: attempt.wrong_count,
      skipped_count: attempt.skipped_count,
      score: attempt.score,
      toeic_score: attempt.toeic_score,
      part_stats: partStats,
      groups: exam.groups,
      questions,
    }
  },
  listAllExams: async () => {
    const db = loadDb()
    const list = db.exams.map((e) => toSummary(db, e))
    return { data: list, count: list.length }
  },
  importDocx: async (file: File, expectedPrefix?: string): Promise<ImportExamResult> => {
    const name = file.name || "exam.docx"
    if (!name.toLowerCase().endsWith(".docx")) {
      throw {
        response: {
          data: {
            message: "Chỉ hỗ trợ tệp Microsoft Word (.docx).",
            errors: [{ line: null, tag: "FILE", message: `Định dạng '${name}' không hợp lệ.` }],
          },
        },
      }
    }
    if (name.toLowerCase().includes("invalid") || name.toLowerCase().includes("rollback")) {
      throw {
        response: {
          data: {
            message: `Phát hiện 6 lỗi định dạng trong tệp '${name}'. Hệ thống đã hủy (rollback) toàn bộ quá trình import.`,
            errors: [
              { line: 12, tag: "D", message: "Câu 102 bị thiếu hoặc để trống đáp án (D)." },
              { line: 16, tag: "KEY", message: "Câu 102 có đáp án đúng không hợp lệ 'E'. Chỉ chấp nhận A, B, C hoặc D." },
              { line: 19, tag: "GROUP_END", message: "Chưa đóng thẻ [GROUP_END] cho nhóm '131-132'." },
              { line: 19, tag: "END_PASSAGE", message: "Nhóm '131-132' chưa đóng thẻ [END_PASSAGE]." },
              { line: 18, tag: "PASSAGE", message: "Nhóm '131-132' bị thiếu nội dung đoạn văn." },
              { line: 18, tag: "GROUP_START", message: "Nhóm '131-132' không chứa câu hỏi nào." },
            ],
          },
        },
      }
    }
    // Demo clone of ETS Test 10 template for live interactive preview
    const db = loadDb()
    const base = db.exams[0]
    const newId = `exam-import-${Date.now()}`
    const prefix = expectedPrefix?.trim() || "2386400700"
    const now = new Date().toISOString()
    const cloned: ExamDetailAdmin = {
      ...base,
      id: newId,
      title: `${name.replace(/\.docx$/i, "")} (Bản nháp Demo)`,
      tag_prefix: prefix,
      is_published: false,
      published_at: null,
      source_filename: name,
      created_at: now,
      updated_at: now,
      groups: base.groups.map((g) => ({ ...g, id: `${newId}-${g.id}`, exam_id: newId })),
      questions: base.questions.map((q) => ({
        ...q,
        id: `${newId}-${q.id}`,
        exam_id: newId,
        group_id: q.group_id ? `${newId}-${q.group_id}` : null,
      })),
    }
    db.exams.unshift(cloned)
    saveDb(db)
    return {
      exam: toSummary(db, cloned),
      imported_questions: cloned.questions.length,
      imported_groups: cloned.groups.length,
      message: `Import thành công '${cloned.title}' (${cloned.questions.length} câu hỏi, ${cloned.groups.length} nhóm).`,
    }
  },
  getExamDetailAdmin: async (examId: string) => {
    const db = loadDb()
    const exam = db.exams.find((e) => e.id === examId)
    if (!exam) throw new Error("Không tìm thấy đề thi.")
    return { ...exam, ...toSummary(db, exam) }
  },
  updateExam: async (examId: string, data: Partial<ExamSummary>) => {
    const db = loadDb()
    const exam = db.exams.find((e) => e.id === examId)
    if (!exam) throw new Error("Không tìm thấy đề thi.")
    Object.assign(exam, data, { updated_at: new Date().toISOString() })
    saveDb(db)
    return toSummary(db, exam)
  },
  publishExam: async (examId: string, isPublished: boolean) => {
    const db = loadDb()
    const exam = db.exams.find((e) => e.id === examId)
    if (!exam) throw new Error("Không tìm thấy đề thi.")
    exam.is_published = isPublished
    exam.published_at = isPublished ? new Date().toISOString() : null
    exam.updated_at = new Date().toISOString()
    saveDb(db)
    return toSummary(db, exam)
  },
  updateGroup: async (examId: string, groupId: string, data: Partial<QuestionGroup>) => {
    const db = loadDb()
    const exam = db.exams.find((e) => e.id === examId)
    const grp = exam?.groups.find((g) => g.id === groupId)
    if (!grp) throw new Error("Không tìm thấy nhóm.")
    Object.assign(grp, data)
    saveDb(db)
    return grp
  },
  updateQuestion: async (examId: string, questionId: string, data: Partial<QuestionAdmin>) => {
    const db = loadDb()
    const exam = db.exams.find((e) => e.id === examId)
    const q = exam?.questions.find((x) => x.id === questionId)
    if (!q) throw new Error("Không tìm thấy câu hỏi.")
    Object.assign(q, data)
    saveDb(db)
    return q
  },
  deleteExam: async (examId: string) => {
    const db = loadDb()
    db.exams = db.exams.filter((e) => e.id !== examId)
    db.attempts = db.attempts.filter((a) => a.exam_id !== examId)
    saveDb(db)
    return { message: "Đã xóa đề thi thành công." }
  },
  getExamAnalytics: async (examId: string): Promise<ExamAnalytics> => {
    const db = loadDb()
    const exam = db.exams.find((e) => e.id === examId)
    if (!exam) throw new Error("Không tìm thấy đề thi.")
    const attempts = db.attempts.filter((a) => a.exam_id === examId)
    const completed = attempts.filter((a) => a.status !== "in_progress")
    const scores = completed.map((a) => a.score)
    const toeics = completed.map((a) => a.toeic_score)
    const avgScore = scores.length ? Math.round((scores.reduce((a, b) => a + b, 0) / scores.length) * 100) / 100 : 0
    const avgToeic = toeics.length ? Math.round((toeics.reduce((a, b) => a + b, 0) / toeics.length) * 10) / 10 : 0

    const partTotals: Record<number, [number, number]> = { 5: [0, 0], 6: [0, 0], 7: [0, 0] }
    const wrongStats = exam.questions.map((q) => {
      let wrongHits = 0
      for (const a of completed) {
        partTotals[q.part][1]++
        if (a.answers[q.id] === q.correct_option) partTotals[q.part][0]++
        else wrongHits++
      }
      return {
        question_id: q.id,
        question_number: q.question_number,
        part: q.part,
        content: q.content,
        correct_option: q.correct_option,
        wrong_count: wrongHits,
        answered_count: completed.length,
        wrong_rate: completed.length ? Math.round((wrongHits / completed.length) * 1000) / 10 : 0,
      }
    })
    const topWrong = completed.length
      ? wrongStats
          .filter((w) => w.wrong_count > 0)
          .sort((a, b) => b.wrong_count - a.wrong_count || a.question_number - b.question_number)
          .slice(0, 10)
      : []

    return {
      exam_id: exam.id,
      exam_title: exam.title,
      is_published: exam.is_published,
      question_count: exam.questions.length,
      total_attempts: attempts.length,
      completed_attempts: completed.length,
      in_progress_attempts: attempts.length - completed.length,
      average_score: avgScore,
      average_toeic_score: avgToeic,
      highest_score: scores.length ? Math.max(...scores) : 0,
      lowest_score: scores.length ? Math.min(...scores) : 0,
      part_accuracy: {
        "Part 5": partTotals[5][1] ? Math.round((partTotals[5][0] / partTotals[5][1]) * 1000) / 10 : 0,
        "Part 6": partTotals[6][1] ? Math.round((partTotals[6][0] / partTotals[6][1]) * 1000) / 10 : 0,
        "Part 7": partTotals[7][1] ? Math.round((partTotals[7][0] / partTotals[7][1]) * 1000) / 10 : 0,
      },
      top_wrong_questions: topWrong,
      recent_attempts: attempts.slice(0, 20).map((a) => ({
        attempt_id: a.id,
        student_email: a.student_email,
        student_name: a.student_name,
        status: a.status,
        correct_count: a.correct_count,
        wrong_count: a.wrong_count,
        skipped_count: a.skipped_count,
        score: a.score,
        toeic_score: a.toeic_score,
        submitted_at: a.submitted_at,
      })),
    }
  },
}
