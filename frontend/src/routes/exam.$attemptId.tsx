import { useMutation, useQuery } from "@tanstack/react-query"
import { createFileRoute, Link, redirect, useNavigate } from "@tanstack/react-router"
import {
  AlertTriangle,
  Check,
  ChevronLeft,
  ChevronRight,
  Clock,
  Eraser,
  Grid,
  Loader2,
  Send,
  Smartphone,
} from "lucide-react"
import { useCallback, useEffect, useMemo, useRef, useState } from "react"
import { toast } from "sonner"

import { Badge } from "@/components/ui/badge"
import { Button } from "@/components/ui/button"
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog"
import { Sheet, SheetContent, SheetHeader, SheetTitle } from "@/components/ui/sheet"
import { isLoggedIn } from "@/hooks/useAuth"
import {
  type QuestionGroup,
  type StudentQuestion,
  toeicApi,
} from "@/lib/toeicApi"

export const Route = createFileRoute("/exam/$attemptId")({
  component: TakeExamPage,
  beforeLoad: async () => {
    if (!isLoggedIn()) {
      throw redirect({ to: "/login" })
    }
  },
  head: () => ({
    meta: [{ title: "Làm bài thi TOEIC Reading" }],
  }),
})

function formatClock(totalSeconds: number): string {
  const s = Math.max(0, Math.floor(totalSeconds))
  const h = Math.floor(s / 3600)
  const m = Math.floor((s % 3600) / 60)
  const sec = s % 60
  if (h > 0) {
    return `${String(h).padStart(2, "0")}:${String(m).padStart(2, "0")}:${String(sec).padStart(2, "0")}`
  }
  return `${String(m).padStart(2, "0")}:${String(sec).padStart(2, "0")}`
}

function TakeExamPage() {
  const { attemptId } = Route.useParams()
  const navigate = useNavigate()
  const storageKey = `toeic_draft_${attemptId}`

  const { data: session, isLoading } = useQuery({
    queryKey: ["attemptSession", attemptId],
    queryFn: () => toeicApi.getAttemptSession(attemptId),
    refetchOnWindowFocus: false,
  })

  const [answers, setAnswers] = useState<
    Record<string, "A" | "B" | "C" | "D" | null>
  >({})
  const [currentIndex, setCurrentIndex] = useState(0)
  const [remainingSeconds, setRemainingSeconds] = useState<number | null>(null)
  const [locked, setLocked] = useState(false)
  const [saveState, setSaveState] = useState<"idle" | "saving" | "saved" | "error">("idle")
  const [paletteOpen, setPaletteOpen] = useState(false)
  const [submitDialogOpen, setSubmitDialogOpen] = useState(false)
  const [mobileFrame, setMobileFrame] = useState(false)
  const autoSubmittedRef = useRef(false)
  const warnedTenRef = useRef(false)
  const warnedFiveRef = useRef(false)

  // Hydrate answers & countdown from server + localStorage backup
  useEffect(() => {
    if (!session) return
    if (session.status !== "in_progress") {
      setLocked(true)
      navigate({
        to: "/exam/$attemptId/result",
        params: { attemptId },
        replace: true,
      })
      return
    }
    const serverAnswers: Record<string, "A" | "B" | "C" | "D" | null> = {}
    for (const q of session.questions) {
      serverAnswers[q.id] = q.selected_option
    }
    try {
      const localRaw = localStorage.getItem(storageKey)
      if (localRaw) {
        const localDraft = JSON.parse(localRaw) as Record<
          string,
          "A" | "B" | "C" | "D" | null
        >
        for (const [qid, val] of Object.entries(localDraft)) {
          if (serverAnswers[qid] === null && val !== null) {
            serverAnswers[qid] = val
          }
        }
      }
    } catch {
      // Ignore malformed local draft
    }
    setAnswers(serverAnswers)
    setRemainingSeconds(session.remaining_seconds)
  }, [session, attemptId, navigate, storageKey])

  const submitMutation = useMutation({
    mutationFn: () => toeicApi.submitAttempt(attemptId),
    onSuccess: () => {
      try {
        localStorage.removeItem(storageKey)
      } catch {
        // ignore
      }
      setLocked(true)
      setSubmitDialogOpen(false)
      toast.success("Nộp bài thành công! Đang hiển thị kết quả...")
      navigate({
        to: "/exam/$attemptId/result",
        params: { attemptId },
        replace: true,
      })
    },
    onError: () => {
      toast.error("Nộp bài thất bại, vui lòng thử lại.")
    },
  })

  const triggerAutoSubmit = useCallback(() => {
    if (autoSubmittedRef.current) return
    autoSubmittedRef.current = true
    setLocked(true)
    toast.warning("Hết thời gian làm bài! Hệ thống tự động nộp bài.")
    submitMutation.mutate()
  }, [submitMutation])

  // Real-time 1-second countdown timer
  useEffect(() => {
    if (remainingSeconds === null || locked) return
    if (remainingSeconds <= 0) {
      triggerAutoSubmit()
      return
    }
    if (remainingSeconds <= 600 && !warnedTenRef.current) {
      warnedTenRef.current = true
      toast.warning("Cảnh báo: Còn dưới 10 phút làm bài!")
    }
    if (remainingSeconds <= 300 && !warnedFiveRef.current) {
      warnedFiveRef.current = true
      toast.error("Khẩn cấp: Còn dưới 5 phút! Hãy kiểm tra và nộp bài.")
    }
    const timer = window.setInterval(() => {
      setRemainingSeconds((prev) => {
        if (prev === null) return null
        if (prev <= 1) {
          window.clearInterval(timer)
          return 0
        }
        return prev - 1
      })
    }, 1000)
    return () => window.clearInterval(timer)
  }, [remainingSeconds, locked, triggerAutoSubmit])

  const groupsMap = useMemo(() => {
    const map = new Map<string, QuestionGroup>()
    for (const g of session?.groups ?? []) {
      map.set(g.id, g)
    }
    return map
  }, [session?.groups])

  const questions: StudentQuestion[] = session?.questions ?? []
  const currentQ = questions[currentIndex]
  const currentGroup = currentQ?.group_id
    ? groupsMap.get(currentQ.group_id)
    : undefined

  const answeredCount = useMemo(
    () => questions.filter((q) => Boolean(answers[q.id])).length,
    [questions, answers],
  )
  const unansweredCount = Math.max(0, questions.length - answeredCount)

  const handleSelectOption = async (
    questionId: string,
    optionKey: "A" | "B" | "C" | "D" | null,
  ) => {
    if (locked || submitMutation.isPending) return
    const nextAnswers = { ...answers, [questionId]: optionKey }
    setAnswers(nextAnswers)
    try {
      localStorage.setItem(storageKey, JSON.stringify(nextAnswers))
    } catch {
      // ignore storage quota errors
    }
    setSaveState("saving")
    try {
      await toeicApi.saveAnswer(attemptId, questionId, optionKey)
      setSaveState("saved")
    } catch (err: unknown) {
      const detail = (
        err as { response?: { data?: { detail?: string } } }
      )?.response?.data?.detail
      setSaveState("error")
      if (detail?.includes("hết thời gian") || detail?.includes("kết thúc")) {
        triggerAutoSubmit()
      } else {
        toast.error("Chưa đồng bộ được lên máy chủ, đã lưu tạm trên máy.")
      }
    }
  }

  if (isLoading || !session) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-background text-muted-foreground">
        <Loader2 className="mr-2 h-6 w-6 animate-spin" />
        Đang tải phòng thi TOEIC...
      </div>
    )
  }

  const isWarning = remainingSeconds !== null && remainingSeconds <= 600
  const isCritical = remainingSeconds !== null && remainingSeconds <= 300

  const renderPaletteGrid = () => (
    <div className="space-y-4">
      <div className="flex items-center justify-between text-xs text-muted-foreground">
        <span>
          Đã làm: <strong className="text-emerald-600">{answeredCount}</strong>
        </span>
        <span>
          Chưa làm: <strong className="text-amber-600">{unansweredCount}</strong>
        </span>
      </div>
      {[5, 6, 7].map((part) => {
        const items = questions
          .map((q, idx) => ({ q, idx }))
          .filter(({ q }) => q.part === part)
        if (items.length === 0) return null
        return (
          <div key={part} className="space-y-2">
            <h4 className="text-xs font-semibold uppercase tracking-wide text-muted-foreground">
              Part {part} ({items.length} câu)
            </h4>
            <div className="grid grid-cols-5 gap-1.5">
              {items.map(({ q, idx }) => {
                const isCurr = idx === currentIndex
                const isDone = Boolean(answers[q.id])
                return (
                  <button
                    key={q.id}
                    type="button"
                    onClick={() => {
                      setCurrentIndex(idx)
                      setPaletteOpen(false)
                    }}
                    className={`h-9 rounded-md text-xs font-semibold border transition-colors ${
                      isCurr
                        ? "bg-blue-600 text-white border-blue-600 ring-2 ring-blue-300"
                        : isDone
                          ? "bg-emerald-500/15 text-emerald-700 dark:text-emerald-300 border-emerald-500/60"
                          : "bg-background hover:bg-muted text-foreground"
                    }`}
                  >
                    {q.display_index}
                  </button>
                )
              })}
            </div>
          </div>
        )
      })}
    </div>
  )

  return (
    <div className="min-h-screen bg-muted/30 flex flex-col">
      {/* Sticky Top Exam Header */}
      <header className="sticky top-0 z-30 border-b bg-background/95 backdrop-blur px-3 md:px-6 h-16 flex items-center justify-between gap-2 shadow-sm">
        <div className="flex items-center gap-2 min-w-0">
          <Button
            variant="ghost"
            size="sm"
            className="hidden sm:inline-flex"
            asChild
          >
            <Link to="/exams">
              <ChevronLeft className="h-4 w-4 mr-1" />
              Thoát
            </Link>
          </Button>
          <div className="min-w-0">
            <h1 className="text-sm md:text-base font-bold truncate">
              {session.exam_title}
            </h1>
            <div className="flex items-center gap-2 text-[11px] text-muted-foreground">
              <span>
                {answeredCount}/{questions.length} đã chọn
              </span>
              {saveState === "saving" && (
                <span className="text-blue-600">• Đang lưu...</span>
              )}
              {saveState === "saved" && (
                <span className="text-emerald-600 flex items-center gap-0.5">
                  <Check className="h-3 w-3" /> Đã lưu tạm
                </span>
              )}
            </div>
          </div>
        </div>

        <div className="flex items-center gap-2">
          <div
            className={`flex items-center gap-1.5 rounded-full px-3 py-1.5 font-mono text-sm md:text-base font-bold border ${
              isCritical
                ? "bg-rose-600 text-white border-rose-700 animate-pulse"
                : isWarning
                  ? "bg-amber-500/20 text-amber-700 dark:text-amber-300 border-amber-500"
                  : "bg-blue-500/10 text-blue-700 dark:text-blue-300 border-blue-500/40"
            }`}
          >
            <Clock className="h-4 w-4" />
            {formatClock(remainingSeconds ?? session.remaining_seconds)}
          </div>

          <Button
            variant="outline"
            size="icon"
            className="hidden lg:inline-flex"
            title="Xem thử giao diện mobile"
            onClick={() => setMobileFrame((v) => !v)}
          >
            <Smartphone className="h-4 w-4" />
          </Button>

          <Button
            variant="outline"
            size="sm"
            onClick={() => setPaletteOpen(true)}
            className="lg:hidden"
          >
            <Grid className="h-4 w-4 mr-1" />
            Phiếu
          </Button>

          <Button
            size="sm"
            className="bg-emerald-600 hover:bg-emerald-700 text-white font-semibold"
            onClick={() => setSubmitDialogOpen(true)}
            disabled={locked || submitMutation.isPending}
          >
            <Send className="h-3.5 w-3.5 mr-1.5" />
            Nộp bài
          </Button>
        </div>
      </header>

      {/* Main Content */}
      <main
        className={`flex-1 w-full mx-auto p-3 md:p-6 ${
          mobileFrame
            ? "max-w-[430px] my-4 rounded-[2rem] border-8 border-slate-800 bg-background shadow-2xl"
            : "max-w-7xl"
        }`}
      >
        <div
          className={
            mobileFrame
              ? "space-y-4"
              : "grid gap-5 lg:grid-cols-[1fr_260px]"
          }
        >
          {/* Question & Passage Workspace */}
          {currentQ && (
            <div
              className={
                currentGroup && !mobileFrame
                  ? "grid gap-4 xl:grid-cols-2"
                  : "space-y-4"
              }
            >
              {/* Passage Card (Part 6 & Part 7) */}
              {currentGroup && (
                <div className="rounded-xl border bg-card p-4 md:p-6 shadow-sm flex flex-col max-h-[70vh]">
                  <div className="flex items-center gap-2 mb-2 flex-wrap">
                    <Badge className="bg-indigo-600 text-white">
                      Part {currentGroup.part}
                    </Badge>
                    <Badge variant="outline">
                      Nhóm {currentGroup.group_code}
                    </Badge>
                  </div>
                  <h2 className="text-sm font-semibold text-muted-foreground mb-3">
                    {currentGroup.title}
                  </h2>
                  <div className="overflow-y-auto pr-2 flex-1">
                    <pre className="whitespace-pre-wrap font-sans text-sm md:text-[15px] leading-relaxed text-foreground">
                      {currentGroup.passage_content}
                    </pre>
                  </div>
                </div>
              )}

              {/* Question Card */}
              <div className="rounded-xl border bg-card p-4 md:p-6 shadow-sm space-y-5 flex flex-col justify-between">
                <div className="space-y-4">
                  <div className="flex items-center justify-between gap-2 flex-wrap">
                    <div className="flex items-center gap-2">
                      <Badge className="bg-blue-600 text-white font-mono">
                        Câu {currentQ.display_index}/{questions.length}
                      </Badge>
                      <Badge variant="outline">Part {currentQ.part}</Badge>
                      <span className="text-xs text-muted-foreground">
                        (Mã gốc: #{currentQ.question_number})
                      </span>
                    </div>
                    {answers[currentQ.id] && (
                      <Button
                        variant="ghost"
                        size="sm"
                        className="text-xs text-muted-foreground hover:text-destructive"
                        onClick={() => handleSelectOption(currentQ.id, null)}
                        disabled={locked}
                      >
                        <Eraser className="h-3.5 w-3.5 mr-1" />
                        Bỏ chọn
                      </Button>
                    )}
                  </div>

                  <p className="text-base md:text-lg font-medium leading-relaxed whitespace-pre-line">
                    {currentQ.content}
                  </p>

                  <div className="space-y-2.5">
                    {currentQ.options.map((opt) => {
                      const isSelected = answers[currentQ.id] === opt.key
                      return (
                        <button
                          key={opt.key}
                          type="button"
                          disabled={locked}
                          onClick={() =>
                            handleSelectOption(
                              currentQ.id,
                              isSelected ? null : opt.key,
                            )
                          }
                          className={`w-full text-left rounded-xl border-2 px-4 py-3.5 transition-all flex items-start gap-3 ${
                            isSelected
                              ? "border-blue-600 bg-blue-500/10 shadow-sm"
                              : "border-border hover:border-blue-400/70 hover:bg-muted/40"
                          } ${locked ? "opacity-60 cursor-not-allowed" : "cursor-pointer"}`}
                        >
                          <span
                            className={`flex h-7 w-7 shrink-0 items-center justify-center rounded-full text-sm font-bold border ${
                              isSelected
                                ? "bg-blue-600 text-white border-blue-600"
                                : "bg-muted text-foreground border-border"
                            }`}
                          >
                            {opt.label}
                          </span>
                          <span className="text-sm md:text-base pt-0.5 flex-1">
                            {opt.text}
                          </span>
                        </button>
                      )
                    })}
                  </div>
                </div>

                {/* Prev / Next Navigation */}
                <div className="flex items-center justify-between pt-4 border-t">
                  <Button
                    variant="outline"
                    onClick={() => setCurrentIndex((i) => Math.max(0, i - 1))}
                    disabled={currentIndex === 0}
                  >
                    <ChevronLeft className="h-4 w-4 mr-1" />
                    Câu trước
                  </Button>
                  <span className="text-xs text-muted-foreground hidden sm:inline">
                    Nhấn lại đáp án đang chọn để hủy chọn
                  </span>
                  <Button
                    onClick={() =>
                      setCurrentIndex((i) =>
                        Math.min(questions.length - 1, i + 1),
                      )
                    }
                    disabled={currentIndex >= questions.length - 1}
                  >
                    Câu tiếp
                    <ChevronRight className="h-4 w-4 ml-1" />
                  </Button>
                </div>
              </div>
            </div>
          )}

          {/* Desktop Answer Sheet Palette */}
          {!mobileFrame && (
            <aside className="hidden lg:block rounded-xl border bg-card p-4 shadow-sm max-h-[82vh] overflow-y-auto sticky top-20">
              <h3 className="text-sm font-bold mb-3 flex items-center gap-2">
                <Grid className="h-4 w-4 text-blue-600" />
                Phiếu câu hỏi
              </h3>
              {renderPaletteGrid()}
            </aside>
          )}
        </div>
      </main>

      {/* Mobile Answer Palette Drawer */}
      <Sheet open={paletteOpen} onOpenChange={setPaletteOpen}>
        <SheetContent side="right" className="overflow-y-auto w-80">
          <SheetHeader className="mb-4">
            <SheetTitle>Phiếu câu hỏi ({answeredCount}/{questions.length})</SheetTitle>
          </SheetHeader>
          {renderPaletteGrid()}
        </SheetContent>
      </Sheet>

      {/* Submit Validation Confirmation Dialog */}
      <Dialog open={submitDialogOpen} onOpenChange={setSubmitDialogOpen}>
        <DialogContent>
          <DialogHeader>
            <DialogTitle className="flex items-center gap-2">
              {unansweredCount > 0 && (
                <AlertTriangle className="h-5 w-5 text-amber-500" />
              )}
              Xác nhận nộp bài thi
            </DialogTitle>
            <DialogDescription className="space-y-3 pt-2">
              <div className="grid grid-cols-2 gap-3 text-center">
                <div className="rounded-lg border bg-emerald-500/10 p-3">
                  <div className="text-2xl font-bold text-emerald-600">
                    {answeredCount}
                  </div>
                  <div className="text-xs text-muted-foreground">Câu đã trả lời</div>
                </div>
                <div className="rounded-lg border bg-amber-500/10 p-3">
                  <div className="text-2xl font-bold text-amber-600">
                    {unansweredCount}
                  </div>
                  <div className="text-xs text-muted-foreground">Câu chưa trả lời</div>
                </div>
              </div>
              {unansweredCount > 0 ? (
                <p className="text-sm text-amber-700 dark:text-amber-300 font-medium">
                  Cảnh báo: Bạn vẫn còn <strong>{unansweredCount} câu chưa chọn đáp án</strong>. Các câu chưa trả lời sẽ được tính là bỏ qua (0 điểm). Bạn có chắc chắn muốn nộp bài ngay?
                </p>
              ) : (
                <p className="text-sm text-emerald-700 dark:text-emerald-300">
                  Tuyệt vời! Bạn đã hoàn thành tất cả {questions.length} câu hỏi. Nhấn xác nhận để chấm điểm ngay.
                </p>
              )}
            </DialogDescription>
          </DialogHeader>
          <DialogFooter>
            <Button
              variant="outline"
              onClick={() => setSubmitDialogOpen(false)}
            >
              Quay lại kiểm tra
            </Button>
            <Button
              className="bg-emerald-600 hover:bg-emerald-700 text-white"
              onClick={() => submitMutation.mutate()}
              disabled={submitMutation.isPending}
            >
              {submitMutation.isPending && (
                <Loader2 className="mr-2 h-4 w-4 animate-spin" />
              )}
              Xác nhận nộp bài
            </Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>
    </div>
  )
}
