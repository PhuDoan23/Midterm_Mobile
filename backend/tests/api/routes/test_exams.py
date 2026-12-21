from pathlib import Path

from fastapi.testclient import TestClient
from sqlmodel import Session, select

from app.core.config import settings
from app.models import Exam

REPO_ROOT = Path(__file__).resolve().parents[3]


def test_import_invalid_docx_rolls_back_completely(
    client: TestClient,
    superuser_token_headers: dict[str, str],
    db: Session,
) -> None:
    before_count = len(db.exec(select(Exam)).all())
    bad_docx = REPO_ROOT / "deliverables" / "TOEIC_Sample_Invalid_Rollback_Test.docx"
    with bad_docx.open("rb") as f:
        resp = client.post(
            f"{settings.API_V1_STR}/exams/import",
            headers=superuser_token_headers,
            files={
                "file": (
                    bad_docx.name,
                    f,
                    "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
                )
            },
        )
    assert resp.status_code == 422
    payload = resp.json()
    assert "errors" in payload and len(payload["errors"]) >= 4
    after_count = len(db.exec(select(Exam)).all())
    assert after_count == before_count


def test_full_exam_lifecycle_import_edit_publish_take_grade_analytics(
    client: TestClient,
    superuser_token_headers: dict[str, str],
    normal_user_token_headers: dict[str, str],
) -> None:
    valid_docx = REPO_ROOT / "deliverables" / "TOEIC_Reading_Test10_2386400700.docx"
    with valid_docx.open("rb") as f:
        imp_resp = client.post(
            f"{settings.API_V1_STR}/exams/import",
            headers=superuser_token_headers,
            files={
                "file": (
                    valid_docx.name,
                    f,
                    "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
                )
            },
        )
    assert imp_resp.status_code == 200
    imp_data = imp_resp.json()
    exam_id = imp_data["exam"]["id"]
    assert imp_data["imported_questions"] == 100
    assert imp_data["imported_groups"] == 19
    assert imp_data["exam"]["is_published"] is False

    # Student should not see unpublished exam
    list_resp = client.get(
        f"{settings.API_V1_STR}/exams/",
        headers=normal_user_token_headers,
    )
    assert list_resp.status_code == 200
    assert all(e["id"] != exam_id for e in list_resp.json()["data"])

    # Lecturer previews & edits one question
    detail_resp = client.get(
        f"{settings.API_V1_STR}/exams/{exam_id}/manage",
        headers=superuser_token_headers,
    )
    assert detail_resp.status_code == 200
    first_q = detail_resp.json()["questions"][0]
    edit_q = client.patch(
        f"{settings.API_V1_STR}/exams/{exam_id}/questions/{first_q['id']}",
        headers=superuser_token_headers,
        json={"hint": "Gợi ý đã được giảng viên cập nhật."},
    )
    assert edit_q.status_code == 200
    assert edit_q.json()["hint"] == "Gợi ý đã được giảng viên cập nhật."

    # Lecturer publishes exam
    pub_resp = client.patch(
        f"{settings.API_V1_STR}/exams/{exam_id}/publish",
        headers=superuser_token_headers,
        json={"is_published": True},
    )
    assert pub_resp.status_code == 200
    assert pub_resp.json()["is_published"] is True

    # Student sees published exam & starts attempt
    list_resp2 = client.get(
        f"{settings.API_V1_STR}/exams/",
        headers=normal_user_token_headers,
    )
    assert any(e["id"] == exam_id for e in list_resp2.json()["data"])

    start_resp = client.post(
        f"{settings.API_V1_STR}/attempts/start/{exam_id}",
        headers=normal_user_token_headers,
    )
    assert start_resp.status_code == 200
    session_data = start_resp.json()
    attempt_id = session_data["id"]
    assert session_data["total_questions"] == 100
    assert "correct_option" not in session_data["questions"][0]

    # Answer 2 questions and clear 1
    q0_id = session_data["questions"][0]["id"]
    q1_id = session_data["questions"][1]["id"]
    save0 = client.put(
        f"{settings.API_V1_STR}/attempts/{attempt_id}/answer",
        headers=normal_user_token_headers,
        json={"question_id": q0_id, "selected_option": "B"},
    )
    assert save0.status_code == 200
    assert save0.json()["answered_count"] == 1

    save1 = client.put(
        f"{settings.API_V1_STR}/attempts/{attempt_id}/answer",
        headers=normal_user_token_headers,
        json={"question_id": q1_id, "selected_option": "A"},
    )
    assert save1.status_code == 200
    clear1 = client.put(
        f"{settings.API_V1_STR}/attempts/{attempt_id}/answer",
        headers=normal_user_token_headers,
        json={"question_id": q1_id, "selected_option": None},
    )
    assert clear1.status_code == 200
    assert clear1.json()["answered_count"] == 1

    # Submit and auto-grade
    submit_resp = client.post(
        f"{settings.API_V1_STR}/attempts/{attempt_id}/submit",
        headers=normal_user_token_headers,
    )
    assert submit_resp.status_code == 200
    sub_data = submit_resp.json()
    assert sub_data["correct_count"] + sub_data["wrong_count"] + sub_data["skipped_count"] == 100
    assert sub_data["skipped_count"] == 99

    # Detailed review result includes hints and keys
    res_resp = client.get(
        f"{settings.API_V1_STR}/attempts/{attempt_id}/result",
        headers=normal_user_token_headers,
    )
    assert res_resp.status_code == 200
    res_data = res_resp.json()
    assert len(res_data["questions"]) == 100
    assert "correct_option" in res_data["questions"][0]

    # Lecturer analytics
    ana_resp = client.get(
        f"{settings.API_V1_STR}/exams/{exam_id}/analytics",
        headers=superuser_token_headers,
    )
    assert ana_resp.status_code == 200
    ana = ana_resp.json()
    assert ana["total_attempts"] == 1
    assert ana["completed_attempts"] == 1
    assert len(ana["top_wrong_questions"]) == 10

    # Cleanup
    del_resp = client.delete(
        f"{settings.API_V1_STR}/exams/{exam_id}",
        headers=superuser_token_headers,
    )
    assert del_resp.status_code == 200
