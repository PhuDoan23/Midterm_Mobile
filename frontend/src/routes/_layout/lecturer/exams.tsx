import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query"
import { createFileRoute, Link, redirect } from "@tanstack/react-router"
import {
  AlertTriangle,
  BarChart3,
  CheckCircle2,
  Eye,
  FileUp,
  Globe,
  Loader2,
  Lock,
  Trash2,
  UploadCloud,
} from "lucide-react"
import { useRef, useState } from "react"
import { toast } from "sonner"

import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert"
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
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog"
import { Input } from "@/components/ui/input"
import { Label } from "@/components/ui/label"
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from "@/components/ui/table"
import { isLoggedIn } from "@/hooks/useAuth"
import { type ImportErrorDetail, toeicApi } from "@/lib/toeicApi"

export const Route = createFileRoute("/_layout/lecturer/exams")({
  component: LecturerExamsPage,
  beforeLoad: async () => {
    if (!isLoggedIn()) {
      throw redirect({ to: "/login" })
    }
  },
  head: () => ({
    meta: [{ title: "Quản lý đề thi - Giảng viên" }],
  }),
})

function LecturerExamsPage() {
  const queryClient = useQueryClient()
  const fileInputRef = useRef<HTMLInputElement>(null)
  const [selectedFile, setSelectedFile] = useState<File | null>(null)
  const [expectedPrefix, setExpectedPrefix] = useState("")
  const [importErrors, setImportErrors] = useState<ImportErrorDetail[]>([])
  const [importErrorMessage, setImportErrorMessage] = useState<string | null>(
    null,
  )
  const [deleteTarget, setDeleteTarget] = useState<{
    id: string
    title: string
  } | null>(null)

  const { data, isLoading } = useQuery({
    queryKey: ["lecturerExams"],
    queryFn: toeicApi.listAllExams,
  })

  const importMutation = useMutation({
    mutationFn: () => {
      if (!selectedFile) {
        throw new Error("Vui lòng chọn file .docx trước khi import.")
      }
      return toeicApi.importDocx(selectedFile, expectedPrefix)
    },
    onSuccess: (res) => {
      setImportErrors([])
      setImportErrorMessage(null)
      setSelectedFile(null)
      if (fileInputRef.current) fileInputRef.current.value = ""
      toast.success(res.message)
      queryClient.invalidateQueries({ queryKey: ["lecturerExams"] })
      queryClient.invalidateQueries({ queryKey: ["publishedExams"] })
    },
    onError: (err: unknown) => {
      const resp = (
        err as {
          response?: {
            data?: { message?: string; detail?: string; errors?: ImportErrorDetail[] }
          }
        }
      )?.response?.data
      setImportErrorMessage(
        resp?.message ??
          resp?.detail ??
          "Import thất bại. Hệ thống đã hủy (rollback) toàn bộ.",
      )
      setImportErrors(resp?.errors ?? [])
      toast.error("Import thất bại — đã rollback toàn bộ dữ liệu!")
    },
  })

  const publishMutation = useMutation({
    mutationFn: ({ id, publish }: { id: string; publish: boolean }) =>
      toeicApi.publishExam(id, publish),
    onSuccess: (updated) => {
      toast.success(
        updated.is_published
          ? `Đã kích hoạt ca thi: ${updated.title}`
          : `Đã đóng ca thi: ${updated.title}`,
      )
      queryClient.invalidateQueries({ queryKey: ["lecturerExams"] })
      queryClient.invalidateQueries({ queryKey: ["publishedExams"] })
    },
    onError: () => toast.error("Không thể cập nhật trạng thái xuất bản."),
  })

  const deleteMutation = useMutation({
    mutationFn: (id: string) => toeicApi.deleteExam(id),
    onSuccess: () => {
      setDeleteTarget(null)
      toast.success("Đã xóa đề thi.")
      queryClient.invalidateQueries({ queryKey: ["lecturerExams"] })
      queryClient.invalidateQueries({ queryKey: ["publishedExams"] })
    },
    onError: () => toast.error("Không thể xóa đề thi."),
  })

  const exams = data?.data ?? []

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-bold tracking-tight flex items-center gap-2">
          <FileUp className="h-6 w-6 text-violet-600" />
          Quản lý đề thi (Cổng Giảng viên)
        </h1>
        <p className="text-sm text-muted-foreground mt-1">
          Upload file Word (.docx) gắn thẻ chuẩn [MSSV_TAG], kiểm tra rollback nghiêm ngặt, xem trước/sửa nội dung, kích hoạt ca thi và xem thống kê phân tích.
        </p>
      </div>

      {/* Upload & Strict Rollback Panel */}
      <Card className="border-violet-500/30">
        <CardHeader>
          <CardTitle className="flex items-center gap-2 text-lg">
            <UploadCloud className="h-5 w-5 text-violet-600" />
            Import đề thi từ file Word (.docx)
          </CardTitle>
          <CardDescription>
            Nếu tệp có bất kỳ lỗi định dạng nào (thiếu thẻ, thiếu đáp án A/B/C/D, sai đáp án KEY, chưa đóng GROUP_END/END_PASSAGE, trùng số câu...), hệ thống sẽ <strong>rollback toàn bộ</strong> và liệt kê chi tiết để bạn chỉnh sửa.
          </CardDescription>
        </CardHeader>
        <CardContent className="space-y-4">
          <div className="grid gap-4 md:grid-cols-3">
            <div className="md:col-span-2 space-y-2">
              <Label htmlFor="docx-file">Chọn tệp Word (.docx)</Label>
              <Input
                ref={fileInputRef}
                id="docx-file"
                type="file"
                accept=".docx"
                onChange={(e) => {
                  setSelectedFile(e.target.files?.[0] ?? null)
                  setImportErrors([])
                  setImportErrorMessage(null)
                }}
              />
            </div>
            <div className="space-y-2">
              <Label htmlFor="mssv-prefix">Kiểm tra tiền tố MSSV (tuỳ chọn)</Label>
              <Input
                id="mssv-prefix"
                placeholder="VD: 2386400700"
                value={expectedPrefix}
                onChange={(e) => setExpectedPrefix(e.target.value)}
              />
            </div>
          </div>

          <div className="flex flex-wrap items-center gap-3">
            <Button
              onClick={() => importMutation.mutate()}
              disabled={!selectedFile || importMutation.isPending}
              className="bg-violet-600 hover:bg-violet-700 text-white"
            >
              {importMutation.isPending ? (
                <Loader2 className="mr-2 h-4 w-4 animate-spin" />
              ) : (
                <FileUp className="mr-2 h-4 w-4" />
              )}
              Kiểm tra &amp; Import vào CSDL
            </Button>
            {selectedFile && (
              <span className="text-sm text-muted-foreground">
                Đã chọn: <strong>{selectedFile.name}</strong> (
                {(selectedFile.size / 1024).toFixed(1)} KB)
              </span>
            )}
          </div>

          {importErrorMessage && (
            <Alert variant="destructive" className="mt-4">
              <AlertTriangle className="h-4 w-4" />
              <AlertTitle>Đã hủy (Rollback) toàn bộ quá trình Import!</AlertTitle>
              <AlertDescription className="space-y-3 mt-2">
                <p>{importErrorMessage}</p>
                {importErrors.length > 0 && (
                  <div className="max-h-64 overflow-y-auto rounded-md border border-destructive/40 bg-background text-foreground">
                    <Table>
                      <TableHeader>
                        <TableRow>
                          <TableHead className="w-20">Dòng</TableHead>
                          <TableHead className="w-32">Thẻ lỗi</TableHead>
                          <TableHead>Mô tả chi tiết</TableHead>
                        </TableRow>
                      </TableHeader>
                      <TableBody>
                        {importErrors.map((e, idx) => (
                          <TableRow key={`${e.line}-${e.tag}-${idx}`}>
                            <TableCell className="font-mono text-xs">
                              {e.line ?? "—"}
                            </TableCell>
                            <TableCell>
                              <Badge variant="outline" className="font-mono text-xs">
                                {e.tag ?? "ERROR"}
                              </Badge>
                            </TableCell>
                            <TableCell className="text-sm">{e.message}</TableCell>
                          </TableRow>
                        ))}
                      </TableBody>
                    </Table>
                  </div>
                )}
              </AlertDescription>
            </Alert>
          )}
        </CardContent>
      </Card>

      {/* Exam Management Table */}
      <Card>
        <CardHeader>
          <CardTitle>Danh sách đề thi ({exams.length})</CardTitle>
          <CardDescription>
            Xem trước để rà soát chính tả/nội dung trước khi kích hoạt ca thi cho sinh viên.
          </CardDescription>
        </CardHeader>
        <CardContent>
          {isLoading ? (
            <div className="flex items-center justify-center py-12 text-muted-foreground">
              <Loader2 className="mr-2 h-5 w-5 animate-spin" />
              Đang tải danh sách đề thi...
            </div>
          ) : exams.length === 0 ? (
            <div className="py-12 text-center text-muted-foreground text-sm">
              Chưa có đề thi nào. Hãy upload file Word chuẩn hóa ở khung phía trên.
            </div>
          ) : (
            <div className="overflow-x-auto">
              <Table>
                <TableHeader>
                  <TableRow>
                    <TableHead>Tên đề thi</TableHead>
                    <TableHead className="text-center">Tag MSSV</TableHead>
                    <TableHead className="text-center">Câu / Nhóm</TableHead>
                    <TableHead className="text-center">Thời lượng</TableHead>
                    <TableHead className="text-center">Lượt thi</TableHead>
                    <TableHead className="text-center">Trạng thái</TableHead>
                    <TableHead className="text-right">Thao tác</TableHead>
                  </TableRow>
                </TableHeader>
                <TableBody>
                  {exams.map((exam) => (
                    <TableRow key={exam.id}>
                      <TableCell>
                        <div className="font-semibold">{exam.title}</div>
                        <div className="text-xs text-muted-foreground">
                          P5: {exam.part5_count} · P6: {exam.part6_count} · P7: {exam.part7_count}
                          {exam.source_filename ? ` · ${exam.source_filename}` : ""}
                        </div>
                      </TableCell>
                      <TableCell className="text-center">
                        <Badge variant="outline" className="font-mono text-xs">
                          {exam.tag_prefix}
                        </Badge>
                      </TableCell>
                      <TableCell className="text-center text-sm">
                        <span className="font-semibold">{exam.question_count}</span>
                        {" / "}
                        <span className="text-muted-foreground">{exam.group_count}</span>
                      </TableCell>
                      <TableCell className="text-center text-sm">
                        {exam.duration_minutes} phút
                      </TableCell>
                      <TableCell className="text-center font-semibold">
                        {exam.attempt_count}
                      </TableCell>
                      <TableCell className="text-center">
                        {exam.is_published ? (
                          <Badge className="bg-emerald-600 text-white hover:bg-emerald-700">
                            <CheckCircle2 className="mr-1 h-3 w-3" />
                            Đang mở
                          </Badge>
                        ) : (
                          <Badge variant="secondary">Bản nháp</Badge>
                        )}
                      </TableCell>
                      <TableCell className="text-right">
                        <div className="flex items-center justify-end gap-1.5 flex-wrap">
                          <Button
                            size="sm"
                            variant={exam.is_published ? "outline" : "default"}
                            onClick={() =>
                              publishMutation.mutate({
                                id: exam.id,
                                publish: !exam.is_published,
                              })
                            }
                            disabled={publishMutation.isPending}
                          >
                            {exam.is_published ? (
                              <>
                                <Lock className="mr-1 h-3.5 w-3.5" />
                                Đóng ca
                              </>
                            ) : (
                              <>
                                <Globe className="mr-1 h-3.5 w-3.5" />
                                Kích hoạt
                              </>
                            )}
                          </Button>
                          <Button asChild size="sm" variant="outline">
                            <Link
                              to="/lecturer/exams/$examId"
                              params={{ examId: exam.id }}
                            >
                              <Eye className="mr-1 h-3.5 w-3.5" />
                              Xem/Sửa
                            </Link>
                          </Button>
                          <Button asChild size="sm" variant="outline">
                            <Link
                              to="/lecturer/analytics/$examId"
                              params={{ examId: exam.id }}
                            >
                              <BarChart3 className="mr-1 h-3.5 w-3.5" />
                              Thống kê
                            </Link>
                          </Button>
                          <Button
                            size="icon"
                            variant="ghost"
                            className="text-destructive hover:text-destructive"
                            onClick={() =>
                              setDeleteTarget({ id: exam.id, title: exam.title })
                            }
                          >
                            <Trash2 className="h-4 w-4" />
                          </Button>
                        </div>
                      </TableCell>
                    </TableRow>
                  ))}
                </TableBody>
              </Table>
            </div>
          )}
        </CardContent>
      </Card>

      <Dialog
        open={Boolean(deleteTarget)}
        onOpenChange={(open) => !open && setDeleteTarget(null)}
      >
        <DialogContent>
          <DialogHeader>
            <DialogTitle>Xác nhận xóa đề thi</DialogTitle>
            <DialogDescription>
              Bạn có chắc chắn muốn xóa đề thi{" "}
              <strong>{deleteTarget?.title}</strong>? Toàn bộ câu hỏi và lượt làm bài liên quan sẽ bị xóa vĩnh viễn.
            </DialogDescription>
          </DialogHeader>
          <DialogFooter>
            <Button variant="outline" onClick={() => setDeleteTarget(null)}>
              Hủy
            </Button>
            <Button
              variant="destructive"
              onClick={() =>
                deleteTarget && deleteMutation.mutate(deleteTarget.id)
              }
              disabled={deleteMutation.isPending}
            >
              {deleteMutation.isPending && (
                <Loader2 className="mr-2 h-4 w-4 animate-spin" />
              )}
              Xóa vĩnh viễn
            </Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>
    </div>
  )
}
