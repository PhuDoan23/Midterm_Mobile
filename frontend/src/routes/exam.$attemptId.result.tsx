import { useQuery } from "@tanstack/react-query"
import { createFileRoute, Link, redirect } from "@tanstack/react-router"
import {
  ArrowLeft,
  Award,
  CheckCircle2,
  Lightbulb,
  Loader2,
  MinusCircle,
  XCircle,
} from "lucide-react"
import { useMemo, useState } from "react"

import { Badge } from "@/components/ui/badge"
import { Button } from "@/components/ui/button"
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from "@/components/ui/card"
import { Tabs, TabsList, TabsTrigger } from "@/components/ui/tabs"
import { isLoggedIn } from "@/hooks/useAuth"
import { type QuestionGroup, toeicApi } from "@/lib/toeicApi"

export const Route = createFileRoute("/exam/$attemptId/result")({
  component: ExamResultPage,
  beforeLoad: async () => {
    if (!isLoggedIn()) {
      throw redirect({ to: "/login" })
    }
  },
  head: () => ({
    meta: [{ title: "Kết quả bài thi TOEIC Reading" }],
  }),
})

function ExamResultPage() {
  const { attemptId } = Route.useParams()
  const [filter, setFilter] = useState<"all" | "wrong" | "skipped" | "correct">(
    "all",
  )

  const { data: result, isLoading } = useQuery({
    queryKey: ["attemptResult", attemptId],
    queryFn: () => toeicApi.getAttemptResult(attemptId),
  })

  const groupsMap = useMemo(() => {
    const m = new Map<string, QuestionGroup>()
    for (const g of result?.groups ?? []) m.set(g.id, g)
    return m
  }, [result?.groups])

  if (isLoading || !result) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-background text-muted-foreground">
        <Loader2 className="mr-2 h-6 w-6 animate-spin" />
        Đang chấm điểm và tải kết quả chi tiết...
      </div>
    )
  }

  const filteredQuestions = result.questions.filter((q) => {
    if (filter === "correct") return q.is_correct === true
    if (filter === "wrong") return q.selected_option !== null && q.is_correct === false
    if (filter === "skipped") return q.selected_option === null
    return true
  })

  return (
    <div className="min-h-screen bg-muted/30 pb-16">
      <div className="max-w-5xl mx-auto px-4 py-6 space-y-6">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <Button asChild variant="ghost" size="sm">
            <Link to="/exams">
              <ArrowLeft className="mr-1.5 h-4 w-4" />
              Về danh sách đề thi
            </Link>
          </Button>
          <Button asChild variant="outline" size="sm">
            <Link to="/history">Xem lịch sử làm bài</Link>
          </Button>
        </div>

        {/* Hero Summary */}
        <div className="rounded-2xl bg-gradient-to-br from-blue-600 via-indigo-600 to-violet-700 text-white p-6 md:p-8 shadow-lg">
          <div className="flex flex-col md:flex-row md:items-center md:justify-between gap-6">
            <div className="space-y-2">
              <Badge className="bg-white/20 text-white border-0">
                <Award className="mr-1.5 h-3.5 w-3.5" />
                {result.status === "expired"
                  ? "Đã tự động nộp do hết giờ"
                  : "Kết quả chấm điểm tự động"}
              </Badge>
              <h1 className="text-2xl md:text-3xl font-bold">
                {result.exam_title}
              </h1>
              <p className="text-blue-100 text-sm">
                Nộp lúc: {new Date(result.submitted_at).toLocaleString("vi-VN")}
              </p>
            </div>
            <div className="rounded-xl bg-white/15 backdrop-blur px-6 py-4 text-center shrink-0">
              <div className="text-xs uppercase tracking-wider text-blue-100">
                Điểm TOEIC Reading ước lượng
              </div>
              <div className="text-4xl md:text-5xl font-extrabold mt-1">
                {result.toeic_score}
                <span className="text-lg font-medium text-blue-100">/495</span>
              </div>
              <div className="text-sm font-semibold mt-1 text-emerald-200">
                Độ chính xác: {result.score}%
              </div>
            </div>
          </div>

          <div className="grid grid-cols-3 gap-3 mt-6">
            <div className="rounded-xl bg-emerald-500/25 border border-emerald-300/30 p-3 text-center">
              <CheckCircle2 className="h-5 w-5 mx-auto mb-1 text-emerald-200" />
              <div className="text-2xl font-bold">{result.correct_count}</div>
              <div className="text-xs text-emerald-100">Số câu đúng</div>
            </div>
            <div className="rounded-xl bg-rose-500/25 border border-rose-300/30 p-3 text-center">
              <XCircle className="h-5 w-5 mx-auto mb-1 text-rose-200" />
              <div className="text-2xl font-bold">{result.wrong_count}</div>
              <div className="text-xs text-rose-100">Số câu sai</div>
            </div>
            <div className="rounded-xl bg-white/15 border border-white/25 p-3 text-center">
              <MinusCircle className="h-5 w-5 mx-auto mb-1 text-slate-200" />
              <div className="text-2xl font-bold">{result.skipped_count}</div>
              <div className="text-xs text-slate-100">Bỏ qua</div>
            </div>
          </div>
        </div>

        {/* Breakdown by Part */}
        <Card>
          <CardHeader>
            <CardTitle>Phân tích theo từng phần (Part 5, 6, 7)</CardTitle>
            <CardDescription>
              Tổng cộng {result.total_questions} câu hỏi
            </CardDescription>
          </CardHeader>
          <CardContent className="grid gap-4 md:grid-cols-3">
            {Object.entries(result.part_stats).map(([part, stat]) => {
              const pct =
                stat.total > 0
                  ? Math.round((stat.correct / stat.total) * 100)
                  : 0
              return (
                <div key={part} className="rounded-lg border p-4 space-y-2">
                  <div className="flex items-center justify-between">
                    <span className="font-bold">{part}</span>
                    <Badge variant="outline">{pct}%</Badge>
                  </div>
                  <div className="h-2.5 rounded-full bg-muted overflow-hidden">
                    <div
                      className="h-full bg-emerald-500 rounded-full"
                      style={{ width: `${pct}%` }}
                    />
                  </div>
                  <div className="text-xs text-muted-foreground flex justify-between">
                    <span className="text-emerald-600 font-medium">
                      Đúng: {stat.correct}
                    </span>
                    <span className="text-rose-600 font-medium">
                      Sai: {stat.wrong}
                    </span>
                    <span>Bỏ qua: {stat.skipped}</span>
                  </div>
                </div>
              )
            })}
          </CardContent>
        </Card>

        {/* Detailed Question Review */}
        <Card>
          <CardHeader className="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
            <div>
              <CardTitle>Xem lại chi tiết từng câu &amp; Gợi ý giải thích</CardTitle>
              <CardDescription>
                Hiển thị {filteredQuestions.length} câu theo bộ lọc
              </CardDescription>
            </div>
            <Tabs
              value={filter}
              onValueChange={(v) =>
                setFilter(v as "all" | "wrong" | "skipped" | "correct")
              }
            >
              <TabsList>
                <TabsTrigger value="all">Tất cả ({result.total_questions})</TabsTrigger>
                <TabsTrigger value="wrong">Sai ({result.wrong_count})</TabsTrigger>
                <TabsTrigger value="skipped">Bỏ qua ({result.skipped_count})</TabsTrigger>
                <TabsTrigger value="correct">Đúng ({result.correct_count})</TabsTrigger>
              </TabsList>
            </Tabs>
          </CardHeader>
          <CardContent className="space-y-4">
            {filteredQuestions.map((q) => {
              const group = q.group_id ? groupsMap.get(q.group_id) : undefined
              const isSkipped = q.selected_option === null
              const isCorrect = q.is_correct === true
              return (
                <div
                  key={q.id}
                  className={`rounded-xl border p-4 space-y-3 ${
                    isCorrect
                      ? "border-emerald-500/40 bg-emerald-500/5"
                      : isSkipped
                        ? "border-slate-300 dark:border-slate-700 bg-muted/20"
                        : "border-rose-500/40 bg-rose-500/5"
                  }`}
                >
                  <div className="flex items-center justify-between gap-2 flex-wrap">
                    <div className="flex items-center gap-2">
                      <Badge variant="outline" className="font-mono">
                        Câu {q.display_index} (#{q.question_number})
                      </Badge>
                      <Badge variant="secondary">Part {q.part}</Badge>
                    </div>
                    {isCorrect ? (
                      <Badge className="bg-emerald-600 text-white">
                        <CheckCircle2 className="mr-1 h-3.5 w-3.5" />
                        Chính xác
                      </Badge>
                    ) : isSkipped ? (
                      <Badge variant="secondary">
                        <MinusCircle className="mr-1 h-3.5 w-3.5" />
                        Bỏ qua
                      </Badge>
                    ) : (
                      <Badge variant="destructive">
                        <XCircle className="mr-1 h-3.5 w-3.5" />
                        Sai (Bạn chọn {q.selected_option})
                      </Badge>
                    )}
                  </div>

                  {group && (
                    <details className="rounded-lg border bg-background/80 px-3 py-2 text-xs">
                      <summary className="cursor-pointer font-semibold text-blue-600">
                        Xem đoạn văn — {group.title}
                      </summary>
                      <pre className="mt-2 whitespace-pre-wrap font-sans text-xs leading-relaxed text-muted-foreground max-h-60 overflow-y-auto">
                        {group.passage_content}
                      </pre>
                    </details>
                  )}

                  <p className="font-medium text-sm md:text-base whitespace-pre-line">
                    {q.content}
                  </p>

                  <div className="grid gap-2 sm:grid-cols-2 text-sm">
                    {(["A", "B", "C", "D"] as const).map((opt) => {
                      const text =
                        opt === "A"
                          ? q.option_a
                          : opt === "B"
                            ? q.option_b
                            : opt === "C"
                              ? q.option_c
                              : q.option_d
                      const isKey = q.correct_option === opt
                      const isUserPick = q.selected_option === opt
                      return (
                        <div
                          key={opt}
                          className={`rounded-lg border px-3 py-2 flex items-start gap-2 ${
                            isKey
                              ? "border-emerald-600 bg-emerald-500/15 font-semibold"
                              : isUserPick
                                ? "border-rose-500 bg-rose-500/15 line-through"
                                : "bg-background"
                          }`}
                        >
                          <span className="font-bold">{opt}.</span>
                          <span className="flex-1">{text}</span>
                          {isKey && (
                            <CheckCircle2 className="h-4 w-4 text-emerald-600 shrink-0 mt-0.5" />
                          )}
                          {isUserPick && !isKey && (
                            <XCircle className="h-4 w-4 text-rose-600 shrink-0 mt-0.5" />
                          )}
                        </div>
                      )
                    })}
                  </div>

                  {q.hint && (
                    <div className="rounded-lg bg-amber-500/10 border border-amber-500/30 px-3 py-2 text-xs md:text-sm text-amber-900 dark:text-amber-200 flex items-start gap-2">
                      <Lightbulb className="h-4 w-4 shrink-0 mt-0.5 text-amber-600" />
                      <span>
                        <strong>Gợi ý giải thích:</strong> {q.hint}
                      </span>
                    </div>
                  )}
                </div>
              )
            })}
          </CardContent>
        </Card>
      </div>
    </div>
  )
}
