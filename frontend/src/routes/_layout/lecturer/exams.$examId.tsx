import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query"
import { createFileRoute, Link } from "@tanstack/react-router"
import {
  ArrowLeft,
  BarChart3,
  CheckCircle2,
  Edit3,
  Globe,
  Lightbulb,
  Loader2,
  Lock,
  Save,
  Shuffle,
} from "lucide-react"
import { useState } from "react"
import { toast } from "sonner"

import { Badge } from "@/components/ui/badge"
import { Button } from "@/components/ui/button"
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from "@/components/ui/card"
import { Checkbox } from "@/components/ui/checkbox"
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
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from "@/components/ui/select"
import { Tabs, TabsContent, TabsList, TabsTrigger } from "@/components/ui/tabs"
import {
  type QuestionAdmin,
  type QuestionGroup,
  toeicApi,
} from "@/lib/toeicApi"

export const Route = createFileRoute("/_layout/lecturer/exams/$examId")({
  component: ExamPreviewEditPage,
  head: () => ({
    meta: [{ title: "Xem trước & Chỉnh sửa đề thi" }],
  }),
})

function ExamPreviewEditPage() {
  const { examId } = Route.useParams()
  const queryClient = useQueryClient()

  const { data: exam, isLoading } = useQuery({
    queryKey: ["examDetailAdmin", examId],
    queryFn: () => toeicApi.getExamDetailAdmin(examId),
  })

  const [editingMeta, setEditingMeta] = useState(false)
  const [metaForm, setMetaForm] = useState({
    title: "",
    description: "",
    duration_minutes: 75,
    shuffle_questions: true,
    shuffle_answers: true,
  })

  const [editingGroup, setEditingGroup] = useState<QuestionGroup | null>(null)
  const [groupForm, setGroupForm] = useState({
    title: "",
    passage_content: "",
    shuffle_questions: false,
  })

  const [editingQ, setEditingQ] = useState<QuestionAdmin | null>(null)
  const [qForm, setQForm] = useState({
    content: "",
    option_a: "",
    option_b: "",
    option_c: "",
    option_d: "",
    correct_option: "A" as "A" | "B" | "C" | "D",
    hint: "",
    shuffle_question: true,
    shuffle_answers: true,
  })

  const publishMutation = useMutation({
    mutationFn: (publish: boolean) => toeicApi.publishExam(examId, publish),
    onSuccess: (updated) => {
      toast.success(
        updated.is_published
          ? "Đã xuất bản & kích hoạt ca thi!"
          : "Đã chuyển đề thi về bản nháp.",
      )
      queryClient.invalidateQueries({ queryKey: ["examDetailAdmin", examId] })
      queryClient.invalidateQueries({ queryKey: ["lecturerExams"] })
      queryClient.invalidateQueries({ queryKey: ["publishedExams"] })
    },
  })

  const updateMetaMutation = useMutation({
    mutationFn: () => toeicApi.updateExam(examId, metaForm),
    onSuccess: () => {
      setEditingMeta(false)
      toast.success("Đã cập nhật thông tin đề thi.")
      queryClient.invalidateQueries({ queryKey: ["examDetailAdmin", examId] })
      queryClient.invalidateQueries({ queryKey: ["lecturerExams"] })
    },
    onError: () => toast.error("Cập nhật thông tin đề thi thất bại."),
  })

  const updateGroupMutation = useMutation({
    mutationFn: () => {
      if (!editingGroup) throw new Error("No group")
      return toeicApi.updateGroup(examId, editingGroup.id, groupForm)
    },
    onSuccess: () => {
      setEditingGroup(null)
      toast.success("Đã cập nhật đoạn văn.")
      queryClient.invalidateQueries({ queryKey: ["examDetailAdmin", examId] })
    },
    onError: () => toast.error("Cập nhật đoạn văn thất bại."),
  })

  const updateQMutation = useMutation({
    mutationFn: () => {
      if (!editingQ) throw new Error("No question")
      return toeicApi.updateQuestion(examId, editingQ.id, qForm)
    },
    onSuccess: () => {
      setEditingQ(null)
      toast.success("Đã cập nhật câu hỏi.")
      queryClient.invalidateQueries({ queryKey: ["examDetailAdmin", examId] })
    },
    onError: () => toast.error("Cập nhật câu hỏi thất bại."),
  })

  if (isLoading || !exam) {
    return (
      <div className="flex items-center justify-center py-20 text-muted-foreground">
        <Loader2 className="mr-2 h-5 w-5 animate-spin" />
        Đang tải nội dung đề thi...
      </div>
    )
  }

  const part5 = exam.questions.filter((q) => q.part === 5)
  const part6Groups = exam.groups.filter((g) => g.part === 6)
  const part7Groups = exam.groups.filter((g) => g.part === 7)
  const qsByGroup = new Map<string, QuestionAdmin[]>()
  for (const q of exam.questions) {
    if (q.group_id) {
      const list = qsByGroup.get(q.group_id) ?? []
      list.push(q)
      qsByGroup.set(q.group_id, list)
    }
  }

  const openEditMeta = () => {
    setMetaForm({
      title: exam.title,
      description: exam.description ?? "",
      duration_minutes: exam.duration_minutes,
      shuffle_questions: exam.shuffle_questions,
      shuffle_answers: exam.shuffle_answers,
    })
    setEditingMeta(true)
  }

  const openEditGroup = (g: QuestionGroup) => {
    setGroupForm({
      title: g.title,
      passage_content: g.passage_content,
      shuffle_questions: g.shuffle_questions,
    })
    setEditingGroup(g)
  }

  const openEditQ = (q: QuestionAdmin) => {
    setQForm({
      content: q.content,
      option_a: q.option_a,
      option_b: q.option_b,
      option_c: q.option_c,
      option_d: q.option_d,
      correct_option: q.correct_option,
      hint: q.hint ?? "",
      shuffle_question: q.shuffle_question,
      shuffle_answers: q.shuffle_answers,
    })
    setEditingQ(q)
  }

  const renderQuestionCard = (q: QuestionAdmin) => (
    <div key={q.id} className="rounded-lg border p-4 space-y-2.5 bg-card">
      <div className="flex items-start justify-between gap-3">
        <div className="space-y-1 flex-1">
          <div className="flex items-center gap-2 flex-wrap">
            <Badge variant="outline" className="font-mono">
              Câu {q.question_number}
            </Badge>
            <Badge className="bg-emerald-600 text-white">
              Đáp án: {q.correct_option}
            </Badge>
            {q.shuffle_question && (
              <Badge variant="secondary" className="text-[11px]">
                <Shuffle className="mr-1 h-2.5 w-2.5" />
                Hoán vị câu
              </Badge>
            )}
            {q.shuffle_answers && (
              <Badge variant="secondary" className="text-[11px]">
                <Shuffle className="mr-1 h-2.5 w-2.5" />
                Hoán vị ĐA
              </Badge>
            )}
          </div>
          <p className="font-medium text-sm md:text-base whitespace-pre-line">
            {q.content}
          </p>
        </div>
        <Button size="sm" variant="outline" onClick={() => openEditQ(q)}>
          <Edit3 className="mr-1.5 h-3.5 w-3.5" />
          Sửa
        </Button>
      </div>
      <div className="grid gap-1.5 sm:grid-cols-2 text-sm">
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
          return (
            <div
              key={opt}
              className={`rounded-md border px-3 py-1.5 flex items-start gap-2 ${
                isKey
                  ? "border-emerald-500 bg-emerald-500/10 font-medium"
                  : "bg-muted/30"
              }`}
            >
              <span className="font-bold">{opt}.</span>
              <span className="flex-1">{text}</span>
              {isKey && (
                <CheckCircle2 className="h-4 w-4 text-emerald-600 shrink-0 mt-0.5" />
              )}
            </div>
          )
        })}
      </div>
      {q.hint && (
        <div className="rounded-md bg-amber-500/10 border border-amber-500/30 px-3 py-2 text-xs text-amber-800 dark:text-amber-200 flex items-start gap-2">
          <Lightbulb className="h-3.5 w-3.5 shrink-0 mt-0.5 text-amber-600" />
          <span>
            <strong>Gợi ý:</strong> {q.hint}
          </span>
        </div>
      )}
    </div>
  )

  const renderGroupSection = (groups: QuestionGroup[]) => (
    <div className="space-y-6">
      {groups.map((g) => (
        <Card key={g.id} className="border-blue-500/20">
          <CardHeader className="bg-muted/30 rounded-t-lg border-b">
            <div className="flex items-start justify-between gap-3">
              <div className="space-y-1">
                <div className="flex items-center gap-2 flex-wrap">
                  <Badge>Nhóm {g.group_code}</Badge>
                  <Badge variant="outline">Part {g.part}</Badge>
                  {g.shuffle_questions && (
                    <Badge variant="secondary" className="text-xs">
                      Hoán vị câu trong nhóm
                    </Badge>
                  )}
                </div>
                <CardTitle className="text-base">{g.title}</CardTitle>
              </div>
              <Button
                size="sm"
                variant="outline"
                onClick={() => openEditGroup(g)}
              >
                <Edit3 className="mr-1.5 h-3.5 w-3.5" />
                Sửa đoạn văn
              </Button>
            </div>
          </CardHeader>
          <CardContent className="pt-4 space-y-4">
            <pre className="whitespace-pre-wrap font-sans text-sm leading-relaxed rounded-lg bg-amber-50/70 dark:bg-slate-900 border p-4 max-h-96 overflow-y-auto">
              {g.passage_content}
            </pre>
            <div className="space-y-3">
              {(qsByGroup.get(g.id) ?? []).map(renderQuestionCard)}
            </div>
          </CardContent>
        </Card>
      ))}
    </div>
  )

  return (
    <div className="space-y-6">
      <div className="flex flex-col gap-3 md:flex-row md:items-start md:justify-between">
        <div className="space-y-1">
          <Button asChild variant="ghost" size="sm" className="-ml-2">
            <Link to="/lecturer/exams">
              <ArrowLeft className="mr-1.5 h-4 w-4" />
              Quay lại danh sách
            </Link>
          </Button>
          <h1 className="text-2xl font-bold tracking-tight flex items-center gap-2 flex-wrap">
            {exam.title}
            {exam.is_published ? (
              <Badge className="bg-emerald-600 text-white">Đang mở</Badge>
            ) : (
              <Badge variant="secondary">Bản nháp</Badge>
            )}
          </h1>
          <p className="text-sm text-muted-foreground">
            {exam.duration_minutes} phút · {exam.question_count} câu hỏi ·{" "}
            {exam.group_count} nhóm bài đọc · Tiền tố thẻ:{" "}
            <span className="font-mono">{exam.tag_prefix}</span>
          </p>
        </div>

        <div className="flex flex-wrap gap-2">
          <Button variant="outline" size="sm" onClick={openEditMeta}>
            <Edit3 className="mr-1.5 h-4 w-4" />
            Sửa thông tin đề
          </Button>
          <Button asChild variant="outline" size="sm">
            <Link to="/lecturer/analytics/$examId" params={{ examId }}>
              <BarChart3 className="mr-1.5 h-4 w-4" />
              Thống kê
            </Link>
          </Button>
          <Button
            size="sm"
            variant={exam.is_published ? "outline" : "default"}
            onClick={() => publishMutation.mutate(!exam.is_published)}
            disabled={publishMutation.isPending}
          >
            {exam.is_published ? (
              <>
                <Lock className="mr-1.5 h-4 w-4" />
                Đóng ca thi
              </>
            ) : (
              <>
                <Globe className="mr-1.5 h-4 w-4" />
                Kích hoạt ca thi
              </>
            )}
          </Button>
        </div>
      </div>

      <Tabs defaultValue="part5" className="space-y-4">
        <TabsList>
          <TabsTrigger value="part5">Part 5 ({part5.length})</TabsTrigger>
          <TabsTrigger value="part6">
            Part 6 ({part6Groups.length} nhóm)
          </TabsTrigger>
          <TabsTrigger value="part7">
            Part 7 ({part7Groups.length} nhóm)
          </TabsTrigger>
        </TabsList>

        <TabsContent value="part5" className="space-y-3">
          {part5.map(renderQuestionCard)}
        </TabsContent>
        <TabsContent value="part6">
          {renderGroupSection(part6Groups)}
        </TabsContent>
        <TabsContent value="part7">
          {renderGroupSection(part7Groups)}
        </TabsContent>
      </Tabs>

      {/* Edit Exam Metadata Dialog */}
      <Dialog open={editingMeta} onOpenChange={setEditingMeta}>
        <DialogContent className="max-w-lg">
          <DialogHeader>
            <DialogTitle>Chỉnh sửa thông tin đề thi</DialogTitle>
            <DialogDescription>
              Cập nhật tên, thời lượng và quy tắc hoán vị cấp đề thi.
            </DialogDescription>
          </DialogHeader>
          <div className="space-y-4">
            <div className="space-y-1.5">
              <Label>Tên đề thi</Label>
              <Input
                value={metaForm.title}
                onChange={(e) =>
                  setMetaForm({ ...metaForm, title: e.target.value })
                }
              />
            </div>
            <div className="space-y-1.5">
              <Label>Mô tả</Label>
              <textarea
                className="w-full rounded-md border bg-background px-3 py-2 text-sm min-h-20"
                value={metaForm.description}
                onChange={(e) =>
                  setMetaForm({ ...metaForm, description: e.target.value })
                }
              />
            </div>
            <div className="space-y-1.5">
              <Label>Thời lượng (phút)</Label>
              <Input
                type="number"
                min={1}
                max={300}
                value={metaForm.duration_minutes}
                onChange={(e) =>
                  setMetaForm({
                    ...metaForm,
                    duration_minutes: Number(e.target.value) || 75,
                  })
                }
              />
            </div>
            <div className="flex items-center gap-6">
              <label className="flex items-center gap-2 text-sm">
                <Checkbox
                  checked={metaForm.shuffle_questions}
                  onCheckedChange={(v) =>
                    setMetaForm({ ...metaForm, shuffle_questions: Boolean(v) })
                  }
                />
                Cho phép hoán vị câu hỏi
              </label>
              <label className="flex items-center gap-2 text-sm">
                <Checkbox
                  checked={metaForm.shuffle_answers}
                  onCheckedChange={(v) =>
                    setMetaForm({ ...metaForm, shuffle_answers: Boolean(v) })
                  }
                />
                Cho phép hoán vị đáp án
              </label>
            </div>
          </div>
          <DialogFooter>
            <Button variant="outline" onClick={() => setEditingMeta(false)}>
              Hủy
            </Button>
            <Button
              onClick={() => updateMetaMutation.mutate()}
              disabled={updateMetaMutation.isPending}
            >
              <Save className="mr-1.5 h-4 w-4" />
              Lưu thay đổi
            </Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>

      {/* Edit Passage Group Dialog */}
      <Dialog
        open={Boolean(editingGroup)}
        onOpenChange={(o) => !o && setEditingGroup(null)}
      >
        <DialogContent className="max-w-2xl">
          <DialogHeader>
            <DialogTitle>
              Chỉnh sửa đoạn văn — Nhóm {editingGroup?.group_code}
            </DialogTitle>
          </DialogHeader>
          <div className="space-y-4">
            <div className="space-y-1.5">
              <Label>Tiêu đề nhóm</Label>
              <Input
                value={groupForm.title}
                onChange={(e) =>
                  setGroupForm({ ...groupForm, title: e.target.value })
                }
              />
            </div>
            <div className="space-y-1.5">
              <Label>Nội dung bài đọc</Label>
              <textarea
                className="w-full rounded-md border bg-background px-3 py-2 text-sm min-h-64 font-sans"
                value={groupForm.passage_content}
                onChange={(e) =>
                  setGroupForm({ ...groupForm, passage_content: e.target.value })
                }
              />
            </div>
            <label className="flex items-center gap-2 text-sm">
              <Checkbox
                checked={groupForm.shuffle_questions}
                onCheckedChange={(v) =>
                  setGroupForm({ ...groupForm, shuffle_questions: Boolean(v) })
                }
              />
              Cho phép hoán vị câu hỏi trong nhóm này
            </label>
          </div>
          <DialogFooter>
            <Button variant="outline" onClick={() => setEditingGroup(null)}>
              Hủy
            </Button>
            <Button
              onClick={() => updateGroupMutation.mutate()}
              disabled={updateGroupMutation.isPending}
            >
              <Save className="mr-1.5 h-4 w-4" />
              Lưu đoạn văn
            </Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>

      {/* Edit Question Dialog */}
      <Dialog
        open={Boolean(editingQ)}
        onOpenChange={(o) => !o && setEditingQ(null)}
      >
        <DialogContent className="max-w-2xl max-h-[90vh] overflow-y-auto">
          <DialogHeader>
            <DialogTitle>
              Chỉnh sửa Câu {editingQ?.question_number} (Part {editingQ?.part})
            </DialogTitle>
          </DialogHeader>
          <div className="space-y-3">
            <div className="space-y-1.5">
              <Label>Nội dung câu hỏi</Label>
              <textarea
                className="w-full rounded-md border bg-background px-3 py-2 text-sm min-h-20"
                value={qForm.content}
                onChange={(e) => setQForm({ ...qForm, content: e.target.value })}
              />
            </div>
            <div className="grid gap-3 sm:grid-cols-2">
              <div className="space-y-1">
                <Label>Đáp án A</Label>
                <Input
                  value={qForm.option_a}
                  onChange={(e) =>
                    setQForm({ ...qForm, option_a: e.target.value })
                  }
                />
              </div>
              <div className="space-y-1">
                <Label>Đáp án B</Label>
                <Input
                  value={qForm.option_b}
                  onChange={(e) =>
                    setQForm({ ...qForm, option_b: e.target.value })
                  }
                />
              </div>
              <div className="space-y-1">
                <Label>Đáp án C</Label>
                <Input
                  value={qForm.option_c}
                  onChange={(e) =>
                    setQForm({ ...qForm, option_c: e.target.value })
                  }
                />
              </div>
              <div className="space-y-1">
                <Label>Đáp án D</Label>
                <Input
                  value={qForm.option_d}
                  onChange={(e) =>
                    setQForm({ ...qForm, option_d: e.target.value })
                  }
                />
              </div>
            </div>
            <div className="grid gap-3 sm:grid-cols-2">
              <div className="space-y-1.5">
                <Label>Đáp án đúng (KEY)</Label>
                <Select
                  value={qForm.correct_option}
                  onValueChange={(v) =>
                    setQForm({
                      ...qForm,
                      correct_option: v as "A" | "B" | "C" | "D",
                    })
                  }
                >
                  <SelectTrigger>
                    <SelectValue />
                  </SelectTrigger>
                  <SelectContent>
                    <SelectItem value="A">A</SelectItem>
                    <SelectItem value="B">B</SelectItem>
                    <SelectItem value="C">C</SelectItem>
                    <SelectItem value="D">D</SelectItem>
                  </SelectContent>
                </Select>
              </div>
              <div className="flex items-end gap-4 pb-2">
                <label className="flex items-center gap-2 text-sm">
                  <Checkbox
                    checked={qForm.shuffle_question}
                    onCheckedChange={(v) =>
                      setQForm({ ...qForm, shuffle_question: Boolean(v) })
                    }
                  />
                  Hoán vị câu
                </label>
                <label className="flex items-center gap-2 text-sm">
                  <Checkbox
                    checked={qForm.shuffle_answers}
                    onCheckedChange={(v) =>
                      setQForm({ ...qForm, shuffle_answers: Boolean(v) })
                    }
                  />
                  Hoán vị ĐA
                </label>
              </div>
            </div>
            <div className="space-y-1.5">
              <Label>Gợi ý / Giải thích (HINT)</Label>
              <textarea
                className="w-full rounded-md border bg-background px-3 py-2 text-sm min-h-20"
                value={qForm.hint}
                onChange={(e) => setQForm({ ...qForm, hint: e.target.value })}
              />
            </div>
          </div>
          <DialogFooter>
            <Button variant="outline" onClick={() => setEditingQ(null)}>
              Hủy
            </Button>
            <Button
              onClick={() => updateQMutation.mutate()}
              disabled={updateQMutation.isPending}
            >
              <Save className="mr-1.5 h-4 w-4" />
              Lưu câu hỏi
            </Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>
    </div>
  )
}
