import { useQuery } from "@tanstack/react-query"
import { createFileRoute, Link } from "@tanstack/react-router"
import {
  ArrowRight,
  Award,
  BookOpenCheck,
  Clock,
  FileUp,
  History,
  Sparkles,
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
import useAuth from "@/hooks/useAuth"
import { toeicApi } from "@/lib/toeicApi"

export const Route = createFileRoute("/_layout/")({
  component: Dashboard,
  head: () => ({
    meta: [{ title: "TOEIC Reading Studio - Dashboard" }],
  }),
})

function Dashboard() {
  const { user: currentUser } = useAuth()

  const { data: examsData } = useQuery({
    queryKey: ["publishedExams"],
    queryFn: toeicApi.listPublishedExams,
  })
  const { data: attemptsData } = useQuery({
    queryKey: ["myAttempts"],
    queryFn: toeicApi.listMyAttempts,
  })

  const publishedCount = examsData?.count ?? 0
  const attempts = attemptsData?.data ?? []
  const completed = attempts.filter((a) => a.status !== "in_progress")
  const bestToeic = completed.reduce((max, a) => Math.max(max, a.toeic_score), 0)

  return (
    <div className="space-y-8">
      <div className="relative overflow-hidden rounded-2xl border bg-gradient-to-br from-blue-600 via-indigo-600 to-violet-700 p-6 md:p-8 text-white shadow-lg">
        <div className="relative z-10 flex flex-col gap-4 md:flex-row md:items-center md:justify-between">
          <div className="space-y-2 max-w-2xl">
            <Badge className="bg-white/20 text-white hover:bg-white/30 border-0">
              <Sparkles className="mr-1.5 h-3.5 w-3.5" />
              TOEIC Reading Assessment Platform
            </Badge>
            <h1 className="text-2xl md:text-3xl font-bold tracking-tight">
              Xin chào, {currentUser?.full_name || currentUser?.email}
            </h1>
            <p className="text-blue-100 text-sm md:text-base">
              {currentUser?.is_superuser
                ? "Quản lý đề thi Word chuẩn hóa [MSSV_TAG], xem trước/chỉnh sửa, xuất bản ca thi và theo dõi thống kê phân tích chi tiết."
                : "Chọn đề thi TOEIC Reading (Part 5, 6, 7), làm bài với đồng hồ đếm ngược 75 phút, lưu tạm tự động và xem giải thích chi tiết sau khi nộp."}
            </p>
          </div>
          <div className="flex flex-wrap gap-3">
            <Button asChild size="lg" variant="secondary" className="font-semibold">
              <Link to="/exams">
                <BookOpenCheck className="mr-2 h-4 w-4" />
                Vào phòng thi
              </Link>
            </Button>
            {currentUser?.is_superuser && (
              <Button
                asChild
                size="lg"
                variant="outline"
                className="bg-white/10 text-white border-white/30 hover:bg-white/20 hover:text-white"
              >
                <Link to="/lecturer/exams">
                  <FileUp className="mr-2 h-4 w-4" />
                  Quản lý đề thi
                </Link>
              </Button>
            )}
          </div>
        </div>
      </div>

      <div className="grid gap-4 md:grid-cols-3">
        <Card>
          <CardHeader className="flex flex-row items-center justify-between pb-2">
            <CardTitle className="text-sm font-medium text-muted-foreground">
              Đề thi đang mở
            </CardTitle>
            <BookOpenCheck className="h-4 w-4 text-blue-600" />
          </CardHeader>
          <CardContent>
            <div className="text-3xl font-bold">{publishedCount}</div>
            <p className="text-xs text-muted-foreground mt-1">
              Sẵn sàng để sinh viên bắt đầu làm bài
            </p>
          </CardContent>
        </Card>
        <Card>
          <CardHeader className="flex flex-row items-center justify-between pb-2">
            <CardTitle className="text-sm font-medium text-muted-foreground">
              Lượt đã làm của bạn
            </CardTitle>
            <Clock className="h-4 w-4 text-emerald-600" />
          </CardHeader>
          <CardContent>
            <div className="text-3xl font-bold">{attempts.length}</div>
            <p className="text-xs text-muted-foreground mt-1">
              {completed.length} bài đã nộp & chấm điểm tự động
            </p>
          </CardContent>
        </Card>
        <Card>
          <CardHeader className="flex flex-row items-center justify-between pb-2">
            <CardTitle className="text-sm font-medium text-muted-foreground">
              Điểm TOEIC cao nhất
            </CardTitle>
            <Award className="h-4 w-4 text-amber-500" />
          </CardHeader>
          <CardContent>
            <div className="text-3xl font-bold">
              {bestToeic > 0 ? `${bestToeic}/495` : "—"}
            </div>
            <p className="text-xs text-muted-foreground mt-1">
              Quy đổi ước lượng kỹ năng Reading
            </p>
          </CardContent>
        </Card>
      </div>

      <div className="grid gap-4 md:grid-cols-2 lg:grid-cols-3">
        <Card className="hover:border-blue-500/60 transition-colors">
          <CardHeader>
            <CardTitle className="flex items-center gap-2 text-lg">
              <BookOpenCheck className="h-5 w-5 text-blue-600" />
              Phòng thi sinh viên
            </CardTitle>
            <CardDescription>
              Giao diện tối ưu di động & máy tính. Tự động lưu đáp án, hoán vị câu hỏi và đáp án, đếm ngược thời gian thực.
            </CardDescription>
          </CardHeader>
          <CardContent>
            <Button asChild variant="outline" className="w-full justify-between">
              <Link to="/exams">
                Xem danh sách đề thi
                <ArrowRight className="h-4 w-4" />
              </Link>
            </Button>
          </CardContent>
        </Card>

        <Card className="hover:border-emerald-500/60 transition-colors">
          <CardHeader>
            <CardTitle className="flex items-center gap-2 text-lg">
              <History className="h-5 w-5 text-emerald-600" />
              Lịch sử & Giải thích
            </CardTitle>
            <CardDescription>
              Xem lại số câu đúng/sai/bỏ qua, thống kê theo từng Part và đọc gợi ý giải thích chi tiết từng câu.
            </CardDescription>
          </CardHeader>
          <CardContent>
            <Button asChild variant="outline" className="w-full justify-between">
              <Link to="/history">
                Xem lịch sử làm bài
                <ArrowRight className="h-4 w-4" />
              </Link>
            </Button>
          </CardContent>
        </Card>

        {currentUser?.is_superuser && (
          <Card className="hover:border-violet-500/60 transition-colors">
            <CardHeader>
              <CardTitle className="flex items-center gap-2 text-lg">
                <FileUp className="h-5 w-5 text-violet-600" />
                Cổng giảng viên
              </CardTitle>
              <CardDescription>
                Import file Word có kiểm tra rollback, xem trước/sửa nội dung, kích hoạt ca thi và xem Top 10 câu sai nhiều nhất.
              </CardDescription>
            </CardHeader>
            <CardContent>
              <Button asChild variant="outline" className="w-full justify-between">
                <Link to="/lecturer/exams">
                  Mở trang quản lý đề
                  <ArrowRight className="h-4 w-4" />
                </Link>
              </Button>
            </CardContent>
          </Card>
        )}
      </div>
    </div>
  )
}
