def login(client):
    response = client.post(
        "/api/v1/auth/login",
        json={"username": "User", "password": "admin"},
    )
    assert response.status_code == 200
    return response.json()["accessToken"]


def test_login_rejects_invalid_password(client):
    response = client.post(
        "/api/v1/auth/login",
        json={"username": "User", "password": "wrong"},
    )
    assert response.status_code == 401
    assert response.json()["detail"] == "Nome ou senha inválidos."


def test_health_checks_database_connection(client):
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json() == {"status": "ok"}


def test_guest_login_returns_a_token(client):
    response = client.post("/api/v1/auth/guest")
    assert response.status_code == 200
    assert response.json()["user"]["isGuest"] is True
    assert response.json()["accessToken"]


def test_workout_pages_are_authenticated_and_lazy_loadable(client):
    response = client.get("/api/v1/workouts")
    assert response.status_code == 401

    token = login(client)
    first_page = client.get(
        "/api/v1/workouts",
        params={"page": 1, "page_size": 1},
        headers={"Authorization": f"Bearer {token}"},
    )
    assert first_page.status_code == 200
    assert first_page.json()["total"] == 2
    assert first_page.json()["hasMore"] is True
    assert first_page.json()["items"][0]["name"] == "Treino de força"

    second_page = client.get(
        "/api/v1/workouts",
        params={"page": 2, "page_size": 1},
        headers={"Authorization": f"Bearer {token}"},
    )
    assert second_page.status_code == 200
    assert second_page.json()["hasMore"] is False
    assert second_page.json()["items"][0]["name"] == "Corrida"


def test_create_workout_and_dashboard_summary(client):
    token = login(client)
    headers = {"Authorization": f"Bearer {token}"}
    response = client.post(
        "/api/v1/workouts",
        headers=headers,
        json={
            "name": "Treino novo",
            "kind": "Musculação",
            "durationMin": 45,
            "exercises": [
                {
                    "name": "Agachamento",
                    "sets": 3,
                    "repetitions": 8,
                    "loadKg": 40,
                }
            ],
        },
    )
    assert response.status_code == 201
    assert response.json()["totalSets"] == 3
    assert response.json()["exercises"][0]["loadKg"] == 40

    summary = client.get(
        "/api/v1/dashboard/summary",
        headers=headers,
    )
    assert summary.status_code == 200
    assert summary.json()["durationMin"] == 135
    assert summary.json()["totalSets"] == 7


def test_exercise_progress_is_authenticated_paginated_and_user_scoped(client):
    response = client.get("/api/v1/dashboard/progress/exercises")
    assert response.status_code == 401

    token = login(client)
    headers = {"Authorization": f"Bearer {token}"}
    created = client.post(
        "/api/v1/workouts",
        headers=headers,
        json={
            "name": "Treino de força 2",
            "kind": "Musculação",
            "exercises": [
                {
                    "name": "Supino",
                    "sets": 3,
                    "repetitions": 8,
                    "loadKg": 40,
                }
            ],
        },
    )
    assert created.status_code == 201
    first_page = client.get(
        "/api/v1/dashboard/progress",
        params={"exercise_name": "supino", "page": 1, "page_size": 1},
        headers=headers,
    )
    assert first_page.status_code == 200
    assert first_page.json()["total"] == 2
    assert first_page.json()["hasMore"] is True
    assert first_page.json()["items"][0]["loadKg"] == 40
    assert first_page.json()["items"][0]["repetitions"] == 8
    second_page = client.get(
        "/api/v1/dashboard/progress",
        params={"exercise_name": "Supino", "page": 2, "page_size": 1},
        headers=headers,
    )
    assert second_page.status_code == 200
    assert second_page.json()["hasMore"] is False
    assert second_page.json()["items"][0]["loadKg"] == 30
    assert second_page.json()["items"][0]["repetitions"] == 10

    exercise_names = client.get(
        "/api/v1/dashboard/progress/exercises",
        headers=headers,
    )
    assert exercise_names.status_code == 200
    assert exercise_names.json() == {"items": ["Supino"]}

    guest_response = client.post("/api/v1/auth/guest")
    guest_token = guest_response.json()["accessToken"]
    guest_progress = client.get(
        "/api/v1/dashboard/progress",
        params={"exercise_name": "Supino"},
        headers={"Authorization": f"Bearer {guest_token}"},
    )
    assert guest_progress.status_code == 200
    assert guest_progress.json()["total"] == 0


def test_create_workout_rejects_blank_names(client):
    token = login(client)
    response = client.post(
        "/api/v1/workouts",
        headers={"Authorization": f"Bearer {token}"},
        json={"name": " ", "kind": "Musculação"},
    )
    assert response.status_code == 422


def test_logout_revokes_the_token(client):
    token = login(client)
    headers = {"Authorization": f"Bearer {token}"}
    response = client.post("/api/v1/auth/logout", headers=headers)
    assert response.status_code == 204
    workouts = client.get("/api/v1/workouts", headers=headers)
    assert workouts.status_code == 401
