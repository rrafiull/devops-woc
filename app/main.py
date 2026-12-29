"""Small task API used throughout the DevOps training."""

from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field

app = FastAPI(title="DevOps WoC app")

tasks: dict[int, str] = {}


class TaskIn(BaseModel):
    """Data needed to create a task."""

    title: str = Field(min_length=1, max_length=100)


@app.get("/")
def home() -> dict[str, str]:
    """Return a welcome message."""
    return {"message": "Hello from the DevOps WoC app"}


@app.get("/health")
def health() -> dict[str, str]:
    """Report that the app is running."""
    return {"status": "ok"}


@app.get("/tasks")
def list_tasks() -> dict[int, str]:
    """Return every task, keyed by ID."""
    return tasks


@app.post("/tasks", status_code=201)
def create_task(task: TaskIn) -> dict[str, int | str]:
    """Add a task and return it with its new ID."""
    task_id = max(tasks, default=0) + 1
    tasks[task_id] = task.title
    return {"id": task_id, "title": task.title}


@app.delete("/tasks/{task_id}", status_code=204)
def delete_task(task_id: int) -> None:
    """Delete a task, or return 404 if it doesn't exist."""
    if task_id not in tasks:
        raise HTTPException(status_code=404, detail="Task not found")
    del tasks[task_id]
