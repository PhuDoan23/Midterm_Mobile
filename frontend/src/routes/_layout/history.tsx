import { useQuery } from "@tanstack/react-query"
import { createFileRoute, Link } from "@tanstack/react-router"
import {
  CheckCircle2,
  Clock,
  Eye,
  History,
  Loader2,
  PlayCircle,
  XCircle,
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

export const Route = createFileRoute("/_layout/history")({
  component: AttemptHistoryPage,
  head: () => ({
    meta: [{ title: "Lịch sử làm bài TOEIC" }],
  }),
})

function AttemptHistoryPage() {
  const { data, isLoading } = useQuery({
    queryKey: ["myAttempts"],
    queryFn: toeicApi.listMyAttempts,
  })
  const attempts = data?.data ?? []

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-bold tracking-tight flex items-center gap-2">
          <History className="h-6 w-6 text-emerald-600" />
          Lịch sử làm bài
        </h1>
        <p className="text-sm text-muted-foreground mt-1">
          Theo dõi các lượt thi đã hoàn thành hoặc tiếp tục bài thi đang làm dở.
        </p>
      </div>

      <Card>
        <CardHeader>
          <CardTitle>Tất cả lượt thi ({attempts.length})</CardTitle>
          <CardDescription>
            Nhấn &ldquo;Xem kết quả&rdquo; để xem chi tiết đáp án đúng và gợi ý giải thích.
          </CardDescription>
        </CardHeader>
        <CardContent>
          {isLoading ? (
            <div className="flex items-center justify-center py-12 text-muted-foreground">
              <Loader2 className="mr-2 h-5 w-5 animate-spin" />
              Đang tải lịch sử...
            </div>
          ) : attempts.length === 0 ? (
            <div className="py-12 text-center space-y-3">
              <History className="mx-auto h-10 w-10 text-muted-foreground/50" />
              <p className="text-sm text-muted-foreground">
                Bạn chưa làm bài thi nào.
              </p>
              <Button asChild size="sm">
                <Link to="/exams">Đi tới phòng thi</Link>
              </Button>
            </div>
          ) : (
            <div className="overflow-x-auto">
              <Table>
                <TableHeader>
                  <TableRow>
                    <TableHead>Đề thi</TableHead>
                    <TableHead>Trạng thái</TableHead>
                    <TableHead className="text-center">Đúng / Sai / Bỏ qua</TableHead>
                    <TableHead className="text-center">Tỷ lệ</TableHead>
                    <TableHead className="text-center">TOEIC</TableHead>
                    <TableHead>Thời gian</TableHead>
                    <TableHead className="text-right">Thao tác</TableHead>
                  </TableRow>
                </TableHeader>
                <TableBody>
                  {attempts.map((a) => (
                    <TableRow key={a.id}>
                      <TableCell className="font-medium max-w-[240px] truncate">
                        {a.exam_title}
                      </TableCell>
                      <TableCell>
                        {a.status === "in_progress" ? (
                          <Badge variant="outline" className="border-amber-500 text-amber-600">
                            <Clock className="mr-1 h-3 w-3" />
                            Đang làm
                          </Badge>
                        ) : a.status === "expired" ? (
                          <Badge variant="destructive">
                            <XCircle className="mr-1 h-3 w-3" />
                            Hết giờ
                          </Badge>
                        ) : (
                          <Badge className="bg-emerald-600 text-white hover:bg-emerald-700">
                            <CheckCircle2 className="mr-1 h-3 w-3" />
                            Đã nộp
                          </Badge>
                        )}
                      </TableCell>
                      <TableCell className="text-center text-sm">
                        <span className="text-emerald-600 font-semibold">{a.correct_count}</span>
                        {" / "}
                        <span className="text-rose-600 font-semibold">{a.wrong_count}</span>
                        {" / "}
                        <span className="text-muted-foreground">{a.skipped_count}</span>
                      </TableCell>
                      <TableCell className="text-center font-semibold">
                        {a.status === "in_progress" ? "—" : `${a.score}%`}
                      </TableCell>
                      <TableCell className="text-center font-bold text-blue-600">
                        {a.status === "in_progress" ? "—" : `${a.toeic_score}/495`}
                      </TableCell>
                      <TableCell className="text-xs text-muted-foreground whitespace-nowrap">
                        {new Date(a.submitted_at || a.started_at).toLocaleString("vi-VN")}
                      </TableCell>
                      <TableCell className="text-right">
                        {a.status === "in_progress" ? (
                          <Button asChild size="sm">
                            <Link to="/exam/$attemptId" params={{ attemptId: a.id }}>
                              <PlayCircle className="mr-1.5 h-4 w-4" />
                              Làm tiếp
                            </Link>
                          </Button>
                        ) : (
                          <Button asChild size="sm" variant="outline">
                            <Link to="/exam/$attemptId/result" params={{ attemptId: a.id }}>
                              <Eye className="mr-1.5 h-4 w-4" />
                              Xem kết quả
                            </Link>
                          </Button>
                        )}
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
