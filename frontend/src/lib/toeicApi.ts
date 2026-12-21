import axios from "axios"
import { demoApi, IS_DEMO_MODE } from "@/lib/demoStore"

const API_BASE = `${import.meta.env.VITE_API_URL ?? ""}/api/v1`

const api = axios.create({
  baseURL: API_BASE,
})

api.interceptors.request.use((config) => {
  const token = localStorage.getItem("access_token")
  if (token) {
    config.headers.Authorization = `Bearer ${token}`
  }
  return config
})

export interface ExamSummary {
  id: string
  title: string
  description: string | null
  duration_minutes: number
  tag_prefix: string
  shuffle_questions: boolean
  shuffle_answers: boolean
  is_published: boolean
  published_at: string | null
  source_filename: string | null
  question_count: number
  group_count: number
  part5_count: number
  part6_count: number
  part7_count: number
  attempt_count: number
  created_at: string
  updated_at: string
}

export interface QuestionGroup {
  id: string
  exam_id: string
  part: number
  group_code: string
  title: string
  passage_content: string
  passage_image_url: string | null
  order_index: number
  shuffle_questions: boolean
}

export interface QuestionAdmin {
  id: string
  exam_id: string
  group_id: string | null
  part: number
  question_number: number
  content: string
  option_a: string
  option_b: string
  option_c: string
  option_d: string
  correct_option: "A" | "B" | "C" | "D"
  hint: string | null
  shuffle_question: boolean
  shuffle_answers: boolean
  order_index: number
}

export interface ExamDetailAdmin extends ExamSummary {
  groups: QuestionGroup[]
  questions: QuestionAdmin[]
}

export interface ImportErrorDetail {
  line: number | null
  tag: string | null
  message: string
}

export interface ImportExamResult {
  exam: ExamSummary
  imported_questions: number
  imported_groups: number
  message: string
}

export interface StudentOption {
  key: "A" | "B" | "C" | "D"
  label: "A" | "B" | "C" | "D"
  text: string
}

export interface StudentQuestion {
  id: string
  group_id: string | null
  part: number
  question_number: number
  display_index: number
  content: string
  options: StudentOption[]
  selected_option: "A" | "B" | "C" | "D" | null
}

export interface AttemptSession {
  id: string
  exam_id: string
  exam_title: string
  duration_minutes: number
  status: "in_progress" | "submitted" | "expired"
  started_at: string
  expires_at: string
  remaining_seconds: number
  submitted_at: string | null
  total_questions: number
  groups: QuestionGroup[]
  questions: StudentQuestion[]
}

export interface SaveAnswerResponse {
  question_id: string
  selected_option: "A" | "B" | "C" | "D" | null
  answered_count: number
  unanswered_count: number
  saved_at: string
}

export interface SubmitAttemptResponse {
  id: string
  exam_id: string
  exam_title: string
  status: "in_progress" | "submitted" | "expired"
  started_at: string
  submitted_at: string
  total_questions: number
  correct_count: number
  wrong_count: number
  skipped_count: number
  score: number
  toeic_score: number
}

export interface ReviewQuestion {
  id: string
  group_id: string | null
  part: number
  question_number: number
  display_index: number
  content: string
  option_a: string
  option_b: string
  option_c: string
  option_d: string
  correct_option: "A" | "B" | "C" | "D"
  selected_option: "A" | "B" | "C" | "D" | null
  is_correct: boolean | null
  hint: string | null
}

export interface AttemptResultDetail extends SubmitAttemptResponse {
  part_stats: Record<
    string,
    { correct: number; wrong: number; skipped: number; total: number }
  >
  groups: QuestionGroup[]
  questions: ReviewQuestion[]
}

export interface AttemptHistoryItem {
  id: string
  exam_id: string
  exam_title: string
  status: "in_progress" | "submitted" | "expired"
  started_at: string
  submitted_at: string | null
  total_questions: number
  correct_count: number
  wrong_count: number
  skipped_count: number
  score: number
  toeic_score: number
}

export interface TopWrongQuestion {
  question_id: string
  question_number: number
  part: number
  content: string
  correct_option: "A" | "B" | "C" | "D"
  wrong_count: number
  answered_count: number
  wrong_rate: number
}

export interface RecentAttemptStat {
  attempt_id: string
  student_email: string
  student_name: string | null
  status: string
  correct_count: number
  wrong_count: number
  skipped_count: number
  score: number
  toeic_score: number
  submitted_at: string | null
}

export interface ExamAnalytics {
  exam_id: string
  exam_title: string
  is_published: boolean
  question_count: number
  total_attempts: number
  completed_attempts: number
  in_progress_attempts: number
  average_score: number
  average_toeic_score: number
  highest_score: number
  lowest_score: number
  part_accuracy: Record<string, number>
  top_wrong_questions: TopWrongQuestion[]
  recent_attempts: RecentAttemptStat[]
}

export const toeicApi = IS_DEMO_MODE
  ? demoApi
  : {
      // Student
      listPublishedExams: async () => {
        const res = await api.get<{ data: ExamSummary[]; count: number }>("/exams/")
        return res.data
      },
      listMyAttempts: async () => {
        const res = await api.get<{ data: AttemptHistoryItem[]; count: number }>(
          "/attempts/me",
        )
        return res.data
      },
      startExam: async (examId: string) => {
        const res = await api.post<AttemptSession>(`/attempts/start/${examId}`)
        return res.data
      },
      getAttemptSession: async (attemptId: string) => {
        const res = await api.get<AttemptSession>(`/attempts/${attemptId}`)
        return res.data
      },
      saveAnswer: async (
        attemptId: string,
        questionId: string,
        selectedOption: "A" | "B" | "C" | "D" | null,
      ) => {
        const res = await api.put<SaveAnswerResponse>(
          `/attempts/${attemptId}/answer`,
          {
            question_id: questionId,
            selected_option: selectedOption,
          },
        )
        return res.data
      },
      submitAttempt: async (attemptId: string) => {
        const res = await api.post<SubmitAttemptResponse>(
          `/attempts/${attemptId}/submit`,
        )
        return res.data
      },
      getAttemptResult: async (attemptId: string) => {
        const res = await api.get<AttemptResultDetail>(
          `/attempts/${attemptId}/result`,
        )
        return res.data
      },

      // Lecturer / Admin
      listAllExams: async () => {
        const res = await api.get<{ data: ExamSummary[]; count: number }>(
          "/exams/manage",
        )
        return res.data
      },
      importDocx: async (file: File, expectedPrefix?: string) => {
        const form = new FormData()
        form.append("file", file)
        if (expectedPrefix?.trim()) {
          form.append("expected_prefix", expectedPrefix.trim())
        }
        const res = await api.post<ImportExamResult>("/exams/import", form, {
          headers: { "Content-Type": "multipart/form-data" },
        })
        return res.data
      },
      getExamDetailAdmin: async (examId: string) => {
        const res = await api.get<ExamDetailAdmin>(`/exams/${examId}/manage`)
        return res.data
      },
      updateExam: async (
        examId: string,
        data: Partial<
          Pick<
            ExamSummary,
            | "title"
            | "description"
            | "duration_minutes"
            | "shuffle_questions"
            | "shuffle_answers"
          >
        >,
      ) => {
        const res = await api.patch<ExamSummary>(`/exams/${examId}`, data)
        return res.data
      },
      publishExam: async (examId: string, isPublished: boolean) => {
        const res = await api.patch<ExamSummary>(`/exams/${examId}/publish`, {
          is_published: isPublished,
        })
        return res.data
      },
      updateGroup: async (
        examId: string,
        groupId: string,
        data: Partial<
          Pick<
            QuestionGroup,
            "title" | "passage_content" | "passage_image_url" | "shuffle_questions"
          >
        >,
      ) => {
        const res = await api.patch<QuestionGroup>(
          `/exams/${examId}/groups/${groupId}`,
          data,
        )
        return res.data
      },
      updateQuestion: async (
        examId: string,
        questionId: string,
        data: Partial<
          Pick<
            QuestionAdmin,
            | "content"
            | "option_a"
            | "option_b"
            | "option_c"
            | "option_d"
            | "correct_option"
            | "hint"
            | "shuffle_question"
            | "shuffle_answers"
          >
        >,
      ) => {
        const res = await api.patch<QuestionAdmin>(
          `/exams/${examId}/questions/${questionId}`,
          data,
        )
        return res.data
      },
      deleteExam: async (examId: string) => {
        const res = await api.delete<{ message: string }>(`/exams/${examId}`)
        return res.data
      },
      getExamAnalytics: async (examId: string) => {
        const res = await api.get<ExamAnalytics>(`/exams/${examId}/analytics`)
        return res.data
      },
    }
