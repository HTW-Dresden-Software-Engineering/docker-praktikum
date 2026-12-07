import os
import sqlite3
from contextlib import closing
from typing import Dict, List, Optional

import uvicorn
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

app = FastAPI(title="Users API", version="1.0")

# CORS: which websites (origins) may call this API from the browser.
# Only needed when the frontend runs on a different origin, e.g. the Vite dev
# server on http://localhost:5173. Behind the nginx proxy (docker compose) the
# frontend and the API share one origin, so no CORS is needed there.
# Runtime configuration: comma-separated list, e.g.
#   docker run -e CORS_ORIGINS="http://localhost:5173,https://example.com" ...
CORS_ORIGINS = [
    origin.strip()
    for origin in os.getenv("CORS_ORIGINS", "http://localhost:5173").split(",")
    if origin.strip()
]

app.add_middleware(
    CORSMiddleware,
    allow_origins=CORS_ORIGINS,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Pydantic models for request validation and documentation


class UserBase(BaseModel):
    name: str
    email: str


class UserCreate(UserBase):
    pass


class UserUpdate(UserBase):
    pass


class UserPartialUpdate(BaseModel):
    name: Optional[str] = None
    email: Optional[str] = None


class User(UserBase):
    id: int

    model_config = {
        "json_schema_extra": {
            "example": {
                "id": 1,
                "name": "Alice",
                "email": "alice@example.com"
            }
        }
    }


# SQLite database
#
# The database is a single file. Inside a container this file lives in the
# container's writable layer and is LOST when the container is removed,
# unless the directory is mounted as a volume (see tasks/5).
DB_PATH = os.getenv("DB_PATH", "data/users.db")


def get_connection() -> sqlite3.Connection:
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    return conn


def init_db() -> None:
    """Create the users table and add two example users if it is empty."""
    db_dir = os.path.dirname(DB_PATH)
    if db_dir:
        os.makedirs(db_dir, exist_ok=True)
    with closing(get_connection()) as conn, conn:
        conn.execute(
            "CREATE TABLE IF NOT EXISTS users ("
            "id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, email TEXT NOT NULL)"
        )
        if conn.execute("SELECT COUNT(*) FROM users").fetchone()[0] == 0:
            conn.executemany(
                "INSERT INTO users (name, email) VALUES (?, ?)",
                [("Alice", "alice@example.com"), ("Bob", "bob@example.com")],
            )


def fetch_user(conn: sqlite3.Connection, user_id: int) -> Dict:
    row = conn.execute("SELECT id, name, email FROM users WHERE id = ?", (user_id,)).fetchone()
    if row is None:
        raise HTTPException(status_code=404, detail="User not found")
    return dict(row)


init_db()

# Root endpoint


@app.get("/", tags=["root"], summary="Root endpoint")
def read_root():
    """
    Root endpoint to check if the API is running
    """
    return {
        "version": "1.0",
        "description": "Users API",
        "documentation": "Visit /docs for Swagger UI or /redoc for ReDoc"
    }


@app.get("/health", tags=["root"], summary="Health check")
def health():
    """
    Used by the Docker HEALTHCHECK: succeeds only if the database is reachable
    """
    with closing(get_connection()) as conn:
        conn.execute("SELECT 1")
    return {"status": "ok"}


@app.get("/users", response_model=List[User], tags=["users"], summary="Get all users")
def get_users():
    """
    Retrieve a list of all users in the system
    """
    with closing(get_connection()) as conn:
        rows = conn.execute("SELECT id, name, email FROM users ORDER BY id").fetchall()
    return [dict(row) for row in rows]

# GET a specific user


@app.get("/users/{user_id}", response_model=User, tags=["users"], summary="Get user by ID")
def get_user(user_id: int):
    """
    Retrieve a specific user by their ID
    """
    with closing(get_connection()) as conn:
        return fetch_user(conn, user_id)

# POST - Create a new user


@app.post("/users", response_model=User, status_code=201, tags=["users"], summary="Create a new user")
def create_user(user: UserCreate):
    """
    Create a new user with the provided name and email
    """
    with closing(get_connection()) as conn, conn:
        cursor = conn.execute(
            "INSERT INTO users (name, email) VALUES (?, ?)", (user.name, user.email)
        )
        return fetch_user(conn, cursor.lastrowid)

# PUT - Update a user completely


@app.put("/users/{user_id}", response_model=User, tags=["users"], summary="Update a user")
def update_user(user_id: int, user: UserUpdate):
    """
    Update all fields of an existing user
    """
    with closing(get_connection()) as conn, conn:
        fetch_user(conn, user_id)
        conn.execute(
            "UPDATE users SET name = ?, email = ? WHERE id = ?", (user.name, user.email, user_id)
        )
        return fetch_user(conn, user_id)

# PATCH - Update parts of a user


@app.patch("/users/{user_id}", response_model=User, tags=["users"], summary="Partially update a user")
def partial_update_user(user_id: int, user: UserPartialUpdate):
    """
    Update one or more fields of an existing user
    """
    with closing(get_connection()) as conn, conn:
        stored_user = fetch_user(conn, user_id)
        if user.name is not None:
            stored_user["name"] = user.name
        if user.email is not None:
            stored_user["email"] = user.email
        conn.execute(
            "UPDATE users SET name = ?, email = ? WHERE id = ?",
            (stored_user["name"], stored_user["email"], user_id),
        )
        return stored_user

# DELETE - Remove a user


@app.delete("/users/{user_id}", tags=["users"], summary="Delete a user")
def delete_user(user_id: int):
    """
    Delete a user from the system
    """
    with closing(get_connection()) as conn, conn:
        deleted_user = fetch_user(conn, user_id)
        conn.execute("DELETE FROM users WHERE id = ?", (user_id,))
    return {"message": f"User {deleted_user['name']} deleted successfully"}


if __name__ == "__main__":
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)
