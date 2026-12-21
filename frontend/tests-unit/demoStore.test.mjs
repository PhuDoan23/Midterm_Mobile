import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { test } from 'node:test'
import vm from 'node:vm'
import ts from 'typescript'

// Evaluate the real demo module without Vite, a browser, or a backend.
// Only the asset, Vite environment, clock, random source and storage are supplied.
const source = readFileSync(new URL('../src/lib/demoStore.ts', import.meta.url), 'utf8')
const rawData = JSON.parse(readFileSync(new URL('../src/data/toeicTest10.json', import.meta.url), 'utf8'))
const compiled = ts.transpileModule(
  source.replace('import.meta.env.VITE_DEMO_MODE', '"true"'),
  { compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2022, esModuleInterop: true } },
).outputText
const storeKey = 'toeic_studio_demo_v1'

function setup() {
  const items = new Map()
  let now = Date.parse('2026-12-21T02:00:00Z')
  class Clock extends Date {
    constructor(...args) { super(...(args.length ? args : [now])) }
    static now() { return now }
  }
  const localStorage = {
    getItem: key => items.get(key) ?? null,
    setItem: (key, value) => items.set(key, String(value)),
    removeItem: key => items.delete(key),
  }
  const exports = {}
  vm.runInNewContext(compiled, {
    exports, localStorage, Date: Clock,
    Math: Object.assign(Object.create(Math), { random: () => 0 }),
    require: name => {
      assert.equal(name, '@/data/toeicTest10.json')
      return rawData
    },
  }, { filename: 'demoStore.ts' })
  exports.setDemoUser(exports.DEMO_STUDENT)
  return {
    ...exports, api: exports.demoApi,
    advance: milliseconds => { now += milliseconds },
    db: () => JSON.parse(items.get(storeKey)),
    write: db => localStorage.setItem(storeKey, JSON.stringify(db)),
  }
}

test('seed contains 100 unique questions, 19 groups and Part counts 30/16/54', async () => {
  const { api } = setup()
  const { data, count } = await api.listPublishedExams()
  assert.equal(count, 1)
  assert.deepEqual([data[0].part5_count, data[0].part6_count, data[0].part7_count], [30, 16, 54])
  const exam = await api.getExamDetailAdmin(data[0].id)
  assert.equal(exam.groups.length, 19)
  assert.equal(new Set(exam.questions.map(q => q.id)).size, 100)
  assert.ok(exam.questions.every(q => ['A', 'B', 'C', 'D'].includes(q.correct_option)))
})

test('starting twice resumes the same attempt and preserves shuffled orders', async () => {
  const { api } = setup()
  const first = await api.startExam('exam-test-10')
  const resumed = await api.startExam('exam-test-10')
  assert.equal(first.id, resumed.id)
  assert.equal(JSON.stringify(first.questions), JSON.stringify(resumed.questions))
  assert.equal(first.remaining_seconds, 4500)
  assert.equal(new Set(first.questions.map(q => q.id)).size, 100)
  assert.ok(first.questions.every(q => !('correct_option' in q) && !('hint' in q)))
})

test('save, replace and clear an answer keep counts consistent', async () => {
  const { api } = setup()
  const session = await api.startExam('exam-test-10')
  const id = session.questions[0].id
  assert.equal((await api.saveAnswer(session.id, id, 'A')).answered_count, 1)
  assert.equal((await api.saveAnswer(session.id, id, 'B')).answered_count, 1)
  assert.equal((await api.getAttemptSession(session.id)).questions[0].selected_option, 'B')
  const cleared = await api.saveAnswer(session.id, id, null)
  assert.equal(cleared.answered_count, 0)
  assert.equal(cleared.unanswered_count, 100)
})

test('grading uses original option keys after shuffling; perfect score is 495', async () => {
  const { api } = setup()
  const exam = await api.getExamDetailAdmin('exam-test-10')
  const session = await api.startExam(exam.id)
  assert.ok(session.questions.some(q => q.options.some(o => o.key !== o.label)))
  for (const q of exam.questions) await api.saveAnswer(session.id, q.id, q.correct_option)
  const result = await api.submitAttempt(session.id)
  assert.deepEqual([result.correct_count, result.wrong_count, result.skipped_count, result.toeic_score], [100, 0, 0, 495])
})

test('mixed correct, wrong and skipped answers have consistent Part totals', async () => {
  const { api } = setup()
  const exam = await api.getExamDetailAdmin('exam-test-10')
  const session = await api.startExam(exam.id)
  await api.saveAnswer(session.id, exam.questions[0].id, exam.questions[0].correct_option)
  const wrong = ['A', 'B', 'C', 'D'].find(k => k !== exam.questions[1].correct_option)
  await api.saveAnswer(session.id, exam.questions[1].id, wrong)
  await api.submitAttempt(session.id)
  const result = await api.getAttemptResult(session.id)
  assert.deepEqual([result.correct_count, result.wrong_count, result.skipped_count], [1, 1, 98])
  assert.equal(Object.values(result.part_stats).reduce((n, p) => n + p.total, 0), 100)
  assert.equal(result.part_stats['Part 5'].correct, 1)
  assert.equal(result.part_stats['Part 5'].wrong, 1)
})

test('blank submission scores 5 and repeated submission does not change it', async () => {
  const { api, advance } = setup()
  const session = await api.startExam('exam-test-10')
  const first = await api.submitAttempt(session.id)
  advance(1000)
  const second = await api.submitAttempt(session.id)
  assert.equal(JSON.stringify(first), JSON.stringify(second))
  assert.equal(first.toeic_score, 5)
  assert.equal(first.skipped_count, 100)
  await assert.rejects(api.saveAnswer(session.id, session.questions[0].id, 'A'))
})

test('reading a timed-out session grades it as expired', async () => {
  const { api, advance } = setup()
  const session = await api.startExam('exam-test-10')
  advance(4500000)
  const expired = await api.getAttemptSession(session.id)
  assert.equal(expired.status, 'expired')
  assert.equal(expired.remaining_seconds, 0)
})

test('expired answer is rejected even without a preceding session refresh', async () => {
  const { api, advance } = setup()
  const session = await api.startExam('exam-test-10')
  advance(4500000)
  await assert.rejects(api.saveAnswer(session.id, session.questions[0].id, 'A'))
  assert.equal((await api.getAttemptSession(session.id)).status, 'expired')
})

test('answer to a question outside this attempt is rejected', async () => {
  const { api } = setup()
  const session = await api.startExam('exam-test-10')
  await assert.rejects(api.saveAnswer(session.id, 'unknown-question', 'A'))
})

test('viewing results before submission is rejected and does not submit', async () => {
  const { api } = setup()
  const session = await api.startExam('exam-test-10')
  await assert.rejects(api.getAttemptResult(session.id))
  assert.equal((await api.getAttemptSession(session.id)).status, 'in_progress')
})

test('student cannot start an unpublished exam', async () => {
  const { api } = setup()
  await api.publishExam('exam-test-10', false)
  assert.equal((await api.listPublishedExams()).count, 0)
  await assert.rejects(api.startExam('exam-test-10'))
})

test('restarting after timeout finalizes the previous attempt', async () => {
  const { api, advance } = setup()
  const first = await api.startExam('exam-test-10')
  advance(4500001)
  const second = await api.startExam('exam-test-10')
  assert.notEqual(first.id, second.id)
  const history = await api.listMyAttempts()
  assert.equal(history.data.find(a => a.id === first.id).status, 'expired')
})

test('group shuffle preserves questions with shuffle_question=false', async () => {
  const { api } = setup()
  const exam = await api.getExamDetailAdmin('exam-test-10')
  const group = exam.groups.find(g => g.part === 6)
  const questions = exam.questions.filter(q => q.group_id === group.id)
  await api.updateGroup(exam.id, group.id, { shuffle_questions: true })
  await api.updateQuestion(exam.id, questions[0].id, { shuffle_question: false })
  const session = await api.startExam(exam.id)
  assert.equal(session.questions.filter(q => q.group_id === group.id)[0].id, questions[0].id)
})

test('demo import rollback leaves exam count unchanged', async () => {
  const { api } = setup()
  const before = (await api.listAllExams()).count
  await assert.rejects(api.importDocx({ name: 'invalid.docx' }))
  assert.equal((await api.listAllExams()).count, before)
})

test('demo import clones a draft with independent question/group IDs', async () => {
  const { api, advance } = setup()
  advance(1000)
  const imported = await api.importDocx({ name: 'practice.docx' })
  assert.equal(imported.imported_questions, 100)
  assert.equal(imported.exam.is_published, false)
  const detail = await api.getExamDetailAdmin(imported.exam.id)
  const groupIds = new Set(detail.groups.map(g => g.id))
  assert.ok(detail.questions.every(q => q.exam_id === detail.id && (!q.group_id || groupIds.has(q.group_id))))
})

test('deleting the last exam keeps the store empty after reload', async () => {
  const { api } = setup()
  await api.deleteExam('exam-test-10')
  assert.equal((await api.listAllExams()).count, 0)
})

test('another demo student cannot read or change an owned attempt', async () => {
  const ctx = setup()
  const session = await ctx.api.startExam('exam-test-10')
  ctx.setDemoUser({ ...ctx.DEMO_STUDENT, id: 'another-student' })
  await assert.rejects(ctx.api.getAttemptSession(session.id))
  await assert.rejects(ctx.api.saveAnswer(session.id, session.questions[0].id, 'A'))
})

test('attempt IDs remain unique when two attempts begin in one millisecond', async () => {
  const { api } = setup()
  const first = await api.startExam('exam-test-10')
  await api.submitAttempt(first.id)
  const second = await api.startExam('exam-test-10')
  assert.notEqual(first.id, second.id)
})

test('analytics includes completed seed attempts with consistent counts', async () => {
  const { api } = setup()
  const analytics = await api.getExamAnalytics('exam-test-10')
  assert.equal(analytics.total_attempts, 3)
  assert.equal(analytics.completed_attempts, 3)
  assert.equal(analytics.in_progress_attempts, 0)
  assert.ok(analytics.average_score >= 0 && analytics.average_score <= 100)
  assert.equal(analytics.top_wrong_questions.length, 10)
})
