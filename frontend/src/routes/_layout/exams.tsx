import { useMutation, useQuery } from "@tanstack/react-query"
import { createFileRoute, useNavigate } from "@tanstack/react-router"
import {
  BookOpenCheck,
  Clock,
  Layers,
  ListChecks,
  Loader2,
  Play,
  Shuffle,
  Smartphone,
} from "lucide-react"
import { useState } from "react"
import { toast } from "sonner"

import { Badge } from "@/components/ui/badge"
import { Button } from "@/components/ui/button"
import {
  Card,
  CardContent,
  CardDescription,
  CardFooter,
  CardHeader,
  CardTitle,
} from "@/components/ui/card"
import { type ExamSummary, toeicApi } from "@/lib/toeicApi"

export const Route = createFileRoute("/_layout/exams")({
  component: StudentExamsPage,
  head: () => ({
    meta: [{ title: "Danh sách đề thi TOEIC Reading" }],
  }),
})

function StudentExamsPage() {
  const navigate = useNavigate()
  const [mobilePreview, setMobilePreview] = useState(false)
  const { data, isLoading } = useQuery({
    queryKey: ["publishedExams"],
    queryFn: toeicApi.listPublishedExams,
  })

  const startMutation = useMutation({
    mutationFn: (examId: string) => toeicApi.startExam(examId),
    onSuccess: (session) => {
      navigate({ to: "/exam/$attemptId", params: { attemptId: session.id } })
    },
    onError: (err: unknown) => {
      const msg =
        (err as { response?: { data?: { detail?: string } } })?.response?.data
          ?.detail ?? "Không thể bắt đầu bài thi."
      toast.error(msg)
    },
  })

  const exams: ExamSummary[] = data?.data ?? []

  return (
    <div className="space-y-6">
      <div className="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
        <div>
          <h1 className="text-2xl font-bold tracking-tight flex items-center gap-2">
            <BookOpenCheck className="h-6 w-6 text-blue-600" />
            Danh sách đề thi TOEIC Reading
          </h1>
          <p className="text-sm text-muted-foreground mt-1">
            Chọn đề thi đã được giảng viên kích hoạt để bắt đầu làm bài. Hỗ trợ lưu tạm tự động khi đang làm.
          </p>
        </div>
        <Button
          variant={mobilePreview ? "default" : "outline"}
          size="sm"
          onClick={() => setMobilePreview((v) => !v)}
          className="self-start"
        >
          <Smartphone className="mr-2 h-4 w-4" />
          {mobilePreview ? "Chế độ Desktop" : "Xem thử khung Mobile"}
        </Button>
      </div>

      <div
        className={
          mobilePreview
            ? "mx-auto max-w-[410px] rounded-[2rem] border-8 border-slate-800 bg-background p-4 shadow-2xl"
            : ""
        }
      >
        {isLoading ? (
          <div className="flex items-center justify-center py-20 text-muted-foreground">
            <Loader2 className="mr-2 h-5 w-5 animate-spin" />
            Đang tải danh sách đề thi...
          </div>
        ) : exams.length === 0 ? (
          <Card className="text-center py-12">
            <CardContent className="space-y-3">
              <BookOpenCheck className="h-12 w-12 mx-auto text-muted-foreground/50" />
              <h2 className="text-lg font-semibold">Chưa có đề thi nào được xuất bản</h2>
              <p className="text-sm text-muted-foreground">
                Vui lòng quay lại sau khi giảng viên kích hoạt ca thi.
              </p>
            </CardContent>
          </Card>
        ) : (
          <div
            className={
              mobilePreview
                ? "grid gap-4 grid-cols-1"
                : "grid gap-5 md:grid-cols-2 xl:grid-cols-3"
            }
          >
            {exams.map((exam) => (
              <Card
                key={exam.id}
                className="flex flex-col justify-between transition-all hover:shadow-md hover:border-blue-500/60"
              >
                <CardHeader className="space-y-2">
                  <div className="flex items-start justify-between gap-2">
                    <Badge className="bg-emerald-600 hover:bg-emerald-700 text-white">
                      Đang mở
                    </Badge>
                    {(exam.shuffle_questions || exam.shuffle_answers) && (
                      <Badge variant="outline" className="text-xs">
                        <Shuffle className="mr-1 h-3 w-3" />
                        Trộn đề
                      </Badge>
                    )}
                  </div>
                  <CardTitle className="text-lg leading-snug">
                    {exam.title}
                  </CardTitle>
                  {exam.description && (
                    <CardDescription className="line-clamp-3">
                      {exam.description}
                    </CardDescription>
                  )}
                </CardHeader>

                <CardContent className="space-y-3">
                  <div className="grid grid-cols-2 gap-2 text-sm">
                    <div className="flex items-center gap-2 rounded-lg bg-muted/60 px-3 py-2">
                      <Clock className="h-4 w-4 text-blue-600 shrink-0" />
                      <span className="font-medium">{exam.duration_minutes} phút</span>
                    </div>
                    <div className="flex items-center gap-2 rounded-lg bg-muted/60 px-3 py-2">
                      <ListChecks className="h-4 w-4 text-emerald-600 shrink-0" />
                      <span className="font-medium">{exam.question_count} câu hỏi</span>
                    </div>
                  </div>
                  <div className="flex flex-wrap gap-1.5 text-xs">
                    <Badge variant="secondary">
                      <Layers className="mr-1 h-3 w-3" />
                      P5: {exam.part5_count}
                    </Badge>
                    <Badge variant="secondary">P6: {exam.part6_count}</Badge>
                    <Badge variant="secondary">P7: {exam.part7_count}</Badge>
                    <Badge variant="outline">{exam.attempt_count} lượt thi</Badge>
                  </div>
                </CardContent>

                <CardFooter>
                  <Button
                    className="w-full font-semibold"
                    onClick={() => startMutation.mutate(exam.id)}
                    disabled={startMutation.isPending}
                  >
                    {startMutation.isPending ? (
                      <Loader2 className="mr-2 h-4 w-4 animate-spin" />
                    ) : (
                      <Play className="mr-2 h-4 w-4" />
                    )}
                    Bắt đầu làm bài
                  </Button>
                </CardFooter>
              </Card>
            ))}
          </div>
        )}
      </div>
    </div>
  )
}
