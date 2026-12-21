import { useQuery } from "@tanstack/react-query"
import { createFileRoute, Link } from "@tanstack/react-router"
import {
  AlertCircle,
  ArrowLeft,
  Award,
  BarChart3,
  Loader2,
  TrendingUp,
  Users,
} from "lucide-react"

import { Badge } from "@/components/ui/badge"
import { Button } from "@/components/ui/button"
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from "@/components/ui/card"
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from "@/components/ui/table"
import { toeicApi } from "@/lib/toeicApi"

export const Route = createFileRoute("/_layout/lecturer/analytics/$examId")({
  component: ExamAnalyticsPage,
  head: () => ({
    meta: [{ title: "Thống kê & Phân tích đề thi" }],
  }),
})

function ExamAnalyticsPage() {
  const { examId } = Route.useParams()
  const { data: analytics, isLoading } = useQuery({
    queryKey: ["examAnalytics", examId],
    queryFn: () => toeicApi.getExamAnalytics(examId),
  })

  if (isLoading || !analytics) {
    return (
      <div className="flex items-center justify-center py-20 text-muted-foreground">
        <Loader2 className="mr-2 h-5 w-5 animate-spin" />
        Đang tổng hợp số liệu thống kê...
      </div>
    )
  }

  return (
    <div className="space-y-6">
      <div className="space-y-1">
        <Button asChild variant="ghost" size="sm" className="-ml-2">
          <Link to="/lecturer/exams">
            <ArrowLeft className="mr-1.5 h-4 w-4" />
            Quay lại danh sách
          </Link>
        </Button>
        <div className="flex flex-wrap items-center justify-between gap-3">
          <div>
            <h1 className="text-2xl font-bold tracking-tight flex items-center gap-2">
              <BarChart3 className="h-6 w-6 text-blue-600" />
              Thống kê &amp; Phân tích
            </h1>
            <p className="text-sm text-muted-foreground mt-0.5">
              {analytics.exam_title} · {analytics.question_count} câu hỏi
            </p>
          </div>
          <Button asChild variant="outline" size="sm">
            <Link to="/lecturer/exams/$examId" params={{ examId }}>
              Xem nội dung đề
            </Link>
          </Button>
        </div>
      </div>

      {/* KPI Summary Cards */}
      <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
        <Card>
          <CardHeader className="flex flex-row items-center justify-between pb-2">
            <CardTitle className="text-sm font-medium text-muted-foreground">
              Tổng lượt làm bài
            </CardTitle>
            <Users className="h-4 w-4 text-blue-600" />
          </CardHeader>
          <CardContent>
            <div className="text-3xl font-bold">{analytics.total_attempts}</div>
            <p className="text-xs text-muted-foreground mt-1">
              {analytics.completed_attempts} đã nộp ·{" "}
              {analytics.in_progress_attempts} đang làm
            </p>
          </CardContent>
        </Card>

        <Card>
          <CardHeader className="flex flex-row items-center justify-between pb-2">
            <CardTitle className="text-sm font-medium text-muted-foreground">
              Điểm trung bình (%)
            </CardTitle>
            <TrendingUp className="h-4 w-4 text-emerald-600" />
          </CardHeader>
          <CardContent>
            <div className="text-3xl font-bold">{analytics.average_score}%</div>
            <p className="text-xs text-muted-foreground mt-1">
              Cao nhất: {analytics.highest_score}% · Thấp nhất:{" "}
              {analytics.lowest_score}%
            </p>
          </CardContent>
        </Card>

        <Card>
          <CardHeader className="flex flex-row items-center justify-between pb-2">
            <CardTitle className="text-sm font-medium text-muted-foreground">
              TOEIC Reading TB
            </CardTitle>
            <Award className="h-4 w-4 text-amber-500" />
          </CardHeader>
          <CardContent>
            <div className="text-3xl font-bold text-blue-600">
              {analytics.average_toeic_score}
              <span className="text-base font-normal text-muted-foreground">
                /495
              </span>
            </div>
            <p className="text-xs text-muted-foreground mt-1">
              Điểm quy đổi trung bình
            </p>
          </CardContent>
        </Card>

        <Card>
          <CardHeader className="flex flex-row items-center justify-between pb-2">
            <CardTitle className="text-sm font-medium text-muted-foreground">
              Câu sai nhiều nhất
            </CardTitle>
            <AlertCircle className="h-4 w-4 text-rose-600" />
          </CardHeader>
          <CardContent>
            <div className="text-3xl font-bold text-rose-600">
              {analytics.top_wrong_questions[0]
                ? `Câu ${analytics.top_wrong_questions[0].question_number}`
                : "—"}
            </div>
            <p className="text-xs text-muted-foreground mt-1">
              {analytics.top_wrong_questions[0]
                ? `${analytics.top_wrong_questions[0].wrong_rate}% sinh viên làm sai`
                : "Chưa có dữ liệu bài nộp"}
            </p>
          </CardContent>
        </Card>
      </div>

      {/* Accuracy by Part */}
      <Card>
        <CardHeader>
          <CardTitle>Tỷ lệ trả lời đúng theo từng Part</CardTitle>
          <CardDescription>
            Giúp giảng viên nhận diện phần kiến thức sinh viên đang yếu.
          </CardDescription>
        </CardHeader>
        <CardContent className="space-y-4">
          {Object.entries(analytics.part_accuracy).map(([part, pct]) => (
            <div key={part} className="space-y-1.5">
              <div className="flex justify-between text-sm font-medium">
                <span>{part}</span>
                <span>{pct}%</span>
              </div>
              <div className="h-3 w-full rounded-full bg-muted overflow-hidden">
                <div
                  className="h-full rounded-full bg-gradient-to-r from-blue-500 to-indigo-600 transition-all"
                  style={{ width: `${Math.min(100, Math.max(0, pct))}%` }}
                />
              </div>
            </div>
          ))}
        </CardContent>
      </Card>

      {/* Top 10 Most Missed Questions */}
      <Card>
        <CardHeader>
          <CardTitle className="flex items-center gap-2">
            <AlertCircle className="h-5 w-5 text-rose-600" />
            Top 10 câu hỏi nhiều sinh viên làm sai nhất
          </CardTitle>
          <CardDescription>
            Thống kê tính trên {analytics.completed_attempts} lượt làm bài đã hoàn thành (bao gồm cả câu bỏ qua).
          </CardDescription>
        </CardHeader>
        <CardContent>
          {analytics.top_wrong_questions.length === 0 ? (
            <p className="text-sm text-muted-foreground py-8 text-center">
              Chưa có dữ liệu câu sai (chưa có bài thi nào được nộp).
            </p>
          ) : (
            <div className="overflow-x-auto">
              <Table>
                <TableHeader>
                  <TableRow>
                    <TableHead className="w-16">#</TableHead>
                    <TableHead className="w-24">Câu hỏi</TableHead>
                    <TableHead className="w-20">Part</TableHead>
                    <TableHead>Nội dung tóm tắt</TableHead>
                    <TableHead className="w-24 text-center">ĐA đúng</TableHead>
                    <TableHead className="w-32 text-right">Số lần sai</TableHead>
                  </TableRow>
                </TableHeader>
                <TableBody>
                  {analytics.top_wrong_questions.map((item, idx) => (
                    <TableRow key={item.question_id}>
                      <TableCell className="font-bold text-rose-600">
                        {idx + 1}
                      </TableCell>
                      <TableCell className="font-mono font-semibold">
                        Câu {item.question_number}
                      </TableCell>
                      <TableCell>
                        <Badge variant="outline">P{item.part}</Badge>
                      </TableCell>
                      <TableCell className="max-w-md truncate text-sm">
                        {item.content}
                      </TableCell>
                      <TableCell className="text-center">
                        <Badge className="bg-emerald-600 text-white">
                          {item.correct_option}
                        </Badge>
                      </TableCell>
                      <TableCell className="text-right font-semibold text-rose-600 whitespace-nowrap">
                        {item.wrong_count}/{item.answered_count} ({item.wrong_rate}%)
                      </TableCell>
                    </TableRow>
                  ))}
                </TableBody>
              </Table>
            </div>
          )}
        </CardContent>
      </Card>

      {/* Recent Attempts */}
      <Card>
        <CardHeader>
          <CardTitle>Lượt làm bài gần đây</CardTitle>
        </CardHeader>
        <CardContent>
          {analytics.recent_attempts.length === 0 ? (
            <p className="text-sm text-muted-foreground py-6 text-center">
              Chưa có sinh viên nào làm đề thi này.
            </p>
          ) : (
            <div className="overflow-x-auto">
              <Table>
                <TableHeader>
                  <TableRow>
                    <TableHead>Sinh viên</TableHead>
                    <TableHead>Trạng thái</TableHead>
                    <TableHead className="text-center">Đúng / Sai / Bỏ qua</TableHead>
                    <TableHead className="text-center">Điểm (%)</TableHead>
                    <TableHead className="text-center">TOEIC</TableHead>
                    <TableHead>Thời điểm nộp</TableHead>
                  </TableRow>
                </TableHeader>
                <TableBody>
                  {analytics.recent_attempts.map((r) => (
                    <TableRow key={r.attempt_id}>
                      <TableCell>
                        <div className="font-medium">
                          {r.student_name || "—"}
                        </div>
                        <div className="text-xs text-muted-foreground">
                          {r.student_email}
                        </div>
                      </TableCell>
                      <TableCell>
                        <Badge
                          variant={
                            r.status === "in_progress" ? "outline" : "default"
                          }
                        >
                          {r.status === "in_progress"
                            ? "Đang làm"
                            : r.status === "expired"
                              ? "Hết giờ"
                              : "Đã nộp"}
                        </Badge>
                      </TableCell>
                      <TableCell className="text-center text-sm">
                        <span className="text-emerald-600 font-semibold">
                          {r.correct_count}
                        </span>
                        {" / "}
                        <span className="text-rose-600 font-semibold">
                          {r.wrong_count}
                        </span>
                        {" / "}
                        <span className="text-muted-foreground">
                          {r.skipped_count}
                        </span>
                      </TableCell>
                      <TableCell className="text-center font-semibold">
                        {r.score}%
                      </TableCell>
                      <TableCell className="text-center font-bold text-blue-600">
                        {r.toeic_score}/495
                      </TableCell>
                      <TableCell className="text-xs text-muted-foreground">
                        {r.submitted_at
                          ? new Date(r.submitted_at).toLocaleString("vi-VN")
                          : "Đang làm..."}
                      </TableCell>
                    </TableRow>
                  ))}
                </TableBody>
              </Table>
            </div>
          )}
        </CardContent>
      </Card>
    </div>
  )
}
